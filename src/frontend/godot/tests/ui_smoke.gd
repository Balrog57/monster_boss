extends Node
## Smoke test UI : Board.tscn pilote comme un joueur humain, via les memes points d'entree que les vrais clics
## (clic carte de la main, depot sur un emplacement, clic sur une salle, boutons GO / PASS TURN, popups de choix / de cible,
## selecteur de sieges et d'adversaire, menu engrenage, pile de defausse...). Un « humain simule » joue au HASARD (graine fixee)
## parmi les actions legales de l'UI, des parties COMPLETES jusqu'a l'ecran de fin, et verifie apres chaque geste :
##   - aucune erreur script / moteur (Logger) ; partie jamais bloquee ; l'ecran reflete l'etat (phase, main, donjons, pioches,
##     ames / blessures, badges, boutons GO / PASS, popup de choix, ecran de fin) ; un geste legal doit avoir un effet.
## Les REGLES ne sont jamais testees ici (le moteur est verifie par les autres suites) : une anomalie du moteur est seulement signalee.
##
## Usage (depuis src/frontend) :
##   godot --headless --path . res://godot/tests/UiSmoke.tscn                     -> "UISMOKE OK" (CI : 1 partie animee de 3 tours + checks + 5 parties completes)
##   ... -- --games=30 --players=2                       campagne lourde : 30 parties completes a 2 joueurs (graines seed..seed+29)
##   ... -- --games=10 --players=3 --humans=2            3 joueurs dont 2 humains (siege a siege : selecteur de sieges)
## Options (toutes optionnelles ; --games=K ou --seed=N lance la campagne SEULE, sans les checks de base) :
##   --games=K      nombre de parties (defaut 1 avec --seed)      --seed=N      graine de la 1re partie (puis N+1, ...)
##   --players=P    2|3|4|5|6 (defaut : alterne 2,2,3,4 ; 5-6 exigent --sets=crash-landing, voir Match.setup_error)               --humans=H    sieges humains (defaut 1 ; 0 = IA seulement)
##   --sets=a,b     paquets (ex. players-choice,hidden-heroes,tools,tools-wiki,next-level,crash-landing,minibosses ; defaut base)
##   --style=S      random | spells | passive (defaut : alterne)    --turns=N     arrete apres N tours au lieu d'aller a la fin
##   --anim         animations de traversee des heros reelles (temps accelere x6) pour toutes les parties
##   --only=NAME    une seule verification supplementaire (ex. --only=public_lobby, --only=online_menus ou --only=apk_particles : appelle _check_NAME), pour iterer vite
## Chaque anomalie est affichee avec sa graine : « [seed=7 players=3 ...] ... » = la commande pour la rejouer.

const GameManager = preload("res://godot/scripts/GameManager.gd")
const UiKit = preload("res://godot/scripts/UiKit.gd")
const OnlineMenus = preload("res://godot/scripts/OnlineMenus.gd")
const Server = preload("res://godot/server/Server.gd")
const OnlineClient = preload("res://godot/scripts/OnlineClient.gd")
const TutorialScript = preload("res://godot/scripts/TutorialOverlay.gd")
const MainScript = preload("res://godot/scripts/Main.gd")

const DUNGEON_N := 5
const MAX_STEPS := 6000
const STUCK_ITERS := 150
const ANIM_TIME_SCALE := 6.0
const STYLES := {
	"random": {"build": 3.0, "drop": 3.0, "spell": 2.0, "ability": 2.0, "extra": 1.5, "pass": 1.0, "go": 3.0, "noise": 0.08},
	"spells": {"build": 1.5, "drop": 1.5, "spell": 6.0, "ability": 6.0, "extra": 4.0, "pass": 0.4, "go": 3.0, "noise": 0.08},
	"passive": {"build": 4.0, "drop": 2.0, "spell": 0.0, "ability": 0.0, "extra": 0.0, "pass": 3.0, "go": 3.0, "noise": 0.04},
}
const CORE_TYPES := ["pickBoss", "buildRoom", "undoBuild", "pass", "passBuild", "adventureNext", "resolveNextHero", "openingDiscard", "resolveLevelUpChoice", "resolveChoice", "playSpell", "useHandRoom", "activateRoom"]

## Compte les erreurs moteur / script (en headless, un SCRIPT ERROR n'arrete pas le processus).
class ErrLogger extends Logger:
	var errors: Array = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _bt: Array) -> void:
		errors.append("%s:%d %s %s (%s)" % [file, line, code, rationale, function])

var _log := ErrLogger.new()
var _fails: Array = []
var gm: GameManager
var board
var quit_calls := 0
var cfg := {}
var cov := {}                 # chemins UI exerces : compteurs affiches en fin de campagne
var rng := RandomNumberGenerator.new()
var _tag := ""                # [seed=... players=...] de la partie en cours
var _style := "random"
var _acts_turn := 0
var _acts_turn_no := -1
var _dbg := ""
var _cancelled := false       # un CANCEL de ciblage vient d'avoir lieu : « sans effet » est alors normal

func _ready() -> void:
	MainScript.skip_loading = true # pas de LoadingScene devant le titre ; _check_l6_l7 la teste a part
	CardDB.ship_all = true # les parties et menus testes ici couvrent aussi les paquets FERMES (CardDB.SHIPPED_SETS) ; _check_shipped_menus teste le mode livre
	cfg = _parse_args()
	OS.add_logger(_log)
	var t0 := Time.get_ticks_msec()
	await _main()
	# Les tests isolés peuvent finir au milieu d'une voix de boss.
	await _teardown()
	AudioManager.stop_all_loops()
	AudioManager.stop_music()
	for voice in AudioManager._voices:
		voice.stop()
		voice.stream = null
	AudioManager._music.stream = null
	# Laisser le serveur audio libérer les lectures avant de fermer l’arbre.
	await get_tree().create_timer(0.1, true, false, true).timeout
	await get_tree().process_frame
	OS.remove_logger(_log)
	for e in _log.errors.slice(0, 15):
		_fails.append("erreur runtime : " + e)
	var keys := cov.keys()
	keys.sort()
	print("UISMOKE couverture : ", ", ".join(keys.map(func(k): return "%s=%d" % [k, cov[k]])))
	print("UISMOKE duree : %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if _fails.is_empty():
		print("UISMOKE OK")
		get_tree().quit(0)
	else:
		for f in _fails.slice(0, 40):
			print("UISMOKE ECHEC : ", f)
		get_tree().quit(1)

func _parse_args() -> Dictionary:
	var d := {"turns": 0, "games": 0, "seed": -1, "players": 0, "humans": 1, "sets": ["base"], "style": "", "anim": false, "only": ""}
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			continue
		var kv: PackedStringArray = a.substr(2).split("=", true, 1)
		var v: String = kv[1] if kv.size() > 1 else "true"
		match kv[0]:
			"turns", "games", "seed", "players", "humans":
				d[kv[0]] = int(v)
			"sets":
				d["sets"] = Array(v.split(",", false))
			"style", "playstyle":
				d["style"] = v
			"anim":
				d["anim"] = true
			"only":
				d["only"] = v
	var err := Match.setup_error(int(d["players"]), d["sets"])
	if err != "":
		print("UISMOKE ECHEC : ", err)
		get_tree().quit(1)
	return d

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

## Attend la fin d'une transition ColorFade de Main (1,0 s, APK : Main.go) ; les durees de l'APK ne sont pas raccourcies.
func _nav(main) -> void:
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	while (main.is_fading() or main._fade_layer.get_child_count() > 0) and Time.get_ticks_msec() - t0 < 4000: # horloge reelle : la transition dure 1,0 s quel que soit le nombre d'images
		await get_tree().process_frame
	await get_tree().process_frame
	_check(not main.is_fading(), "transition : le voile reste bloque apres 4 s")

func _fail(msg: String) -> void:
	if _fails.size() < 60:
		_fails.append("%s %s" % [_tag, msg])

func _check(cond: bool, msg: String) -> bool:
	if not cond:
		_fail(msg)
	return cond

## Anomalie du MOTEUR (hors perimetre UI : le moteur est verifie contre l'APK) : signalee, jamais bloquante.
func _engine_note(msg: String) -> void:
	var k := "MOTEUR: " + msg
	if not cov.has(k):
		print("UISMOKE %s %s" % [_tag, k])
	_cov(k)

func _cov(k: String) -> void:
	cov[k] = int(cov.get(k, 0)) + 1

# ---------------------------------------------------------------------------------------------------------------------
# Orchestration
# ---------------------------------------------------------------------------------------------------------------------

func _main() -> void:
	AudioManager.rec_enabled = true # espion de lecture (rien ne s'entend en headless) : voir _check_audio
	var games: Array = []
	if str(cfg["only"]) != "":
		await call("_check_" + str(cfg["only"]))
		return
	if int(cfg["games"]) > 0 or int(cfg["seed"]) >= 0:
		var n: int = maxi(1, int(cfg["games"]))
		var s0: int = maxi(0, int(cfg["seed"]))
		for i in n:
			games.append(_game_cfg(i, s0 + i))
	else:
		# CI : parties animees (traversee des heros reelle) puis campagne courte (sans animation : tours entiers en quelques secondes).
		games.append({"seed": 11, "players": 2, "humans": 1, "sets": ["base"], "style": "random", "anim": true, "turns": 3})
		games.append({"seed": 21, "players": 2, "humans": 1, "sets": ["base"], "style": "spells", "anim": false, "turns": 0})
		games.append({"seed": 22, "players": 2, "humans": 1, "sets": ["players-choice", "hidden-heroes", "tools"], "style": "random", "anim": false, "turns": 0})
		games.append({"seed": 23, "players": 3, "humans": 1, "sets": ["base"], "style": "spells", "anim": false, "turns": 0})
		games.append({"seed": 24, "players": 4, "humans": 2, "sets": ["base"], "style": "random", "anim": false, "turns": 4})
		games.append({"seed": 25, "players": 2, "humans": 1, "sets": ["players-choice", "hidden-heroes", "tools", "tools-wiki", "next-level", "crash-landing", "minibosses"], "style": "spells", "anim": false, "turns": 5})
		games.append({"seed": 26, "players": 2, "humans": 1, "sets": ["tools-wiki"], "style": "spells", "anim": false, "turns": 5}) # Tools of Hero-Kind (wiki) : Objets, useItem, salles THK
		games.append({"seed": 27, "players": 2, "humans": 1, "sets": ["iod", "crash-landing"], "style": "spells", "anim": false, "turns": 5}) # Implements of Destruction (wiki) : Objets IOD, useItem, boss de niveau
		games.append({"seed": 28, "players": 2, "humans": 1, "sets": ["players-choice", "players-choice-wiki"], "style": "spells", "anim": false, "turns": 5}) # Player's Choice (wiki) : Ghoulyard, Bone Crank, Agent of Evil, Pixel Lincoln
		games.append({"seed": 29, "players": 5, "humans": 1, "sets": ["crash-landing"], "style": "random", "anim": false, "turns": 4}) # 5-6 joueurs (Crash Landing)
		games.append({"seed": 30, "players": 6, "humans": 2, "sets": ["crash-landing", "tools"], "style": "spells", "anim": false, "turns": 4})
		games.append({"seed": 31, "players": 6, "humans": 6, "sets": ["crash-landing"], "style": "random", "anim": false, "turns": 3}) # Pass and Play a 6 : barre des 6 sieges + barre des 5 adversaires
	for g in games:
		await _play_game(g)
		if not _log.errors.is_empty():
			return
	if _fails.is_empty() and int(cfg["games"]) == 0 and int(cfg["seed"]) < 0:
		await _extra_checks()

func _game_cfg(i: int, seed_: int) -> Dictionary:
	var styles := ["random", "spells", "passive"]
	var counts := [2, 2, 3, 4]
	return {
		"seed": seed_,
		"players": int(cfg["players"]) if int(cfg["players"]) >= 2 else int(counts[i % counts.size()]),
		"humans": int(cfg["humans"]),
		"sets": cfg["sets"],
		"style": str(cfg["style"]) if str(cfg["style"]) != "" else str(styles[i % styles.size()]),
		"anim": bool(cfg["anim"]),
		"turns": int(cfg["turns"]),
	}

func _teardown() -> void:
	Engine.time_scale = 1.0
	if board != null and is_instance_valid(board):
		board.queue_free()
	if gm != null and is_instance_valid(gm):
		gm.queue_free()
	board = null
	gm = null
	await get_tree().process_frame

func _start(g: Dictionary) -> void:
	await _teardown()
	seed(int(g["seed"]))
	CardDB._rng.seed = int(g["seed"])
	rng.seed = int(g["seed"]) * 7919 + 13
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = int(g["seed"]) # Match._ready l'a randomise
	gm.start_new_game(int(g["players"]), int(g["humans"]), g["sets"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = not bool(g["anim"])
	board.win_time_scale = 0.12 # fenetres chronometrees (3 s / 6 s) raccourcies pour les parties completes ; _check_windows teste les vraies durees
	board.set_process(false) # on appelle board._process(dt) a la main : rapide et reproductible
	board.setup(gm, func(): quit_calls += 1)
	if bool(g["anim"]):
		Engine.time_scale = ANIM_TIME_SCALE
	await get_tree().process_frame

## Une partie complete (ou limitee a g.turns tours) jouee par l'humain simule. Les anomalies vont dans _fails avec la graine.
func _play_game(g: Dictionary) -> void:
	var tag := "[seed=%d players=%d humans=%d sets=%s style=%s%s]" % [g["seed"], g["players"], g["humans"], ",".join(g["sets"]), g["style"], " anim" if g["anim"] else ""]
	_tag = tag
	_style = str(g["style"])
	var n_fail := _fails.size()
	var t0 := Time.get_ticks_msec()
	await _start(g)
	var last_sig := ""
	var stuck := 0
	var steps := 0
	var anim_t0 := 0
	var finished := false
	while steps < MAX_STEPS:
		var G: Dictionary = gm.G
		if _fails.size() > n_fail or not _log.errors.is_empty():
			break
		if G.get("gameOver") != null:
			finished = true
			break
		if int(g["turns"]) > 0 and int(G.get("turn", 0)) >= int(g["turns"]) and str(G.get("phase", "")) == "build" and (G.get("pendingChoice", {}) as Dictionary).is_empty():
			finished = true
			break
		steps += 1
		await get_tree().process_frame
		if board._animating_hero:
			if anim_t0 == 0:
				anim_t0 = Time.get_ticks_msec()
				_cov("anim_hero")
			elif Time.get_ticks_msec() - anim_t0 > 30000:
				_fail("animation de heros jamais terminee (30 s)")
				break
			continue
		anim_t0 = 0
		board._process(0.21) # IA + passes automatiques de l'UI (dt proche d'un vrai pas : l'IA passe avant la passe auto de 0,45 s)
		await get_tree().process_frame
		_check_ui()
		if _fails.size() > n_fail:
			break
		if board._animating_hero: # le pas de l'IA vient de lancer une animation : le joueur attend (GO est ignore pendant l'animation)
			continue
		await _act()
		await get_tree().process_frame
		_check_ui()
		G = gm.G
		var adv_sig: Dictionary = (G.get("adventure", {}) as Dictionary).duplicate()
		adv_sig.erase("hero")
		var sig := JSON.stringify([G.get("phase"), G.get("turn"), (G.get("log", []) as Array).size(), (G.get("log", []) as Array).slice(-1), G.get("pendingChoice", {}), adv_sig, G.get("adventurePausePassed"), (G.get("stack", []) as Array).size()])
		stuck = stuck + 1 if sig == last_sig else 0
		last_sig = sig
		if stuck > STUCK_ITERS:
			var adv: Dictionary = (G.get("adventure", {}) as Dictionary).duplicate()
			adv.erase("hero")
			var legal := {}
			for pid in G["players"]:
				legal[pid] = (gm.legal_moves(int(pid)) as Array).map(func(m): return m["type"])
			_fail("partie bloquee : phase %s tour %s anim=%s actif=%s popup=%s adv=%s pile=%d coups=%s btn(go=%s/%s pass=%s) log=%s" % [G.get("phase"), G.get("turn"), board._animating_hero, gm.active_player(), board._popup_kind, JSON.stringify(adv), (G.get("stack", []) as Array).size(), JSON.stringify(legal), board.btn_advance.visible, board.btn_advance.disabled, board.btn_pass.visible, JSON.stringify((G["log"] as Array).slice(-3))])
			break
	if _fails.size() > n_fail or not _log.errors.is_empty():
		return
	if not finished:
		_fail("partie trop longue : %d gestes sans fin (tour %s phase %s)" % [steps, gm.G.get("turn"), gm.G.get("phase")])
		return
	_cov("games")
	await _check_final(int(g["turns"]) == 0)
	print("UISMOKE %s tours=%s gestes=%d %.1fs%s" % [tag, gm.G.get("turn"), steps, (Time.get_ticks_msec() - t0) / 1000.0, "" if _fails.size() == n_fail else " ECHEC"])

# ---------------------------------------------------------------------------------------------------------------------
# Le joueur simule
# ---------------------------------------------------------------------------------------------------------------------

func _hand_cards() -> Array:
	return board.hand_layer.get_children().filter(func(c): return not c.is_queued_for_deletion())

## Le geste de l'APK (CardExtractBehavior) sans la boucle d'evenements : appui sur la carte `idx` de la main, extraction, relachement en `drop` (memes fonctions que
## BoardUI._drag_input). Renvoie vrai si la carte a ete extraite (une carte grisee ou refusee par le tutoriel ne l'est pas). Une carte ne se joue PAS autrement.
func _drag_card(idx: int, drop: Vector2) -> bool:
	var cards := _hand_cards()
	if idx < 0 or idx >= cards.size():
		return false
	var c := cards[idx] as CardUI
	board._press = {"card": c, "idx": idx, "pos": c.get_global_rect().get_center()}
	board._drag_begin()
	var ok: bool = not board._drag.is_empty()
	board._press = {}
	if ok:
		board._drag_end(drop)
	else:
		board._press_clear()
	return ok

## Centre d'un emplacement de mon donjon pouvant recevoir la salle `idx` : l'emplacement libre de preference (`ti` < 0), sinon `ti` ; (-1, -1) si aucun.
func _room_drop_pos(idx: int, ti: int = -1) -> Vector2:
	var data := {"type": "card", "hand_index": idx}
	var dsize: int = (gm.G["players"][board._my_pid()]["dungeon"] as Array).size() # le siege affiche (pass and play : pas toujours le joueur 0)
	var best: DungeonSlot = null
	for sl in board._dungeon_slots:
		var d := sl as DungeonSlot
		if not d._can_drop_data(Vector2.ZERO, data):
			continue
		if ti >= 0 and d.slot_index == ti:
			return d.get_global_rect().get_center()
		if ti < 0 and (best == null or d.slot_index == dsize):
			best = d
	return best.get_global_rect().get_center() if best != null else Vector2(-1, -1)

## Ou lacher le sort / la capacite de main `mv` : sur sa cible quand elle est a l'ecran, sinon n'importe ou au-dessus de la main.
func _spell_drop_pos(mv: Dictionary) -> Vector2:
	var spot := _cand_spot(mv)
	if not spot.is_empty():
		var node: Control = board._spot_node(spot)
		if node != null: # partie de la cible au-dessus de la main : un lacher sous HAND_UPPER y renvoie la carte (CardExtractBehavior), mon boss deborde dessous
			var r: Rect2 = board._spot_rect(spot, node)
			if r.end.y > board.HAND_UPPER and r.position.y < board.HAND_UPPER:
				r.end.y = board.HAND_UPPER - 1.0
			return r.get_center()
		if str(spot.get("k", "")) == "player": # boss adverse hors ecran : sa vignette du selecteur (CollapsedOpponentDetail)
			var fb := _foe_button(int(spot["pid"]))
			if fb != null:
				return fb.get_global_rect().get_center()
	return Vector2(960, 500)

## Zone du plateau d'un coup de carte ({} : cible sans representation).
func _cand_spot(mv: Dictionary) -> Dictionary:
	var a: Array = mv.get("args", [])
	if a.size() > 1 and a[1] is Dictionary:
		return board._spot_of_target(a[1], board._my_pid())
	return {}

## Vignette / bouton du selecteur d'adversaire d'un siege (null si absent).
func _foe_button(pid: int) -> Button:
	for b in board.foe_bar.get_children() + board.opp_box.get_children():
		if b is Button and int((b as Button).get_meta("pid", -1)) == pid and not (b as Button).disabled:
			return b as Button
	return null

## Selecteur d'adversaire : vignettes de la colonne droite (3-4 joueurs) ou boutons P<n> de la barre du haut (5-6) ; `selected` = deja affiche.
func _foe_buttons() -> Array:
	return (_buttons(board.foe_bar) + _buttons(board.opp_box)).filter(func(b): return not (b as Button).disabled and not bool((b as Button).get_meta("selected", false)))

func _buttons(n: Node, out: Array = []) -> Array:
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is Button:
			out.append(c)
		_buttons(c, out)
	return out

func _sig() -> String:
	var G: Dictionary = gm.G
	var adv: Dictionary = (G.get("adventure", {}) as Dictionary).duplicate()
	adv.erase("hero")
	var hands := {}
	for pid in G["players"]:
		var pl: Dictionary = G["players"][pid]
		hands[pid] = [(pl["hand"] as Array).size(), pl.get("passed"), pl.get("hasActed"), pl.get("buildsThisTurn"), (pl["dungeon"] as Array).size(), pl.get("coins")]
	return JSON.stringify([G.get("phase"), G.get("turn"), (G.get("log", []) as Array).size(), (G.get("log", []) as Array).slice(-2), G.get("pendingChoice", {}), adv, G.get("adventurePausePassed"), (G.get("stack", []) as Array).size(), G.get("stackPassed"), G.get("buildWindow"), (G.get("logs", []) as Array).size(), (G["decks"]["roomDiscard"] as Array).size(), (G["decks"]["spellDiscard"] as Array).size(), hands])

## Un siege humain qui a quelque chose a faire (au hasard s'il y en a plusieurs) ; -1 si aucun.
func _pick_actor() -> int:
	var humans: Array = []
	for pid in gm.G["players"]:
		if not bool(gm.G["players"][pid].get("isAI", false)):
			humans.append(int(pid))
	for i in range(humans.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = humans[i]
		humans[i] = humans[j]
		humans[j] = t
	if humans.has(board.view_pid) and rng.randf() < 0.8: # on reste sur le siege affiche tant qu'il a quelque chose a faire
		humans.erase(board.view_pid)
		humans.push_front(board.view_pid)
	for pid in humans:
		if not gm.legal_moves(int(pid)).is_empty():
			return int(pid)
	return -1

func _act() -> void:
	var G: Dictionary = gm.G
	if int(G.get("turn", 0)) != _acts_turn_no:
		_acts_turn_no = int(G.get("turn", 0))
		_acts_turn = 0
	var pid := _pick_actor()
	if pid < 0:
		return
	if pid != board.view_pid: # hotseat : on bascule de siege avec le selecteur
		var found := false
		for b in _buttons(board.seat_bar):
			if (b as Button).text == "PLAYER %d" % (pid + 1):
				found = true
				if _check(not (b as Button).disabled and board.seat_bar.visible, "selecteur de sieges : bouton PLAYER %d inutilisable" % (pid + 1)):
					(b as Button).pressed.emit()
					_cov("seat_switch")
		_check(found, "selecteur de sieges : pas de bouton pour le siege humain %d" % (pid + 1))
		await get_tree().process_frame
		_check(board.view_pid == pid, "selecteur de sieges : vue %d au lieu de %d" % [board.view_pid, pid])
		return
	var moves: Array = _ui_moves(pid)
	var pc: Dictionary = G.get("pendingChoice", {})
	if not pc.is_empty():
		await _act_choice(pid, pc, moves)
		return
	if str(G.get("phase", "")) == "boss":
		await _act_boss_pick(pid, G)
		return
	_acts_turn += 1
	var actions := _build_actions(pid, moves)
	if actions.is_empty():
		return
	var a: Dictionary = _weighted(actions)
	var before := _sig()
	_cancelled = false
	_dbg = ""
	await a["run"].call()
	if bool(a.get("effect", true)) and not _cancelled:
		if _sig() == before and a["kind"] == "go":
			_dbg += " activePlayer=%s xpOrder=%s adv=%s passed=%s log=%s" % [gm.G.get("activePlayer"), gm.G.get("xpOrder"), JSON.stringify((gm.G.get("adventure", {}) as Dictionary).get("playerId")), gm.G.get("adventurePausePassed"), JSON.stringify((gm.G["log"] as Array).slice(-9))]
		if not _check(_sig() != before, "geste « %s » sans effet alors qu'il est legal (%s phase %s, pile %d, coups %s)" % [a["desc"], _dbg, G.get("phase"), (G.get("stack", []) as Array).size(), JSON.stringify(moves.map(func(m): return m["type"]))]):
			return
	_cov(str(a["kind"]))

## Carrousel du choix du boss (RandomBossSelectionScene) : le boss est tire au hasard, la rotation s'arrete dessus ; un seul humain valide par
## PLAY BOSS MONSTER!, plusieurs humains : la pose part seule apres 2 s (pas de bouton).
func _act_boss_pick(pid: int, G: Dictionary) -> void:
	var picks: Array = G["bossPicks"]
	var bc: Array = board._boss_cards
	if not _check(bc.size() == _boss_pool_size(picks.size()), "choix du boss : %d cartes a l'ecran pour %d propositions" % [bc.size(), picks.size()]):
		return
	if not board._boss_ready: # rotation en cours (animations reelles) : le bouton ne doit pas etre la, on attend l'arret
		_check(not board._confirm_btn.visible, "choix du boss : PLAY BOSS MONSTER! visible pendant la rotation")
		await _wait(0.1)
		return
	var want: String = board._boss_pick_id
	_check(picks.any(func(b): return str((b as Dictionary).get("id", "")) == want), "choix du boss : le boss tire n'est plus propose (%s)" % want)
	_check(str((bc[board._boss_sel] as CardUI).card_dict.get("id", "")) == want, "choix du boss : la rotation ne s'est pas arretee sur le boss tire (%s)" % want)
	_check_boss_layout()
	var solo := _humans() == 1
	_check(board._confirm_btn.visible == solo, "choix du boss : bouton PLAY BOSS MONSTER! %s" % ("absent en solo" if solo else "present avec plusieurs humains"))
	if solo:
		var before := _sig()
		board._confirm_btn.pressed.emit()
		_check(_sig() != before, "choix du boss : PLAY BOSS MONSTER! n'a eu aucun effet")
	else:
		var t := 0.0
		while (G["players"][pid] as Dictionary).get("boss") == null and t < 4.0: # 2 s de temps de jeu apres l'arret
			await _wait(0.1)
			t += 0.1
		_check(t >= 1.9 or board.skip_animations, "choix du boss : pose automatique avant les 2 s (%.1f)" % t)
	_cov("boss_pick")
	var boss = (G["players"][pid] as Dictionary).get("boss")
	_check(boss != null and str((boss as Dictionary).get("id", "")) == want, "choix du boss : le boss pose n'est pas le boss tire (%s)" % want)

func _humans() -> int:
	return (gm.G["players"] as Dictionary).values().filter(func(q): return not bool((q as Dictionary).get("isAI", false))).size()

## Cartes du carrousel : propositions repetees jusqu'a 8 au moins.
func _boss_pool_size(n: int) -> int:
	var total := n
	while total < 8:
		total += n
	return total

## Geometrie du carrousel : carte centrale pleine taille au centre ; les autres plus petites, de part et d'autre, la plus proche devant.
func _check_boss_layout() -> void:
	_check(board._boss_card_rect(0).size.is_equal_approx(Vector2(399, 556.32)), "carrousel APK : centre à 114 %")
	_check(board._boss_card_rect(1).size.is_equal_approx(Vector2(224, 312.32)), "carrousel APK : voisine à 64 %")
	var bc: Array = board._boss_cards
	var cards := _hand_cards()
	for i in bc.size():
		var c: Control = bc[i]
		var d: int = posmod(i - board._boss_sel + bc.size() / 2, bc.size()) - bc.size() / 2 # le carrousel boucle
		var cx := c.position.x + c.size.x / 2.0
		if d == 0:
			_check(c.size.is_equal_approx(board.BOSS_CARD) and absf(cx - board.PLAY_CX) < 1.0, "carrousel : carte centrale %s en x=%.0f" % [c.size, cx])
			_check(cards.back() == c, "carrousel : la carte centrale n'est pas au premier plan")
		else:
			_check(c.size.x < board.BOSS_CARD.x * 0.7 and (cx - board.PLAY_CX) * d > 0.0, "carrousel : voisine %d mal placee (taille %s, x=%.0f)" % [d, c.size, cx])
	# M14 : indice flottant (CarrouselComponent.UpdateValues) : a +0,5 la carte centrale est a mi-chemin entre sa place et celle de sa voisine de gauche, sans tween
	if not bc.is_empty():
		var c0: Control = bc[board._boss_sel]
		board._boss_layout(float(board._boss_sel) + 0.5)
		var want_mid: float = (board._boss_card_rect(0).position.x + board._boss_card_rect(-1).position.x) / 2.0
		_check(absf(c0.position.x - want_mid) < 0.5 and not c0.has_meta("tw"), "carrousel : indice fractionnaire, carte centrale en x=%.1f au lieu de %.1f" % [c0.position.x, want_mid])
		board._boss_layout()
	_cov("boss_layout")

## Eventail de la main = CardPositionComponent : x = 960 + lerp(-h, h, (i+1)/(n+1)) avec h = min((n - n%2) * 200, 1200) / 2, rotation
## 9 deg x min(n/11,2, 1) / n x (i - n/2), arc de 30 px (centres des cartes).
func _check_fan(nodes: Array) -> void:
	var cards: Array = [] # CardManagerComponent.cs:116 : la main s'affiche triee salles puis sorts (tri stable), les noeuds restent dans l'ordre du moteur
	for sp in 2:
		for c in nodes:
			if bool(((c as CardUI).card_dict as Dictionary).get("isSpell", false)) == (sp == 1):
				cards.append(c)
	var n := cards.size()
	var half := minf(float(n - n % 2) * 200.0, 1200.0) * 0.5
	var rot_inc := 9.0 * clampf(float(n) / 11.2, 0.0, 1.0) / float(n)
	for i in n:
		var c: Control = cards[i]
		var want_x := 960.0 + lerpf(-half, half, float(i + 1) / float(n + 1))
		var want_y := 972.0 - 30.0 * sin(PI / float(n) * (float(i) + 0.5))
		var ctr := c.position + c.size / 2.0
		_check(absf(ctr.x - want_x) < 0.5 and absf(ctr.y - want_y) < 0.5, "main : carte %d/%d centree en %s au lieu de (%.1f, %.1f)" % [i, n, ctr, want_x, want_y])
		_check(absf(c.rotation_degrees - rot_inc * (float(i) - float(n) * 0.5)) < 0.01, "main : carte %d/%d tournee de %.2f deg" % [i, n, c.rotation_degrees])
		if i > 0 and bool(((cards[i - 1] as CardUI).card_dict as Dictionary).get("isSpell", false)) == bool(((c as CardUI).card_dict as Dictionary).get("isSpell", false)):
			_check((cards[i - 1] as Control).get_index() < c.get_index(), "main : ordre d'empilement des cartes")
	_cov("hand_fan")

## Pile de salles (salle avancee sur une autre) : la salle recouverte depasse de 28 px au-dessus de celle du dessus, dans MON couloir
## (DungeonSlot) comme dans celui de l'adversaire ; une pile simple n'a aucune carte dessous.
func _check_stacks() -> void:
	_tag = "[stacks]"
	await _teardown()
	CardDB._rng.seed = 77
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = 77 # Match._ready l'a randomise : le tirage du boss doit etre reproductible
	gm.start_new_game(2, 1, ["base"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = true
	board.setup(gm, func(): quit_calls += 1)
	await _wait(0.1)
	var rooms: Array = CardDB.rooms.filter(func(r): return not bool(r.get("advanced", r.get("isAdvanced", false))))
	var adv: Array = CardDB.rooms.filter(func(r): return bool(r.get("advanced", r.get("isAdvanced", false))))
	if not _check(rooms.size() > 4 and adv.size() > 2, "piles : pas assez de salles dans CardDB"):
		return
	for pid in [0, 1]:
		var r1: Dictionary = (rooms[0] as Dictionary).duplicate(true)
		var r2: Dictionary = (adv[0] as Dictionary).duplicate(true)
		var r3: Dictionary = (adv[1] as Dictionary).duplicate(true)
		var r4: Dictionary = (rooms[1] as Dictionary).duplicate(true)
		for r in [r1, r2, r3, r4]:
			(r as Dictionary)["faceDown"] = false
		(gm.G["players"][pid] as Dictionary)["dungeon"] = [[r4], [r1, r2], [r1.duplicate(true), r2.duplicate(true), r3]]
	board.foe_pid = 1
	board.refresh()
	await get_tree().process_frame
	# Mon couloir : 3 emplacements remplis, piles de 1, 2 et 3 salles -> 0, 1 et 1 salle recouverte (l'APK n'en montre qu'une, Take(2))
	var seen := {}
	for sl in board._dungeon_slots:
		var d := sl as DungeonSlot
		var unders := d.get_children().filter(func(c): return c.is_in_group("under_card"))
		var want: int = mini(maxi(d.current_stack.size() - 1, 0), DungeonSlot.MAX_PEEK)
		_check(unders.size() == want, "pile de %d salles : %d cartes recouvertes dessinees (%d attendues)" % [d.current_stack.size(), unders.size(), want])
		for k in unders.size(): # la plus profonde d'abord, chacune 28 px plus haut que la suivante
			var depth := unders.size() - k
			var want_y: float = (d.custom_minimum_size.y - DungeonSlot.CARD_SIZE.y) / 2.0 - 28.0 * depth # DIFF_BENEATH = -28 sous la salle du dessus, centree sur l'emplacement
			_check(is_equal_approx((unders[k] as Control).position.y, want_y) and (unders[k] as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "carte recouverte %d a y=%s (%s attendu)" % [k, (unders[k] as Control).position.y, want_y])
		if not unders.is_empty():
			_check(unders[unders.size() - 1].get_index() < d.card_container.get_index(), "la salle recouverte doit etre derriere la salle du dessus")
		seen[unders.size()] = true
	_check(seen.has(0) and seen.has(1), "piles : tailles vues %s" % str(seen.keys()))
	# Couloir adverse (Controls simples) : memes cartes recouvertes
	var foe_unders := 0
	for sc in board._foe_slots:
		foe_unders += (sc as Control).get_children().filter(func(c): return c.is_in_group("under_card")).size()
	_check(foe_unders == 2, "couloir adverse : %d cartes recouvertes (2 attendues)" % foe_unders)
	# Un rafraichissement ne duplique pas les cartes recouvertes
	board.refresh()
	await get_tree().process_frame
	var again := 0
	for sl in board._dungeon_slots:
		again += (sl as Control).get_children().filter(func(c): return c.is_in_group("under_card") and not c.is_queued_for_deletion()).size()
	_check(again == 2, "piles : %d cartes recouvertes apres un 2e rafraichissement (2 attendues)" % again)
	_cov("stacked_rooms")

func _weighted(items: Array) -> Dictionary:
	var tot := 0.0
	for it in items:
		tot += float(it["w"])
	var r := rng.randf() * tot
	for it in items:
		r -= float(it["w"])
		if r <= 0.0:
			return it
	return items[items.size() - 1]

func _style_w(kind: String) -> float:
	var w: float = float((STYLES[_style] as Dictionary).get(kind, 1.0))
	if _acts_turn > 40 and kind == "pass":
		return 100.0 # garde-fou : un tour ne dure pas indefiniment
	if _acts_turn > 40 and kind in ["spell", "ability", "extra", "build", "drop", "noise"]:
		return 0.0
	return w

## Actions UI possibles a partir des coups legaux du moteur : {kind, w, desc, run}.
func _build_actions(pid: int, moves: Array) -> Array:
	var out: Array = []
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][pid]
	var by_hand := {}   # indice de main -> coups playSpell / useHandRoom
	var by_slot := {}   # salle -> coups activateRoom
	var extras: Array = []
	var has_pass := false
	var has_go := false
	for m in moves:
		var t := str(m["type"])
		var a: Array = m.get("args", [])
		var hk: int = BoardUI.hand_idx_of(m)
		if t != "buildRoom" and hk >= 0: # sort, capacite de main, DISCARD: +1 COIN... : menu de la carte
			if not by_hand.has(hk):
				by_hand[hk] = []
			(by_hand[hk] as Array).append(m)
			continue
		match t:
			"buildRoom":
				if a.size() > 1 and a[1] != null:
					out.append({"kind": "drop", "w": _style_w("drop"), "desc": "depot salle %d sur %d" % [a[0], a[1]], "run": func(): await _do_drop(pid, int(a[0]), int(a[1]))})
				else:
					out.append({"kind": "build", "w": _style_w("build"), "desc": "construire salle %d" % int(a[0]), "run": func(): await _do_build_click(pid, int(a[0]))})
			"activateRoom":
				if not by_slot.has(int(a[0])):
					by_slot[int(a[0])] = []
				(by_slot[int(a[0])] as Array).append(m)
			"pass", "passBuild":
				has_pass = true
			"adventureNext", "resolveNextHero":
				has_go = true
			_:
				if not CORE_TYPES.has(t):
					extras.append(m)
	for idx in by_hand:
		var cands: Array = by_hand[idx]
		var hi: int = idx
		out.append({"kind": "spell", "w": _style_w("spell") * (1.0 + 0.2 * cands.size()), "desc": "carte main %d (%d coups)" % [hi, cands.size()], "run": func(): await _do_hand(pid, hi, cands)})
	for di in by_slot:
		var cands: Array = by_slot[di]
		var d: int = di
		out.append({"kind": "ability", "w": _style_w("ability"), "desc": "capacite salle %d (%d coups)" % [d, cands.size()], "run": func(): await _do_slot(pid, d, cands)})
	for k in (0 if _apk_only_sets() else extras.size()): # APK : pas de bouton EXTRA MOVES
		var ki := k
		out.append({"kind": "extra", "w": _style_w("extra"), "desc": "coup extension %s" % str(extras[k]["type"]), "run": func(): await _do_extra(ki)})
	if has_go and not board._apk_flow():
		out.append({"kind": "go", "w": _style_w("go"), "desc": "GO", "run": func(): await _do_button(board.btn_advance, "GO")})
	elif has_go:
		_cov("go_auto") # flux APK : pas de bouton GO, le heros suivant avance de lui-meme (board._process / _auto_pass)
	if has_pass and board.pass_shown():
		out.append({"kind": "pass", "w": _style_w("pass"), "desc": "PASS TURN", "effect": false, "run": func(): await _do_button(board.btn_pass, "PASS TURN")})
	elif has_pass:
		_cov("pass_auto") # bouton cache : l'UI doit passer toute seule (board._process / _auto_pass), sinon le garde-fou « bloquee » le dira
	if out.is_empty() and rng.randf() < 0.85:
		return out # rien a faire (on attend l'IA) : on ne multiplie pas les gestes parasites
	out.append({"kind": "noise", "w": _style_w("noise"), "desc": "geste parasite", "effect": false, "run": func(): await _noise(pid)})
	return out

func _do_button(btn: BaseButton, label: String) -> void:
	if _check(btn.visible and not btn.disabled and btn.is_visible_in_tree(), "bouton %s indisponible alors que le coup est legal" % label):
		_dbg = "vue=%d actif=%d animating=%s modal=%s" % [board.view_pid, gm.active_player(), board._animating_hero, board._modal_open()]
		if btn == board.btn_pass:
			_press_pass()
		else:
			btn.pressed.emit()

## PASS TURN en mode « tour de construction pas fait » : le 1er appui leve seulement le drapeau (DoneButtonEntity.cs:118-143), le 2e passe ; DONE! passe d'un appui.
func _press_pass() -> void:
	var s0 := _sig()
	board._on_pass_pressed()
	if _sig() == s0 and board._pass_turn_mode():
		board._on_pass_pressed()

func _do_build_click(pid: int, idx: int) -> void:
	var cards := _hand_cards()
	var hand: Array = gm.G["players"][pid]["hand"]
	if _check(idx < cards.size() and cards.size() == hand.size(), "construire : la main affichee (%d) != main reelle (%d)" % [cards.size(), hand.size()]):
		_check(not (cards[idx] as CardUI).greyed, "construire : la carte %d est grisee alors que le coup est legal" % idx)
		var dsize: int = (gm.G["players"][pid]["dungeon"] as Array).size()
		if not gm.can_build_room_at(pid, idx, dsize):
			# legal_moves propose buildRoom mais BossEngine.can_build_room(carte) refuse (ex. apres Kobold Strike : buildBlocked) : anomalie MOTEUR
			_engine_note("buildRoom legal mais can_build_room refuse (buildBlocked=%s)" % str((gm.G.get("effects", {}) as Dictionary).get("buildBlocked")))
			_cancelled = true
			return
		var n0 := (gm.G["players"][pid]["hand"] as Array).size()
		var at := _room_drop_pos(idx)
		if _check(at.x >= 0.0, "construire (carte %d) : aucun emplacement n'accepte la salle" % idx):
			_check(_drag_card(idx, at), "construire (carte %d) : la carte n'a pas pu etre glissee" % idx) # le glisser de l'APK est le seul geste qui pose une salle
			for _f in 3:
				await get_tree().process_frame
			_check((gm.G["players"][pid]["hand"] as Array).size() == n0 - 1 or not (gm.G.get("pendingChoice", {}) as Dictionary).is_empty(), "construire (carte %d) : la salle n'a pas ete posee par le glisser" % idx)

## Coups que l'interface HUMAINE offre (APK : ni sort ni capacite sans heros actif, BoardUI._my_moves) ; `gm.legal_moves` reste celui du moteur.
func _ui_moves(pid: int) -> Array:
	return board._my_moves(pid) if board != null else gm.legal_moves(pid)

## Emplacements de construction offerts par le moteur pour la carte `idx` (salles recouvrables + emplacement libre).
func _n_build_targets(pid: int, idx: int) -> int:
	return _ui_moves(pid).filter(func(m): return m["type"] == "buildRoom" and int(m["args"][0]) == idx).size()

## Autres coups de la carte `idx` (sort, capacite de main, DISCARD: +1 COIN...) : entrees de son menu, avec ou sans construction.
func _n_hand_uses(pid: int, idx: int) -> int:
	return _ui_moves(pid).filter(func(m): return m["type"] != "buildRoom" and BoardUI.hand_idx_of(m) == idx).size()

func _do_drop(pid: int, idx: int, ti: int) -> void:
	var slot: DungeonSlot = null
	for sl in board._dungeon_slots:
		if (sl as DungeonSlot).slot_index == ti and not (sl as DungeonSlot).current_stack.is_empty():
			slot = sl
	if not _check(slot != null, "depot : aucun emplacement affiche pour la salle %d du donjon" % ti):
		return
	var data := {"type": "card", "hand_index": idx}
	if _check(slot._can_drop_data(Vector2.ZERO, data), "depot : la salle %d refuse la carte %d alors que le coup est legal" % [ti, idx]):
		var n0 := (gm.G["players"][pid]["hand"] as Array).size()
		_check(_drag_card(idx, slot.get_global_rect().get_center()), "depot : la carte %d n'a pas pu etre glissee" % idx) # lachee sur l'emplacement, comme l'APK
		_check((gm.G["players"][pid]["hand"] as Array).size() == n0 - 1 or not (gm.G.get("pendingChoice", {}) as Dictionary).is_empty(), "depot : la salle %d n'a pas ete posee" % ti)
		_cov("build_over_drag")

func _do_hand(pid: int, idx: int, cands: Array) -> void:
	var cards := _hand_cards()
	var hand: Array = gm.G["players"][pid]["hand"]
	if not _check(idx < cards.size() and cards.size() == hand.size(), "carte jouable : main affichee (%d) != main reelle (%d)" % [cards.size(), hand.size()]):
		return
	var cname := str(hand[idx].get("name"))
	_check(not (cards[idx] as CardUI).greyed, "carte jouable %s grisee" % cname)
	# Le sort se joue en le glissant sur sa cible (PlaySpellsInHandSceneBehavior.MyHand_CardDropped) : un sort sans cible, n'importe ou au-dessus de la main.
	# Cibles sur le plateau : le sort doit tomber SUR l'une d'elles (cs:61-77) ; une cible dans un donjon non affiche se joue en choisissant d'abord l'adversaire dans le selecteur (GamePlayBaseScene.cs:1008-1029).
	var onboard := cands.filter(func(m): return not _cand_spot(m).is_empty())
	var pool: Array = cands
	if not onboard.is_empty():
		var reach := onboard.filter(func(m): return board._spot_node(_cand_spot(m)) != null or _foe_button(int(_cand_spot(m).get("pid", -1))) != null)
		pool = reach if not reach.is_empty() else onboard
	var pick: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	var psp := _cand_spot(pick)
	if not psp.is_empty() and str(psp.get("k", "")) != "player" and board._spot_node(psp) == null:
		var fb := _foe_button(int(psp.get("pid", -1)))
		if fb != null:
			fb.pressed.emit()
			for _i in 3:
				await get_tree().process_frame
			_cov("spell_foe_switch")
	var at := _spell_drop_pos(pick)
	var hits := cands.filter(func(m): return _spell_drop_pos(m).distance_to(at) < 1.0 and at != Vector2(960, 500))
	var n_menu: int = 1 if cands.size() == 1 else (hits.size() if not hits.is_empty() else cands.size())
	_check(_drag_card(idx, at), "carte %s : le glisser n'a pas extrait la carte" % cname)
	await _pick_target(n_menu, "carte %s" % cname)

## Apres un clic qui peut ouvrir un choix de cible : plusieurs coups = les cibles s'allument sur le plateau (clic sur l'une, ou CANCEL) ;
## sans representation a l'ecran (ames, defausse...), la liste centrale (une pierre par cible + CANCEL).
func _pick_target(n_cands: int, what: String) -> void:
	for i in 3: # les zones de ciblage sont posees apres la mise en page des conteneurs
		await get_tree().process_frame
	if n_cands <= 1:
		_check(board._popup_kind != "target" and (board._tgt.is_empty() or board._tgt.has("choice")), "%s : fenetre / mode de ciblage pour un seul coup" % what)
		return
	if not board._tgt.is_empty():
		await _pick_on_board(n_cands, what)
		return
	if not _check(board._popup_kind == "target", "%s : %d cibles mais pas de choix de cible (popup=%s)" % [what, n_cands, board._popup_kind]):
		return
	if board._popup.get_node_or_null("CardsContinue") != null: # cibles qui sont des cartes : carrousel central, SKIP = CANCEL
		await _pick_in_cards(n_cands, true, false, what)
		return
	var btns := _buttons(board._popup)
	if not _check(btns.size() == n_cands + 1, "%s : %d boutons de ciblage pour %d cibles (+ CANCEL)" % [what, btns.size(), n_cands]):
		return
	_cov("target_popup")
	if rng.randf() < 0.2:
		var s0 := _sig()
		(btns[btns.size() - 1] as Button).pressed.emit() # CANCEL
		await get_tree().process_frame
		_check(board._popup_kind == "" and _sig() == s0, "%s : CANCEL doit refermer sans jouer" % what)
		_cov("target_cancel")
		_cancelled = true
		return
	(btns[rng.randi_range(0, n_cands - 1)] as Button).pressed.emit()
	await get_tree().process_frame
	_check(board._popup_kind != "target", "%s : la fenetre de ciblage ne se ferme pas apres le choix" % what)

## Carte de la main encadree de jaune (BorderStyles.Yellow : sort jouable pendant l'aventure).
func _yellow(c: CardUI) -> bool:
	return c._border != null and c._border.style == CardBorder.Style.YELLOW

## Carte du selecteur encadree du halo dore YellowGlow (cadre CardBorder, X-P01).
func _glow(c: CardUI) -> bool:
	return c._border != null and c._border.style == CardBorder.Style.YELLOW_GLOW

## Carrousel central de cartes (popup « CardsContinue ») : une carte par option, le bouton n'est la qu'avec une carte choisie ou un SKIP possible.
## skip_plays : SKIP joue un coup (choix en attente) ; sinon c'est un CANCEL qui referme sans rien jouer.
func _pick_in_cards(n_pick: int, has_skip: bool, skip_plays: bool, what: String, pick := 1) -> void:
	var pop: Control = board._popup
	var btn: Button = pop.get_node_or_null("CardsContinue")
	var cards := pop.get_children().filter(func(c): return c is CardUI)
	if pick > 1: # CardSelectorComponent a N cartes (P-C13) : N cartes dans UNE fenetre, CONTINUE seulement a la derniere, puis le moteur recoit les N designations
		if not _check(btn != null and cards.size() >= pick, "%s : %d cartes au carrousel pour %d a designer" % [what, cards.size(), pick]):
			return
		var s1 := _sig()
		for j in pick:
			_check(not btn.visible or btn.text == "SKIP", "%s : CONTINUE avant la %de carte sur %d" % [what, j + 1, pick])
			(cards[j] as CardUI).card_clicked.emit(null)
		_check(btn.visible and btn.text == "CONTINUE", "%s : %d cartes choisies sans CONTINUE" % [what, pick])
		btn.pressed.emit()
		for _f in 8:
			await get_tree().process_frame
		_check(_sig() != s1 and board._multi.is_empty(), "%s : CONTINUE n'a pas joue les %d cartes (suite en attente %s)" % [what, pick, str(board._multi)])
		_cov("cards_multi")
		return
	if not (_check(btn != null and cards.size() == n_pick, "%s : %d cartes au carrousel pour %d options" % [what, cards.size(), n_pick]) \
			and _check(btn.visible == has_skip and btn.text == "SKIP", "%s : bouton SKIP %s alors que SKIP %s" % [what, btn.visible, has_skip])):
		return
	_cov("cards_popup")
	var s0 := _sig()
	if has_skip and rng.randf() < 0.2:
		btn.pressed.emit()
		await get_tree().process_frame
		if skip_plays:
			_check(_sig() != s0, "%s : SKIP sans effet" % what)
			_cov("cards_skip")
		else:
			_check(board._popup_kind == "" and _sig() == s0, "%s : CANCEL doit refermer sans jouer" % what)
			_cancelled = true
		return
	var k := rng.randi_range(0, cards.size() - 1)
	(cards[k] as CardUI).card_clicked.emit(null)
	if _check(btn.visible and btn.text == "CONTINUE" and _glow(cards[k]), "%s : carte choisie sans CONTINUE ni halo dore" % what):
		(cards[k] as CardUI).card_clicked.emit(null) # re-appui = deselection
		_check(btn.visible == has_skip and not _glow(cards[k]), "%s : la deselection ne remet pas l'etat initial" % what)
		(cards[k] as CardUI).card_clicked.emit(null)
		var pc0: Dictionary = (gm.G.get("pendingChoice", {}) as Dictionary).duplicate(true)
		btn.pressed.emit()
		await get_tree().process_frame
		# un choix en plusieurs etapes (tnl-pick : cout puis cible) laisse un nouveau popup de choix, different du precedent
		var chained: bool = skip_plays and not (gm.G.get("pendingChoice", {}) as Dictionary).is_empty() and gm.G["pendingChoice"] != pc0
		_check((board._popup_kind == "" or chained) and _sig() != s0, "%s : CONTINUE n'a pas joue la carte choisie" % what)

## Vrai clic gauche a la position (coordonnees du plateau 1920x1080) via le viewport : passe par le voile, les zones et les boutons.
func _click_at(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = Vp.to_view(pos)
		ev.global_position = Vp.to_view(pos)
		ev.pressed = pressed
		get_viewport().push_input(ev, true)
		await get_tree().process_frame

## Mode ciblage sur le plateau : chaque coup legal correspond a une zone allumee ; le voile bloque le reste ; on clique une zone au hasard.
func _pick_on_board(n_cands: int, what: String, mandatory := false) -> void: # mandatory : choix en attente sans SKIP, pas de CANCEL
	_cov("target_board")
	var spots: Array = board._tgt_spots
	if spots.is_empty(): # cibles chez un adversaire non affiche (3-4 joueurs) : son bouton P<n> est dore, on le choisit
		var gold := _foe_buttons().filter(func(b): return (b as Button).has_theme_color_override("font_color"))
		if _check(not gold.is_empty(), "%s : aucune cible a l'ecran et aucun adversaire dore" % what):
			(gold[0] as Button).pressed.emit()
			for i in 3:
				await get_tree().process_frame
			spots = board._tgt_spots
			_cov("target_foe_switch")
	var total := 0
	for sp in spots:
		total += (sp["ids"] as Array).size()
		var r: Rect2 = (sp["ctrl"] as Control).get_global_rect()
		_check(r.size.x > 20.0 and r.size.y > 20.0 and Rect2(-20, -20, 1960, 1120).encloses(r), "%s : zone de ciblage hors ecran %s" % [what, r])
	_check(not spots.is_empty() and total <= n_cands, "%s : %d cibles allumees pour %d coups" % [what, total, n_cands])
	if spots.is_empty():
		board._target_cancel()
		_cancelled = true
		return
	_check(board._tgt_cancel_btn != null and board._tgt_cancel_btn.is_visible_in_tree() != mandatory and not board.action_box.visible, "%s : CANCEL absent/present a tort ou PASS TURN encore visible en ciblage" % what)
	var s0 := _sig()
	var hand := _hand_cards()
	if not hand.is_empty() and not cov.has("target_blocked"): # le voile bloque la main : un clic sur une carte ne joue rien et ne ferme pas le mode
		await _click_at((hand[hand.size() / 2] as Control).get_global_rect().get_center())
		_check(not board._tgt.is_empty() and _sig() == s0 and board._popup_kind == "", "%s : un clic sur la main pendant le ciblage a eu un effet" % what)
		_cov("target_blocked")
	if rng.randf() < 0.2 and not board._tgt.has("choice"): # un choix en attente a son propre test CANCEL (_act_choice)
		board._tgt_cancel_btn.pressed.emit()
		await get_tree().process_frame
		_check(board._tgt.is_empty() and _sig() == s0 and board._popup_kind == "", "%s : CANCEL doit refermer sans jouer" % what)
		_cov("target_board_cancel")
		_cancelled = true
		return
	var pick: Dictionary = spots[rng.randi_range(0, spots.size() - 1)]
	await _click_at((pick["ctrl"] as Control).get_global_rect().get_center())
	if not board._tgt.is_empty() and board._popup_kind == "target": # une zone, plusieurs coups (mode, paiement...) : petite liste de ces coups
		var btns := _buttons(board._popup)
		if _check(btns.size() == (pick["ids"] as Array).size() + 1, "%s : zone a %d coups mais %d boutons" % [what, (pick["ids"] as Array).size(), btns.size()]):
			_cov("target_spot_multi")
			(btns[rng.randi_range(0, btns.size() - 2)] as Button).pressed.emit()
			await get_tree().process_frame
	_check((board._tgt.is_empty() or board._tgt.has("choice")) and board._popup_kind != "target", "%s : le clic sur une cible allumee n'a pas joue le coup" % what) # le coup peut ouvrir un choix sur le plateau
	_check(_sig() != s0, "%s : cible choisie sur le plateau sans effet" % what)

func _do_slot(pid: int, di: int, cands: Array) -> void:
	var slot: DungeonSlot = null
	for sl in board._dungeon_slots:
		if (sl as DungeonSlot).slot_index == di and not (sl as DungeonSlot).current_stack.is_empty():
			slot = sl
	if not _check(slot != null, "capacite : aucun emplacement pour la salle %d" % di):
		return
	if not _check(slot.activatable, "capacite : la salle %d n'a pas de halo alors qu'elle est activable" % di):
		return
	_dbg = "salle %s" % str(BossEngine.active_room(slot.current_stack).get("id"))
	var s0 := _sig()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT # I-06 : le clic droit ne fait plus rien
	ev.pressed = true
	slot._gui_input(ev)
	# APK : 1er appui = zoom de la pile, 2e appui sur la bordure de capacite = resolution (GamePlayBaseScene.cs:681-718)
	await get_tree().process_frame
	if not _check(board._zoom != null and is_instance_valid(board._zoom) and board._zoom.has_meta("ability"), "capacite salle %d : pas de zoom au 1er appui" % di):
		return
	_check(_sig() == s0, "capacite salle %d : jouee des le 1er appui" % di)
	var ab: Rect2 = board._zoom.get_meta("ability")["rect"]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = (board._zoom.get_meta("ability")["host"] as Control).get_global_transform() * ab.get_center() # la carte du dessus (pile : enfant du zoom)
	board._input(click)
	_check(board._zoom == null, "capacite salle %d : le zoom reste apres le tap sur la bordure" % di)
	await _pick_target(cands.size(), "capacite salle %d" % di)

func _apk_only_sets() -> bool:
	var G: Dictionary = board.game_manager.G
	var a: bool = G.has("sets") # meme regle que BoardUI._refresh_extra_bar
	for st in G.get("sets", []):
		a = a and st in Match.APK_SETS
	return a

func _do_extra(k: int) -> void:
	var open: Array = board.extra_bar.get_children().filter(func(c): return not c.is_queued_for_deletion())
	if not _check(open.size() == 1 and board.extra_bar.visible, "coup d'extension %d : %d boutons EXTRA MOVES (1 attendu)" % [k, open.size()]):
		return
	(open[0] as Button).pressed.emit() # un seul bouton ; chaque coup est une ligne de sa liste
	await get_tree().process_frame
	if not _check(board._popup_kind == "target", "coup d'extension %d : liste EXTRA MOVES absente" % k):
		return
	var btns := _buttons(board._popup)
	if _check(k < btns.size() - 1, "coup d'extension %d : %d lignes seulement" % [k, btns.size() - 1]):
		(btns[k] as Button).pressed.emit()
		_cov("extra_moves_menu")

func _act_choice(pid: int, pc: Dictionary, moves: Array) -> void:
	var typ := str(pc.get("type", ""))
	if typ == "opening-discard":
		await _act_discard(pid)
		return
	var cm := moves.filter(func(m): return str(m["type"]) in ["resolveChoice", "resolveLevelUpChoice"])
	if not _check(not cm.is_empty(), "choix en attente (%s) sans coup legal pour le siege %d" % [typ, pid]):
		return
	if rng.randf() < 0.08: # le menu engrenage ouvert devant un choix le masque, la fermeture le ramene
		board._on_menu_pressed()
		await get_tree().process_frame
		_check(board._popup_kind == "menu", "menu non ouvert devant un choix en attente")
		board._process(1.0)
		_check(gm.G.get("pendingChoice", {}) == pc, "partie non mise en pause par le menu")
		board._on_menu_pressed()
		await get_tree().process_frame
		_cov("menu_over_choice")
	if not board._tgt.is_empty(): # options = zones du plateau (salles, heros) : bordures dorees, SKIP = CANCEL
		var n_pick := cm.filter(func(m): return int((m["args"] as Array)[0]) >= 0).size()
		var has_skip := n_pick < cm.size()
		_check(board._tgt.has("choice") and board._tgt_cancel_btn.visible == has_skip, "choix « %s » sur le plateau : CANCEL %s alors que SKIP %s" % [typ, board._tgt_cancel_btn.visible, has_skip])
		var b0 := _sig()
		if has_skip and rng.randf() < 0.2:
			board._tgt_cancel_btn.pressed.emit() # CANCEL = SKIP
			await get_tree().process_frame
			_check(board._tgt.is_empty() and _sig() != b0, "choix « %s » : CANCEL (SKIP) sans effet" % typ)
			_cov("choice_board_skip")
		else:
			await _pick_on_board(n_pick, "choix « %s »" % typ, not has_skip)
		_cov("choice_board:" + typ)
		return
	if not _check(board._popup_kind == "choice", "choix en attente « %s » (%s) : pas de popup (popup=%s)" % [typ, str(pc.get("message", "")).left(50), board._popup_kind]):
		return
	if board._popup.get_node_or_null("CardsContinue") != null: # options = cartes : carrousel central (APK CardSelector), SKIP = canBeCanceled
		var n_cards := cm.filter(func(m): return int((m["args"] as Array)[0]) >= 0).size()
		await _pick_in_cards(n_cards, n_cards < cm.size(), true, "choix « %s »" % typ, int(pc.get("pickCount", 1)))
		_cov("choice_cards:" + typ)
		return
	var btns := _buttons(board._popup)
	if not _check(btns.size() == cm.size(), "choix « %s » : %d boutons pour %d options" % [typ, btns.size(), cm.size()]):
		return
	var before := _sig()
	(btns[rng.randi_range(0, btns.size() - 1)] as Button).pressed.emit()
	_cov("choice:" + typ)
	await get_tree().process_frame
	_check(_sig() != before, "choix « %s » : le bouton n'a eu aucun effet" % typ)

func _act_discard(pid: int) -> void:
	var hand: Array = gm.G["players"][pid]["hand"]
	var cards := _hand_cards()
	if not _check(cards.size() == hand.size() and hand.size() >= 2, "defausse d'ouverture : %d cartes a l'ecran pour une main de %d" % [cards.size(), hand.size()]):
		return
	_check(hand.size() == 7, "defausse d'ouverture : 5 salles + 2 sorts = 7 cartes dans tous les modes (%d)" % hand.size()) # TNL / RMB inclus : plus de grosse main sans choix
	var i0 := rng.randi_range(0, hand.size() - 1)
	board._on_hand_card_tap(i0, hand[i0])
	board._on_hand_card_tap(i0, hand[i0]) # re-clic = deselection
	_check(board.discard_pick.is_empty(), "defausse : un 2e clic doit deselectionner")
	var order: Array = range(hand.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	board._on_hand_card_tap(int(order[0]), hand[int(order[0])])
	await get_tree().process_frame
	_check(not board._confirm_btn.visible, "defausse : CONTINUE visible avec une seule carte choisie")
	board._on_hand_card_tap(int(order[1]), hand[int(order[1])])
	await get_tree().process_frame
	_check(board._confirm_btn.visible and board._confirm_btn.is_visible_in_tree(), "defausse : CONTINUE absent avec 2 cartes choisies")
	_check(board._confirm_btn.size == Vector2(131, 173) and board._confirm_btn.position == Vector2(1540, 410), "defausse : CONTINUE n'est pas le losange de l'APK (%s a %s)" % [board._confirm_btn.size, board._confirm_btn.position])
	_check(board._dim.visible and board._dim.size == Vector2(1523, 400) and not board.phase_banner.visible, "defausse : seul le bandeau des cartes s'assombrit, sans plaque de phase")
	board._on_hand_card_tap(int(order[2]), hand[int(order[2])]) # une 3e remplace la plus ancienne (CardSelectorComponent.cs:128-134)
	_check(board.discard_pick == [int(order[1]), int(order[2])], "defausse : la 3e carte doit remplacer la plus ancienne (%s)" % str(board.discard_pick))
	_check(_emitting(board._fx_hand).size() == 2, "defausse : une carte choisie doit emettre (YellowGlow, CardBorderBehavior.cs:48-50), %d emetteur(s) actifs pour 2 cartes" % _emitting(board._fx_hand).size())
	var n_before := hand.size()
	board._confirm_btn.pressed.emit()
	await get_tree().process_frame
	_check((gm.G["players"][pid]["hand"] as Array).size() == n_before - 2 or not (gm.G.get("pendingChoice", {}) as Dictionary).is_empty(), "defausse : la main n'a pas perdu 2 cartes")
	_check(board.discard_pick.is_empty(), "defausse : selection non remise a zero")
	_check(_emitting(board._fx_hand).is_empty(), "defausse : plus de carte choisie, plus d'emission")
	_cov("opening_discard")

## Gestes parasites : ne doivent rien casser ni changer l'etat de la partie.
func _noise(pid: int) -> void:
	var G: Dictionary = gm.G
	var s0 := _sig()
	match rng.randi_range(0, 5):
		0: # clic sur une carte de la main sans coup legal
			var hand: Array = G["players"][pid]["hand"]
			var playable := {}
			for m in _ui_moves(pid):
				if BoardUI.hand_idx_of(m) >= 0:
					playable[BoardUI.hand_idx_of(m)] = true
			var can_undo: bool = _ui_moves(pid).any(func(m): return str((m as Dictionary).get("type", "")) == "undoBuild")
			for i in hand.size():
				if can_undo and bool((hand[i] as Dictionary).get("isRoom", false)): # pose en attente : toute salle de la main la remplace (undoBuild + buildRoom)
					continue
				if not playable.has(i):
					(_hand_cards()[i] as CardUI).card_clicked.emit(null)
					_cov("noise_dead_card")
					break
			if rng.randf() < 0.5 and not playable.is_empty(): # I-05 : une carte JOUABLE ne reagit pas non plus au clic (seul le glisser la joue)
				(_hand_cards()[int(playable.keys()[0])] as CardUI).card_clicked.emit(null)
				_cov("noise_click_playable")
			await get_tree().process_frame
			_check(_sig() == s0 and board._popup_kind == "", "clic sur une carte injouable : l'etat a change ou un popup s'est ouvert")
		1: # clic sur la salle non activable / un emplacement vide
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			for sl in board._dungeon_slots:
				if not (sl as DungeonSlot).activatable and not (sl as DungeonSlot).undoable: # (une pose en attente se reprend d'un clic : undoBuild)
					(sl as DungeonSlot)._gui_input(ev)
			await get_tree().process_frame
			_check(_sig() == s0 and board._popup_kind == "", "clic sur des salles non activables : effet inattendu")
			_cov("noise_dead_slot")
		2: # bouton LEVEL UP (cosmetique : le niveau est automatique)
			board.levelup_btn.button_down.emit()
			await get_tree().process_frame
			_check(_sig() == s0, "bouton LEVEL UP : l'etat a change")
			var click := InputEventMouseButton.new() # le zoom du boss part au clic suivant (sinon la barre de temps reste en pause)
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			board._input(click)
			if board._zoom != null and board._zoom.has_meta("stack"): # boss + sorts « jusqu'a la fin du tour » : zoom de pile, il se ferme au RELACHEMENT hors de la zone (TouchOutBehavior), pas a l'appui
				var rel := InputEventMouseButton.new()
				rel.button_index = MOUSE_BUTTON_LEFT
				rel.pressed = false
				board._input(rel)
			_check(board._zoom == null, "bouton LEVEL UP : le zoom reste apres un clic")
			_cov("levelup_click")
		3: # pile de defausse : diaporama central (rien de modal), le second appui le referme
			var decks: Dictionary = board.game_manager.G["decks"]
			(decks["roomDiscard"] as Array).append(CardDB.rooms[0].duplicate(true))
			(decks["spellDiscard"] as Array).append(CardDB.spells[0].duplicate(true))
			var n0: int = (decks["roomDiscard"] as Array).size() + (decks["spellDiscard"] as Array).size() - 2
			var s1 := _sig()
			board._on_discard_pile_pressed()
			await get_tree().process_frame
			if _check(board._slide != null and is_instance_valid(board._slide), "pile de defausse : diaporama absent"):
				_check(board._slide_cards.size() == n0 + 2, "pile de defausse : %d cartes au lieu de %d" % [board._slide_cards.size(), n0 + 2])
				board._on_discard_pile_pressed()
				await get_tree().process_frame
				_check(board._slide == null, "pile de defausse : le second appui ne referme pas")
			_check(board.get_children().filter(func(c): return c is AcceptDialog).is_empty(), "pile de defausse : fenetre residuelle")
			_check(_sig() == s1, "pile de defausse : l'etat a change")
			_cov("discard_pile")
		4: # menu engrenage : ouvre, la partie est en pause, referme
			board._on_menu_pressed()
			await get_tree().process_frame
			if _check(board._popup_kind == "menu", "engrenage : menu non ouvert"):
				if not cov.has("pause_menu") or rng.randf() < 0.1:
					_check_pause_menu()
				board._process(1.0)
				_check(_sig() == s0, "engrenage : la partie avance malgre le menu ouvert")
				board._on_menu_pressed()
				await get_tree().process_frame
				_check(board._popup_kind == "" or board._popup_kind == "choice", "engrenage : menu non referme (%s)" % board._popup_kind)
			_cov("menu_toggle")
		5: # selecteur d'adversaire (3-4 joueurs)
			var bs := _foe_buttons()
			if not bs.is_empty():
				(bs[rng.randi_range(0, bs.size() - 1)] as Button).pressed.emit()
				await get_tree().process_frame
				_cov("foe_switch")
	if board._popup_kind == "menu":
		board._popup_close()
		board.refresh()

## Menu en jeu de l'APK : PAUSED = RESUME / CARD GALLERY / SETTINGS / QUIT GAME ; SETTINGS = MUSIC / SOUND / GAME SPEED + MASTER VOLUME
## (le curseur agit sur AudioManager ; valeurs d'origine rendues ensuite, rien n'est ecrit sur disque). Appelee avec le menu ouvert.
func _check_pause_menu() -> void:
	var texts: Array = _buttons(board._popup).map(func(b): return (b as Button).text)
	_check(texts == ["RESUME", "CARD GALLERY", "SETTINGS", "QUIT GAME"], "menu en jeu : boutons %s" % str(texts))
	var title = board._popup.find_child("Title", true, false)
	_check(title != null and (title as Label).text == "PAUSED", "menu en jeu : titre PAUSED absent")
	var settings: Button = null
	for b in _buttons(board._popup):
		if (b as Button).text == "SETTINGS":
			settings = b
	if not _check(settings != null, "menu en jeu : SETTINGS absent"):
		return
	var m0: int = AudioManager.rec.size() # B30 : RESUME garde le son par defaut (select), a l'appui (ButtonBaseEntity.cs:185,202)
	(_buttons(board._popup)[0] as Button).button_down.emit()
	_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:")) == ["sfx:ui_button_select"], "menu en jeu : RESUME doit jouer ui_button_select a l'appui, vu %s" % str(AudioManager.rec.slice(m0)))
	settings.pressed.emit()
	var sl: Array = []
	var stack: Array = [board._popup]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is HSlider:
			sl.append(n)
		stack.append_array(n.get_children())
	if _check(sl.size() == 1, "reglages : %d curseurs de volume (1 attendu)" % sl.size()):
		var orig: float = AudioManager.master_volume
		(sl[0] as HSlider).value = 0.37
		_check(absf(AudioManager.master_volume - 0.37) < 0.001, "reglages : le curseur ne regle pas le volume maitre (%s)" % AudioManager.master_volume)
		(sl[0] as HSlider).value = 0.0
		_check(AudioServer.is_bus_mute(0), "reglages : volume 0 = bus Master non coupe")
		AudioManager.master_volume = orig
		AudioManager._apply()
	# bascules MUSIC / SOUND / GAME SPEED : 2 + 2 + 3 segments ; GAME SPEED agit sur la vitesse des animations
	var segs: Array = board._popup.find_children("Seg*", "Button", true, false)
	_check(segs.size() == 7, "reglages : %d segments de bascule (7 attendus)" % segs.size())
	var speed0: int = Profile.load_speed()
	if segs.size() == 7:
		(segs[4] as Button).button_down.emit() # SLOW
		_check(Profile.load_speed() == 0 and is_equal_approx(board._speed, 1.5), "reglages : GAME SPEED SLOW non pris en compte (%s)" % board._speed)
		(segs[6] as Button).button_down.emit() # FAST
		_check(Profile.load_speed() == 2 and is_equal_approx(board._speed, 0.5), "reglages : GAME SPEED FAST non pris en compte")
		Profile.save_speed(speed0)
		board._speed = board._speed_factor()
	# G-21 : les 3 barres sont le ninepatch settings_text_bg (204 px par segment, 97 de haut) ; le curseur pose settings_slider_bg (571 x 24)
	var nps: Array = board._popup.find_children("*", "NinePatchRect", true, false)
	var bars: Array = nps.filter(func(n): return (n.texture as AtlasTexture).atlas.resource_path.ends_with("settings_text_bg.webp"))
	var sliders: Array = nps.filter(func(n): return (n.texture as AtlasTexture).atlas.resource_path.ends_with("settings_slider_bg.webp"))
	_check(bars.size() == 3 and bars.all(func(n): return n.size.y == 97.0 and n.patch_margin_left == 5 and n.patch_margin_top == 5 and n.material is CanvasItemMaterial and n.material.blend_mode == CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA), "reglages : 3 barres ninepatch settings_text_bg en alpha premultiplie attendues (%d)" % bars.size())
	_check(bars.map(func(n): return n.size.x) == [408.0, 408.0, 612.0], "reglages : largeurs des barres %s" % str(bars.map(func(n): return n.size.x)))
	_check(sliders.size() == 1 and sliders[0].size == Vector2(571, 24) and sliders[0].patch_margin_left == 6, "reglages : fond du curseur settings_slider_bg (ninepatch 571 x 24, marges 6)")
	var back = board._popup.find_child("Back", true, false)
	if _check(back != null, "reglages : fleche de retour absente"):
		m0 = AudioManager.rec.size() # B32 : le son de la fleche part a l'appui, rien au relachement
		(back as TextureButton).button_down.emit()
		_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:")) == ["sfx:ui_button_goback"], "reglages : la fleche doit jouer ui_button_goback a l'appui, vu %s" % str(AudioManager.rec.slice(m0)))
		m0 = AudioManager.rec.size()
		(back as TextureButton).pressed.emit()
		_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:")).is_empty(), "reglages : la fleche ne doit rien jouer au relachement, vu %s" % str(AudioManager.rec.slice(m0)))
		var texts2: Array = _buttons(board._popup).map(func(b): return (b as Button).text)
		_check(texts2.has("RESUME"), "reglages : la fleche ne ramene pas au menu PAUSED")
	_cov("pause_menu")

# ---------------------------------------------------------------------------------------------------------------------
# Coherence ecran / etat
# ---------------------------------------------------------------------------------------------------------------------

func _check_ui() -> void:
	var G: Dictionary = gm.G
	if board._animating_hero or board._modal_open() or not (G.get("players", {}) as Dictionary).has(board.view_pid):
		return
	var over: bool = G.get("gameOver") != null
	var pid: int = board.view_pid
	var p: Dictionary = G["players"][pid]
	var phase := str(G.get("phase", ""))
	var pc: Dictionary = G.get("pendingChoice", {})
	if not over:
		_check(board._last_phase == phase, "ecran fige : bandeau %s != phase %s (tour %s)" % [board._last_phase, phase, G.get("turn")])
	# main / propositions de boss
	var want_cards: int = (p["hand"] as Array).size() # APK : la main reste dessinee sous le voile de l'ecran de fin
	if not over and phase == "boss" and p.get("boss") == null:
		want_cards = _boss_pool_size((G["bossPicks"] as Array).size())
	var got_cards := _hand_cards().size()
	_check(got_cards == want_cards, "main : %d cartes a l'ecran pour %d (phase %s, siege %d)" % [got_cards, want_cards, phase, pid])
	# barres du haut (5-6 joueurs) : un bouton par adversaire, tous entre la barre de sieges et l'engrenage
	if board.foe_bar.visible:
		var foes := _buttons(board.foe_bar)
		_check(foes.size() == (G["players"] as Dictionary).size() - 1, "selecteur d'adversaire : %d boutons pour %d joueurs" % [foes.size(), (G["players"] as Dictionary).size()])
		var left_edge := 1e9
		for b in foes:
			left_edge = minf(left_edge, (b as Button).get_global_rect().position.x)
			_check((b as Button).get_global_rect().end.x <= board.top_menu_btn.position.x, "selecteur d'adversaire : %s deborde sur l'engrenage" % (b as Button).text)
		for b in _buttons(board.seat_bar):
			if board.seat_bar.visible:
				_check((b as Button).get_global_rect().end.x <= left_edge, "barres du haut : %s chevauche le selecteur d'adversaire" % (b as Button).text)
	# pioches, ville
	var decks: Dictionary = G["decks"]
	var foe_hand: Array = ((G["players"] as Dictionary).get(board.foe_pid, {}) as Dictionary).get("hand", []) # OneOpponentDetail.cs:212 : cartes en main de l'adversaire
	var foe_rooms: int = foe_hand.filter(func(c): return bool((c as Dictionary).get("isRoom", false))).size()
	_check(board.room_deck_label.text == "x%d" % foe_rooms, "salles en main adverses : %s != x%d" % [board.room_deck_label.text, foe_rooms])
	_check(board.spell_deck_label.text == "x%d" % (foe_hand.size() - foe_rooms), "sorts en main adverses : %s != x%d" % [board.spell_deck_label.text, foe_hand.size() - foe_rooms])
	var dead := {"phase": "build", "players": {0: {"eliminated": true, "isAI": false}, 1: {"eliminated": false, "isAI": true}}} # GamePlayBaseScene.cs:1071-1078
	_check(board._all_humans_dead(dead) and not board._all_humans_dead({"phase": "adventure", "players": dead["players"]}), "defaite des humains en fin de tour : _all_humans_dead")
	_check(not board._all_humans_dead({"phase": "build", "players": {0: {"eliminated": false, "isAI": false}}}), "un humain vivant : pas de defaite")
	var town_n: int = board.town_container.get_children().filter(func(c): return not c.is_queued_for_deletion()).size()
	_check(town_n == (G["town"] as Array).size() or board._flow_busy() or board._town_hold, "heros en ville : %d affiches pour %d" % [town_n, (G["town"] as Array).size()])
	# ames / blessures
	var souls: int = board.souls_container.get_children().filter(func(c): return (c as TextureRect).texture == board._tex(board.TEX_SOUL)).size()
	var wounds: int = board.wounds_container.get_children().filter(func(c): return (c as TextureRect).texture == board._tex(board.TEX_WOUND)).size()
	_check(souls == mini(10, CardDB.total_souls(p, G)), "ames : %d icones pour %d" % [souls, CardDB.total_souls(p, G)])
	_check(wounds == mini(5, CardDB.total_wounds(p)), "blessures : %d icones pour %d" % [wounds, CardDB.total_wounds(p)]) # la rangee s'arrete a 5 (un heros epique peut en infliger 2)
	# badges de couloir + bouton LEVEL UP
	var foe_dict: Dictionary = {}
	var foe_pid: int = board.foe_pid
	if (G["players"] as Dictionary).has(foe_pid):
		foe_dict = G["players"][foe_pid]
	_check_lane(1, p, "mon couloir")
	if not foe_dict.is_empty():
		_check(foe_pid != pid, "adversaire affiche = mon propre siege (%d)" % pid)
		if not (phase == "boss" and p.get("boss") == null):
			_check_lane(0, foe_dict, "couloir adverse (siege %d)" % foe_pid)
	_check(board.levelup_btn.modulate == Color.WHITE, "bouton LEVEL UP : l'APK n'a ni etat eteint ni etat allume (teinte %s)" % str(board.levelup_btn.modulate))
	# donjons : mon couloir (emplacements) et celui de l'adversaire affiche
	var dungeon: Array = p["dungeon"]
	var off: int = maxi(0, CardDB.DUNGEON_SLOTS - dungeon.size())
	for j in board._dungeon_slots.size():
		var sl: DungeonSlot = board._dungeon_slots[j]
		var di: int = j - off
		var want: String = _stack_sig(dungeon[di]) if di >= 0 and di < dungeon.size() else ""
		_check(_stack_sig(sl.current_stack) == want, "emplacement %d de mon donjon : %s != %s" % [j, _stack_sig(sl.current_stack), want])
		_check(sl.player_id == pid, "emplacement %d : player_id %d != siege affiche %d" % [j, sl.player_id, pid])
	if not foe_dict.is_empty():
		var fd: Array = foe_dict["dungeon"]
		var shown := 0
		for s in board._foe_slots:
			shown += (s as Control).get_children().filter(func(c): return c is CardUI and not c.is_in_group("under_card") and not c.is_queued_for_deletion()).size()
		_check(shown == fd.size() or (str(G.get("phase", "")) == "setup" and board._flow_busy()), "donjon adverse (siege %d) : %d salles affichees pour %d" % [foe_pid, shown, fd.size()])
	# boutons
	var my_moves: Array = _ui_moves(pid)
	var can_go := false
	var can_pass := false
	var extras := 0
	for m in my_moves:
		var t := str(m["type"])
		can_go = can_go or t in ["adventureNext", "resolveNextHero"]
		can_pass = can_pass or t in ["pass", "passBuild"]
		if not CORE_TYPES.has(t) and BoardUI.hand_idx_of(m) < 0:
			extras += 1
	var carousel: bool = (phase == "boss" or board._is_opening_discard_for_me()) and not over
	var go_usable: bool = board.btn_advance.is_visible_in_tree() and not board.btn_advance.disabled
	_check(go_usable == (can_go and not carousel and not board._apk_flow()), "bouton GO : %s alors que le coup est %s" % ["utilisable" if go_usable else "inutilisable", "legal" if can_go else "illegal"])
	if board._apk_flow() and phase == "adventure":
		_check(not board.pass_shown(), "aventure : PASS TURN visible (l'APK n'en a pas, voir la barre de temps)")
	var pass_vis: bool = board.pass_shown()
	if pass_vis:
		_check(can_pass and not over, "bouton PASS TURN visible alors que passer est illegal (phase %s, fin=%s, siege %d)" % [phase, over, pid])
	var extra_vis: bool = board.extra_bar.visible and board.extra_bar.get_children().filter(func(c): return not c.is_queued_for_deletion()).size() > 0
	_check(extra_vis == (extras > 0 and pc.is_empty() and not _apk_only_sets()), "barre d'extensions : %s pour %d coups d'extension" % ["visible" if extra_vis else "cachee", extras])
	_check(board.extra_bar.get_children().filter(func(c): return not c.is_queued_for_deletion()).size() <= 1, "barre d'extensions : plusieurs boutons (une grille couvre le donjon)")
	_check_no_slot_cover()
	# popup de choix <-> choix en attente
	var mine: bool = not pc.is_empty() and int(pc.get("playerId", -1)) == pid and str(pc.get("type", "")) != "opening-discard" and not my_moves.is_empty()
	if board._popup_kind == "choice":
		_check(mine, "popup de choix affiche sans choix en attente pour le siege %d" % pid)
	elif board._popup_kind == "":
		_check(not mine or board._tgt.has("choice"), "choix en attente (%s) sans popup" % str(pc.get("type", "")))
	elif board._popup_kind == "target":
		_check(false, "fenetre de ciblage restee ouverte")
	_check(board._tgt.is_empty() or (mine and board._tgt.has("choice")), "mode de ciblage reste ouvert apres le geste") # sauf le choix en attente designe sur le plateau
	if phase == "boss" and not over and p.get("boss") == null:
		_check(board.foe_name_label.text == "" and board._lane[0]["sprite"].texture == board._tex(board.TEX_UNKNOWN_BOSS), "choix du boss : le boss adverse n'est pas cache")
		_check(board._confirm_btn.visible == (board._boss_ready and _humans() == 1), "choix du boss : bouton PLAY BOSS MONSTER! mal affiche (pret %s)" % board._boss_ready)
	# aventure : le donjon traverse est a l'ecran (le mien ou l'adversaire affiche) quand les pions sont animes
	var adv: Dictionary = G.get("adventure", {})
	if not board.skip_animations and not adv.is_empty() and adv.get("hero") != null:
		var ap := int(adv.get("playerId", -1))
		_check(ap == pid or ap == foe_pid, "aventure dans le donjon du siege %d mais l'adversaire affiche est %d" % [ap, foe_pid])
	if bool(p.get("leveledUp", false)):
		_cov("level_up_seen")
	# ecran de fin
	if over:
		_check(not board.action_box.visible, "fin de partie : boutons de jeu encore visibles")

func _stack_sig(stack: Array) -> String:
	var s := ""
	for r in stack:
		s += "%s%s," % [str((r as Dictionary).get("id", "")), "v" if bool((r as Dictionary).get("faceDown", false)) else "^"]
	return s

func _check_lane(idx: int, pl: Dictionary, what: String) -> void:
	var L: Dictionary = board._lane[idx]
	var boss = pl.get("boss")
	var dmg: int = board._get_total_dungeon_damage(pl)
	_check((L["dmg"] as Label).text == str(dmg), "%s : DAMAGE %s != %d" % [what, (L["dmg"] as Label).text, dmg])
	_check((L["lvl"] as Label).text == str(board._player_order(int(pl.get("id", 0)))), "%s : ordre de jeu %s (BossXPAndOrderControl.cs:109)" % [what, (L["lvl"] as Label).text])
	if boss != null:
		_check((L["xp"] as Label).text == "%dXP" % int((boss as Dictionary).get("xp", 0)), "%s : XP %s != %s" % [what, (L["xp"] as Label).text, (boss as Dictionary).get("xp")])

## Fin de partie : ecran « WINS », retour au menu par le menu engrenage (YES), plus aucun geste possible.
func _check_final(full: bool) -> void:
	var G: Dictionary = gm.G
	await get_tree().process_frame
	if G.get("gameOver") != null:
		var t_wait := Time.get_ticks_msec() + 20000
		while board._gameover == null and Time.get_ticks_msec() < t_wait: # la derniere traversee de heros se joue d'abord
			await get_tree().process_frame
		_check_ui()
		var gb = board._gameover
		if _check(gb != null and is_instance_valid(gb), "fin de partie : bandeau du vainqueur absent"):
			_check(_hand_cards().size() == (G["players"][board._my_pid()]["hand"] as Array).size(), "fin de partie : la main doit rester a l'ecran sous le voile (APK)")
			var w := int(G["gameOver"].get("winner", -1))
			var wboss = G["players"][w].get("boss") if G["players"].has(w) else null
			var lose: bool = board._apk_flow() and w != 0
			if gb.title_label != null and wboss != null and not lose:
				_check(gb.title_label.text == str((wboss as Dictionary).get("name", "")), "fin de partie : nom du vainqueur « %s » au lieu de %s" % [gb.title_label.text, (wboss as Dictionary).get("name", "")])
			elif lose:
				_check(gb.title_label.text.contains("YOU LOSE"), "fin de partie : « YOU LOSE » absent (%s)" % gb.title_label.text)
			_check(gb.get_node_or_null("WinnerText") != null or lose, "fin de partie : « IS THE WINNER! » absent")
			_check(gb.ok_btn != null and gb.ok_btn.is_visible_in_tree(), "fin de partie : bouton OK absent")
			_check(not board._confirm_btn.visible and not board._bubble.visible, "fin de partie : ancien bandeau / bouton MENU encore la")
			for pid in G["players"]:
				_check(gm.legal_moves(int(pid)).is_empty(), "fin de partie : le siege %d a encore des coups legaux" % pid)
			_cov("game_over_screen")
			# OK -> retour a l'ecran titre (callback de sortie)
			var qm := quit_calls
			if gb.ok_btn != null:
				gb.ok_btn.pressed.emit()
				_check(quit_calls == qm + 1, "fin de partie : OK ne ramene pas a l'ecran titre")
				_cov("game_over_ok")
	if full or G.get("gameOver") != null:
		# retour au menu : engrenage -> QUIT GAME -> YES
		var q0 := quit_calls
		board._on_menu_pressed()
		await get_tree().process_frame
		var quit_btn: Button = null
		for b in _buttons(board._popup):
			if (b as Button).text == "QUIT GAME":
				quit_btn = b
		if _check(quit_btn != null, "fin de partie : menu sans QUIT GAME"):
			quit_btn.pressed.emit()
			await get_tree().process_frame
			var yes: Array = board._popup.find_children("*", "TextureButton", true, false).slice(0, 2) # QUIT GAME? : [CANCEL, QUIT]
			yes.reverse()
			if _check(board._popup_kind == "quit" and yes.size() == 2, "fin de partie : confirmation de sortie absente"):
				(yes[0] as BaseButton).pressed.emit()
				_check(quit_calls == q0 + 1, "fin de partie : retour au menu non declenche")
				_cov("quit_to_menu")
	if G.get("gameOver") != null:
		# heros : plus de pion qui traine une fois l'ecran de fin pose (les etiquettes flottantes ont 1 s de vie)
		var t_end := Time.get_ticks_msec() + int(12000.0 / maxf(Engine.time_scale, 1.0))
		while board._animating_hero and Time.get_ticks_msec() < t_end: # la derniere traversee se joue jusqu'au bout meme apres la fin de partie
			await get_tree().process_frame
		await _wait(1.2) # temps de jeu (le minuteur suit Engine.time_scale)
		_check(board._hero_pawn == null or not is_instance_valid(board._hero_pawn), "fin de partie : un pion de heros reste a l'ecran")
		_check(not board._animating_hero, "fin de partie : animation de heros jamais terminee")
		var stray: int = board.hero_crossing_layer.get_children().filter(func(c): return not c.is_queued_for_deletion()).size()
		var left: Array = board.hero_crossing_layer.get_children().filter(func(c): return not c.is_queued_for_deletion())
		var what: Array = left.map(func(c): return "%s a=%s y=%s" % [c.get_class(), c.modulate.a, c.global_position.y])
		_check(stray == 0, "fin de partie : %d elements d'animation restent a l'ecran %s" % [stray, str(what)])

# ---------------------------------------------------------------------------------------------------------------------
# Interactions de base (partie neuve deterministe) : sort sans / avec cible, capacite par clic, menu, regles, sortie
# ---------------------------------------------------------------------------------------------------------------------

## Joueur « premier coup legal » deterministe, pour amener une partie neuve au debut de la construction (voir _new_game).
func _act_simple() -> void:
	var G: Dictionary = gm.G
	var phase: String = G.get("phase", "")
	var me: Dictionary = (G["players"] as Dictionary)[0]
	var pc: Dictionary = G.get("pendingChoice", {})
	if board._last_phase != phase and phase != "":
		board.refresh()
	if not pc.is_empty():
		if board._is_opening_discard_for_me():
			board._on_hand_card_tap(0, (me["hand"] as Array)[0])
			board._on_hand_card_tap(1, (me["hand"] as Array)[1])
			board._on_discard_confirm()
		elif int(pc.get("playerId", -1)) == 0:
			var mv: Array = gm.legal_moves(0)
			if not mv.is_empty():
				board._do(mv[0])
		return
	if not (G.get("stack", []) as Array).is_empty(): # Spell Battle : le joueur doit repondre (passer)
		if gm.legal_moves(0).any(func(m): return m["type"] == "pass"):
			board._on_pass_pressed()
		return
	match phase:
		"boss":
			if me.get("boss") == null and board._boss_ready:
				board._confirm_btn.pressed.emit()
		"setup", "build":
			var builds := int(me.get("buildsThisTurn", 0))
			var want_build: bool = (phase == "build" and builds == 0) or (phase == "setup" and bool(G.get("setupBuild", false)) and builds == 0)
			if want_build:
				var hand: Array = me["hand"]
				for i in hand.size():
					if (hand[i] as Dictionary).get("isRoom", false) and gm.can_build_room_at(0, i, (me["dungeon"] as Array).size()):
						var at := _room_drop_pos(i)
						if at.x >= 0.0:
							_drag_card(i, at) # la salle se pose en la glissant sur l'emplacement libre (CardExtractBehavior)
						return
			if not gm.legal_moves(0).is_empty():
				_press_pass()
		"adventure":
			var types: Array = gm.legal_moves(0).map(func(m): return m["type"])
			if types.has("adventureNext"):
				board._on_advance_pressed()
			elif types.has("passBuild") or types.has("pass"):
				board._on_pass_pressed()

## Motivation (OpponnentDungeonSizeMoreThan(1)) n'est jouable que si un adversaire a au moins une salle de plus : on en pose deux chez le siege 1.
func _foe_rooms(G: Dictionary) -> void:
	var foe_dungeon: Array = (G["players"][1] as Dictionary)["dungeon"]
	for i in 2:
		foe_dungeon.append([(CardDB.rooms[i] as Dictionary).duplicate(true)])

func _take_spell(id: String) -> int:
	var G: Dictionary = gm.G
	var deck: Array = G["decks"]["spells"]
	for i in deck.size():
		if str((deck[i] as Dictionary).get("id", "")) == id:
			var hand: Array = G["players"][0]["hand"]
			hand.append(deck.pop_at(i))
			board.refresh()
			return hand.size() - 1
	return -1

## Partie neuve amenee au debut de la construction du tour 1 (aucun choix en attente) : etat comparable d'un lancement a l'autre.
func _new_game(n_players: int = 2, seed_v: int = 424242) -> void:
	await _teardown()
	CardDB._rng.seed = seed_v
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = seed_v # Match._ready l'a randomise : le tirage du boss doit etre reproductible
	gm.start_new_game(n_players, 1, ["base"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = true
	board.setup(gm, func(): quit_calls += 1)
	await _wait(0.1)
	for step in 600:
		var G: Dictionary = gm.G
		if str(G.get("phase", "")) == "build" and (G.get("pendingChoice", {}) as Dictionary).is_empty() and int((G["players"][0] as Dictionary).get("buildsThisTurn", 0)) == 0 and not gm.legal_moves(0).is_empty():
			return
		await _wait(0.05)
		if str(gm.G.get("phase", "")) != "build" or not (gm.G.get("pendingChoice", {}) as Dictionary).is_empty(): # en construction sans choix : on attend l'IA, sans jouer (un coup de _act_simple ici consommait le tour 1 et la condition ne revenait jamais)
			_act_simple()
	var Gf: Dictionary = gm.G
	_fail("partie neuve : la construction du tour 1 n'a pas ete atteinte (phase %s, choix %s, constructions %s, coups %d, graine %d, %d joueurs, boss %s, vitesse %s)" % [str(Gf.get("phase", "")), str(Gf.get("pendingChoice", {})).left(120), str((Gf["players"][0] as Dictionary).get("buildsThisTurn", 0)), gm.legal_moves(0).size(), seed_v, n_players, str(((Gf["players"][0] as Dictionary).get("boss", {}) as Dictionary).get("id", "")) if (Gf["players"][0] as Dictionary).get("boss") != null else "aucun", str(Engine.time_scale)])

## Apres un sort / une capacite : la pile (Spell Battle) et les choix en attente se vident (l'IA repond, l'humain passe).
func _drain() -> void:
	for i in 300:
		if (gm.G.get("stack", []) as Array).is_empty() and (gm.G.get("pendingChoice", {}) as Dictionary).is_empty():
			return
		await _wait(0.05)
		_act_simple()
	_fail("pile / choix jamais resolus apres un sort")

## CRL007 Frostman Lander (salle a capacite de main) : en construction, un clic propose BUILD ou une cible (avant : la pose gagnait toujours).
func _check_hand_room() -> void:
	_tag = "[crash-landing]"
	await _teardown()
	CardDB._rng.seed = 7
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = 7 # Match._ready l'a randomise : le tirage du boss doit etre reproductible
	gm.start_new_game(2, 1, ["crash-landing"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = true
	board.setup(gm, func(): quit_calls += 1)
	await _wait(0.1)
	for step in 600:
		var Gs: Dictionary = gm.G
		if str(Gs.get("phase", "")) == "build" and (Gs.get("pendingChoice", {}) as Dictionary).is_empty() and int((Gs["players"][0] as Dictionary).get("buildsThisTurn", 0)) == 0 and not gm.legal_moves(0).is_empty():
			break
		await _wait(0.05)
		_act_simple()
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var foe: Dictionary = G["players"][1]
	var adv_room: Dictionary = {}
	for r in CardDB.rooms:
		if bool((r as Dictionary).get("advanced", false)):
			adv_room = (r as Dictionary).duplicate(true)
			break
	adv_room["faceDown"] = false
	(foe["dungeon"] as Array).push_front([adv_room])
	var proto: Dictionary = {}
	for r in CardDB.rooms:
		if str((r as Dictionary).get("id", "")) == "CRL007":
			proto = (r as Dictionary).duplicate(true)
	if not _check(not proto.is_empty(), "CRL007 introuvable"):
		return
	proto["isRoom"] = true
	(me["hand"] as Array).append(proto)
	board.refresh()
	var idx: int = (me["hand"] as Array).size() - 1
	var uses := gm.legal_moves(0).filter(func(m): return m["type"] == "useHandRoom" and int(m["args"][0]) == idx)
	if _check(not uses.is_empty(), "CRL007 : aucun coup useHandRoom legal en construction"):
		# I-05 : la salle se pose en la glissant sur un emplacement ; lachee ailleurs, sur la salle visee, elle joue sa capacite de main (useHandRoom)
		var at := _spell_drop_pos(uses[0])
		_check(at != Vector2(960, 500), "CRL007 : la salle visee n'est pas a l'ecran")
		_check(_drag_card(idx, at), "CRL007 : la carte n'a pas pu etre glissee")
		await get_tree().process_frame
		if board._popup_kind == "target": # plusieurs coups sur la meme salle : petite liste, on prend la premiere cible
			(_buttons(board._popup)[0] as Button).pressed.emit()
			await get_tree().process_frame
		_check(board._popup_kind == "" and not (me["hand"] as Array).has(proto), "CRL007 : la capacite n'a pas ete utilisee (carte encore en main)")
		_cov("hand_room_drag")

## Aucun bouton visible (hors fenetres et main) ne recouvre un emplacement de donjon, le mien comme celui de l'adversaire.
func _check_no_slot_cover() -> void:
	var rects: Array = []
	for sl in board._dungeon_slots:
		rects.append((sl as Control).get_global_rect())
	for sc in board._foe_slots:
		rects.append((sc as Control).get_global_rect())
	var stack: Array = [board]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			if c.is_queued_for_deletion() or c == board._popup or c == board.hand_layer or c in board._dungeon_slots or c in board._foe_slots:
				continue
			stack.append(c)
			if c is BaseButton and (c as Control).is_visible_in_tree():
				for r in rects:
					if (c as Control).get_global_rect().intersects(r):
						_fail("le bouton « %s » (%s) recouvre un emplacement de donjon %s" % [str(c.get("text")), c.name, r])
						return

## Extensions du wiki, tous paquets : les coups « DISCARD: +1 COIN » ne forment plus de grille sur le plateau (menu de la carte de la main,
## qui joue toujours le coup), et un boss du wiki a un fond de donjon APK et sa carte a la place du sprite.
func _check_wiki_ui() -> void:
	_tag = "[all-packs ui]"
	await _teardown()
	CardDB._rng.seed = 31
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = 31 # Match._ready l'a randomise : le tirage du boss doit etre reproductible
	gm.start_new_game(2, 1, ["players-choice", "hidden-heroes", "tools", "tools-wiki", "next-level", "crash-landing", "minibosses"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = true
	board.setup(gm, func(): quit_calls += 1)
	await _wait(0.1)
	for step in 600:
		var Gs: Dictionary = gm.G
		if str(Gs.get("phase", "")) == "build" and (Gs.get("pendingChoice", {}) as Dictionary).is_empty() and int((Gs["players"][0] as Dictionary).get("buildsThisTurn", 0)) == 0 and not gm.legal_moves(0).is_empty():
			break
		await _wait(0.05)
		_act_simple()
	board.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	var me: Dictionary = gm.G["players"][0]
	var coin_room = BossEngine.active_room((me["dungeon"] as Array)[0]) if not (me["dungeon"] as Array).is_empty() else null # RMB-I01 : Coins poses sur une salle (Dreadmill...)
	if _check(coin_room != null, "tous paquets : une salle posee pour afficher les Coins"):
		(coin_room as Dictionary)["coins"] = 2
		board.refresh()
		await get_tree().process_frame
		var coin_badge := false
		for slot in board._dungeon_slots:
			var cb = (slot as Node).get_node_or_null("MbBadge")
			coin_badge = coin_badge or (cb != null and str(cb.text).contains("COINS: 2"))
		_check(coin_badge, "tous paquets : les Coins poses sur une salle sont affiches")
		(coin_room as Dictionary).erase("coins")
		board.refresh()
	var coin_moves := gm.legal_moves(0).filter(func(m): return m["type"] == "discardForCoin")
	if _check(not coin_moves.is_empty(), "tous paquets : aucun coup DISCARD: +1 COIN en construction"):
		_check_no_slot_cover()
		_check(board.extra_bar.get_children().filter(func(c): return not c.is_queued_for_deletion()).size() <= 1, "tous paquets : plusieurs boutons d'extension")
		var idx: int = int(coin_moves[0]["args"][0])
		for cm in coin_moves: # de preference une salle aussi constructible : son menu a au moins deux entrees
			if _n_build_targets(0, int(cm["args"][0])) + _n_hand_uses(0, int(cm["args"][0])) >= 2:
				idx = int(cm["args"][0])
				break
		var coins0 := int(me.get("coins", 0))
		var n_hand := (me["hand"] as Array).size()
		# I-05 : « DISCARD: +1 COIN » se joue en glissant la salle de la main HORS des emplacements (un clic ne fait rien) ; sur un emplacement elle se construit
		_hand_cards()[idx].card_clicked.emit(null)
		await get_tree().process_frame
		_check(int(me.get("coins", 0)) == coins0 and (me["hand"] as Array).size() == n_hand and board._popup_kind == "", "tous paquets : un clic sur la salle de la main ne doit rien jouer")
		_check(_drag_card(idx, Vector2(960, 420)), "tous paquets : la salle n'a pas pu etre glissee")
		await get_tree().process_frame
		var coin_pick: Array = gm.legal_moves(0).filter(func(m): return m["type"] == "discardForCoin")
		if board._popup_kind == "target": # plusieurs coups de la carte : petite liste, l'entree DISCARD: +1 COIN
			var entry: Button = null
			for b in _buttons(board._popup):
				if "+1 COIN" in (b as Button).text:
					entry = b
			if not _check(entry != null, "tous paquets : pas d'entree DISCARD: +1 COIN dans la liste de la carte"):
				return
			entry.pressed.emit()
			await get_tree().process_frame
		_check(int(me.get("coins", 0)) == coins0 + 1 and (me["hand"] as Array).size() == n_hand - 1, "tous paquets : DISCARD: +1 COIN sans effet (coups restants %d)" % coin_pick.size())
		_cov("coin_discard_drag")
	# Boss du wiki (aucune image de personnage APK) : fond de donjon jamais vide, carte du boss dans la zone du sprite APK
	var wiki := CardDB.bosses.filter(func(b): return not ResourceLoader.exists("res://assets/ui/characters/%s_character.webp" % str(b.get("id", "")).to_lower()))
	if _check(not wiki.is_empty(), "aucun boss du wiki sans sprite APK"):
		for lane in [0, 1]:
			var L: Dictionary = board._lane[lane]
			var area := Rect2(1470, 270, 170, 170) if lane == 0 else Rect2(1465, 690, 145, 160)
			for b in wiki.slice(0, 6):
				board._set_boss(L, b)
				await get_tree().process_frame
				await get_tree().process_frame
				_check((L["bg"] as TextureRect).texture != null, "fond de donjon vide pour le boss %s (couloir %d)" % [str(b.get("id")), lane])
				var cards := (L["container"] as Control).get_children().filter(func(c): return c is CardUI and not c.is_queued_for_deletion())
				if _check(cards.size() == 1, "boss %s : %d cartes a la place du sprite" % [str(b.get("id")), cards.size()]):
					var gr: Rect2 = (cards[0] as Control).get_global_rect()
					_check(area.grow(4.0).encloses(gr), "boss %s : carte %s hors de la zone du sprite %s (couloir %d)" % [str(b.get("id")), gr, area, lane])
		_cov("wiki_boss_bg")

## Parcours Main : plateau lance depuis le menu, quelques gestes, QUIT -> menu, nouvelle partie (le plateau precedent doit disparaitre proprement).
func _check_main_flow() -> void:
	_tag = "[main]"
	await _teardown()
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	for n in [2, 3]:
		main.start_match(n)
		await _wait(0.3)
		if not _check(main.board != null and is_instance_valid(main.board), "Main.start_match(%d) : pas de plateau" % n):
			break
		gm = main.game_manager
		board = main.board
		board.skip_animations = true
		for i in 60:
			await _wait(0.04)
			_act_simple()
		_check(main.board.get_children().filter(func(c): return c is AcceptDialog).is_empty(), "Main : fenetre residuelle")
		board._open_quit_confirm()
		await get_tree().process_frame
		var yes: Array = board._popup.find_children("*", "TextureButton", true, false) # QUIT GAME? : [CANCEL, QUIT]
		if _check(yes.size() == 2, "Main : confirmation de sortie"):
			(yes[1] as BaseButton).pressed.emit()
		await _wait(0.3)
		_check(main.board == null, "retour au menu : le plateau n'est pas libere")
		_cov("main_flow")
	board = null
	gm = null
	main.queue_free()
	await get_tree().process_frame

## Zones de ciblage de tous les genres (salle, heros chez moi / chez l'adversaire, ville, boss), plusieurs coups sur une meme zone,
## repli sur la liste centrale sans zone, et remise a z 0 des noeuds du plateau a la fin.
func _check_target_spots() -> void:
	_tag = "[target-spots]"
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var foe: Dictionary = G["players"][1]
	var h_a: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
	var h_b: Dictionary = (CardDB.heroes[6] as Dictionary).duplicate(true)
	(me["entrance"] as Array).clear() # (des heros attires plus haut peuvent porter le meme id que h_a / h_b : la zone viserait le mauvais exemplaire)
	(foe["entrance"] as Array).clear()
	(me["entrance"] as Array).append(h_a)
	(foe["entrance"] as Array).append(h_b)
	if (G["town"] as Array).is_empty(): # la ville depend de la main tiree (sorts joues plus haut) : la zone « town » veut un heros
		(G["town"] as Array).append((CardDB.heroes[7] as Dictionary).duplicate(true))
	board.refresh()
	for i in 2:
		await get_tree().process_frame
	var hits: Array = []
	var specs: Array = [["room", {"roomIndex": 0}], ["hero mine", {"heroId": h_a["id"]}], ["hero foe", {"heroId": h_b["id"]}],
		["town", {"townIndex": 0}], ["me", {"targetPlayerId": 0}], ["foe boss", {"targetPlayerId": 1}], ["room b", {"roomIndex": 0, "mode": "b"}]]
	var entries: Array = []
	for sp in specs:
		var lbl: String = sp[0]
		var spot: Dictionary = board._spot_of_target(sp[1], 0)
		_check(not spot.is_empty(), "zone de ciblage « %s » : aucune zone pour %s" % [lbl, str(sp[1])])
		entries.append({"label": lbl, "spot": spot, "cb": func(): hits.append(lbl)})
	board._target_list("test", "Select a target", entries, Callable(), {"k": "room", "pid": 0, "idx": 0}) # la salle 0 est aussi la source de la capacite
	for i in 3:
		await get_tree().process_frame
	_check(board._tgt_spots.size() == specs.size() - 1, "zones allumees : %d (%d attendues, 2 coups sur la salle)" % [board._tgt_spots.size(), specs.size() - 1])
	_check(AudioManager.loop_count("sfx_sparklecard") == 1, "ciblage : la boucle sfx_sparklecard doit tourner (salle source en GreenGlow), compteur %d" % AudioManager.loop_count("sfx_sparklecard")) # CardStackSlotComponent.cs:312
	var lifted: Array = board._tgt_lifted.duplicate()
	var fx_nodes: Array = lifted.filter(func(n): return is_instance_valid(n) and not _emitting(n).is_empty())
	_check(fx_nodes.size() == 1 and fx_nodes[0] is DungeonSlot, "ciblage : seule la salle SOURCE emet (GreenGlow, TargetResolverBaseSceneBehavior.cs:228), %d noeud(s) emetteur(s)" % fx_nodes.size())
	for sp in board._tgt_spots.duplicate():
		var ids: Array = sp["ids"]
		await _click_at((sp["ctrl"] as Control).get_global_rect().get_center())
		if ids.size() > 1: # deux coups sur la salle : petite liste (CANCEL la referme et laisse le ciblage ouvert)
			if _check(board._popup_kind == "target" and _buttons(board._popup).size() == 3, "zone a 2 coups : petite liste attendue"):
				(_buttons(board._popup)[2] as Button).pressed.emit()
				await get_tree().process_frame
				_check(board._popup_kind == "" and not board._tgt.is_empty(), "zone a 2 coups : CANCEL doit garder le ciblage")
				board._target_pick(ids)
				await get_tree().process_frame
				(_buttons(board._popup)[0] as Button).pressed.emit()
				board._popup_close() # le vrai coup (_do) referme la liste ; ici les rappels de test ne jouent rien
				await get_tree().process_frame
	hits.sort()
	var want := ["foe boss", "hero foe", "hero mine", "me", "room", "town"]
	_check(hits.size() == 6 or hits.size() == 7, "zones cliquees : %s" % str(hits))
	for w in want:
		_check(hits.has(w), "zone « %s » : clic sans effet (%s)" % [w, str(hits)])
	board._target_cancel()
	await get_tree().process_frame
	_check(board._tgt.is_empty(), "ciblage : mode non referme")
	_check(AudioManager.loop_count("sfx_sparklecard") == 0, "ciblage ferme : la boucle sfx_sparklecard doit s'arreter") # CardStackSlotComponent.cs:334
	_check(fx_nodes.all(func(n): return not is_instance_valid(n) or _emitting(n).is_empty()), "ciblage ferme : la salle doit cesser d'emettre (CardStackSlotComponent.cs:331-334)")
	for n in lifted:
		if is_instance_valid(n):
			_check((n as CanvasItem).z_index == 0, "ciblage : un noeud du plateau reste devant le voile (z %d)" % (n as CanvasItem).z_index)
	# sans zone (ex. ames, pile) : repli sur la liste centrale
	var called: Array = []
	board._target_list("test", "x", [{"label": "A", "cb": func(): called.append(1)}], Callable())
	_check(board._popup_kind == "target" and board._tgt.is_empty(), "cible sans zone : la liste centrale est attendue")
	board._popup_close()
	(me["entrance"] as Array).clear()
	(foe["entrance"] as Array).clear()
	board.refresh()
	_cov("target_spots_synthetic")

## Carrousel du choix du boss (RandomBossSelectionScene), sans animations : le boss est tire au hasard, le carrousel (>= 8 cartes) est
## deja arrete dessus, face visible, les autres cartes face cachee ; aucun clic ne change la carte ; PLAY BOSS MONSTER! (solo) valide.
func _check_boss_carousel() -> void:
	_tag = "[boss-carousel]"
	await _teardown()
	CardDB._rng.seed = 99
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = 5
	gm.start_new_game(2, 1, ["base"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = true
	board.setup(gm, func(): quit_calls += 1)
	await _wait(0.1)
	var picks: Array = gm.G["bossPicks"]
	var bc: Array = board._boss_cards
	if not _check(picks.size() >= 3 and bc.size() == _boss_pool_size(picks.size()) and bc.size() >= 8, "carrousel : %d cartes pour %d propositions" % [bc.size(), picks.size()]):
		return
	var want: String = board._boss_pick_id
	_check(board._boss_ready and str((bc[board._boss_sel] as CardUI).card_dict.get("id", "")) == want, "carrousel : arret sur le boss tire (%s)" % want)
	_check_boss_layout()
	var back_tex: Texture2D = load(CardDB.card_image("", "back-boss"))
	var backs := bc.filter(func(c): return (c as CardUI).texture_rect.texture == back_tex).size()
	_check(backs == bc.size() - 1 and (bc[board._boss_sel] as CardUI).texture_rect.texture != back_tex, "carrousel : seule la carte du boss tire est face visible (%d dos)" % backs)
	_check(board._confirm_btn.visible and board._confirm_btn.text == "PLAY BOSS MONSTER!" and board._confirm_btn.size.x >= 390.0, "carrousel : bouton PLAY BOSS MONSTER! absent")
	_check(board._confirm_btn.size.is_equal_approx(Vector2(400, 103)) and board._confirm_btn.position.is_equal_approx(Vector2(740.8, 920.5)), "carrousel : geometrie du bouton %s a %s" % [board._confirm_btn.size, board._confirm_btn.position])
	_check(board._confirm_btn.get_theme_stylebox("normal").texture.resource_path.ends_with("/bt_apply_effects.webp"), "carrousel : pierre de confirmation")
	_check(board._dim.visible and board._dim.size == Vector2(1920, 1080), "carrousel : tout l'ecran doit s'assombrir (panneaux et plaque compris)")
	_check(board.foe_name_label.text == "", "carrousel : le boss adverse est visible")
	_check(board._carousel_text.text.contains(str((bc[board._boss_sel] as CardUI).card_dict.get("name", "")).to_upper()), "carrousel : nom du boss absent (%s)" % board._carousel_text.text)
	# pas de choix du joueur : un clic sur une voisine ne change rien
	var sel0: int = board._boss_sel
	(bc[(sel0 + 1) % bc.size()] as CardUI).card_clicked.emit(null)
	await get_tree().process_frame
	_check(board._boss_sel == sel0 and board._boss_pick_id == want and gm.G["players"][0].get("boss") == null, "carrousel : un clic a change la selection ou valide le boss")
	# le boss est tire UNE fois par partie (G.humanBoss, GamePlaySPScene : Shuffle().Take(1) avant les paquets) : le carrousel redessine toujours le meme, des parties differentes tirent des boss differents
	_check(board._boss_pick_id == str(gm.G.get("humanBoss", "")), "carrousel : le boss du carrousel est celui que la partie a tire (%s)" % str(gm.G.get("humanBoss")))
	var seen := {}
	var mm = load("res://godot/scripts/Match.gd").new()
	add_child(mm)
	for k in 12:
		seen[str(mm.new_match(2, 1, ["base"], 1000 + k)["humanBoss"])] = true
	mm.queue_free()
	_check(seen.size() > 1, "carrousel : 12 parties, toujours le meme boss (%s)" % str(seen.keys()))
	want = board._boss_pick_id
	board._confirm_btn.pressed.emit()
	await get_tree().process_frame
	var boss = gm.G["players"][0].get("boss")
	_check(boss != null and str((boss as Dictionary).get("id", "")) == want, "carrousel : PLAY BOSS MONSTER! n'a pas valide le boss tire (%s)" % want)
	_check(board._boss_seat == -1 and not board._boss_ready, "carrousel : etat du tirage non remis a zero")
	_cov("boss_carousel")

## Evenements souris reels (push_input avec masque de boutons) : appui, mouvements, relachement.
var _mouse_prev := Vector2.ZERO

func _mouse(pos: Vector2, pressed: bool, motion: bool, mask: int = 0) -> void:
	var ev: InputEventMouse
	if motion:
		var m := InputEventMouseMotion.new()
		m.button_mask = mask
		m.relative = pos - _mouse_prev # comme un vrai deplacement : CardUI annule l'appui long sur tout `relative` non nul
		ev = m
	else:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev = b
	ev.position = Vp.to_view(pos) # la fenetre peut etre plus etroite que 1920 : la maquette est decalee de Vp.centre_offset()
	ev.global_position = Vp.to_view(pos)
	_mouse_prev = pos
	get_viewport().push_input(ev, true)
	await get_tree().process_frame

func _drag(from: Vector2, to: Vector2, release_at = null, steps: int = 6) -> void:
	await _mouse(from, true, false)
	for k in range(1, steps + 1):
		await _mouse(from.lerp(to, float(k) / float(steps)), false, true, MOUSE_BUTTON_MASK_LEFT)
	await _mouse(release_at if release_at != null else to, false, false)

## Sequence du carrousel avec animations reelles (temps accelere) : 0,5 s, cartes face cachee, rotation, arret sur le boss tire face visible, puis
## PLAY BOSS MONSTER! (qui ne marche qu'une fois la rotation finie). Plusieurs humains : pose automatique apres 2 s et passage de main.
func _check_boss_flip() -> void:
	_tag = "[boss-flip]"
	await _teardown()
	CardDB._rng.seed = 123
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = 123 # Match._ready l'a randomise : le tirage du boss doit etre reproductible
	gm.start_new_game(2, 1, ["base"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = false
	board.set_process(false) # l'IA ne joue pas pendant ce test
	# Mesurer la rotation à vitesse réelle pour ne pas sauter de crans sous charge.
	Engine.time_scale = 1.0
	board.setup(gm, func(): quit_calls += 1)
	await _wait(0.1)
	var bc: Array = board._boss_cards.duplicate()
	var want: String = board._boss_pick_id
	var back_tex: Texture2D = load(CardDB.card_image("", "back-boss"))
	_check(not board._boss_ready and bc.size() >= 8 and not board._confirm_btn.visible, "sequence : la rotation ne doit pas etre finie au depart")
	_check(bc.all(func(c): return (c as CardUI).texture_rect.texture != back_tex), "sequence : les cartes sont d'abord face visible (attente de 0,5 s)")
	await _wait(1.2) # 0,5 s + retournement de 0,5 s ; minuteur et tweens ne progressent pas du meme pas sous charge : on attend l'etat (rotation pas finie) au lieu de se fier au seul minuteur
	for _k in 200:
		if board._boss_ready or bc.all(func(c): return (c as CardUI).texture_rect.texture == back_tex):
			break
		await get_tree().process_frame
	_check(not board._boss_ready and bc.all(func(c): return (c as CardUI).texture_rect.texture == back_tex), "sequence : toutes les cartes doivent etre face cachee pendant la rotation")
	var sels := {}
	var frames := 0
	# Une lecture par image : un minuteur de 0,1 s (a l'echelle de temps x6) tombe sur ~1 image sur 6 ou 12, et au pic de la rotation (10-19 crans/s) il saute des cartes
	# selon la charge de la machine (« la rotation n'a parcouru que 7 cartes », intermittent) ; la rotation, elle, passe par toutes les cartes.
	while not board._boss_ready and frames < 3000:
		sels[board._boss_sel] = true
		board._confirm_btn.pressed.emit() # un appui pendant la rotation ne fait rien
		await get_tree().process_frame
		frames += 1
	_check(board._boss_ready, "sequence : la rotation ne s'est jamais arretee")
	Engine.time_scale = ANIM_TIME_SCALE
	_check(sels.size() >= 8, "sequence : la rotation n'a parcouru que %d cartes" % sels.size())
	_check(gm.G["players"][0].get("boss") == null, "sequence : un appui pendant la rotation a valide le boss")
	await _wait(0.4)
	for _k in 200: # idem : le retournement de la carte du boss est un tween, le minuteur de 0,4 s peut finir avant lui sous charge
		if (bc[board._boss_sel] as CardUI).texture_rect.texture != back_tex:
			break
		await get_tree().process_frame
	_check(str((bc[board._boss_sel] as CardUI).card_dict.get("id", "")) == want and (bc[board._boss_sel] as CardUI).texture_rect.texture != back_tex, "sequence : arret sur le boss tire, face visible (sel %d, id %s, voulu %s, face cachee %s, scale %s)" % [board._boss_sel, str((bc[board._boss_sel] as CardUI).card_dict.get("id", "")), want, (bc[board._boss_sel] as CardUI).texture_rect.texture == back_tex, str((bc[board._boss_sel] as CardUI).scale)])
	_check(bc.filter(func(c): return (c as CardUI).texture_rect.texture == back_tex).size() == bc.size() - 1, "sequence : les autres cartes restent face cachee (%d face cachee sur %d)" % [bc.filter(func(c): return (c as CardUI).texture_rect.texture == back_tex).size(), bc.size()])
	_check(board._confirm_btn.visible and board._carousel_text.text.contains(str((bc[board._boss_sel] as CardUI).card_dict.get("name", "")).to_upper()), "sequence : bouton et nom du boss attendus apres l'arret")
	# I-06 : le seul LongTouchBehavior de l'APK (CardCarrouselEntity.cs:124) : 1,0 s sans AUCUN mouvement ouvre le detail de la carte (CardDetailEntity), tout mouvement l'annule
	var sel_c := bc[board._boss_sel] as CardUI
	var cpos := sel_c.get_global_rect().get_center()
	await _mouse(cpos, true, false)
	await _wait(1.2)
	_check(board._boss_detail != null and is_instance_valid(board._boss_detail), "carrousel du boss : 1,0 s d'appui n'ouvre pas le detail de la carte")
	await _mouse(cpos, false, false)
	_check(board._boss_detail != null and board._boss_ready, "carrousel du boss : le relachement apres l'appui long ne doit ni fermer le detail ni valider le boss")
	await _click_at(Vector2(100, 900)) # un appui n'importe ou ferme le detail (CardDetailEntity : TouchTap -> GoBack)
	await _wait(0.4)
	_check(board._boss_detail == null, "carrousel du boss : le detail ne se ferme pas au tap")
	await _mouse(cpos, true, false)
	await _wait(0.5)
	await _mouse(cpos + Vector2(1, 0), false, true, MOUSE_BUTTON_MASK_LEFT) # 1 px suffit : aucune tolerance, tout TouchMoved remet le compte a zero
	await _wait(0.8)
	_check(board._boss_detail == null, "carrousel du boss : un mouvement de 1 px doit annuler l'appui long")
	await _mouse(cpos + Vector2(1, 0), false, false)
	_cov("boss_long_touch")
	board._confirm_btn.pressed.emit()
	board._confirm_btn.pressed.emit() # un 2e appui ne fait rien
	await get_tree().process_frame
	var boss = gm.G["players"][0].get("boss")
	_check(boss != null and str((boss as Dictionary).get("id", "")) == want, "sequence : le boss tire n'a pas ete valide (boss=%s)" % str(boss))
	# E1 : les 7 cartes d'ouverture vont droit dans le selecteur (pas de pioche animee), la distribution ne joue qu'apres CONTINUE, sur les 5 gardees
	for _k in 40: # le siege de l'IA pose son boss puis la main d'ouverture est donnee (board._process est coupe : on le fait avancer)
		if str(gm.G.get("phase", "")) != "boss":
			break
		board._process(0.2)
		await _wait(0.1)
	await get_tree().process_frame
	_check(board._is_opening_discard_for_me() and board._deal_pending and get_tree().get_nodes_in_group("drawn_card").is_empty(), "ouverture : la distribution ne doit pas jouer avant la defausse de 2 cartes (defausse %s, attente %s, %d en vol, phase %s)" % [board._is_opening_discard_for_me(), board._deal_pending, get_tree().get_nodes_in_group("drawn_card").size(), str(gm.G.get("phase"))])
	board.discard_pick = [0, 1]
	board._on_discard_confirm()
	await get_tree().process_frame
	_check(get_tree().get_nodes_in_group("drawn_card").size() == 5 and not board._deal_pending, "ouverture : apres CONTINUE les 5 cartes gardees doivent etre distribuees (%d en vol)" % get_tree().get_nodes_in_group("drawn_card").size())
	await _wait(0.3)
	_check(not board.btn_pass.visible, "ouverture : PASS TURN ne doit pas etre affiche pendant la distribution")
	_cov("opening_deal_after_discard")
	# E6 : l'IA construit sa 1re salle apres le rafraichissement de la main du joueur (DoNextStepAndRefresh : CreateRefreshHandTask puis DoPlayerActions) : pas a l'ecran tant que les cartes volent
	var foe_room := func() -> bool: return board._foe_slots.any(func(sl): return not ((sl as Control).get_child(0) as Control).visible)
	_check(not (gm.G["players"][1]["dungeon"] as Array).is_empty(), "ouverture : l'IA a deja pose sa 1re salle dans le moteur (precondition)")
	_check(board._flow_busy() and not foe_room.call(), "ouverture : la salle de l'IA ne doit pas apparaitre pendant la distribution")
	for _k in 600:
		if not board._flow_busy():
			break
		await _wait(0.05)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not board._flow_busy() and foe_room.call(), "ouverture : la salle de l'IA doit apparaitre une fois la distribution finie")
	_cov("ai_room_after_deal")
	# E4 / E5 : DONE du tour 1 (Setup_c) : plaque masquee, les premieres salles se retournent avant la pioche ; puis la plaque BUILD revient et la pioche part (BeginningOfTurn)
	Engine.time_scale = 1.0 # les durees de l'APK sont mesurees en temps reel
	var t_end := Time.get_ticks_msec() + 20000
	var m_open: int = AudioManager.rec.size()
	var t_open := Time.get_ticks_msec()
	var tg := 0.0 # temps de jeu ecoule depuis le DONE (somme des delta d'image, comme les tweens du board)
	while str(gm.G["phase"]) == "setup" and Time.get_ticks_msec() < t_end:
		m_open = AudioManager.rec.size()
		t_open = Time.get_ticks_msec()
		tg = 0.0
		_act_simple()
		await get_tree().process_frame
		tg += get_process_delta_time()
	await get_tree().process_frame
	tg += get_process_delta_time()
	await get_tree().process_frame
	tg += get_process_delta_time()
	if _check(str(gm.G["phase"]) == "build", "ouverture : la phase de construction n'a pas commence (phase %s)" % str(gm.G["phase"])):
		# borne BASSE : le retournement d'ouverture ne part pas avant le fondu de DONE puis l'attente (APK filme le 2026-11-12, f03)
		# temps de jeu (somme des delta d'image), comme les tweens du board : en horloge murale une image lente sous charge decale la mesure (le tween credite le delta de l'image du DONE)
		var t_flip := -1.0
		while tg < 8.0:
			if AudioManager.rec.slice(m_open).has("sfx:ui_card_slide_up"):
				t_flip = tg
				break
			await get_tree().process_frame
			tg += get_process_delta_time()
		_check(t_flip >= board.DONE_FADE_S + board.OPENING_WAIT_S - 0.1 and t_flip <= board.DONE_FADE_S + board.OPENING_WAIT_S + 0.5, "ouverture : le retournement part a %.2f s apres le DONE au lieu de %.2f s" % [t_flip, board.DONE_FADE_S + board.OPENING_WAIT_S])
		_cov("opening_wait_low")
		await _wait(0.6 - float(Time.get_ticks_msec() - t_open) / 1000.0)
		_check(board.phase_banner.texture == null, "ouverture : aucune plaque pendant la revelation du tour 1 (Setup_c)")
		_check(board._deal_hold and get_tree().get_nodes_in_group("drawn_card").is_empty(), "ouverture : la pioche attend la fin du retournement des salles")
		await _wait(0.7) # DONE 0,15 s + attente 0,15 s + retournement 0,8 s = 1,1 s depuis le DONE (APK filme le 2026-11-12)
		_check(board.phase_banner.texture != null and not board._deal_hold, "ouverture : la plaque BUILD revient apres le retournement")
		_check(get_tree().get_nodes_in_group("drawn_card").size() >= 1, "ouverture : la pioche du tour 1 part apres le retournement")
		_cov("opening_reveal_before_draw")
	# plusieurs humains : pas de bouton, la pose part seule apres 2 s
	await _teardown()
	CardDB._rng.seed = 321
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = 321 # Match._ready l'a randomise : le tirage du boss doit etre reproductible
	gm.start_new_game(2, 2, ["base"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = false
	board.set_process(false)
	Engine.time_scale = ANIM_TIME_SCALE
	board.setup(gm, func(): quit_calls += 1)
	await _wait(0.1)
	var t := 0.0
	while not board._boss_ready and t < 12.0:
		_check(not board._confirm_btn.visible, "hot-seat : PLAY BOSS MONSTER! visible")
		await _wait(0.1)
		t += 0.1
	var want1: String = board._boss_pick_id
	_check(board._boss_ready and not board._confirm_btn.visible and gm.G["players"][0].get("boss") == null, "hot-seat : arret sans bouton, boss pas encore pose")
	await _wait(1.5)
	_check(gm.G["players"][0].get("boss") == null, "hot-seat : la pose automatique est partie avant les 2 s")
	await _wait(1.0)
	var b0 = gm.G["players"][0].get("boss")
	_check(b0 != null and str((b0 as Dictionary).get("id", "")) == want1, "hot-seat : le boss tire n'a pas ete pose apres 2 s")
	_cov("boss_flip")

# ---------------------------------------------------------------------------------------------------------------------
# UI de l'APK : fenetres chronometrees, glisser-deposer, appui long, DONE / mise en garde, galerie, ecran de fin
# ---------------------------------------------------------------------------------------------------------------------

func _right_click(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_RIGHT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev, true)
	await get_tree().process_frame

## Barre verte de l'aventure (3 s, au-dessus du heros) et de la pile de sorts (6 s) : visible tant qu'un sort est jouable, pas de PASS TURN,
## cadre dore sur le sort jouable, le jeu continue (passe envoye) quand elle est vide. Etat construit a la main ; temps simule avec _process(dt).
## Etat d'aventure construit a la main : un heros dans ma premiere salle, Giant Size en main, l'IA n'a rien a jouer (la fenetre ne depend que
## du joueur). Renvoie l'index du sort dans la main (-1 si introuvable).
func _adventure_window_setup() -> int:
	await _new_game()
	board.set_process(false)
	board.win_time_scale = 1.0
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var foe: Dictionary = G["players"][1]
	(foe["hand"] as Array).clear() # l'IA n'a rien a jouer : la fenetre ne depend que du joueur
	(foe["dungeon"] as Array).clear()
	var room: Dictionary = {}
	for r in CardDB.rooms:
		if str((r as Dictionary).get("type", "")) == "monster" and not bool((r as Dictionary).get("advanced", false)):
			room = (r as Dictionary).duplicate(true)
			break
	room["faceDown"] = false
	(me["dungeon"] as Array).push_front([room])
	var hero: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
	(me["entrance"] as Array).clear()
	(me["entrance"] as Array).append(hero)
	G["phase"] = "adventure"
	G.erase("buildWindow")
	G["adventure"] = {"playerId": 0, "hero": hero, "roomIndex": 0, "hp": 12, "pause": "post-damage"}
	G["adventurePausePassed"] = {"1": true, 1: true} # l'IA a deja passe : la fenetre n'attend que le joueur
	G["activePlayer"] = 0
	var gi := _take_spell("BMA047") # Giant Size : +3 degats a une salle de monstres (cibles : la salle posee)
	board.refresh()
	await get_tree().process_frame
	return gi

## Barre de 3 s aussi avant l'entree d'un heros dans le donjon d'un siege IA (APK : CreateWaitAndMoveHeroToNextSlotTask) : l'IA attend, puis le heros entre.
func _check_ai_entry_window() -> void:
	_tag = "[ai-entry-window]"
	if not _check(await _adventure_window_setup() >= 0, "fenetre d'entree IA : Giant Size introuvable"):
		return
	var G: Dictionary = gm.G
	var foe: Dictionary = G["players"][1]
	(foe["entrance"] as Array).append(((G["players"][0] as Dictionary)["entrance"] as Array).pop_back())
	G["adventure"] = {}
	G["adventurePausePassed"] = {}
	G["activePlayer"] = 1
	board.refresh()
	board._process(1.0)
	board._process(1.0)
	_check(board._win_bar.visible and G["adventure"].is_empty() and absf(board._win_bar.frac - (1.0 - 2.0 / 3.0)) < 0.08, "fenetre d'entree IA : barre absente ou IA deja avancee (frac %.2f)" % board._win_bar.frac)
	board._process(1.0)
	board._process(0.5)
	_check((foe["entrance"] as Array).is_empty() and not board._win_bar.visible, "fenetre d'entree IA : le heros n'est pas entre a la fin de la barre")
	_cov("window_ai_entry")

## Tous les humains elimines : la barre de 3 s precede quand meme l'entree puis chaque pas des heros de l'IA (GamePlayBaseScene.cs:924-951).
func _check_ai_window_after_death() -> void:
	_tag = "[ai-window-dead]"
	if not _check(await _adventure_window_setup() >= 0, "barre IA apres ma mort : Giant Size introuvable"):
		return
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var foe: Dictionary = G["players"][1]
	me["eliminated"] = true
	me["manuallyKilled"] = true
	(foe["entrance"] as Array).append((me["entrance"] as Array).pop_back())
	G["adventure"] = {}
	G["adventurePausePassed"] = {}
	G["activePlayer"] = 1
	board.refresh()
	board._process(1.0)
	board._process(1.0)
	_check(board._win_bar.visible and G["adventure"].is_empty() and absf(board._win_bar.frac - (1.0 - 2.0 / 3.0)) < 0.08, "barre IA apres ma mort : barre d'entree absente ou IA deja avancee (frac %.2f)" % board._win_bar.frac)
	board._process(1.0)
	board._process(0.5)
	_check((foe["entrance"] as Array).is_empty() and not board._win_bar.visible, "barre IA apres ma mort : le heros n'est pas entre a la fin de la barre")
	_cov("window_ai_after_death")

## Barre de 3 s apres ma mort, pause post-damage : un heros de l'IA est en pause dans une salle, la barre dure 3 s puis le pas avance.
func _check_ai_window_post_damage() -> void:
	_tag = "[ai-window-damage]"
	if not _check(await _adventure_window_setup() >= 0, "barre IA post-damage : Giant Size introuvable"):
		return
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var foe: Dictionary = G["players"][1]
	me["eliminated"] = true
	me["manuallyKilled"] = true
	var room: Dictionary = (BossEngine.active_room((me["dungeon"] as Array)[0]) as Dictionary).duplicate(true)
	room["faceDown"] = false
	(foe["dungeon"] as Array).push_front([room])
	var hero: Dictionary = (me["entrance"] as Array).pop_back()
	G["adventure"] = {"playerId": 1, "hero": hero, "roomIndex": 0, "hp": 12, "pause": "post-damage"}
	G["adventurePausePassed"] = {}
	G["activePlayer"] = 1
	board.refresh()
	board._process(1.0)
	board._process(1.0)
	_check(board._win_bar.visible and str(G["adventure"].get("pause")) == "post-damage" and absf(board._win_bar.frac - (1.0 - 2.0 / 3.0)) < 0.08, "barre IA post-damage : barre absente ou pas deja avance a 2 s (frac %.2f, pause %s)" % [board._win_bar.frac, str(G["adventure"].get("pause"))])
	board._process(1.0)
	board._process(0.2)
	board._process(0.2)
	_check(not board._win_bar.visible and str(G["adventure"].get("pause")) != "post-damage", "barre IA post-damage : le pas n'avance pas apres 3 s (pause %s)" % str(G["adventure"].get("pause")))
	_cov("window_ai_post_damage")

## Attend l'arrivee de `want` dans AudioManager.rec apres l'indice m ; rend les secondes ecoulees depuis t0 (ms), -1 si absent.
func _rec_at(m: int, want: String, t0: int) -> float:
	while Time.get_ticks_msec() - t0 < 8000:
		if AudioManager.rec.slice(m).has(want):
			return float(Time.get_ticks_msec() - t0) / 1000.0
		await get_tree().process_frame
	return -1.0

## Coup au boss hors ecran : attaque au contact, puis voix hurt apres le fondu.
func _check_hidden_hurt() -> void:
	for spd in [0.5, 1.0, 1.5]:
		_tag = "[hidden-hurt x%.1f]" % spd
		await _new_game()
		Engine.time_scale = 1.0
		board.set_process(false)
		board.skip_animations = false
		board._speed = spd
		var G: Dictionary = gm.G
		var boss_id: String = str(((G["players"][0] as Dictionary)["boss"] as Dictionary).get("id", ""))
		var m: int = AudioManager.rec.size()
		var t0 := Time.get_ticks_msec()
		board._hidden_crossing_sounds({"pid": 0, "killed": false})
		var tm: float = await _rec_at(m, "sfx:char_hero_move", t0)
		var ta: float = await _rec_at(m, "sfx:char_hero_attack", t0)
		var th: float = await _rec_at(m, "sfx:" + AudioManager.boss_voice(boss_id, "hurt"), t0)
		_check(tm >= 0.0 and ta >= 0.0 and absf((ta - tm) - 0.5 * spd) < 0.15, "donjon cache : attaque %.2f s apres le deplacement au lieu de %.2f s" % [ta - tm, 0.5 * spd])
		_check(ta >= 0.0 and th >= 0.0 and absf((th - ta) - 0.5 * spd) < 0.15, "donjon cache : hurt %.2f s apres l'attaque au lieu de %.2f s" % [th - ta, 0.5 * spd])
		_cov("hidden_hurt_x%.1f" % spd)
	board._speed = board._speed_factor()

## Ecran de fin, derniere traversee dans un donjon hors ecran (3 et 4 joueurs) : horodatage pose au depart, valeurs de n (pas restants) et k (changements de donjon affiche) a deux configurations.
func _check_gameover_hidden() -> void:
	# n : 1 + 2 x vivants apres lui + 2 (+ 1 si les humains ne sont pas tous morts) ; k : donjons affiches successivement differents (FOE_SWAP_S chacun) ; q : heros encore en file (QUEUE_SHIFT_S chacun)
	var cfgs := [{"n_players": 3, "order": [0, 1, 2], "pid": 2, "foe": 1, "out": true, "steps": 3, "swaps": 0, "queued": 1}, {"n_players": 4, "order": [3, 1, 2, 0], "pid": 3, "foe": 2, "out": false, "steps": 10, "swaps": 2, "queued": 0}]
	for cfg in cfgs:
		_tag = "[gameover-hidden %dj]" % int(cfg["n_players"])
		await _new_game(int(cfg["n_players"]))
		Engine.time_scale = 1.0
		board.set_process(false)
		board.skip_animations = false
		board._speed = 1.0
		var G: Dictionary = gm.G
		var pid := int(cfg["pid"])
		G["buildOrder"] = cfg["order"]
		G["phase"] = "adventure"
		_reveal_all(G)
		if bool(cfg["out"]):
			for q in [0, pid]:
				(G["players"][q] as Dictionary)["eliminated"] = true
				(G["players"][q] as Dictionary)["manuallyKilled"] = true
		board.refresh()
		await _wait(0.3)
		if not _check(pid != board.view_pid and pid != board.foe_pid and board.foe_pid == int(cfg["foe"]), "donjon cache : pid %d doit etre hors ecran (vue %d, adversaire %d)" % [pid, board.view_pid, board.foe_pid]):
			continue
		var want: float = board._speed + (board.TOMBSTONE_S + board.BOSS_DEATH_VOICE_S if bool(cfg["out"]) else 0.0) + board.HERO_CARD_FADE_S + int(cfg["queued"]) * board.QUEUE_SHIFT_S + float(cfg["steps"]) * board.APK_STEP_S + float(cfg["swaps"]) * board.FOE_SWAP_S
		G["gameOver"] = {"winner": 0 if not bool(cfg["out"]) else pid, "reason": "souls" if not bool(cfg["out"]) else "wounds"}
		G["phase"] = "end"
		board._hidden_crossing_sounds({"pid": pid, "killed": false, "queued": int(cfg["queued"])})
		var got: float = board._over_wait.time_left if board._over_wait != null else -1.0
		_check(absf(got - want) < 0.15, "donjon cache %dj : horodatage de l'ecran de fin a %.2f s au lieu de %.2f s (n = %d, k = %d)" % [int(cfg["n_players"]), got, want, int(cfg["steps"]), int(cfg["swaps"])])
		board.refresh()
		_check(board._gameover == null, "donjon cache %dj : l'ecran de fin ne doit pas apparaitre avant le delai" % int(cfg["n_players"]))
		if want < 4.0: # config courte : on attend vraiment l'apparition
			await _wait(want - 0.5)
			_check(board._gameover == null, "donjon cache %dj : l'ecran de fin apparait avant %.2f s" % [int(cfg["n_players"]), want])
			await _wait(1.0)
			_check(board._gameover != null, "donjon cache %dj : l'ecran de fin n'est pas apparu apres %.2f s" % [int(cfg["n_players"]), want])
		_cov("gameover_hidden_%dj" % int(cfg["n_players"]))
	board._speed = board._speed_factor()

## Plusieurs IA posent apres mon DONE (3 et 4 joueurs) : chaque salle posee en retard a son propre depart de fondu, espace de LATE_BUILD_WAIT_S + LATE_BUILD_FADE_S (+ FOE_SWAP_S si le donjon affiche change),
## et le retournement ne commence qu'DONE_IDLE_S apres le dernier fondu.
func _check_late_fades() -> void:
	for n in [3, 4]:
		_tag = "[late-fades %dj]" % n
		var found := false
		for sd in range(424264, 424284):
			await _new_game(n, sd)
			if (gm.G.get("buildOrder", []) as Array)[0] != 0:
				continue
			Engine.time_scale = 1.0
			board.set_process(false)
			board.skip_animations = false
			board._speed = 1.0
			for q in gm.G["players"]:
				var p: Dictionary = gm.G["players"][q]
				p["hand"] = (p["hand"] as Array).filter(func(c): return bool((c as Dictionary).get("isRoom", false)))
			board.refresh()
			var bi := -1
			for i in ((gm.G["players"][0] as Dictionary)["hand"] as Array).size():
				if gm.can_build_room_at(0, i, ((gm.G["players"][0] as Dictionary)["dungeon"] as Array).size()):
					bi = i
					break
			if bi < 0 or not _drag_card(bi, _room_drop_pos(bi)): # DONE n'est offert qu'apres ma pose
				continue
			board._on_pass_pressed() # DONE!
			var ats: Array = []
			for v in board._late_at.values():
				if not ats.any(func(a): return absf(float(a) - float(v)) < 0.001):
					ats.append(float(v))
			if ats.size() < 2:
				continue
			ats.sort()
			found = true
			var base: float = board.DONE_FADE_S + board.LATE_BUILD_WAIT_S
			var ok := absf(float(ats[0]) - base) < 0.001 or absf(float(ats[0]) - base - board.FOE_SWAP_S) < 0.001 or absf(float(ats[0]) - base - 2.0 * board.FOE_SWAP_S) < 0.001
			_check(ok, "fondus tardifs %dj : 1er fondu a %.2f s, attendu %.2f s (+ k x %.1f)" % [n, ats[0], base, board.FOE_SWAP_S])
			var step: float = board.LATE_BUILD_WAIT_S + board.LATE_BUILD_FADE_S
			for i in range(1, ats.size()):
				var d: float = float(ats[i]) - float(ats[i - 1]) - step
				_check(absf(d) < 0.001 or absf(d - board.FOE_SWAP_S) < 0.001 or absf(d - 2.0 * board.FOE_SWAP_S) < 0.001, "fondus tardifs %dj : ecart %.2f s entre deux fondus, attendu %.2f s (+ k x %.1f)" % [n, float(ats[i]) - float(ats[i - 1]), step, board.FOE_SWAP_S])
			_check(absf(board._reveal_wait - (float(ats[ats.size() - 1]) + board.LATE_BUILD_FADE_S + board.DONE_IDLE_S)) < 0.001, "fondus tardifs %dj : retournement a %.2f s, attendu %.2f s (fin du dernier fondu + DONE_IDLE_S)" % [n, board._reveal_wait, float(ats[ats.size() - 1]) + board.LATE_BUILD_FADE_S + board.DONE_IDLE_S])
			_cov("late_fades_%dj" % n)
			break
		_check(found, "fondus tardifs %dj : aucune graine ou 2 IA posent apres mon DONE" % n)

## Fin de partie : l'APK deroule les pas restants avant l'ecran de fin = tombe 0,5 (boss mort) + sortie des cartes de la file (0,3 s, + 0,5 s par heros encore en file) + n pas de APK_STEP_S.
## Trois fins filmees (temps de jeu, somme des delta) : g2_t9 defaite 4,333 s du coup au bandeau ; h3 victoire 4,112 s du coup (flash) au bandeau, un 2e heros en file ;
## h1 heros de l'IA mort apres ma mort 3,733 s du debut du fondu du coeur au bandeau (docs/reference/apk_film_2026-11-12, apk_film_2026-11-14). Plus « ames » (non filme : formule).
## Le heros disparait au contact, sans fondu (g2_t1, g2_t9 ; h3 montre un fondu de 0,5 s, non retenu : une seule mesure).
func _check_gameover_delay(spd := 1.0) -> void: # spd : le delai de l'ecran de fin est hors vitesse, la traversee vers le boss dure 0,5 x vitesse
	var cases := [
		{"name": "death", "pid": 0, "killed": false, "out": [0], "winner": 1, "queued": 0, "steps": 5, "tomb": true, "film": 4.333, "from_hit": true},
		{"name": "victory", "pid": 1, "killed": false, "out": [1], "winner": 0, "queued": 1, "steps": 4, "tomb": true, "film": 4.112, "from_hit": true},
		{"name": "ai_after", "pid": 1, "killed": true, "out": [0], "winner": 1, "queued": 0, "steps": 3, "tomb": false, "film": 3.733, "from_hit": false},
		{"name": "souls", "pid": 0, "killed": false, "out": [], "winner": 0, "queued": 0, "steps": 6, "tomb": false, "film": -1.0, "from_hit": true},
	]
	for c in cases:
		_tag = "[gameover-delay %s]" % c["name"] if spd == 1.0 else "[gameover-delay %s x%.1f]" % [c["name"], spd]
		await _new_game()
		Engine.time_scale = 1.0
		board.set_process(false)
		board.skip_animations = false
		board._speed = spd
		var G: Dictionary = gm.G
		var pid := int(c["pid"])
		var pl: Dictionary = G["players"][pid]
		G["buildOrder"] = [0, 1] # comme l'APK filme : mon donjon d'abord (XP decroissant), celui de l'IA ensuite
		G["phase"] = "adventure" # (en phase d'aventure aucun ecran de fin avant la traversee)
		for q in G["players"]:
			for st in (G["players"][q]["dungeon"] as Array):
				(BossEngine.active_room(st) as Dictionary)["faceDown"] = false
			(G["players"][q]["entrance"] as Array).clear()
		G.erase("adventure")
		for q in c["out"]:
			(G["players"][q] as Dictionary)["eliminated"] = true
			(G["players"][q] as Dictionary)["manuallyKilled"] = true
		board.refresh()
		await _wait(0.3)
		var boss_id: String = str(((pl["boss"] as Dictionary) if pl["boss"] != null else {}).get("id", ""))
		var m: int = AudioManager.rec.size()
		board._hero_pawn = null
		board._play_hero_crossing_animation({"pid": pid, "hero": (CardDB.heroes[0] as Dictionary).duplicate(true), "initialHp": 4, "killed": bool(c["killed"]), "deathIndex": -1, "path": [], "queued": int(c["queued"])})
		G["phase"] = "end"
		G["gameOver"] = {"winner": int(c["winner"]), "reason": "souls" if c["name"] == "souls" else "wounds"}
		var hurt := "sfx:" + AudioManager.boss_voice(boss_id, "hurt")
		var tg := 0.0 # temps de jeu depuis le depart de la traversee
		var t_hit := -1.0
		var t_end := -1.0
		var t_over := -1.0
		while tg < 12.0:
			await get_tree().process_frame
			tg += get_process_delta_time()
			if t_hit < 0.0 and AudioManager.rec.slice(m).has(hurt):
				t_hit = tg
			if t_end < 0.0 and not board._animating_hero:
				t_end = tg
				_check(board._gameover == null, "l'ecran de fin ne doit pas apparaitre des la fin de la traversee")
			if board._gameover != null:
				t_over = tg
				break
		if not bool(c["killed"]):
			var hit_after: float = spd # deplacement 0,5 x vitesse, puis fondu 0,5 x vitesse (HeroCrossingBehavior.cs:106-118)
			_check(t_hit >= 0.0 and absf(t_hit - hit_after) < 0.1, "coup au boss : la voix hurt part a %.2f s au lieu de %.2f s, apres le fondu du heros" % [t_hit, hit_after])
		var want: float = (board.TOMBSTONE_S if bool(c["tomb"]) else 0.0) + board.HERO_CARD_FADE_S + int(c["queued"]) * board.QUEUE_SHIFT_S + int(c["steps"]) * board.APK_STEP_S
		_check(t_end >= 0.0 and t_over >= 0.0 and absf((t_over - t_end) - want) < 0.1, "bandeau %.2f s apres la fin de la traversee au lieu de %.2f s" % [t_over - t_end, want])
		if spd == 1.0 and float(c["film"]) > 0.0: # APK filme : +-0,1 s, plus une image de mesure
			var got: float = t_over - (t_hit if bool(c["from_hit"]) else 0.0)
			_check(t_over >= 0.0 and absf(got - float(c["film"])) < 0.12, "bandeau a %.2f s %s au lieu de %.2f s (film)" % [got, "du coup" if bool(c["from_hit"]) else "du fondu du coeur", float(c["film"])])
			print("UISMOKE %s film %.3f s, portage %.3f s" % [_tag, float(c["film"]), got])
		_cov("gameover_delay_%s%s" % [c["name"], "" if spd == 1.0 else "_x%.1f" % spd])
	board._speed = board._speed_factor()

## HeroCrossingBehavior.cs:91-118 et films h1/h3 : fondu pendant la chute ou apres l'arrivee sur le boss.
func _check_hero_crossing_fades() -> void:
	for spd in [0.5, 1.0, 1.5]:
		await _check_hero_crossing_fade(float(spd), true)
		await _check_hero_crossing_fade(float(spd), false)

func _check_hero_crossing_fade(spd: float, killed: bool) -> void:
	_tag = "[hero-crossing-fade]"
	await _new_game()
	Engine.time_scale = 1.0
	board.set_process(false)
	board.skip_animations = false
	board._speed = spd
	board._hero_pawn = null
	var layer: Node = board.hero_crossing_layer
	var pid: int = board.foe_pid if killed else board.view_pid
	board._play_hero_crossing_animation({"pid": pid, "hero": (CardDB.heroes[0] as Dictionary).duplicate(true), "initialHp": 4, "killed": killed, "deathIndex": -1, "path": []})
	var pawn := layer.get_child(layer.get_child_count() - 1) as Control
	var now := 0.0
	var fade_at := -1.0
	while now < 6.0 and board._animating_hero:
		await get_tree().process_frame
		now += get_process_delta_time()
		if fade_at < 0.0 and is_instance_valid(pawn) and pawn.modulate.a > 0.001 and pawn.modulate.a < 0.999:
			fade_at = now
	var expected_fade := 0.5 * spd + (0.5 if killed else 0.0)
	var expected_end := expected_fade + (0.7 if killed else 0.5) * spd
	_check(fade_at >= 0.0 and absf(fade_at - expected_fade) < 0.12, "heros (mort=%s x%.1f) : debut du fondu %.2f s au lieu de %.2f s" % [str(killed), spd, fade_at, expected_fade])
	_check(absf(now - expected_end) < 0.12, "heros (mort=%s x%.1f) : fin a %.2f s au lieu de %.2f s" % [str(killed), spd, now, expected_end])
	_cov("hero_crossing_fade")
	board._speed = board._speed_factor()

## Salle posee sur une autre : la carte se retourne face cachee en 0,5 s et l'ancienne salle reste visible derriere elle (g3_c 16,75-17,19 ; DungeonSlot.add_under_cards).
func _check_flip_over_old() -> void:
	_tag = "[flip-over-old]"
	await _new_game()
	board.skip_animations = true
	var rooms: Array = CardDB.rooms.filter(func(r): return not bool(r.get("advanced", r.get("isAdvanced", false))))
	var old_r: Dictionary = (rooms[0] as Dictionary).duplicate(true)
	var new_r: Dictionary = (rooms[1] as Dictionary).duplicate(true)
	old_r["faceDown"] = false
	new_r["faceDown"] = true
	(gm.G["players"][0] as Dictionary)["dungeon"] = [[old_r, new_r]]
	board.refresh()
	await get_tree().process_frame
	var slot: DungeonSlot = null
	for sl in board._dungeon_slots:
		if (sl as DungeonSlot).current_stack.size() == 2:
			slot = sl
	if not _check(slot != null, "retournement : aucun emplacement avec une pile de 2 salles"):
		return
	var holder := slot.card_container.get_child(0) as Control
	var top := holder.get_child(0) as CardUI
	slot._flip_down(top, new_r, holder)
	await _wait(0.25) # mi-retournement : la face visible vient de se fermer
	var under := slot.get_children().filter(func(c): return c is CardUI and c.is_in_group("under_card") and not c.is_queued_for_deletion()) # (l'ombre de la salle en attente est aussi du groupe)
	_check(under.size() == 1, "retournement : %d salles recouvertes dessinees (1 attendue)" % under.size())
	if not under.is_empty():
		var u := under[0] as CardUI
		_check(u.is_visible_in_tree() and u.modulate.a > 0.99 and str(u.card_dict.get("id", "")) == str(old_r.get("id", "")), "retournement : l'ancienne salle n'est pas visible sous la carte")
		_check(u.get_index() < slot.card_container.get_index(), "retournement : l'ancienne salle doit etre derriere la carte qui se retourne")
	_check(top.scale.x < 1.0, "retournement : la carte n'est pas en cours de retournement (echelle %.2f)" % top.scale.x)
	_cov("flip_over_old")

## Vitesses Slow (x1,5) et Fast (x0,5) : delais DONE -> plaque BAIT / 1er vol et ecran de fin identiques a Normal, vols et traversee proportionnels a la vitesse.
func _check_speeds() -> void:
	for spd in [1.5, 0.5]:
		await _check_done_to_bait(spd)
		await _check_gameover_delay(spd)

## Les animations (tweens du plateau, lambdas) peuvent s'executer apres la liberation du noeud vise, car refresh() reconstruit les salles et les pions :
## aucune ne doit produire d'erreur (« Lambda capture ... was freed », appel sur un objet libere). Le ErrLogger de la campagne les compte.
## B21 : le pion du heros entre a la moitie de l'echelle finale (0,39 contre 0,78) et son coeur suit (-150 x echelle du personnage).
func _check_pawn_scale() -> void:
	_tag = "[pawn]"
	if not is_instance_valid(board):
		await _new_game()
	var pawn: Control = board._create_hero_pawn((CardDB.heroes[0] as Dictionary).duplicate(true), 4)
	var heart := pawn.get_node("HeroHeart") as Control
	var y1 := heart.position.y
	board._pawn_scale(0.5, pawn)
	var spr := pawn.get_node_or_null("Sprite") as Control
	_check(absf((y1 - heart.position.y) - (board.HERO_HEART_DY * 0.5)) < 0.01 and (spr == null or is_equal_approx(spr.scale.x, 0.5)), "pion : coeur ou sprite mal mis a l'echelle 0,5 (%.2f)" % (y1 - heart.position.y))
	board._pawn_scale(1.0, pawn)
	_check(is_equal_approx(heart.position.y, y1), "pion : retour a l'echelle 1 incorrect")
	# M7 : la barre de temps est a (0 ; -350 x echelle du personnage) de celui-ci (GamePlayBaseScene.cs:215-218), soit 273 px au-dessus de son centre a l'echelle finale (frame APK : 427 pour un pion centre en 722)
	add_child(pawn)
	board._hero_pawn = pawn
	pawn.global_position = Vector2(600.0, 500.0)
	board._win_show(3.0, false)
	var dy: float = (pawn.global_position.y + board.HERO_CARD.y / 2.0 + board.HERO_SPRITE_DY) - (board._win_bar.global_position.y + board._win_bar.size.y / 2.0)
	_check(absf(dy - 273.0) < 1.0, "barre d'aventure : %.1f px au-dessus du personnage au lieu de 273 (M7)" % dy)
	board._hero_pawn = null
	board._win_hide()
	remove_child(pawn)
	pawn.free()
	# Chaque heros livre a un vrai pion (fichier de characters/heroes/, pas l'icone de classe) non vide : les anciens atlas mal decoupes donnaient des fragments ou du transparent
	for h in CardDB.heroes.filter(func(h): return CardDB.SHIPPED_SETS.has(str((h as Dictionary).get("set", "base")))):
		var tex: Texture2D = board._hero_sprite(h)
		var hid := str((h as Dictionary).get("id", ""))
		if not _check(tex != null and "/characters/heroes/" in tex.resource_path, "pion : %s n'a pas de personnage dans characters/heroes/" % hid):
			continue
		var img := tex.get_image()
		var cover := float(img.get_used_rect().get_area()) / float(img.get_width() * img.get_height())
		_check(cover >= 0.4, "pion : %s presque vide (%.0f %% de l'image)" % [hid, cover * 100.0])
	_cov("pawn_scale")

func _check_freed_targets() -> void:
	_tag = "[freed]"
	await _new_game()
	var gone := Control.new()
	add_child(gone)
	gone.free()
	board._show_floating_dmg(gone, 2)
	board._boss_hit(gone)
	board._shake_step(0.1, gone, 0.0)
	var slot = board._dungeon_slots[0] if not board._dungeon_slots.is_empty() else null
	if slot != null:
		var ghost := Control.new()
		var shadow := Control.new()
		slot.add_child(ghost)
		slot.add_child(shadow)
		DungeonSlot.fly_pending(gm, slot.player_id, slot.slot_index, [ghost, shadow])
		ghost.free() # le vol de P-C14 est en cours quand l'etat suivant reconstruit la salle
		shadow.free()
	await get_tree().create_timer(0.3).timeout
	_cov("freed_targets")

## Phase forcee a la main : les salles posees par les etapes d'avant seraient encore face cachees (diagnostic de BoardUI).
func _reveal_all(G: Dictionary) -> void:
	for q in G["players"]:
		for st in (G["players"][q] as Dictionary).get("dungeon", []):
			for rr in st:
				(rr as Dictionary)["faceDown"] = false

## Pile de sorts (SpellBattleEntity.cs:32 : barre de 6 s remise a zero a chaque carte ; GamePlayBaseScene.cs:210-213 : sa fin est le seul « pret » de l'humain, IA
## comprise : AIPlayerInteraction.cs:29-43 repond a l'instant). La carte reste donc affichee 6 s AVANT l'effet (GameBoard.NextStep resout la pile apres le dernier pret),
## que le sort vienne de l'IA ou de moi et que j'aie ou non de quoi repondre.
func _check_stack_hold() -> void:
	for who in 2:
		_tag = "[stack-hold %s]" % ["IA", "humain"][who]
		await _new_game()
		board.set_process(false)
		board.win_time_scale = 1.0
		var G: Dictionary = gm.G
		var me: Dictionary = G["players"][0]
		var foe: Dictionary = G["players"][1]
		me["hand"] = (me["hand"] as Array).filter(func(c): return bool((c as Dictionary).get("isRoom", false))) # rien a jouer en reponse
		var jp: Dictionary = {}
		for sp in CardDB.spells:
			if str((sp as Dictionary).get("id", "")) == "BMA048":
				jp = (sp as Dictionary).duplicate(true)
		jp["isSpell"] = true
		var caster := 1 - who
		(G["players"][caster]["hand"] as Array).append(jp)
		if who == 1:
			foe["hand"] = []
		var hi: int = (G["players"][caster]["hand"] as Array).size() - 1
		var mv = gm.legal_moves(caster).filter(func(m): return m["type"] == "playSpell" and int(m["args"][0]) == hi)
		if not _check(not mv.is_empty() and gm.apply_move(caster, mv[0]), "pile : Jeopardy injouable"):
			continue
		board.refresh()
		for i in 10:
			board._process(0.5)
		_check(not (G.get("stack", []) as Array).is_empty() and board._stack_ui != null and is_instance_valid(board._stack_ui), "pile : la carte n'est plus affichee a 5 s (APK : 6 s)")
		for i in 6:
			board._process(0.5)
		_check((G.get("stack", []) as Array).is_empty() and board._stack_ui == null, "pile : la carte est encore affichee a 8 s (effet jamais applique)")
		_cov("stack_hold")

## Le dernier pas de l'IA peut rendre la main sans jouer de coup ni emettre state_changed.
func _check_ai_refresh() -> void:
	_tag = "[ai-refresh]"
	await _new_game()
	board.set_process(false)
	_check(board.pass_shown(), "PASS attendu avant le pilotage")
	gm._ai_pending = true
	board.refresh()
	_check(not board.pass_shown(), "PASS actif pendant le pilotage")
	board._process(0.016)
	_check(not gm.ai_pending() and board.pass_shown(), "PASS absent apres le dernier pas IA sans coup")
	_cov("ai_refresh")

## Sort a plusieurs cibles : le choix s'ouvre AVANT l'entree dans la fenetre de sort, la barre de 6 s ne demarre qu'une fois le choix fait (GameBoard.cs:1317-1332, AbilityTransaction.cs:165-216,
## GamePlayBaseScene.cs:631-652 ; film g2_t6) ; une seule cible : pas de choix, barre au lacher. Soul Harvest (BMA052) avec 2 ames, puis avec 1.
func _check_spell_choice_then_bar() -> void:
	for souls_n in [3, 2, 1]:
		_tag = "[spell-choice %d ame%s]" % [souls_n, "s" if souls_n > 1 else ""]
		await _new_game()
		board.set_process(false)
		board.win_time_scale = 1.0
		var G: Dictionary = gm.G
		var me: Dictionary = G["players"][0]
		me["hand"] = (me["hand"] as Array).filter(func(c): return bool((c as Dictionary).get("isRoom", false)))
		me["souls"] = []
		for i in souls_n:
			(me["souls"] as Array).append({"souls": 1, "name": "Hero %d" % i, "class": "fighter", "faceDown": true, "hero": (CardDB.heroes[i] as Dictionary).duplicate(true)})
		(me["hand"] as Array).append(_spell_proto("BMA052"))
		var idx: int = (me["hand"] as Array).size() - 1
		var mvs := gm.legal_moves(0).filter(func(m): return m["type"] == "playSpell" and int(m["args"][0]) == idx)
		if not _check(idx >= 0 and mvs.size() == souls_n, "Soul Harvest : %d coups pour %d ames" % [mvs.size(), souls_n]):
			continue
		board.refresh()
		board.skip_animations = souls_n == 1
		_check(_drag_card(idx, Vector2(960, 420)), "glisser de Soul Harvest impossible")
		await get_tree().process_frame
		var st: Array = G.get("stack", [])
		if souls_n > 1:
			_check(board._popup_kind == "target" and board._popup != null, "choix de cible non ouvert au lacher (popup '%s')" % board._popup_kind)
			var band := board._popup.get_node_or_null("Band") as Control
			var cards: Array = board._popup.get_children().filter(func(c): return c is CardUI)
			if not _check(band != null and cards.size() == souls_n, "Soul Harvest doit proposer chaque ame"):
				continue
			_check(cards[0].card_dict.get("id") == CardDB.heroes[0].get("id") and cards[1].card_dict.get("id") == CardDB.heroes[1].get("id"), "Soul Harvest montre les mauvaises cartes")
			_check(band.scale.y < 1.0 and not cards[0].visible and not cards[1].visible, "le bandeau doit s'ouvrir avant l'arrivee des cibles")
			_check(board._popup.has_node("SpellPreview"), "Soul Harvest absent pendant le ciblage")
			_check(not board._fan_cards.any(func(c): return c.hand_index == idx and c.visible), "Soul Harvest affiche en double")
			await _wait(0.65)
			_check(is_zero_approx(band.scale.y), "Soul Harvest : bandeau avant le delai du film g2_t6")
			await _wait(0.45)
			_check(band.scale.y > 0.0, "Soul Harvest : ouverture tardive du bandeau")
			_check(not cards[0].visible and not cards[1].visible, "les cibles apparaissent pendant l'ouverture du bandeau")
			var confirm := board._popup.get_node("CardsContinue") as Button
			_check(confirm.disabled, "le bouton du selecteur est actif avant l'arrivee des cibles")
			await _wait(0.9)
			_check(cards.all(func(c): return c.visible) and is_equal_approx(band.scale.y, 1.0), "les cibles n'ont pas rejoint le bandeau")
			board._process(0.5)
			_check(st.is_empty() and not board._win_bar_on and not board._win_bar.visible, "choix ouvert : la pile doit etre vide et la barre absente (pile %d, barre %s)" % [st.size(), board._win_bar_on])
			for i in 14: # 7 s de choix ouvert : rien ne demarre
				board._process(0.5)
			_check((G.get("stack", []) as Array).is_empty() and not board._win_bar_on, "choix ouvert 7 s : la pile ou la barre est apparue")
			var target: Vector2 = (cards[0] as Control).get_global_rect().get_center() - Vector2(95, 0)
			await _mouse(target, true, false)
			await _mouse(target, false, false)
			_check(confirm.text == "CONTINUE" and (G.get("stack", []) as Array).is_empty(), "selection de cible non confirmee ou sort deja en pile")
			var confirm_at := confirm.get_global_rect().get_center()
			await _mouse(confirm_at, true, false)
			await _mouse(confirm_at, false, false)
			# _process est pilote manuellement. La duree reelle des clics Web
			# precede la confirmation et ne fait pas partie des 6 s simulees.
			board._last_process_us = 0
			board._process(0.0)
		else:
			_check(board._popup_kind == "" and board._tgt.is_empty(), "une seule cible : aucun choix attendu (popup '%s')" % board._popup_kind)
			board._process(0.0)
		st = G.get("stack", [])
		_check(st.size() == 1 and str((st[0] as Dictionary)["card"]["id"]) == "BMA052" and board._win_bar_on and board._win_bar.visible, "apres le choix : le sort doit etre sur la pile avec la barre visible (pile %d, barre %s)" % [st.size(), board._win_bar_on])
		for i in 11: # 5,5 s : le sort n'est pas resolu (borne basse de WINDOW_STACK = 6 s)
			board._process(0.5)
		_check(not (G.get("stack", []) as Array).is_empty() and board._win_bar_on, "le sort est resolu avant 6 s (borne basse de WINDOW_STACK)")
		for i in 4:
			board._process(0.5)
		_check((G.get("stack", []) as Array).is_empty(), "le sort n'est pas resolu apres la barre de 6 s")
		_cov("spell_choice_then_bar_%d" % souls_n)

func _spell_proto(id: String) -> Dictionary:
	for sp in CardDB.spells:
		if str((sp as Dictionary).get("id", "")) == id:
			var c: Dictionary = (sp as Dictionary).duplicate(true)
			c["isSpell"] = true
			return c
	return {}

func _check_freeze_stack_timing() -> void:
	_tag = "[freeze-stack-timing]"
	await _adventure_window_setup()
	var index := _take_spell("BMA046")
	var moves: Array = gm.legal_moves(0).filter(func(m):
		return m["type"] == "playSpell" and int(m["args"][0]) == index and int(m["args"][1].get("targetPlayerId", 0)) == 0 and int(m["args"][1].get("roomIndex", -1)) == 0)
	if not _check(moves.size() == 1, "Freeze : cible manquante dans mon donjon"):
		return
	board.skip_animations = false
	board._do(moves[0])
	if not _check(board._stack_ui != null, "Freeze : carte absente de la bataille de sorts"):
		return
	gm._resolve_pending_stack()
	board.refresh()
	_check(BossEngine.is_room_deactivated(gm.G, 0, 0), "Freeze : la salle doit etre desactivee des la resolution")
	await get_tree().process_frame
	var slots: Array = board._dungeon_slots.filter(func(s): return s.slot_index == 0 and not s.current_stack.is_empty())
	if not _check(slots.size() == 1, "Freeze : emplacement 0 absent du plateau"):
		return
	var slot: DungeonSlot = slots[0]
	var ice := slot.find_child("Frozen", true, false) as Control
	if not _check(ice != null, "Freeze : voile absent"):
		return
	await _wait(0.32)
	_check(board._ui_layer.get_node_or_null("StackGone") == null and ice.modulate.a == 0.0, "Freeze : glace visible moins de 0,5 s apres la disparition de la carte")
	await _wait(0.44)
	_check(ice.modulate.a > 0.0 and ice.modulate.a < 0.95, "Freeze : fondu absent ou deja acheve")
	await _wait(0.55)
	_check(ice.modulate.a > 0.98, "Freeze : le voile doit finir opaque")
	_cov("freeze_stack_timing")

func _log_has(G: Dictionary, needle: String) -> bool:
	return (G["log"] as Array).any(func(e): return needle in Match.log_text(e))

## Une IA lance Jeopardy ; a 3 s l'humain y repond par Counterspell, joue par le glisser de la main (le geste d'un vrai joueur). La barre repart a 6 s
## (SpellBattleComponent.cs:69-75), l'effet de Jeopardy est annule (Counterspell se resout avant sa cible et la marque annulee, Match._resolve_pending_stack).
func _check_stack_counter() -> void:
	_tag = "[stack-counter]"
	await _new_game()
	board.set_process(false)
	board.win_time_scale = 1.0
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var foe: Dictionary = G["players"][1]
	me["hand"] = (me["hand"] as Array).filter(func(c): return bool((c as Dictionary).get("isRoom", false)))
	var ci := _take_spell("BMA043") # Counterspell, vraie carte du paquet de base
	var jp := _spell_proto("BMA048")
	foe["hand"] = [jp]
	var mv = gm.legal_moves(1).filter(func(m): return m["type"] == "playSpell")
	if not _check(ci >= 0 and not mv.is_empty() and gm.apply_move(1, mv[0]), "pile contre : Jeopardy injouable par l'IA"):
		return
	board.refresh()
	for i in 6:
		board._process(0.5) # 3 s dans la fenetre
	var cmv = gm.legal_moves(0).filter(func(m): return m["type"] == "playSpell" and int(m["args"][0]) == ci)
	if not _check(not cmv.is_empty() and not (G.get("stack", []) as Array).is_empty(), "pile contre : Counterspell non jouable a 3 s"):
		return
	_check(_drag_card(ci, _spell_drop_pos(cmv[0])), "pile contre : Counterspell refuse au glisser")
	await get_tree().process_frame
	var st: Array = G.get("stack", [])
	_check(st.size() == 2 and (st[0] as Dictionary)["card"]["id"] == "BMA043" and board._stack_ui != null and is_instance_valid(board._stack_ui), "pile contre : Counterspell non empile devant le sort (%d entrees)" % st.size())
	for i in 10:
		board._process(0.5) # 5 s apres le Counterspell
	_check(not (G.get("stack", []) as Array).is_empty() and board._stack_ui != null and is_instance_valid(board._stack_ui), "pile contre : la pile s'est refermee avant 6 s apres le Counterspell (barre non remise a zero)")
	for i in 6:
		board._process(0.5) # 8 s apres
	_check((G.get("stack", []) as Array).is_empty() and board._stack_ui == null, "pile contre : la pile est encore ouverte 8 s apres le Counterspell")
	_check(_log_has(G, "Counterspell annule") and _log_has(G, "Le sort Jeopardy a ete annule") and not _log_has(G, "Le sort Jeopardy se"), "pile contre : l'effet de Jeopardy n'est pas annule")
	_cov("stack_counter_in_window")

## 3 joueurs : une IA lance Jeopardy, l'autre IA y repond par Counterspell a 3 s. Pas de fermeture anticipee, la barre repart, puis la pile se ferme et la partie continue.
func _check_stack_two_ai() -> void:
	_tag = "[stack-2ia]"
	await _new_game(3)
	board.set_process(false)
	board.win_time_scale = 1.0
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	me["hand"] = (me["hand"] as Array).filter(func(c): return bool((c as Dictionary).get("isRoom", false)))
	(G["players"][1] as Dictionary)["hand"] = [_spell_proto("BMA048")]
	(G["players"][2] as Dictionary)["hand"] = [_spell_proto("BMA043")]
	var mv = gm.legal_moves(1).filter(func(m): return m["type"] == "playSpell")
	if not _check(not mv.is_empty() and gm.apply_move(1, mv[0]), "pile 2 IA : Jeopardy injouable par l'IA 1"):
		return
	board.refresh()
	for i in 6:
		board._process(0.5)
	_check((G.get("stack", []) as Array).size() == 1 and board._stack_ui != null, "pile 2 IA : la pile s'est fermee avant 3 s (%d entrees)" % (G.get("stack", []) as Array).size())
	var cmv = gm.legal_moves(2).filter(func(m): return m["type"] == "playSpell")
	if not _check(not cmv.is_empty() and gm.apply_move(2, cmv[0]), "pile 2 IA : l'IA 2 ne peut pas contrer"):
		return
	board.refresh()
	var phase0 := str(G.get("phase", ""))
	for i in 10:
		board._process(0.5)
	_check((G.get("stack", []) as Array).size() == 2 and board._stack_ui != null and is_instance_valid(board._stack_ui), "pile 2 IA : fermee avant 6 s apres la 2e carte (barre non remise a zero)")
	for i in 6:
		board._process(0.5)
	_check((G.get("stack", []) as Array).is_empty() and board._stack_ui == null, "pile 2 IA : pile bloquee 8 s apres la 2e carte (barre non remise a zero ou 2e fenetre de 6 s : t=%.1f)" % board._win_t)
	_check(_log_has(G, "Le sort Jeopardy a ete annule"), "pile 2 IA : Jeopardy n'est pas annule")
	for i in 20:
		board._process(0.5)
	_check((G.get("stack", []) as Array).is_empty() and (G.get("pendingChoice", {}) as Dictionary).is_empty() and str(G.get("phase", "")) in [phase0, "bait", "adventure"], "pile 2 IA : la partie ne reprend pas (phase %s)" % str(G.get("phase", "")))
	_cov("stack_two_ai_casts")

## 3 joueurs, je reponds AVANT une IA (xpOrder [0, 2, 1]) : ma passe a la fin de la barre est suivie de celle de l'IA, sans 2e fenetre de 6 s.
func _check_stack_ai_after() -> void:
	_tag = "[stack-ia-apres]"
	await _new_game(3)
	board.set_process(false)
	board.win_time_scale = 1.0
	var G: Dictionary = gm.G
	G["xpOrder"] = [0, 2, 1]
	var me: Dictionary = G["players"][0]
	me["hand"] = (me["hand"] as Array).filter(func(c): return bool((c as Dictionary).get("isRoom", false)))
	(G["players"][2] as Dictionary)["hand"] = []
	(G["players"][1] as Dictionary)["hand"] = [_spell_proto("BMA048")]
	var mv = gm.legal_moves(1).filter(func(m): return m["type"] == "playSpell")
	if not _check(not mv.is_empty() and gm.apply_move(1, mv[0]) and gm.active_player() == 0, "pile IA apres moi : Jeopardy injouable ou je ne reponds pas en 1er"):
		return
	board.refresh()
	for i in 10:
		board._process(0.5)
	_check(not (G.get("stack", []) as Array).is_empty(), "pile IA apres moi : fermee avant 6 s")
	for i in 6:
		board._process(0.5)
	_check((G.get("stack", []) as Array).is_empty() and board._stack_ui == null, "pile IA apres moi : encore ouverte a 8 s (2e fenetre de 6 s apres ma passe)")
	_cov("stack_ai_after")

## Survol d'une carte de la main : la barre de temps ralentit (CardExtractBehavior.Update cs:169-177 -> OnTimerSlowDown, GamePlayBaseScene.cs:169-185).
func _check_hand_pause() -> void:
	_tag = "[hand-pause]"
	await _new_game()
	board.set_process(false)
	_check(not board._win_paused(), "survol : la barre est ralentie sans carte survolee")
	var cards := _hand_cards()
	if not _check(not cards.is_empty(), "survol : main vide"):
		return
	board._hover_card = cards[0] as CardUI
	_check(board._win_paused(), "survol : la barre doit s'arreter (hors ligne) tant qu'une carte de la main est survolee")
	board._hover_card = null
	_check(not board._win_paused(), "survol : la barre doit repartir quand plus aucune carte n'est survolee")
	_cov("hand_hover_pause")

## Sort a une cible visible sur le plateau : lache hors de la cible il retourne en main, lache SUR elle il est joue (PlaySpellsInHandSceneBehavior.cs:61-77) et la meme carte glisse du point de depot
## vers sa place dans la pile (cs:33-39 ; CardMoveBehavior.cs:13,129-133).
func _check_spell_drop_parity() -> void:
	_tag = "[spell-drop]"
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	me["hand"] = (me["hand"] as Array).filter(func(c): return bool((c as Dictionary).get("isRoom", false)))
	(G["town"] as Array).clear()
	(G["town"] as Array).append((CardDB.heroes[0] as Dictionary).duplicate(true)) # un seul heros = une seule cible
	var idx := _take_spell("BMA051")
	if not _check(idx >= 0, "sort a cible : BMA051 introuvable"):
		return
	var mv := gm.legal_moves(0).filter(func(m): return m["type"] == "playSpell" and int(m["args"][0]) == idx)
	if not _check(mv.size() == 1, "sort a cible : %d coups (1 attendu)" % mv.size()):
		return
	var n0 := (me["hand"] as Array).size()
	_check(_drag_card(idx, Vector2(960, 420)), "sort a cible : glisser impossible")
	await get_tree().process_frame
	_check((me["hand"] as Array).size() == n0 and (G.get("stack", []) as Array).is_empty(), "sort a une seule cible lache hors d'elle : il doit retourner en main")
	_cov("spell_drop_off_target")
	var at := _spell_drop_pos(mv[0])
	_check(at != Vector2(960, 500), "sort a cible : la cible n'a pas de zone a l'ecran")
	var cards := _hand_cards() # glisser avec mouvement : la carte suit le curseur jusqu'a la cible avant le relachement (le helper _drag_card ne bouge pas la carte)
	board._press = {"card": cards[idx], "idx": idx, "pos": (cards[idx] as CardUI).get_global_rect().get_center()}
	board._drag_begin()
	board._press = {}
	if _check(not board._drag.is_empty(), "sort a cible : glisser sur la cible impossible"):
		board._drag["pull"] = false
		board._drag_move(at)
		var preview := board._drag["preview"] as Control
		_check(preview.get_rect().get_center().is_equal_approx(at), "glisser : carte non centree sur le doigt")
		_check(is_zero_approx(cards[idx].modulate.a), "glisser : copie dans la main")
		await _wait(0.9)
		var rank := 0
		for other in board._fan_cards:
			if other != cards[idx]:
				var rest: Array = board._fan_target(rank, board._fan_cards.size() - 1, -1)
				_check(other.position.distance_to(rest[0]) < 0.2, "glisser : la main conserve un espace vide")
				rank += 1
		board._drag_end(at)
	# pas d'attente d'image : le glissement part du point de depot et une image lente (charge, temps accelere) l'avancerait deja trop loin
	_check((me["hand"] as Array).size() == n0 - 1, "sort lache sur sa cible : il doit etre joue")
	if _check(board._stack_ui != null and is_instance_valid(board._stack_ui) and board._stack_ui.get_child_count() > 0, "sort joue : la pile n'est pas affichee"):
		var z := board._stack_ui.get_child(0) as Control
		var c := z.position + z.size / 2.0
		var home := Vector2(board.STACK_CX, 498.0)
		var drop_c := at
		_check(c.distance_to(drop_c) < c.distance_to(home), "sort joue : la carte doit partir du point de depot (%s), pas de sa place dans la pile (centre %s)" % [drop_c, c])
		_cov("spell_from_drop_point")

## Salle neuve face visible : fondu d'entree de 0,3 s ; salle detruite : elle s'efface en 0,3 s avant d'etre retiree (CardStackSlotComponent.cs:119-123,161-173).
func _check_room_fade() -> void:
	_tag = "[room-fade]"
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	var me: Dictionary = gm.G["players"][0]
	board.refresh()
	var have := {}
	for st in (me["dungeon"] as Array):
		for r in (st as Array):
			have[str((r as Dictionary).get("id", ""))] = true
	var room: Dictionary = {}
	for r in CardDB.rooms:
		if not have.has(str((r as Dictionary).get("id", ""))):
			room = (r as Dictionary).duplicate(true)
			break
	room["faceDown"] = false
	(me["dungeon"] as Array).append([room])
	board.refresh()
	var slot: DungeonSlot = null
	for sl in board._dungeon_slots:
		var d := sl as DungeonSlot
		if not d.current_stack.is_empty() and str((d.current_stack[d.current_stack.size() - 1] as Dictionary).get("id", "")) == str(room["id"]):
			slot = d
	if not _check(slot != null, "fondu : la salle posee n'est dans aucun emplacement"):
		return
	var holder := slot.card_container.get_child(slot.card_container.get_child_count() - 1) as Control # les anciens enfants (queue_free) restent en tete jusqu'a la fin de l'image
	_check(holder.modulate.a < 1.0, "fondu : une salle neuve face visible doit entrer en fondu (alpha %.2f)" % holder.modulate.a)
	_cov("room_fade_in")
	await _wait(0.5)
	_check(is_instance_valid(holder) and holder.modulate.a > 0.99, "fondu : la salle neuve n'est pas revenue a l'opacite pleine")
	(me["dungeon"] as Array).pop_back()
	board.refresh()
	var ghosts: Array = []
	for sl in board._dungeon_slots:
		ghosts.append_array((sl as Node).get_children().filter(func(c): return c.has_meta("room_ghost")))
	if _check(ghosts.size() == 1, "fondu : la salle detruite doit rester 0,3 s a l'ecran (%d fantomes)" % ghosts.size()):
		await _wait(0.5)
		_check(not is_instance_valid(ghosts[0]), "fondu : la salle detruite n'est pas retiree apres son fondu")
		_cov("room_fade_out")

## Boss adverse monte de niveau (cas filme) : par le vrai refresh(), le halo reste derriere le sprite a chaque refresh (DrawOrder 9E-05 contre 8E-05, DungeonFrameEntity.cs:273-279 ;
## devant, il recouvre le boss d'une silhouette rouge) et entre en fondu de 0,5 s (FadeBehavior, cs:484).
func _check_boss_glow() -> void:
	_tag = "[boss-glow]"
	await _new_game()
	Engine.time_scale = 1.0
	board.set_process(false)
	board.skip_animations = false
	for q in gm.G["players"]:
		(gm.G["players"][q] as Dictionary)["leveledUp"] = true
	var L: Dictionary = board._lane[0]
	var sprite := L["sprite"] as Control
	for i in 5:
		board.refresh()
		var g = L.get("glow")
		if not _check(g != null and (g as Control).visible, "halo du boss : absent apres le passage de niveau (refresh %d)" % i):
			return
		var behind: bool = ((g as Node).get_parent() == sprite and (g as CanvasItem).show_behind_parent) or ((g as Node).get_parent() == sprite.get_parent() and (g as Node).get_index() < sprite.get_index())
		_check(behind, "halo du boss : dessine devant le sprite au refresh %d" % i)
		if i == 0:
			_check((g as Control).modulate.a < 1.0, "halo du boss : pas de fondu d'entree (alpha %.2f)" % (g as Control).modulate.a)
	await _wait(0.6)
	_check(is_equal_approx((L["glow"] as Control).modulate.a, 1.0), "halo du boss : fondu non termine apres 0,5 s (alpha %.2f)" % (L["glow"] as Control).modulate.a)
	_cov("boss_glow_order")
	# Mort du boss : le halo s'efface avec le personnage en 0,5 s (BossCharacter FadeOut, enfant a opacite heritee, cs:279,498-501), pas d'un coup
	for q in gm.G["players"]:
		if int(q) == board.foe_pid:
			(gm.G["players"][q] as Dictionary)["eliminated"] = true
	board.refresh()
	await _wait(0.2)
	var fading: Array = sprite.get_parent().get_children().filter(func(n): return n != sprite and n is TextureRect and n.get_child_count() > 0 and (n.get_child(0) as CanvasItem).visible)
	if _check(fading.size() == 1, "halo du boss : disparu d'un coup a la mort (aucun halo en fondu)"):
		var a: float = (fading[0] as Control).modulate.a * (fading[0].get_child(0) as Control).modulate.a
		_check(a > 0.05 and a < 0.95, "halo du boss : pas en fondu a mi-course apres la mort (alpha %.2f)" % a)
	await _wait(0.5)
	var left: Array = sprite.get_parent().get_children().filter(func(n): return n != sprite and n is TextureRect and n.get_child_count() > 0)
	_check(left.is_empty() and not (L["glow"] as Control).visible, "halo du boss : encore la 0,7 s apres la mort")
	_cov("boss_glow_death")

## Ville a 5+ heros : un heros qui part, les restants glissent (0,5 x vitesse) puis sont a leur place (VerticalScrollQueueComponent.CreateReorderTask, cs:199-210).
func _check_town_slide() -> void:
	_tag = "[town-slide]"
	await _new_game()
	Engine.time_scale = 1.0
	board.set_process(false)
	board.skip_animations = false
	var town: Array = []
	for k in 6:
		town.append((CardDB.heroes[k] as Dictionary).duplicate(true))
	gm.G["town"] = town.duplicate()
	board.refresh()
	await _wait(0.3)
	gm.G["town"] = town.slice(0, 5) # le dernier arrive (en haut) part : les 5 autres remontent d'un cran
	board.refresh()
	for _i in 3:
		await get_tree().process_frame
	var c0 := board.town_container.get_child(0) as Control
	_check(c0.position.y > 1.0 and c0.position.y < 229.0, "ville 5+ : le heros restant doit etre a mi-glissade (y %.1f)" % c0.position.y)
	await _wait(0.5 * board._speed + 0.3)
	_check(is_equal_approx(c0.position.y, 0.0), "ville 5+ : le heros doit finir a sa place (y %.1f)" % c0.position.y)
	_cov("town_slide_5")

## 3 joueurs, un heros leurre vers le donjon non affiche : la colonne defile jusqu'a lui (rang >= 4, 0,7 s) puis sa carte s'efface sur place en 0,3 s (cs:212-223, 242-272) ;
## le heros suivant de la ville (plus recent, vers mon donjon) ne part qu'apres : retour en haut (0,7 s) puis vol (une seule boucle, cs:229-273).
func _check_bait_hidden() -> void:
	_tag = "[bait-hidden]"
	await _new_game(3)
	Engine.time_scale = 1.0
	board.set_process(false)
	board.skip_animations = false
	var G: Dictionary = gm.G
	var hid := -1
	for q in G["players"]:
		(G["players"][q] as Dictionary)["entrance"] = []
		if int(q) != board.view_pid and int(q) != board.foe_pid:
			hid = int(q)
	if not _check(hid >= 0, "leurre cache : tous les donjons sont affiches"):
		return
	var town: Array = []
	for k in 6:
		town.append((CardDB.heroes[k] as Dictionary).duplicate(true))
	G["town"] = town.duplicate()
	_reveal_all(G)
	board.refresh()
	await _wait(0.3) # mise en page de la colonne
	var lured: Dictionary = town[0] # le plus ancien : en bas de la colonne (rang 5)
	var mine: Dictionary = town[2] # plus recent (rang 3), vers mon donjon affiche
	(G["players"][hid] as Dictionary)["entrance"] = [lured]
	(G["players"][board.view_pid] as Dictionary)["entrance"] = [mine]
	G["town"] = [town[1], town[3], town[4], town[5]]
	G["phase"] = "adventure"
	board.refresh()
	var card := board.town_container.get_child(board._town_ids.find(lured["id"])) as Control
	var card2 := board.town_container.get_child(board._town_ids.find(mine["id"])) as Control
	await _wait(0.35)
	_check(board._town_scroll.scroll_vertical > 0 and card.modulate.a == 1.0, "leurre cache : la colonne doit defiler avant le fondu (sv %d, alpha %.2f)" % [board._town_scroll.scroll_vertical, card.modulate.a])
	await _wait(0.5)
	_check(card.is_inside_tree() and card.modulate.a > 0.0 and card.modulate.a < 1.0, "leurre cache : la carte doit etre a mi-fondu dans la colonne (alpha %.2f)" % card.modulate.a)
	await _wait(0.4) # 1,25 s : fondu fini (1,0 s), retour en haut en cours (1,0 -> 1,7 s), vol du heros suivant pas encore parti
	_check(not is_instance_valid(card) or card.is_queued_for_deletion() or not card.is_inside_tree() or card.modulate.a == 0.0, "leurre cache : la carte doit avoir disparu apres le fondu")
	_check(is_instance_valid(card2) and card2.modulate.a == 1.0, "leurre cache : le heros plus recent vers un donjon affiche ne doit voler qu'apres le fondu du plus ancien (alpha %.2f)" % (card2.modulate.a if is_instance_valid(card2) else -1.0))
	await _wait(0.75) # 2,0 s : vol parti a 1,7 s
	_check(is_instance_valid(card2) and card2.modulate.a == 0.0 and board._town_scroll.scroll_vertical == 0, "leurre cache : apres le fondu, la colonne remonte puis le heros suivant vole (alpha %.2f, sv %d)" % [card2.modulate.a if is_instance_valid(card2) else -1.0, board._town_scroll.scroll_vertical])
	_cov("bait_hidden_fade")
	_cov("bait_hidden_then_flight")

## Leurre a 2 joueurs, ville de 6 : rangs 4, 2, 1 attires (dans l'ordre de la ville). Pas 1 : defilement (0,7 s) + vol (1 s) ; pas 2 : retour en haut (0,7 s) + vol ;
## pas 3 : vol. Les vols suivants attendent le defilement du milieu (CreateAssignHeroesTask, cs:225-275). Puis en FAST (0,5) : chaque copie part de sa carte, colonne immobile et encore en place.
func _check_bait_order() -> void:
	for fast in [false, true]:
		_tag = "[bait-order%s]" % (" fast" if fast else "")
		await _new_game()
		Engine.time_scale = 1.0
		board.set_process(false)
		board.skip_animations = false
		board._speed = 0.5 if fast else 1.0
		var G: Dictionary = gm.G
		for q in G["players"]:
			(G["players"][q] as Dictionary)["entrance"] = []
		var town: Array = []
		for k in 6:
			town.append((CardDB.heroes[k] as Dictionary).duplicate(true))
		G["town"] = town.duplicate()
		_reveal_all(G)
		board.refresh()
		await _wait(0.3)
		(G["players"][board.view_pid] as Dictionary)["entrance"] = [town[1], town[4]] # rangs 4 et 1
		(G["players"][board.foe_pid] as Dictionary)["entrance"] = [town[3]] # rang 2 : entre les deux dans l'ordre de la ville
		G["town"] = [town[0], town[2], town[5]]
		G["phase"] = "adventure"
		board.refresh()
		var gone := func() -> int: return board.town_container.get_children().filter(func(c): return (c as Control).modulate.a == 0.0).size()
		if not fast:
			await _wait(2.0) # pas 2 : retour en haut de 1,7 a 2,4 s
			var sv: int = board._town_scroll.scroll_vertical
			_check(gone.call() == 1 and sv > 0, "leurre : pendant le defilement du milieu, un seul vol doit etre parti (%d partis, sv %d)" % [gone.call(), sv])
			await _wait(0.7) # 2,7 s : 2e vol parti a 2,4 s
			_check(gone.call() == 2 and board._town_scroll.scroll_vertical == 0, "leurre : le 2e vol part apres le retour en haut (%d partis, sv %d)" % [gone.call(), board._town_scroll.scroll_vertical])
			await _wait(0.5) # 3,2 s : le 3e n'est pas encore parti (3,4 s)
			_check(gone.call() == 2, "leurre : le 3e vol attend la fin du 2e (%d partis)" % gone.call())
			await _wait(0.4)
			_check(gone.call() == 3 and board._town_hold, "leurre : le 3e vol doit etre parti, colonne encore tenue (%d partis)" % gone.call())
			_cov("bait_order_scroll_middle")
		else:
			var seen := {}
			var was_gone := {} # cartes de la ville deja parties
			var t_end := Time.get_ticks_msec() + 4000
			while Time.get_ticks_msec() < t_end and seen.size() < 3:
				await get_tree().process_frame
				for g in board.hero_crossing_layer.get_children():
					if not (g as Control).visible or g.is_queued_for_deletion() or seen.has(g.get_instance_id()):
						continue
					seen[g.get_instance_id()] = true
					var sv0: int = board._town_scroll.scroll_vertical
					var src: Array = board.town_container.get_children().filter(func(c): return (c as Control).modulate.a == 0.0 and not was_gone.has(c))
					_check(board._town_hold and src.size() == 1, "leurre FAST : copie %d partie sans que sa carte quitte la colonne tenue (%d nouvelles)" % [seen.size(), src.size()])
					var on_screen := false
					for c in src:
						was_gone[c] = true
						var r := (c as Control).get_global_rect()
						if board._town_scroll.get_global_rect().encloses(r.grow(-2.0)) and r.get_center().distance_to((g as Control).get_global_rect().get_center()) < 200.0:
							on_screen = true
					await get_tree().process_frame
					_check(on_screen and board._town_scroll.scroll_vertical == sv0, "leurre FAST : copie %d hors de sa carte visible ou colonne en mouvement au depart (sv %d -> %d)" % [seen.size(), sv0, board._town_scroll.scroll_vertical])
			_check(seen.size() == 3, "leurre FAST : %d vols sur 3" % seen.size())
			_cov("bait_order_fast_start")
		board._speed = board._speed_factor()

## Leurre a 4 joueurs, ville de 12 : seuls mon donjon et l'adversaire choisi sont affiches (GamePlayBaseScene.cs:233-236, 1012 ; VerticalScrollQueueComponent.cs:242-251),
## les heros des 2 donjons caches s'effacent sur place (cs:269-272). Une seule boucle dans l'ordre de la ville (cs:229) ; defilement a -(230 x (index inverse - 1)) si index >= 4,
## sinon en haut, rien s'il y est deja (cs:212-223) ; 5 heros restent : la colonne finit en bas (cs:277-284) avant la fin de la plaque (_bait_ms).
func _check_bait_4p() -> void:
	_tag = "[bait-4p]"
	await _new_game(4)
	Engine.time_scale = 1.0
	board.set_process(false)
	board.skip_animations = false
	board._speed = 1.0
	var G: Dictionary = gm.G
	var hid: Array = []
	for q in G["players"]:
		(G["players"][q] as Dictionary)["entrance"] = []
		if int(q) != board.view_pid and int(q) != board.foe_pid:
			hid.append(int(q))
	if not _check(hid.size() == 2 and CardDB.heroes.size() >= 12, "leurre 4j : %d donjons caches, %d heros" % [hid.size(), CardDB.heroes.size()]):
		return
	var town: Array = []
	for k in 12:
		town.append((CardDB.heroes[k] as Dictionary).duplicate(true))
	G["town"] = town.duplicate()
	_reveal_all(G)
	board.refresh()
	await _wait(0.3)
	# town[i] est au rang 11 - i de la colonne. [heros, donjon, vole, defilement vise (-1 : aucun)]
	var plan := [[0, hid[0], false, 230 * 10], [1, board.view_pid, true, 230 * 9], [3, hid[1], false, 230 * 7], [5, board.foe_pid, true, 230 * 5],
		[6, hid[1], false, 230 * 4], [8, board.view_pid, true, 0], [10, hid[0], false, -1]]
	for p in plan:
		(G["players"][p[1]] as Dictionary)["entrance"].append(town[p[0]])
	G["town"] = [town[2], town[4], town[7], town[9], town[11]]
	G["phase"] = "adventure"
	var t0 := Time.get_ticks_msec()
	board.refresh()
	var cards := {}
	for p in plan:
		var gk: String = board._bait_key(int(p[1]), town[p[0]], (G["players"][p[1]] as Dictionary)["entrance"].find(town[p[0]]))
		var st: Array = board._bait_plan.get(gk, [])
		if not _check(not st.is_empty(), "leurre 4j : heros %d absent du plan" % p[0]):
			return
		_check(int(st[2]) == int(p[3]), "leurre 4j : heros %d (rang %d) : defilement %d au lieu de %d" % [p[0], 11 - p[0], int(st[2]), p[3]])
		cards[p[0]] = st[1]
	# depart attendu (s, apres le retournement) : chaque pas = defilement 0,7 s s'il y en a un, puis vol 1,0 s ou fondu 0,3 s
	var t := 0.0
	var due: Array = []
	for p in plan:
		t += board.TOWN_SCROLL_S if int(p[3]) >= 0 else 0.0
		due.append(t)
		t += 1.0 if p[2] else 0.3
	var total: float = board._bait_delay + t + 0.5 + board.TOWN_SCROLL_S # + reordonnancement + descente en bas
	_check(absf(board._bait_ms / 1000.0 - total) < 0.01, "leurre 4j : plaque de %.2f s au lieu de %.2f s" % [board._bait_ms / 1000.0, total])
	var sb: ScrollBar = board._town_scroll.get_v_scroll_bar()
	var max_sv: int = int(sb.max_value - sb.page)
	var gone := []
	var ghosts := 0
	while board._bait_active() and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
		var vis: int = board.hero_crossing_layer.get_children().filter(func(g): return (g as Control).visible and not g.is_queued_for_deletion()).size()
		var new_ghost := vis > ghosts
		ghosts = vis
		for p in plan:
			if gone.has(p[0]) or not is_instance_valid(cards[p[0]]):
				continue
			var c := cards[p[0]] as Control
			if c.modulate.a >= 1.0:
				continue
			gone.append(p[0])
			var i := plan.find(p)
			var dt: float = (Time.get_ticks_msec() - t0) / 1000.0 - board._bait_delay
			var want_sv := clampi(int(p[3]), 0, max_sv) if int(p[3]) >= 0 else int(plan[i - 1][3]) if i > 0 else 0
			_check(absf(dt - float(due[i])) < 0.25, "leurre 4j : heros %d parti a %.2f s au lieu de %.2f s" % [p[0], dt, due[i]])
			_check(abs(board._town_scroll.scroll_vertical - clampi(want_sv, 0, max_sv)) <= 1, "leurre 4j : heros %d parti colonne a %d au lieu de %d" % [p[0], board._town_scroll.scroll_vertical, clampi(want_sv, 0, max_sv)])
			if p[2]:
				_check(c.modulate.a == 0.0 and new_ghost, "leurre 4j : heros %d vers un donjon affiche doit voler (alpha %.2f, copie %s)" % [p[0], c.modulate.a, new_ghost])
			else:
				_check(c.modulate.a > 0.0 and not new_ghost, "leurre 4j : heros %d vers un donjon cache doit s'effacer sur place (alpha %.2f, copie %s)" % [p[0], c.modulate.a, new_ghost])
	_check(gone == plan.map(func(p): return p[0]), "leurre 4j : departs %s au lieu de l'ordre de la ville" % str(gone))
	_check(not board._bait_active(), "leurre 4j : plaque jamais terminee")
	var dt_end := (Time.get_ticks_msec() - t0) / 1000.0
	_check(dt_end >= board._bait_delay + t, "leurre 4j : la plaque finit a %.2f s, avant la fin du dernier pas (%.2f s)" % [dt_end, board._bait_delay + t])
	await get_tree().process_frame
	sb = board._town_scroll.get_v_scroll_bar()
	# _town_restore attend 2 images avant de lancer la descente : sous charge (delta plafonne) elle finit un peu apres la plaque ; seul l'etat final compte ici
	var t_down := Time.get_ticks_msec()
	while board._town_scroll.scroll_vertical != int(sb.max_value - sb.page) and Time.get_ticks_msec() - t_down < 3000:
		await get_tree().process_frame
	_check(board.town_container.get_child_count() == 5 and board._town_scroll.scroll_vertical == int(sb.max_value - sb.page) and board._town_scroll.scroll_vertical > 0,
		"leurre 4j : 5 heros restants, la colonne doit finir en bas (%d heros, sv %d / %d)" % [board.town_container.get_child_count(), board._town_scroll.scroll_vertical, int(sb.max_value - sb.page)])
	_cov("bait_4p_order")
	_cov("bait_4p_fly_fade")
	_cov("bait_4p_bottom")
	board._speed = board._speed_factor()

## DONE -> 1er vol du leurre, solo a 2 joueurs, l'IA construit apres moi (APK, hors vitesse) : DONE s'efface (0,15 s, DoneButtonEntity.cs:179-193), la salle
## de l'IA apparait en fondu (0,3 s, CardEntity.cs:69), les salles se revelent (glissade nulle pour une nouvelle pile + retournement 0,5 + taille 0,3),
## temps mort de 0,5 s apres le fondu, 0,3 s entre la fin de la revelation et la plaque BAIT, 0,08 s plaque -> depart (APK filme le 2026-11-12), puis le 1er pas du leurre : defilement de la colonne (0,7 s) s'il y a 5 heros ou plus (VerticalScrollQueueComponent.cs:212-223), rien sinon.
func _check_done_to_bait(spd := 1.0) -> void: # spd : reglage de vitesse (1,0 Normal, 1,5 Slow, 0,5 Fast) ; les delais DONE -> 1er vol sont hors vitesse, l'ecart entre deux vols suit la vitesse
	var pool: Array = CardDB.heroes.filter(func(h): return CardDB.hero_lure(h as Dictionary) == "treasures" and not (h as Dictionary).has("treasures"))
	for n_town in [6, 3]:
		_tag = "[done-to-bait %d%s]" % [n_town, "" if spd == 1.0 else " x%.1f" % spd]
		for sd in range(424242, 424262): # une partie ou je construis le premier (ordre d'XP des boss, GameBoardExtensions.cs:115-119)
			await _new_game(2, sd)
			if (gm.G.get("buildOrder", []) as Array) == [0, 1]:
				break
		Engine.time_scale = 1.0
		board.set_process(false)
		board.skip_animations = false
		board._speed = spd
		var G: Dictionary = gm.G
		var me: Dictionary = G["players"][0]
		var ai: Dictionary = G["players"][1]
		if not _check((G.get("buildOrder", []) as Array) == [0, 1] and int(ai.get("buildsThisTurn", 0)) == 0 and pool.size() >= n_town, "DONE -> leurre : l'IA doit construire apres moi (ordre %s)" % str(G.get("buildOrder", []))):
			return
		for p in [me, ai]: # aucune fenetre de sorts apres la derniere pose : mon DONE clot la construction
			p["hand"] = (p["hand"] as Array).filter(func(c): return bool((c as Dictionary).get("isRoom", false)))
		board.refresh()
		var bi := -1
		for i in (me["hand"] as Array).size():
			if gm.can_build_room_at(0, i, (me["dungeon"] as Array).size()):
				bi = i
				break
		if not _check(bi >= 0 and _drag_card(bi, _room_drop_pos(bi)), "DONE -> leurre : ma salle n'a pas pu etre posee"):
			return
		var town: Array = []
		for k in n_town: # tous attires par mon donjon (affiche) : 1er pas = le plus ancien, au rang n - 1 de la colonne
			var h: Dictionary = (pool[k] as Dictionary).duplicate(true)
			h["treasure"] = 1
			town.append(h)
		G["town"] = town
		me["bonusTreasures"] = [1, 1, 1, 1, 1, 1]
		board.refresh()
		await _wait(0.3)
		var ai_n := (ai["dungeon"] as Array).size()
		var t0 := Time.get_ticks_msec()
		board._on_pass_pressed() # DONE!
		if not _check(str(G["phase"]) == "adventure" and (ai["dungeon"] as Array).size() == ai_n + 1, "DONE -> leurre : l'IA n'a pas pose de nouvelle pile apres moi (phase %s, %d -> %d salles)" % [str(G["phase"]), ai_n, (ai["dungeon"] as Array).size()]):
			return
		var late: Array = board._foe_slots.filter(func(sl): return (sl as Control).get_children().any(func(c): return c is CardUI and (c as CardUI).modulate.a == 0.0))
		_check(late.size() == 1, "DONE -> leurre : la salle posee par l'IA doit apparaitre en fondu (%d en fondu)" % late.size())
		var want: float = board.DONE_FADE_S + board.LATE_BUILD_WAIT_S + board.LATE_BUILD_FADE_S + board.DONE_IDLE_S + board.REVEAL_S + board.REVEAL_TO_BAIT_S + board.STEP_POLLS_S + (0.7 if n_town >= 5 else 0.0) # 0,15 + 0,3 + 0,3 + 0,5 + 0,8 + 0,3 + 0,08 (APK filme le 2026-11-12, g2_t1, g2_t3, g2_t5)
		if late.size() == 1: # le fondu de la salle de l'IA demarre apres DONE_FADE_S + LATE_BUILD_WAIT_S et finit avant le retournement (apres DONE_IDLE_S)
			var lcard: CardUI = (late[0] as Control).get_children().filter(func(c): return c is CardUI)[0]
			var t_start: float = board.DONE_FADE_S + board.LATE_BUILD_WAIT_S
			await _wait(t_start - 0.1 - float(Time.get_ticks_msec() - t0) / 1000.0)
			_check(lcard.modulate.a == 0.0, "DONE -> leurre : la salle de l'IA ne doit pas commencer son fondu avant %.2f s" % t_start)
			await _wait(t_start + board.LATE_BUILD_FADE_S + 0.1 - float(Time.get_ticks_msec() - t0) / 1000.0)
			_check(lcard.modulate.a == 1.0,"DONE -> leurre : le fondu de la salle de l'IA doit etre fini avant le retournement")
		var dt := -1.0
		var tp := -1.0 # instant de la plaque BAIT (le BUILD de la revelation est remplace)
		while Time.get_ticks_msec() - t0 < 6000:
			await get_tree().process_frame
			if tp < 0.0 and absf(board.phase_banner.position.y - board.PHASE_BANNER_Y) > 2.0: # la plaque BAIT commence son saut (la texture ne change que 0,5 s plus tard, _set_phase_banner)
				tp = (Time.get_ticks_msec() - t0) / 1000.0
			if board.hero_crossing_layer.get_children().any(func(g): return (g as Control).visible and not g.is_queued_for_deletion()):
				dt = (Time.get_ticks_msec() - t0) / 1000.0
				break
		_check(absf(dt - want) < 0.25, "DONE -> leurre (%d heros, vitesse %.1f) : 1er vol a %.2f s au lieu de %.2f s" % [n_town, spd, dt, want])
		_check(absf(tp - (want - board.STEP_POLLS_S - (board.TOWN_SCROLL_S if n_town >= 5 else 0.0))) < 0.25, "DONE -> plaque BAIT (%d heros, vitesse %.1f) : a %.2f s, hors vitesse attendu %.2f s" % [n_town, spd, tp, want - board.STEP_POLLS_S - (board.TOWN_SCROLL_S if n_town >= 5 else 0.0)])
		if n_town == 3: # les vols suivent la vitesse (VerticalScrollQueueComponent.cs:261-262) : chaque pas du plan dure BAIT_FLY x vitesse (ville de 3 : aucun defilement)
			var ts: Array = board._bait_plan.values().map(func(s): return float((s as Array)[0]))
			ts.sort()
			_check(ts.size() >= 2, "DONE -> leurre (vitesse %.1f) : %d pas de vol au plan, 2 au moins attendus" % [spd, ts.size()])
			for i in range(1, ts.size()):
				_check(absf((float(ts[i]) - float(ts[i - 1])) - board.BAIT_FLY * spd) < 0.001, "DONE -> leurre (vitesse %.1f) : vol %d a %.2f s apres le precedent au lieu de %.2f s" % [spd, i + 1, float(ts[i]) - float(ts[i - 1]), board.BAIT_FLY * spd])
		_cov("done_to_bait_%d%s" % [n_town, "" if spd == 1.0 else "_x%.1f" % spd])
		board._speed = board._speed_factor()

## Le test injecte des demi-secondes exactes. Ignorer le temps mural entre deux images simulees.
func _window_half_second() -> void:
	board._last_process_us = 0
	board._process(0.5)

func _check_windows() -> void:
	_tag = "[windows]"
	var gi := await _adventure_window_setup()
	if not _check(gi >= 0, "fenetres : Giant Size introuvable"):
		return
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var moves: Array = gm.legal_moves(0)
	if not _check(board._has_decision(moves) and moves.any(func(m): return m["type"] == "pass"), "fenetres : aucun sort jouable / pas de passe dans la fenetre construite"):
		return
	var cards := _hand_cards()
	_check(_yellow(cards[gi]), "fenetres : le sort jouable n'a pas de cadre dore")
	for i in cards.size():
		if bool((me["hand"][i] as Dictionary).get("isRoom", false)):
			_check(not _yellow(cards[i]), "fenetres : cadre dore sur une salle")
	_check(not board.pass_shown() and not board.btn_advance.is_visible_in_tree(), "fenetres : PASS TURN / GO visibles en aventure (flux APK)")
	_window_half_second()
	_check(board._win_bar.visible, "fenetres : barre de temps absente")
	var f0: float = board._win_bar.frac
	_window_half_second()
	_window_half_second()
	_window_half_second()
	_check(board._win_bar.visible and board._win_bar.frac < f0 and absf(board._win_bar.frac - (1.0 - 2.0 / 3.0)) < 0.08, "fenetres : la barre ne se vide pas a 3 s (frac %.2f)" % board._win_bar.frac)
	var bp: Vector2 = board._win_bar.global_position
	_check(bp.y > 0.0 and bp.y < 1000.0 and bp.x > 150.0 and bp.x < 1707.0, "fenetres : barre hors du plateau %s" % bp)
	# un glisser en cours fige la barre (APK : SlowDown pendant le zoom)
	board._zoom = Control.new()
	var f1: float = board._win_bar.frac
	_window_half_second()
	_check(is_equal_approx(board._win_bar.frac, f1), "fenetres : la barre avance pendant un zoom")
	if _check(is_instance_valid(board._zoom), "fenetres : zoom ferme pendant la pause"):
		board._zoom.free()
	board._zoom = null
	_window_half_second()
	_window_half_second()
	_check(str(gm.G["adventure"].get("pause")) == "pre-exit" and not board._win_bar.visible, "fenetres : la fin de la barre n'a pas fait passer la fenetre (pause=%s)" % str(gm.G["adventure"].get("pause")))
	_cov("window_adventure")
	# pile de sorts : sort adverse en attente, Counterspell jouable, 6 s
	await _new_game()
	board.set_process(false)
	board.win_time_scale = 1.0
	G = gm.G
	me = G["players"][0]
	((G["players"][1] as Dictionary)["hand"] as Array).clear()
	((G["players"][1] as Dictionary)["dungeon"] as Array).clear()
	var ci := _take_spell("BMA043") # Counterspell
	var spell: Dictionary = {}
	for sp in CardDB.spells:
		if str((sp as Dictionary).get("id", "")) == "BMA050":
			spell = (sp as Dictionary).duplicate(true)
	spell["isSpell"] = true
	G["stack"] = [{"id": "spell-BMA050-1", "type": "spell", "playerId": 1, "card": spell, "target": {}, "resolved": false}]
	G["stackPassed"] = {"1": true, 1: true}
	G["stackReturnPlayer"] = 1
	G["stackActivePlayer"] = 1
	G["activePlayer"] = 0
	board.refresh()
	await get_tree().process_frame
	if _check(ci >= 0 and gm.legal_moves(0).any(func(m): return m["type"] == "playSpell"), "pile : Counterspell non jouable sur la pile construite"):
		_check(board._stack_ui != null and board._stack_ui.get_child_count() == 1, "pile : le sort en attente n'est pas au centre")
		# APK : sort adverse a l'echelle 1 (zoom 350 x 490), mon sort a l'echelle de la main 0,5 ; plusieurs cartes = 0,6 espacees de 200 (SimplePositionComponent)
		var lay1: Array = board._stack_layout([{"type": "spell", "playerId": 1}])
		var lay0: Array = board._stack_layout([{"type": "spell", "playerId": board._my_pid()}])
		var lay3: Array = board._stack_layout([{"type": "spell", "playerId": 1}, {"type": "spell", "playerId": 0}, {"type": "spell", "playerId": 1}])
		_check(is_equal_approx(float(lay1[0]["k"]), 1.0) and is_equal_approx(float(lay0[0]["k"]), 0.5) and is_equal_approx(float(lay3[2]["k"]), 0.6) and is_equal_approx(float(lay3[2]["cx"]) - float(lay3[0]["cx"]), 600.0), "pile : disposition APK de la pile de sorts")
		_check(not board.pass_shown(), "pile : PASS TURN visible (flux APK : barre de temps)")
		_window_half_second()
		_check(board._win_bar.visible and absf(board._win_bar.position.x + board._win_bar.size.x / 2.0 - board.STACK_CX) < 3.0, "pile : barre au-dessus de la pile absente")
		var fr: float = board._win_bar.frac
		for i in 5:
			_window_half_second()
		_check(board._win_bar.visible and absf(board._win_bar.frac - (1.0 - 3.0 / 6.0)) < 0.1 and board._win_bar.frac < fr, "pile : la barre n'est pas a la moitie apres 3 s (%.2f)" % board._win_bar.frac)
		for i in 8:
			_window_half_second()
		_check((gm.G.get("stack", []) as Array).is_empty() or bool((gm.G.get("stackPassed", {}) as Dictionary).get("0", gm.G["stackPassed"].get(0, false))), "pile : la fin de la barre n'a pas fait passer le joueur")
		_cov("window_stack")

## Vrai glisser-deposer a la souris (push_input) : une salle vers l'emplacement dore, annulation sur la main, un sort vers sa cible,
## sort hors cible sans effet ; ni appui long ni clic droit sur la main ; un clic simple ne joue rien, le glisser joue un sort sans cible.
## Rect global (echelle comprise) d'un controle.
func _grect(c: Control) -> Rect2:
	var xf := c.get_global_transform()
	return Rect2(xf.origin, c.size * xf.get_scale())

## Zooms de l'APK declenches par le geste de l'APK a la souris (un tap = un clic) : meme taille / position que les frames de reference (docs/reference/apk_orig).
## Declencheurs C# : CardStackSlotComponent_TouchTap (salles), TouchPressed (boss, LEVEL UP), TouchTap (heros de la ville, file d'entree) ; CardHoverBehavior (main).
func _check_zoom_gestures() -> void:
	_tag = "[zoom-gestes]"
	await _new_game()
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	for i in 3:
		var r: Dictionary = (CardDB.rooms[i] as Dictionary).duplicate(true)
		r["faceDown"] = false
		(me["dungeon"] as Array).append([r])
	_foe_rooms(G)
	for st in (G["players"][1] as Dictionary)["dungeon"] as Array: # salles adverses face visible (face cachee : rien a montrer)
		for r in st as Array:
			(r as Dictionary)["faceDown"] = false
	var town: Array = G["town"]
	while town.size() < 3:
		town.append((CardDB.heroes[town.size()] as Dictionary).duplicate(true))
	board.refresh()
	for i in 4:
		await get_tree().process_frame
	var away := Vector2(960, 150) # clic dans le vide : ferme le zoom
	# tap sur une salle de mon donjon : cadre noir de la carte du dessus ~550 x 771 (tap_own_dungeon_room_brainsucker_hive_zoom : x 685..1236, y 217..987)
	var own: Array = board._dungeon_slots.filter(func(sl): return not (sl as DungeonSlot).current_stack.is_empty())
	if _check(not own.is_empty(), "zoom salle : aucune salle dans mon donjon"):
		await _click_at((own[0] as Control).get_global_rect().get_center())
		await _wait(0.6)
		if _check(board._zoom != null and board._zoom.get_child_count() > 0, "zoom salle : un clic sur ma salle ne zoome pas"):
			var r0 := _grect(board._zoom.get_child(0) as Control)
			_check(absf(r0.size.x - 550.0) <= 8.0 and absf(r0.size.y - 771.0) <= 12.0, "zoom salle : %s au lieu de ~550 x 771" % r0.size)
			_check(Rect2(0, 0, 1920, 1080).encloses(r0) and absf(r0.get_center().y - 600.0) <= 40.0, "zoom salle : position %s" % r0)
		await _click_at(away)
		_check(board._zoom == null, "zoom salle : le clic suivant ne ferme pas")
	# tap sur une salle adverse : meme zoom (CardStackSlotComponent_TouchTap, aucun cote)
	var foes: Array = board._foe_slots.filter(func(sl): return (sl as Control).visible and not (sl as Control).find_children("*", "CardUI", true, false).is_empty())
	if _check(not foes.is_empty(), "zoom salle adverse : aucune salle"):
		await _click_at((foes[0] as Control).get_global_rect().get_center())
		await _wait(0.6)
		if _check(board._zoom != null and board._zoom.get_child_count() > 0, "zoom salle adverse : un clic ne zoome pas"):
			var r1 := _grect(board._zoom.get_child(0) as Control)
			_check(absf(r1.size.x - 550.0) <= 8.0 and absf(r1.size.y - 771.0) <= 12.0, "zoom salle adverse : %s au lieu de ~550 x 771" % r1.size)
		await _click_at(away)
	# tap sur un heros de la ville : carte a gauche (x 450, TopLeftPanel_ShowHeroInTown), echelle 1
	var tcs: Array = board.town_container.get_children().filter(func(c): return not c.is_queued_for_deletion())
	if _check(tcs.size() >= 2, "zoom ville : pas assez de heros"):
		await _click_at((tcs[1] as Control).get_global_rect().get_center())
		await _wait(0.6)
		if _check(board._zoom != null, "zoom ville : un clic sur le heros ne zoome pas"):
			var r2 := _grect(board._zoom)
			_check(absf(r2.position.x - 450.0) <= 4.0 and absf(r2.size.x - 350.0) <= 4.0 and absf(r2.size.y - 490.0) <= 4.0, "zoom ville : %s au lieu de x 450, 350 x 490" % r2)
		await _click_at(away)
	# file d'entree, un seul heros : x1,3 au centre (DungeonFrameEntity.cs:382 -> ShowDungeonQueue)
	board._queue_clicked(1, [(CardDB.heroes[0] as Dictionary).duplicate(true)])
	await _wait(0.6)
	if _check(board._zoom != null, "zoom file : un seul heros ne zoome pas"):
		var r3 := _grect(board._zoom)
		_check(absf(r3.size.x - 455.0) <= 6.0 and absf(r3.get_center().x - 960.0) <= 4.0, "zoom file : %s au lieu de 455 de large au centre" % r3)
	await _click_at(away)
	# boss : appui (TouchPressed), a droite, bord droit 1736, ferme au clic suivant (frame levelup_button_tap : 460 de large)
	var spr: Control = board._lane[1]["sprite"]
	await _mouse(spr.get_global_rect().get_center(), true, false)
	await _wait(0.4)
	if _check(board._zoom != null, "zoom boss : l'appui sur le boss ne zoome pas"):
		var r4 := _grect(board._zoom)
		_check(absf(r4.end.x - 1736.0) <= 4.0 and absf(r4.size.x - 460.0) <= 6.0, "zoom boss : %s au lieu de 460 de large, bord droit 1736" % r4)
	await _mouse(spr.get_global_rect().get_center(), false, false)
	_check(board._zoom != null, "zoom boss : le relachement ferme le zoom (APK : TouchPressed)")
	await _click_at(away)
	# LEVEL UP : meme zoom, des l'appui (TopRightPanelEntity.cs:158 TouchPressed) ; le relachement ne le ferme pas
	var lb: Vector2 = board.levelup_btn.get_global_rect().get_center()
	await _mouse(lb, true, false)
	await _wait(0.4)
	if _check(board._zoom != null, "LEVEL UP : l'appui ne zoome pas (le zoom ne doit pas attendre le relachement)"):
		var r5 := _grect(board._zoom)
		_check(absf(r5.end.x - 1736.0) <= 4.0 and absf(r5.size.x - 460.0) <= 6.0 and absf(r5.end.y - 1082.0) <= 1.0, "LEVEL UP : %s au lieu de 460 de large, bord droit 1736, bas 1082 (B37)" % r5)
	_check(is_zero_approx(board._win_dt(1.0)), "B28 : barre ralentie hors ligne = arretee (ProgressBarBehavior.cs:194, IsPausedWhenSlowDown)")
	await _mouse(lb, false, false)
	_check(board._zoom != null, "LEVEL UP : le relachement ferme le zoom")
	await _click_at(away)
	_check(board._zoom == null, "LEVEL UP : le clic suivant ne ferme pas")
	# main : le survol seul fait la carte tenue (416 de large, pas de liseré or ni de halo ; frames longpress_*)
	await _new_game()
	board.skip_animations = false
	board.refresh()
	var hc := _hand_cards()
	if _check(hc.size() >= 3, "zoom main : main trop courte"):
		var card := hc[2] as CardUI
		card.set_hovered(true) # le curseur reel n'existe pas en headless
		await _wait(1.0)
		var rh := _grect(card)
		_check(absf(rh.size.x - 420.0) <= 8.0, "zoom main : carte tenue de %.0f de large (APK : ~416)" % rh.size.x)
		_check(card.glow_rect == null or not card.glow_rect.visible, "zoom main : halo or sur la carte tenue (absent de l'APK)")
		_check(card.border.border_color != Color(1.0, 0.85, 0.2, 1.0), "zoom main : liseré or sur la carte tenue (absent de l'APK)")
		card.set_hovered(false)
	_cov("zoom_gestures")

func _check_drag_and_zoom() -> void:
	_tag = "[drag]"
	await _new_game()
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var hand: Array = me["hand"]
	var dsize: int = (me["dungeon"] as Array).size()
	var idx := -1
	for i in hand.size():
		if gm.can_build_room_at(0, i, dsize) and not bool((hand[i] as Dictionary).get("advanced", false)):
			idx = i
	if not _check(idx >= 0, "glisser : aucune salle construisible"):
		return
	hand.push_back(hand.pop_at(idx)) # la carte a glisser est la derniere : au premier plan de l'eventail
	idx = hand.size() - 1
	board.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	var card: CardUI = _hand_cards()[idx]
	var start := card.get_global_rect().get_center()
	var n_hand := hand.size()
	# salle : annulation (relache sur la main)
	await _mouse(start, true, false)
	await _mouse(start + Vector2(0, -40), false, true, MOUSE_BUTTON_MASK_LEFT)
	await _mouse(Vector2(start.x, 700), false, true, MOUSE_BUTTON_MASK_LEFT) # CardExtractBehavior : la carte sort de la main au-dessus de y 797
	_check(not board._drag.is_empty(), "glisser : pas de glisser en cours au-dessus de la limite de la main")
	var frames: Array = board._drag.get("frames", [])
	var n_frames := _n_build_targets(0, idx) # le prochain emplacement libre + les salles recouvrables (Boss.CanBuildRoom)
	_check(frames.size() == n_frames and n_frames == 1 + dsize, "glisser : %d emplacements dores pour une salle (%d attendus)" % [frames.size(), 1 + dsize])
	var prev: Control = board._drag.get("preview")
	_check(prev != null and absf(prev.size.x - (board.HAND_CARD.x + 8.0)) < 1.0, "glisser : la carte tiree n'a pas la taille de la main (APK : NormalScale)")
	await _mouse(start, false, false) # sur la main (y >= 940, CardExtractBehavior.cs:~176 upperLimit) : annule
	_check(board._drag.is_empty() and (me["hand"] as Array).size() == n_hand and (me["dungeon"] as Array).size() == dsize, "glisser : relacher sur la main doit annuler")
	_check(board.hand_layer.get_children().filter(func(c): return not c.is_queued_for_deletion() and c.modulate.a < 0.5).is_empty(), "glisser : la carte annulee n'est pas revenue dans la main")
	# salle : depot sur l'emplacement dore
	card = _hand_cards()[idx]
	start = card.get_global_rect().get_center()
	var slot_c: Vector2 = (board._dungeon_slots[maxi(0, DUNGEON_N - dsize - 1)] as Control).get_global_rect().get_center() # le prochain emplacement libre
	await _mouse(start, true, false)
	for k in range(1, 7):
		await _mouse(start.lerp(slot_c, float(k) / 6.0), false, true, MOUSE_BUTTON_MASK_LEFT)
	_check(not board._drag.is_empty(), "glisser : salle - glisser perdu en route")
	await _wait(0.6) # le centre de la carte rejoint le doigt (CardRotationBehavior.cs:86-96 : 18 x dt par image)
	# APK : l'emplacement survole par la carte porte card_border_yellow_glow_scaled, les autres card_border_yellow_scaled (BuildRoomHandSceneBehavior.cs:120-127)
	var glows: Array = board._ui_layer.find_children("SlotGlow", "TextureRect", true, false).filter(func(f): return not f.is_queued_for_deletion() and str((f as TextureRect).texture.resource_path).ends_with("card_border_yellow_glow_scaled.webp"))
	_check(glows.size() == 1, "glisser : %d emplacements au cadre lumineux sous la carte (1 attendu)" % glows.size())
	var slot_fx: Array = _emitting(board._ui_layer)
	_check(slot_fx.size() == 1 and (slot_fx[0] as Node).get_parent() == glows[0], "glisser : seul l'emplacement survole emet (BuildRoomHandSceneBehavior.cs:125-132), %d emetteur(s)" % slot_fx.size())
	await _mouse(slot_c, false, false)
	_check((me["dungeon"] as Array).size() == dsize + 1 and (me["hand"] as Array).size() == n_hand - 1, "glisser : la salle n'a pas ete construite sur l'emplacement vise")
	_check(board._drag.is_empty() and board._ui_layer.find_children("GoldFrame", "Control", true, false).is_empty(), "glisser : cadres dores restes apres le depot")
	_cov("drag_room")
	# sorts : Freeze (n'importe quelle phase, cible = une salle), deux salles posees = deux cibles
	await _new_game()
	G = gm.G
	me = G["players"][0]
	var protos: Array = CardDB.rooms.filter(func(r): return not bool((r as Dictionary).get("advanced", false)))
	for k in 2:
		var pr: Dictionary = (protos[k] as Dictionary).duplicate(true)
		pr["faceDown"] = false
		(me["dungeon"] as Array).push_front([pr])
	var gi := _take_spell("BMA046")
	if not _check(gi >= 0, "glisser : Freeze introuvable"):
		return
	board.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	var cands: Array = gm.legal_moves(0).filter(func(m): return m["type"] == "playSpell" and int(m["args"][0]) == gi)
	if not _check(cands.size() >= 2, "glisser : Freeze a %d cibles (2+ attendues)" % cands.size()):
		return
	card = _hand_cards()[gi]
	start = card.get_global_rect().get_center()
	var n_before: int = (me["hand"] as Array).size()
	# relache hors cible (plusieurs cibles) : rien ne se joue
	await _mouse(start, true, false)
	for k in range(1, 5):
		await _mouse(start.lerp(Vector2(300, 300), float(k) / 4.0), false, true, MOUSE_BUTTON_MASK_LEFT)
	var nf: int = (board._drag.get("frames", []) as Array).size()
	_check(nf >= 2, "glisser : %d cibles dorees pour Freeze (2+ attendues)" % nf)
	await _mouse(Vector2(300, 300), false, false)
	_check((me["hand"] as Array).size() == n_before and (gm.G.get("stack", []) as Array).is_empty(), "glisser : un sort lache hors cible a ete joue")
	# relache sur la salle ciblee
	card = _hand_cards()[gi]
	start = card.get_global_rect().get_center()
	var tgt_slot: DungeonSlot = null
	for sl in board._dungeon_slots:
		if not (sl as DungeonSlot).current_stack.is_empty():
			tgt_slot = sl
			break
	var tc := tgt_slot.get_global_rect().get_center()
	await _mouse(start, true, false)
	for k in range(1, 7):
		await _mouse(start.lerp(tc, float(k) / 6.0), false, true, MOUSE_BUTTON_MASK_LEFT)
	await _mouse(tc, false, false)
	_check((me["hand"] as Array).size() == n_before - 1, "glisser : le sort lache sur sa cible n'a pas ete joue")
	await _drain()
	var fz = tgt_slot.find_child("Frozen", true, false)
	_check(fz != null and fz.visible, "glace : la salle ciblee par Freeze n'est pas couverte de glace")
	_cov("drag_spell")
	# I-05 / I-06 : sur une carte de la main l'APK n'a NI appui long NI clic droit (LongTouchBehavior n'existe que sur le carrousel du choix du boss) : maintenir 1,0 s
	# ou cliquer a droite ne zoome rien et ne joue rien ; le zoom de la main est le survol (CardHoverBehavior) et le glisser.
	board.refresh()
	await get_tree().process_frame
	card = _hand_cards()[_hand_cards().size() - 1]
	start = card.get_global_rect().get_center()
	var s0 := _sig()
	await _mouse(start, true, false)
	await _wait(1.3)
	_check(board._zoom == null and board.hand_layer.modulate.r > 0.99 and board._drag.is_empty(), "appui de 1,0 s sur la main : l'APK n'a pas d'appui long (zoom=%s)" % str(board._zoom))
	await _mouse(start, false, false)
	_check(board._zoom == null and _sig() == s0, "appui de 1,0 s sur la main : le relachement ne doit rien jouer")
	await _right_click(start, true)
	_check(board._zoom == null and board._drag.is_empty(), "clic droit sur la main : rien (pas d'appui long a la souris)")
	await _right_click(start, false)
	_check(board._zoom == null and _sig() == s0, "clic droit sur la main : rien ne doit etre joue")
	# l'appui long de 1,0 s annule par TOUT mouvement existe sur le carrousel du choix du boss seulement : voir _check_boss_flip
	_cov("no_long_press_on_hand")
	# relachement jamais livre (pointeur hors fenetre) : la perte de focus abandonne l'appui, le rafraichissement suivant reconstruit la main
	board.refresh()
	await get_tree().process_frame
	card = _hand_cards()[_hand_cards().size() - 1]
	await _mouse(card.get_global_rect().get_center(), true, false)
	board.refresh()
	_check(not board._press.is_empty() and is_instance_valid(card) and card in _hand_cards(), "appui en cours : la main doit rester figee")
	board.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	board.refresh()
	await get_tree().process_frame
	_check(board._press.is_empty() and not (is_instance_valid(card) and card in _hand_cards()), "perte de focus : l'appui doit etre abandonne et la main reconstruite")
	await _mouse(Vector2(5, 5), false, false) # relachement tardif sans effet
	# I-05 : un clic simple sur la carte ne joue rien ; le sort sans cible se joue en le glissant au-dessus de la main (vrais evenements souris)
	await _new_game()
	G = gm.G
	me = G["players"][0]
	var mi := _take_spell("BMA050")
	_foe_rooms(G)
	board.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	var nh: int = (me["hand"] as Array).size()
	var pc: Vector2 = _hand_cards()[mi].get_global_rect().get_center()
	await _click_at(pc)
	_check((me["hand"] as Array).size() == nh and (G.get("stack", []) as Array).is_empty() and board._zoom == null, "clic : une carte de la main ne doit rien jouer a la souris")
	_cov("no_click_play")
	await _drag(pc, Vector2(960, 420))
	_check((me["hand"] as Array).size() == nh - 1, "glisser : le sort sans cible n'a pas ete joue a la souris")
	await _drain()
	_cov("drag_play_spell")

## Ecarts APK refermes : colonne HEROES IN TOWN (glisser / molette / arrivee d'un heros), carrousel pour les choix de cartes, bulle de l'adversaire
## (un appui montre la carte jouee), construction par-dessus une salle sans donjon plein (Boss.CanBuildRoom : l'emplacement libre est un choix).
func _check_apk_gaps() -> void:
	_tag = "[gaps]"
	await _new_game()
	board.set_process(false)
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var foe: Dictionary = G["players"][1]
	# --- HEROES IN TOWN : 5 heros depassent la colonne ; molette, glisser, et un nouvel arrivant est amene a l'ecran
	var town: Array = G["town"]
	while town.size() < 5:
		town.append((CardDB.heroes[town.size()] as Dictionary).duplicate(true))
	board.refresh()
	for i in 4:
		await get_tree().process_frame
	var sc: ScrollContainer = board._town_scroll
	_check(sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page > 10.0, "ville : %d heros ne depassent pas la colonne" % town.size())
	sc.scroll_vertical = 0
	var centre := sc.get_global_rect().get_center()
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = centre
	wheel.global_position = centre
	board._input(wheel)
	_check(sc.scroll_vertical > 0, "ville : la molette ne defile pas la colonne")
	sc.scroll_vertical = 0
	var s0 := _sig()
	await _drag(centre, centre + Vector2(0, -150))
	_check(sc.scroll_vertical > 100 and board._zoom == null and _sig() == s0, "ville : glisser 150 px vers le haut -> defilement %d" % sc.scroll_vertical)
	sc.scroll_vertical = 0
	town.append((CardDB.heroes[town.size()] as Dictionary).duplicate(true))
	board.refresh()
	for i in 4:
		await get_tree().process_frame
	var last: Control = board.town_container.get_child(0) # le dernier arrive est en haut de la colonne (VerticalScrollQueueComponent.CreateReorderTask)
	_check(sc.scroll_vertical == 0 and sc.get_global_rect().grow(2.0).encloses(last.get_global_rect()), "ville : le heros arrive n'est pas amene a l'ecran (defilement %d)" % sc.scroll_vertical)
	_cov("town_scroll")
	# --- bulle « HAS PLAYED A ... » de l'adversaire : un appui montre la carte (au centre), le clic suivant la ferme
	var spell: Dictionary = ((G["decks"]["spells"] as Array)[0] as Dictionary).duplicate(true)
	(foe["hand"] as Array).append(spell)
	board._notice_reset()
	board._notice_ai(1, {"type": "playSpell", "args": [(foe["hand"] as Array).size() - 1, {}]})
	if _check(board._notice != null and is_instance_valid(board._notice) and board._notice.mouse_filter == Control.MOUSE_FILTER_STOP, "bulle de sort adverse : pas cliquable"):
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		board._notice.gui_input.emit(tap)
		if _check(board._zoom != null and Rect2(0, 0, 1920, 1080).encloses(Rect2(board._zoom.position, board._zoom.size)), "bulle : l'appui ne montre pas la carte"):
			board.refresh()
			_check(board._zoom != null, "bulle : le zoom ne survit pas a un refresh")
			board._input(tap)
			_check(board._zoom == null, "bulle : le clic suivant ne ferme pas le zoom")
	var room: Dictionary = (CardDB.rooms[0] as Dictionary).duplicate(true)
	room["faceDown"] = false
	(foe["dungeon"] as Array).push_front([room])
	board._notice_reset()
	board._notice_ai(1, {"type": "activateRoom", "args": [0]})
	_check(board._notice != null and is_instance_valid(board._notice) and board._notice.mouse_filter == Control.MOUSE_FILTER_STOP, "bulle de capacite de salle adverse : pas cliquable")
	_cov("notice_tap")
	# Bottomless Pit (« Destroy this Room ») : le zoom de la bulle porte le cadre rouge card_border_red (ShowBubleDetail, GamePlayBaseScene.cs:1249-1260)
	var pit: Dictionary = {}
	for rc in CardDB.rooms:
		if str((rc as Dictionary).get("id", "")) == "BMA027":
			pit = (rc as Dictionary).duplicate(true)
	pit["faceDown"] = false
	(foe["dungeon"] as Array).push_front([pit])
	board._notice_reset()
	board._notice_ai(1, {"type": "activateRoom", "args": [0]})
	var tap2 := InputEventMouseButton.new()
	tap2.button_index = MOUSE_BUTTON_LEFT
	tap2.pressed = true
	board._notice.gui_input.emit(tap2)
	var red := false
	for t in (board._zoom.find_children("*", "TextureRect", true, false) if board._zoom != null else []):
		red = red or ((t as TextureRect).texture != null and (t as TextureRect).texture.resource_path.ends_with("card_border_red.webp"))
	_check(red, "bulle de capacite « Destroy this Room » : le zoom n'a pas le cadre rouge")
	board._zoom_hide()
	(foe["dungeon"] as Array).pop_front() # retire Bottomless Pit
	# degel : le voile de glace s'efface en fondu de 0,5 s au lieu de disparaitre (CardStackSlotComponent.cs:98)
	var fcard: CardUI = (load("res://godot/scenes/Card.tscn") as PackedScene).instantiate()
	board.add_child(fcard)
	fcard.set_frozen(true, false)
	fcard.set_frozen(false, true)
	var ghost = fcard.find_child("Frozen", true, false)
	_check(ghost != null and ghost.visible and fcard._frozen == null, "degel : le voile de glace doit rester le temps de son fondu")
	fcard.queue_free()
	# --- choix de cartes : carrousel central ; autre chose que des cartes : boutons pierre
	var was_skip: bool = board.skip_animations
	board.skip_animations = false
	G["pendingChoice"] = {"type": "ui-test", "playerId": 0, "message": "Choose one Hero", "optional": true, "options": [{"card": town[0]}, {"card": town[1]}, {"card": town[2]}]}
	board.refresh()
	await get_tree().process_frame
	var btn: Button = board._popup.get_node_or_null("CardsContinue") if board._popup != null else null
	if _check(board._popup_kind == "choice" and btn != null, "choix de cartes : pas de carrousel (popup=%s)" % board._popup_kind):
		var cards: Array = board._popup.get_children().filter(func(c): return c is CardUI)
		_check(btn.disabled and cards.all(func(c): return not c.visible and c.get_global_rect().get_center().is_equal_approx(Vector2(Vp.left_edge(),1080)) and is_equal_approx(c.scale.x, 0.4 / 0.7)), "carrousel : origine et taille de creation des cartes")
		await _wait(0.35)
		_check(btn.disabled and cards.all(func(c): return not c.visible), "carrousel : depart avant le delai de 600 ms")
		await _wait(0.31)
		_check(cards[0].visible and not cards[1].visible and cards[0].get_global_rect().get_center().x < board.DISCARD_CX and cards[0].scale.x < 1.0, "premiere carte seule en vol depuis le coin gauche")
		await _wait(1.55)
		_check(absf(cards[0].get_rect().get_center().x - (board.DISCARD_CX - 250.0)) < 0.11, "recentrage du selecteur a trois cartes")
		_check(is_equal_approx(board._choice_spacing(2), 1000.0 / 3.0), "espacement du selecteur a deux cartes")
		_check(not btn.disabled and cards.all(func(c): return absf(c.position.y - board.DISCARD_TOP) <= 0.11), "carrousel : arrivee des trois cartes")
		_check(cards.size() == 3 and btn.visible and btn.text == "SKIP", "carrousel : %d cartes, bouton %s/%s (3, SKIP attendus)" % [cards.size(), btn.visible, btn.text])
		for c in cards:
			_check(Rect2(0, 0, 1920, 1080).encloses((c as Control).get_global_rect()), "carrousel : carte hors ecran %s" % (c as Control).get_global_rect())
		(cards[1] as CardUI).card_clicked.emit(null)
		_check(btn.text == "CONTINUE" and _glow(cards[1]) and not _glow(cards[0]), "carrousel : la carte choisie n'a pas de halo / CONTINUE absent")
		board._boss_zoom(1)
		_check(board._zoom != null and board._zoom.z_index + board._ui_layer.z_index > board._popup.z_index + cards[1].z_index, "zoom du boss masque par le choix")
		board._zoom_hide()
		_cov("cards_carousel")
	board.skip_animations = was_skip
	G["pendingChoice"] = {"type": "ui-test", "playerId": 0, "message": "Pick a side", "options": [{"label": "Left"}, {"label": "Right"}]}
	board.refresh()
	await get_tree().process_frame
	_check(board._popup_kind == "choice" and board._popup.get_node_or_null("CardsContinue") == null and _buttons(board._popup).size() == 2, "choix sans cartes : les boutons pierre doivent rester")
	G.erase("pendingChoice")
	board._popup_close()
	board.refresh()
	# --- A3 : salle ordinaire par-dessus une salle visible, donjon non plein ; un clic demande l'emplacement (le libre compris)
	var idx := -1
	for i in (me["hand"] as Array).size():
		var hc: Dictionary = (me["hand"] as Array)[i]
		if bool(hc.get("isRoom", false)) and not bool(hc.get("advanced", false)) and not bool(hc.get("isMiniboss", false)):
			idx = i
			break
	if not _check(idx >= 0, "A3 : aucune salle ordinaire en main"):
		return
	var host: Dictionary = (CardDB.rooms[1] as Dictionary).duplicate(true)
	host["faceDown"] = false
	(me["dungeon"] as Array).push_front([host])
	board.refresh()
	var dn: int = (me["dungeon"] as Array).size()
	var mvs := gm.legal_moves(0).filter(func(m): return m["type"] == "buildRoom" and int(m["args"][0]) == idx)
	var n_over := mvs.filter(func(m): return (m["args"] as Array).size() > 1).size()
	if not _check(dn < 5 and n_over >= 1 and mvs.size() == n_over + 1, "A3 : %d coups de construction (%d par-dessus) pour un donjon de %d salles" % [mvs.size(), n_over, dn]):
		return
	# I-05 : plus de menu « construire par-dessus » au clic ; la salle se lache sur la salle visible (ou sur l'emplacement libre) comme dans l'APK
	var over_mv: Dictionary = mvs.filter(func(m): return (m["args"] as Array).size() > 1 and m["args"][1] != null)[0]
	var ti := int((over_mv["args"] as Array)[1])
	var hand_n: int = (me["hand"] as Array).size()
	var h0: int = ((me["dungeon"] as Array)[ti] as Array).size()
	(_hand_cards()[idx] as CardUI).card_clicked.emit(null)
	await get_tree().process_frame
	_check((me["hand"] as Array).size() == hand_n and board._tgt.is_empty() and board._popup_kind == "", "A3 : un clic sur la salle de la main ne doit rien proposer")
	var at := _room_drop_pos(idx, ti)
	if _check(at.x >= 0.0 and _drag_card(idx, at), "A3 : la salle n'a pas pu etre glissee sur la salle %d" % ti):
		_check((me["hand"] as Array).size() == hand_n - 1 and ((me["dungeon"] as Array)[ti] as Array).size() == h0 + 1 and (me["dungeon"] as Array).size() == dn, "A3 : la salle n'a pas ete posee par-dessus la salle %d" % ti)
		_cov("build_over_not_full")

## PASS TURN : tant qu'une salle peut etre construite, le 1er appui montre la bulle de mon boss, le 2e confirme ; apres ma construction
## avec un sort jouable, PASS TURN devient DONE!.
func _check_done_and_warning() -> void:
	_tag = "[done]"
	await _new_game()
	board.set_process(false)
	var s0 := _sig()
	_check(board.btn_pass.is_visible_in_tree(), "mise en garde : PASS TURN absent en construction")
	_check((board.btn_pass as TextureButton).texture_normal == board._tex(board.TEX_PASS), "PASS TURN : avant ma pose le bouton doit etre PASS TURN (BuildRoomHandSceneBehavior.cs:115)")
	board._on_pass_pressed()
	_check(board._warn != null and _sig() == s0, "mise en garde : la bulle n'apparait pas au 1er appui (ou la partie a avance)")
	var lbls: Array = board._warn.find_children("*", "Label", true, false)
	_check(lbls.size() == 1 and (lbls[0] as Label).text.replace("\n", " ") == "HEY! YOU CAN BUILD A ROOM! STILL WANT TO PASS?", "mise en garde : texte de la bulle")
	board._on_pass_pressed()
	_check(board._warn == null and _sig() != s0, "mise en garde : le 2e appui doit passer")
	_cov("pass_warning")
	# Aucune salle constructible : PASS TURN demande quand meme deux appuis (DoneButtonEntity.cs:118-143), sans bulle (GamePlayBaseScene.cs:259-269)
	await _new_game()
	board.set_process(false)
	var hand0: Array = gm.G["players"][0]["hand"]
	gm.G["players"][0]["hand"] = hand0.filter(func(c): return not bool((c as Dictionary).get("isRoom", false)))
	board.refresh()
	s0 = _sig()
	board._on_pass_pressed()
	_check(board._warn == null and _sig() == s0, "PASS TURN sans salle constructible : le 1er appui ne doit ni passer ni montrer la bulle")
	board._on_pass_pressed()
	_check(board._warn == null and _sig() != s0, "PASS TURN sans salle constructible : le 2e appui doit passer")
	await _new_game()
	board.set_process(false)
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var ki := _take_spell("BMA049") # Kobold Strike : sans cible, jouable en construction -> fenetre de sorts apres ma construction
	board.refresh()
	var built := false
	var hand: Array = me["hand"]
	for i in hand.size():
		if (hand[i] as Dictionary).get("isRoom", false) and gm.can_build_room_at(0, i, (me["dungeon"] as Array).size()):
			built = _drag_card(i, _room_drop_pos(i)) # la salle se pose en la glissant sur l'emplacement libre
			break
	if not _check(built, "DONE : aucune salle construisible"):
		return
	await get_tree().process_frame
	# APK : poser la salle ne finit pas le tour ; le bouton DONE! le finit, et le joueur peut encore jouer un sort avant
	if _check(not gm.G.has("buildWindow") and ki >= 0 and gm.active_player() == 0 and int(me.get("buildsThisTurn", 0)) == 1, "DONE : la pose a rendu la main (ou ouvert la fenetre)"):
		var tex_done: Texture2D = board._tex(board.TEX_DONE)
		_check(board.btn_pass.is_visible_in_tree() and (board.btn_pass as TextureButton).texture_normal == tex_done, "DONE : le bouton doit etre DONE! apres ma pose")
		_check(gm.legal_moves(0).any(func(m): return m["type"] == "playSpell") and gm.legal_moves(0).any(func(m): return m["type"] == "passBuild") and not gm.legal_moves(0).any(func(m): return m["type"] == "buildRoom"), "DONE : sorts et DONE seulement apres la pose")
		var s1 := _sig()
		board._on_pass_pressed()
		_check(board._warn == null and _sig() != s1 and (gm.active_player() != 0 or gm.G.has("buildWindow") or str(gm.G["phase"]) != "build"), "DONE : le bouton DONE! ne termine pas le tour")
		if gm.G.has("buildWindow"): # l'IA construit apres moi : fenetre de sorts avant la revelation, un 2e DONE! la ferme
			# (l'IA y joue aussi : un sort ou une capacite de sa part ouvre une Spell Battle / un choix a resoudre avant que DONE! ne ferme la fenetre)
			for _k in 12:
				if not gm.G.has("buildWindow"):
					break
				s1 = _sig()
				board._on_pass_pressed()
				board._process(0.6)
				await get_tree().process_frame
			_check(not gm.G.has("buildWindow"), "DONE : le bouton DONE! ne referme pas la fenetre")
		_cov("done_button")

## Relecture film APK / port : depot d'une salle (E4), ville tenue pendant la pioche (E3), revelation des salles avant la phase BAIT (E2).
func _check_turn_order() -> void:
	_tag = "[turn-order]"
	Engine.time_scale = 1.0 # les durees de l'APK sont mesurees en temps reel
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	board.refresh()
	var me: Dictionary = gm.G["players"][0]
	var bi := -1
	for i in (me["hand"] as Array).size():
		if ((me["hand"] as Array)[i] as Dictionary).get("isRoom", false) and gm.can_build_room_at(0, i, (me["dungeon"] as Array).size()):
			bi = i
			break
	if not _check(bi >= 0, "ordre du tour : aucune salle construisible"):
		return
	# E4 : seul un emplacement en surbrillance recoit la salle (HighLightBuildableSlots + FindHoverBuildableSlot) ; ailleurs elle retourne en main
	var good := _room_drop_pos(bi)
	var far: DungeonSlot = null
	for sl in board._dungeon_slots:
		var d := sl as DungeonSlot
		if d.current_stack.is_empty() and d.get_global_rect().get_center() != good:
			far = d
			break
	if _check(far != null, "depot : aucun emplacement libre non adjacent"):
		var n0 := (me["dungeon"] as Array).size()
		_check(_drag_card(bi, far.get_global_rect().get_center()), "depot : la salle n'a pas pu etre glissee")
		_check((me["dungeon"] as Array).size() == n0, "depot : une salle lachee sur un emplacement libre non surligne ne doit pas se poser")
		_check(_drag_card(bi, good) and (me["dungeon"] as Array).size() == n0 + 1, "depot : la salle lachee sur l'emplacement surligne doit se poser")
		_cov("drop_lit_only")
	# E3 : la pioche d'abord, puis les heros arrivent en ville (DoNextStepAndRefresh : CreateRefreshHandTask avant topLeftPanel.Refresh), PASS TURN apres
	var sig0: String = board._town_sig
	(me["hand"] as Array).append(CardDB.rooms[0].duplicate(true))
	(gm.G["town"] as Array).append((CardDB.heroes[0] as Dictionary).duplicate(true))
	board.refresh()
	_check(board._flow_busy() and board._town_sig == sig0, "pioche : la ville ne doit pas changer tant que la carte vole")
	board._draw_clear()
	board.refresh()
	_check(not board._flow_busy() and board._town_sig != sig0, "pioche : la ville doit se mettre a jour une fois la carte arrivee")
	_cov("town_after_draw")
	# E2 : DONE -> la revelation des salles (0,8 s) se joue sous la plaque BUILD, puis seulement la plaque BAIT
	var build_tex: Texture2D = board._tex(board.PHASE_BANNERS["build"])
	_check(board._rooms_to_reveal(), "revelation : la salle posee doit etre face cachee avant DONE")
	for _k in 12:
		if str(gm.G["phase"]) != "build":
			break
		board._on_pass_pressed()
		board._process(0.6)
		await get_tree().process_frame
	if _check(str(gm.G["phase"]) != "build", "revelation : la phase de construction ne s'est pas terminee"):
		var t0 := Time.get_ticks_msec()
		var in_town: int = board.town_container.get_child_count()
		var n_fly := 0
		for q in [board.view_pid, board.foe_pid]:
			n_fly += (gm.G["players"][q]["entrance"] as Array).size()
		await _wait(0.4)
		# E1 : chaque heros reste dans la colonne jusqu'au depart de son vol
		_check(board._town_hold and board.town_container.get_child_count() == in_town and board.town_container.get_children().all(func(c): return (c as Control).modulate.a == 1.0), "leurre : les heros de la ville doivent rester en place pendant le retournement")
		await _wait(0.3)
		_check(board.phase_banner.texture == build_tex, "revelation : la plaque BUILD doit rester pendant le retournement des salles") # le retournement dure 0,8 s
		await _wait(board._bait_delay + 0.3 - float(Time.get_ticks_msec() - t0) / 1000.0) # 1er vol parti (_bait_delay, voir _check_done_to_bait), pas encore le 2e (+ 1,0 s)
		var gone: int = board.town_container.get_children().filter(func(c): return (c as Control).modulate.a == 0.0).size()
		_check(gone == 1 and board._town_hold, "leurre : au 1er vol, seule la carte de ce heros quitte la colonne (%d parties)" % gone)
		if n_fly >= 2:
			await _wait(1.0)
			gone = board.town_container.get_children().filter(func(c): return (c as Control).modulate.a == 0.0).size()
			_check(gone == 2, "leurre : au 2e vol, la carte du 2e heros quitte la colonne (%d parties)" % gone)
		_cov("town_hero_leaves_at_flight")
		await _wait(1.4)
		_check(board.phase_banner.texture != build_tex, "revelation : la plaque BAIT / ADVENTURE doit suivre le retournement")
		_cov("reveal_before_bait")

## Leurre sans aucun heros a envoyer : la plaque BAIT PHASE s'affiche quand meme (PhaseTitleControl.Refresh), puis celle de l'aventure.
func _check_bait_empty() -> void:
	_tag = "[bait-empty]"
	await _new_game()
	Engine.time_scale = 1.0
	board.set_process(false)
	board.skip_animations = false
	for q in gm.G["players"]:
		(gm.G["players"][q] as Dictionary)["entrance"] = []
	_reveal_all(gm.G)
	board.refresh()
	gm.G["phase"] = "adventure"
	board.refresh()
	await _wait(0.7)
	_check(board.phase_banner.texture == board._tex(board.PHASE_BANNERS["bait"]), "leurre sans heros : la plaque BAIT PHASE doit s'afficher")
	await _wait(2.0)
	_check(board.phase_banner.texture == board._tex(board.PHASE_BANNERS["adventure"]), "leurre sans heros : la plaque de l'aventure suit")
	_cov("bait_empty_banner")

## Salle adverse posee en attente (cadre du haut) : elle attend a son decalage d'attente, glisse a sa place a la revelation (MovePendingRoomToRightPlace, avant le retournement), puis se retourne.
func _check_pending_slide() -> void:
	_tag = "[pending-slide]"
	await _new_game()
	Engine.time_scale = 1.0
	board.set_process(false)
	board.skip_animations = false
	var foe_pid: int = board.foe_pid
	var dun: Array = gm.G["players"][foe_pid]["dungeon"]
	dun.clear()
	for i in 3:
		dun.append([(CardDB.rooms[i] as Dictionary).duplicate(true)])
	board.refresh()
	await get_tree().process_frame
	var pend: Dictionary = (CardDB.rooms[3] as Dictionary).duplicate(true)
	pend["faceDown"] = true
	(dun[2] as Array).append(pend) # posee par-dessus la pile 2 : decalage d'attente non nul
	board.refresh()
	var fk := "%d:%d" % [foe_pid, 2]
	var off := float(board._foe_pend_off.get(fk, 0.0))
	_check(is_equal_approx(off, -420.0), "salle adverse en attente : decalage attendu -420 px, obtenu %s" % str(off))
	var pid_s := str(pend.get("id", ""))
	var find_room := func() -> CardUI:
		for sl in board._foe_slots:
			for c in (sl as Control).get_children():
				if c is CardUI and str((c as CardUI).card_dict.get("id", "")) == pid_s:
					return c as CardUI
		return null
	var room: CardUI = find_room.call()
	if not _check(room != null, "salle adverse en attente : carte introuvable"):
		return
	var rest: float = (board.SLOT_SIZE.x - DungeonSlot.CARD_SIZE.x) / 2.0
	_check(is_equal_approx(room.position.x, rest + off), "salle adverse en attente : posee a son decalage (%.1f, attendu %.1f)" % [room.position.x, rest + off])
	await _wait(0.4)
	_check(is_equal_approx(room.position.x, rest + off), "salle adverse en attente : elle ne doit pas glisser a la pose (%.1f)" % room.position.x)
	_check(absf(board._foe_slide_s() - 420.0 / 1440.0) < 0.001, "revelation : la glissade (%.3f s) s'ajoute a l'attente" % board._foe_slide_s())
	pend["faceDown"] = false
	board.refresh()
	room = find_room.call()
	if not _check(room != null, "salle adverse revelee : carte introuvable"):
		return
	_check(not is_equal_approx(room.position.x, rest), "revelation : la salle adverse part de son decalage (%.1f)" % room.position.x)
	await _wait(0.1)
	_check(is_equal_approx(room.scale.x, 175.0 / DungeonSlot.CARD_SIZE.x), "revelation : le retournement attend la fin de la glissade (echelle %.2f)" % room.scale.x)
	await _wait(0.3)
	_check(is_equal_approx(room.position.x, rest), "revelation : la salle adverse est arrivee a sa place (%.1f)" % room.position.x)
	_cov("pending_slide")

## Corrections de relecture : reprise d'une pose (pas de pioche animee), cle PASS TURN par siege, pioche coupee au changement de siege,
## RULES en ColorFade (la visionneuse reste sous le fondu), nouvel ordre de transition refuse pendant un fondu et voile qui bloque les clics.
func _check_review_fixes() -> void:
	_tag = "[review]"
	await _new_game()
	board.set_process(false)
	board.skip_animations = false # la pioche animee est coupee en mode sans animation : elle doit l'etre ici aussi pour la reprise
	board.refresh()
	var me: Dictionary = gm.G["players"][0]
	var hand: Array = me["hand"]
	var bi := -1
	for i in hand.size():
		if (hand[i] as Dictionary).get("isRoom", false) and gm.can_build_room_at(0, i, (me["dungeon"] as Array).size()):
			bi = i
			break
	if _check(bi >= 0, "reprise : aucune salle construisible"):
		_check(_drag_card(bi, _room_drop_pos(bi)), "reprise : la salle n'a pas pu etre glissee")
		await get_tree().process_frame
		var und: Array = gm.legal_moves(0).filter(func(m): return m["type"] == "undoBuild")
		if _check(not und.is_empty(), "reprise : pas de coup undoBuild apres la pose"):
			var n0 := (me["hand"] as Array).size()
			var di := int((und[0]["args"] as Array)[0])
			# P-A32 : l'appui sur la pose en attente la reprend ET la glisse (CardExtractBehavior.CardEntity_TouchPressed) ; un clic simple ne fait plus rien d'autre
			board._on_slot_activate(di)
			_check((me["hand"] as Array).size() == n0 and board._drag.is_empty(), "reprise : _on_slot_activate ne doit plus reprendre la pose")
			board._on_slot_undo_press(di)
			await get_tree().process_frame
			_check((me["hand"] as Array).size() == n0 + 1, "reprise : la salle n'est pas revenue en main")
			_check(not board._drag.is_empty() and int(board._drag["idx"]) == n0, "reprise : la salle reprise n'est pas glissee (idx %s attendu %d)" % [str(board._drag.get("idx", -1)), n0])
			_cov("undo_drag")
			board._drag_end(Vector2(960, 930)) # relachee sur la main : elle y reste
			await get_tree().process_frame
			_check(board._drag.is_empty() and (me["hand"] as Array).size() == n0 + 1, "reprise : relachee sur la main, la salle doit y rester")
			_check(board._draw_hide.is_empty() and get_tree().get_nodes_in_group("drawn_card").is_empty(), "reprise : la salle reprise ne doit pas etre animee comme une pioche")
			var hidden := _hand_hidden()
			_check(hidden == 0, "reprise : %d carte(s) de la main cachee(s) (salle reprise injouable)" % hidden)
			_cov("undo_not_drawn")
		# vraie pioche : carte cachee le temps du vol, rendue par _draw_clear
		(me["hand"] as Array).append(CardDB.rooms[0].duplicate(true))
		board.refresh()
		_check(not board._draw_hide.is_empty() and not get_tree().get_nodes_in_group("drawn_card").is_empty(), "pioche : aucune animation pour une vraie carte tiree")
		board._draw_clear()
		board.refresh()
		await get_tree().process_frame
		_check(board._draw_hide.is_empty() and _hand_hidden() == 0, "pioche coupee : la main doit etre entierement visible")
		_cov("draw_clear")
	# PASS TURN : le 1er appui d'un siege leve son drapeau, quel que soit celui de l'autre siege
	await _new_game()
	board.set_process(false)
	board._on_pass_pressed()
	var k0: String = board._pass_raised_key
	gm.G["players"][1]["buildsThisTurn"] = 0 # siege 2 (pass and play) : pas encore construit, donc mode PASS TURN
	board.view_pid = 1
	board._sync_slot_pids()
	board._on_pass_pressed()
	_check(k0 != "" and board._pass_raised_key != k0 and board._pass_raised_key.begins_with("1/"), "PASS TURN : la cle du drapeau doit dependre du siege (%s puis %s)" % [k0, board._pass_raised_key])
	_cov("pass_key_seat")
	# RULES (menu) : la visionneuse reste a l'ecran sous le voile jusqu'au changement d'ecran
	await _teardown()
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.7)
	main.show_rules()
	await get_tree().process_frame
	var rv = main.get_children().filter(func(c): return c is RulesViewer)
	if _check(rv.size() == 1, "RULES : visionneuse absente"):
		(rv[0] as RulesViewer).close_viewer()
		await _wait(0.2)
		_check(main.is_fading() and is_instance_valid(rv[0]) and not rv[0].is_queued_for_deletion(), "RULES : la visionneuse doit rester a l'ecran pendant le fondu")
		var calls := [0]
		main.go(func(): calls[0] += 1)
		var veil: Control = main._fade_layer.get_child(0)
		_check(main._fade_layer.get_child_count() == 1 and veil.mouse_filter == Control.MOUSE_FILTER_STOP, "transition : un go() pendant un fondu doit etre refuse, le voile bloque les clics")
		await _nav(main)
		_check(calls[0] == 0, "transition : l'ordre recu pendant le fondu a ete execute")
		_check(not is_instance_valid(rv[0]) or rv[0].is_queued_for_deletion(), "RULES : la visionneuse n'est pas liberee apres le fondu")
		_cov("rules_fade")
	# W-19 : apres TAP TO START, un seul clic sur MULTIPLAYER pendant l'eclaircie du fondu doit ouvrir l'ecran multijoueur
	main.show_title()
	await _wait(0.1)
	await _click_at(Vector2(960, 540))
	await _wait(0.75) # 2e moitie du fondu (0,5 -> 1,0 s) : le menu est visible, le voile ne doit plus bloquer
	var mp: Control = null
	for c in main.get_children():
		if c is TextureButton and (c as TextureButton).get_children().any(func(k): return k is Label and (k as Label).text == "MULTIPLAYER"):
			mp = c
	if _check(mp != null and main._fade_layer.get_child_count() == 1, "W-19 : menu absent apres TAP TO START"):
		_check((main._fade_layer.get_child(0) as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "W-19 : le voile bloque encore les clics dans l'eclaircie")
		await _click_at(mp.get_global_rect().get_center())
		_check(main.is_fading() and main.find_child("PLAY ONLINE", true, false) == null, "transition : un clic pendant l'eclaircie doit etre refuse (ScreenContextManager.cs:233-236)")
		await _nav(main)
		_check(main.find_child("PLAY ONLINE", true, false) == null, "transition : l'ordre refuse pendant l'eclaircie a ete execute apres coup")
		await _click_at(mp.get_global_rect().get_center())
		await _nav(main)
		_check(main.find_child("PLAY ONLINE", true, false) != null, "W-19 : un clic sur MULTIPLAYER apres le fondu n'ouvre pas l'ecran multijoueur")
	main.queue_free()
	await get_tree().process_frame

## Cartes de la main du plateau cachees (visible = false).
func _hand_hidden() -> int:
	var n := 0
	for c in board.hand_layer.get_children():
		if not (c as CanvasItem).visible:
			n += 1
	return n

## Parite audio (S6) : music_main seulement a l'ecran titre (IntroScene.cs:84), RESUME = select seul (PauseScene.cs:57-60), char_hero_intro meme si le heros meurt (GamePlayBaseScene.cs:932-934).
func _check_audio_parity() -> void:
	_tag = "[audio_parity]"
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var m0: int = AudioManager.rec.size()
	main.show_menu()
	_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("music:")).is_empty(), "show_menu ne doit relancer aucune musique, vu %s" % str(AudioManager.rec.slice(m0)))
	m0 = AudioManager.rec.size()
	main.show_title()
	_check(AudioManager.rec.slice(m0).has("music:music_main"), "show_title doit lancer music_main (IntroScene.cs:84)")
	main.queue_free()
	await _new_game()
	board.set_process(false)
	board._on_menu_pressed()
	await get_tree().process_frame
	m0 = AudioManager.rec.size()
	var resume: Button = _buttons(board._popup)[0]
	resume.button_down.emit()
	resume.pressed.emit()
	_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:")) == ["sfx:ui_button_select"], "RESUME : ui_button_select seul, vu %s" % str(AudioManager.rec.slice(m0)))
	board.skip_animations = false
	board._hero_pawn = null
	m0 = AudioManager.rec.size()
	board._play_hero_crossing_animation({"pid": board.view_pid, "hero": {"id": "x", "name": "X", "hp": 4}, "killed": true, "deathIndex": 0, "path": [], "initialHp": 4})
	_check(AudioManager.rec.slice(m0).has("sfx:char_hero_intro"), "heros mort : char_hero_intro doit jouer, vu %s" % str(AudioManager.rec.slice(m0)))
	var deal_delta := -4.436975 if OS.has_feature("web") else 0.0
	_check(absf(AudioManager._effect_db(5) - AudioManager._effect_db(1) - deal_delta) < 0.001, "audio : gain des cinq retournements")
	_check(is_equal_approx(AudioManager._effect_db(2), AudioManager._effect_db(1)), "audio : le double retournement doit garder son niveau")
	_cov("audio_parity")

## Parcours des menus (S10) : CANCEL de QUIT GAME? = un seul select (a l'appui) puis retour muet a la pause (ConfirmationBoxScene.cs:116-124 ; ModalSceneService.cs:60-72) ;
## CARD GALLERY depile la pause (ModalSceneService.cs:52-57) ; une transition refuse tout ordre jusqu'a la fin du fondu (ScreenContextManager.cs:233-236).
func _check_menu_flow() -> void:
	_tag = "[menu_flow]"
	await _new_game()
	board.set_process(false)
	board._on_menu_pressed()
	await get_tree().process_frame
	board._open_quit_confirm()
	await get_tree().process_frame
	var cancel: BaseButton = board._popup.find_children("*", "TextureButton", true, false)[0]
	var m0: int = AudioManager.rec.size()
	cancel.button_down.emit()
	cancel.pressed.emit()
	await get_tree().process_frame
	_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:")) == ["sfx:ui_button_select"], "CANCEL : un seul ui_button_select, vu %s" % str(AudioManager.rec.slice(m0)))
	_check(board._popup_kind == "menu", "CANCEL : retour au menu PAUSED attendu")
	var gal_btn: Button = null
	for b in _buttons(board._popup):
		if (b as Button).text == "CARD GALLERY":
			gal_btn = b
	if _check(gal_btn != null, "pause : CARD GALLERY absent"):
		gal_btn.pressed.emit()
		await get_tree().process_frame
		var dim: CanvasItem = board._popup.get_child(0)
		var resume: Button = null
		for b in _buttons(board._popup):
			if (b as Button).text == "RESUME":
				resume = b
		_check(not dim.visible and resume != null and not resume.is_visible_in_tree(), "galerie : la pause (voile et boutons) doit etre cachee")
		var g = board._popup.find_children("*", "Control", true, false).filter(func(c): return c.get_script() != null and str(c.get_script().resource_path).ends_with("CardGallery.gd"))
		if _check(g.size() == 1, "galerie : non ouverte"):
			g[0].close_gallery()
			await get_tree().process_frame
			await get_tree().process_frame
			resume = null
			for b in _buttons(board._popup):
				if (b as Button).text == "RESUME":
					resume = b
			_check(board._popup.get_child(0).visible and resume != null and resume.is_visible_in_tree(), "galerie fermee : la pause doit revenir")
	await _teardown()
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	var calls := [0]
	main.go(func(): calls[0] += 1)
	await _wait(0.75) # apres le milieu du fondu (0,5 s), avant sa fin (1,0 s)
	_check(calls[0] == 1 and main.is_fading(), "transition : encore bloquee dans l'eclaircie")
	main.go(func(): calls[0] += 1)
	await _nav(main)
	_check(calls[0] == 1, "transition : un go() pendant l'eclaircie a ete execute")
	main.go(func(): calls[0] += 1)
	await _nav(main)
	_check(calls[0] == 2, "transition : un go() apres le fondu doit passer")
	main.queue_free()
	await get_tree().process_frame

## Galerie de cartes : 5 onglets (BOSS / ROOM / SPELL / HERO / EPIC HERO), grille, paquets de l'APK (+ wiki selon l'option), fermeture ;
## ouverte depuis le menu en jeu et depuis OPTIONS du menu principal.
func _check_gallery() -> void:
	_tag = "[gallery]"
	await _new_game()
	board.set_process(false)
	var allowed: Array = ["base", "players-choice", "hidden-heroes"] # APK : les Tools ne sont pas dans la galerie ; les extensions livrees du wiki s'y ajoutent toujours
	allowed.append_array(["next-level", "crash-landing", "minibosses", "tools", "iod", "players-choice-wiki"].filter(CardDB.is_shipped))
	board._on_menu_pressed()
	await get_tree().process_frame
	var gal_btn: Button = null
	for b in _buttons(board._popup):
		if (b as Button).text == "CARD GALLERY":
			gal_btn = b
	if not _check(gal_btn != null, "galerie : bouton CARD GALLERY absent du menu en jeu"):
		return
	gal_btn.pressed.emit()
	await get_tree().process_frame
	var gal = board._popup.find_children("*", "Control", true, false).filter(func(c): return c.get_script() != null and str(c.get_script().resource_path).ends_with("CardGallery.gd"))
	if not _check(gal.size() == 1, "galerie : non ouverte depuis le menu en jeu (%d)" % gal.size()):
		return
	var g = gal[0]
	var want_titles := ["BOSS CARDS", "ROOM CARDS", "SPELL CARDS", "HERO CARDS", "EPIC HERO CARDS"]
	_check(g.tab_buttons.size() == 5, "galerie : %d onglets (5 attendus)" % g.tab_buttons.size())
	var sources: Array = [CardDB.bosses, CardDB.rooms, CardDB.spells, CardDB.heroes, CardDB.heroes]
	for t in 5:
		g.select_tab(t)
		await get_tree().process_frame
		_check(g.title_label.text == want_titles[t], "galerie : titre « %s » au lieu de %s" % [g.title_label.text, want_titles[t]])
		for face in g.scroll.get_node("Grid").get_children():
			if face is TextureRect and face.texture != null and face.texture.get_width() == 350:
				var rect: Rect2 = face.get_meta("base")
				var index: int = face.get_meta("k")
				var center := Vector2(175 + 310 * (index / 2), 210 + 410 * (index % 2))
				_check(rect.get_center().is_equal_approx(center), "galerie : centre decale pour %s" % face.texture.resource_path)
				_check(rect.size.is_equal_approx(face.texture.get_size() * 0.8), "galerie : proportions incorrectes pour %s" % face.texture.resource_path)
		var want := 0
		var want_tiles := 0 # Room/Spell : une tuile par exemplaire si une image « b » (art alternatif) existe
		for c in sources[t]:
			var d: Dictionary = c
			if not (str(d.get("set", "base")) in allowed) or str(d.get("id", "")) in ["BMA023", "BMA033"]: # notInGameCards de l'APK
				continue
			if t >= 3 and bool(d.get("epic", false)) != (t == 4):
				continue
			want += 1
			var alt: bool = t in [1, 2] and ResourceLoader.exists("res://assets/apk_cards/base/%sb.webp" % str(d.get("id", "")).to_lower())
			want_tiles += int(d.get("quantity", 1)) if alt else 1
		_check(g.cards_shown == want and want > 0, "galerie : onglet %d : %d cartes pour %d attendues" % [t, g.cards_shown, want])
		var grid = g.scroll.get_node_or_null("Grid")
		_check(grid != null and grid.get_child_count() == want_tiles, "galerie : grille de %d tuiles pour %d" % [grid.get_child_count() if grid != null else -1, want_tiles])
	g.select_tab(0)
	var order: Array = g.cards_for(0).map(func(c): return str(c["id"]))
	_check(order.size() > 1 and order[0] == "KSA007" and order[1] == "KSA006", "galerie : ordre APK (CardNumber decroissant), Elicon puis Jarin en tete : %s" % [order.slice(0, 3)])
	_check(g.tab_buttons[0].get_node_or_null("Sel") != null, "galerie : l'onglet BOSS est selectionne a l'ouverture, cadre jaune (GalleryScene.Start : SetSelected(0))")
	g.select_tab(2, true) # onglet touche : cadre jaune (ScrollItemComponent) ; select_tab(0) ci-dessus ne le portait pas
	_check(g.tab_buttons[2].get_node_or_null("Sel") != null, "galerie : l'onglet touche prend le cadre jaune")
	g.select_tab(0)
	var tile = g.scroll.get_node("Grid").get_child(0)
	var tile2 = g.scroll.get_node("Grid").get_child(1)
	g._select_tile(tile)
	g._select_tile(tile2)
	_check(tile2.get_node_or_null("Sel") != null and tile.get_node_or_null("Sel") == null, "galerie : seule la derniere tuile touchee porte le cadre jaune (0,85 / 0,8)")
	g.show_detail(tile.get_meta("card"), tile.texture)
	_check(g._detail != null, "galerie : le detail d'une carte ne s'ouvre pas")
	await _wait(0.3)
	var enlarged: TextureRect = g._detail.get_child(1)
	_check(enlarged.size.is_equal_approx(tile.texture.get_size() * 1.8), "galerie : zoom du boss deforme")
	g.close_gallery() # ferme d'abord le detail
	_check(g._detail == null and is_instance_valid(g), "galerie : la fermeture du detail ne doit pas fermer la galerie")
	var closed := [false]
	g.closed.connect(func(): closed[0] = true)
	g.get_node("Back").pressed.emit()
	await get_tree().process_frame
	_check(closed[0], "galerie : la fleche de retour ne ferme pas")
	_cov("gallery")
	board._popup_close()
	# depuis OPTIONS du menu principal
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.2)
	main.show_options()
	await get_tree().process_frame
	var ob = main.find_child("CardGallery", true, false)
	if _check(ob != null, "galerie : bouton CARD GALLERY absent de OPTIONS"):
		(ob as Button).pressed.emit()
		await _nav(main)
		_check(main.get_children().any(func(c): return c.get_script() != null and str(c.get_script().resource_path).ends_with("CardGallery.gd")), "galerie : non ouverte depuis OPTIONS")
		_cov("gallery_options")
	main.queue_free()
	await get_tree().process_frame

## OPTIONS > CREDITS (CreditsScreen.gd ; CreditsScene.cs, CreditRollBehavior.cs) : 4e bouton d'OPTIONS, textes de credits.json, logo immobile 8,8 s puis qui monte (100 px/s),
## pied arrete a y = 400, glisser, retour en fondu noir vers OPTIONS. Le temps est avance a la main (_process(dt)) : la scene ne tourne pas seule.
## Catalogue de production, sans forcer ship_all.
## Le complement du Player's Choice doit rester facultatif.
func _check_shipped_menus() -> void:
	_tag = "[shipped-menus]"
	await _teardown()
	var was: bool = CardDB.ship_all
	CardDB.ship_all = false
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.2)
	var saved_decks: Array = main.apk_decks.duplicate()
	var saved_ext: bool = main.use_extensions
	var fresh: Array = main.APK_DECKS.filter(main._tile_listed).map(func(d): return str(d["id"])) # rien pose : les extensions livrees sont proposees d'emblee, sans case dans OPTIONS
	main.show_options()
	await _wait(0.2)
	_check(main.use_extensions and fresh.has("next-level") and fresh.has("crash-landing") and main.find_children("*", "CheckBox", true, false).is_empty(), "Main neuf : use_extensions vrai, tuiles %s, aucune CheckBox dans OPTIONS" % str(fresh))
	main.use_extensions = true
	var listed: Array = main.APK_DECKS.filter(main._tile_listed).map(func(d): return str(d["id"]))
	_check(listed == ["tools", "players-choice", "hidden-heroes", "next-level", "crash-landing", "players-choice-wiki"], "tuiles livrees : %s" % str(listed))
	var art_ok := true
	for d in main.APK_DECKS:
		if d.has("art") and not ResourceLoader.exists("res://assets/ui/expansions/%s.webp" % d["art"]):
			art_ok = false
	var tnl_cl: Array = main.APK_DECKS.filter(func(d): return d["id"] in ["next-level", "crash-landing"])
	_check(art_ok and tnl_cl.size() == 2 and tnl_cl.all(func(d): return d.has("art")), "tuiles : chaque « art » existe, next-level et crash-landing en ont un")
	main.apk_decks = ["tools", "players-choice", "hidden-heroes", "next-level", "crash-landing", "minibosses", "iod"]
	var act: Array = main._active_sets()
	_check(act == ["tools", "players-choice", "hidden-heroes", "next-level", "crash-landing", "tools-wiki"], "case wiki cochee : aucun paquet ferme dans _active_sets (%s)" % str(act))
	main.use_extensions = false
	main.apk_decks = ["tools"]
	_check(not (main._active_sets() as Array).has("tools") and main._deck_playable("tools") and not main._deck_playable("minibosses") and not main._deck_playable("iod"), "Tools disponible mais inactif sans wiki")
	main.show_setup(2, "solo")
	await _wait(0.2)
	_check(main.find_child("Tiles", true, false) != null, "SELECT EXPANSIONS se dessine en mode livre")
	var books: Array = RulesViewer.shipped_books().map(func(b): return str(b[0]))
	_check(books == ["base", "next-level", "crash-landing"], "regles : livrets livres %s" % str(books))
	main.apk_decks = saved_decks
	main.use_extensions = saved_ext
	main.queue_free()
	CardDB.ship_all = was
	await _teardown()

func _check_credits() -> void:
	_tag = "[credits]"
	await _teardown()
	var CS = load("res://godot/scripts/CreditsScreen.gd")
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.2)
	main.show_options()
	await get_tree().process_frame
	var cb = main.find_child("Credits", true, false)
	var gal = main.find_child("CardGallery", true, false)
	# 4 boutons empiles au centre x 960, y 356,4 + 162 n (OptionsScene.cs:55-103) ; les reglages sont dans SETTINGS
	var stack: Array = ["Tutorial", "Settings", "CardGallery", "Credits"].map(func(n): return main.find_child(n, true, false))
	_check(stack.all(func(b): return b is Button and is_equal_approx(b.position.x + b.size.x / 2.0, 960.0)), "options : les 4 boutons ne sont pas centres sur x = 960")
	_check(stack.all(func(b): return b is Button) and is_equal_approx(stack[0].position.y + stack[0].size.y / 2.0, 356.4) and is_equal_approx(stack[3].position.y - stack[0].position.y, 486.0), "options : empilement TUTORIAL / SETTINGS / CARD GALLERY / CREDITS hors APK")
	_check(main.find_children("*", "Label", true, false).all(func(l): return (l as Label).text != "MUSIC"), "options : MUSIC doit etre dans SETTINGS")
	if stack[1] is Button:
		(stack[1] as Button).pressed.emit()
		await _nav(main)
		_check(main.find_children("*", "Label", true, false).filter(func(l): return (l as Label).text in ["MUSIC", "SOUND", "GAME SPEED"]).size() == 3, "settings : MUSIC / SOUND / GAME SPEED absents")
		main.show_options()
		await get_tree().process_frame
		cb = main.find_child("Credits", true, false)
		gal = main.find_child("CardGallery", true, false)
	if not _check(cb is Button and (cb as Button).text == "CREDITS" and gal != null, "credits : bouton CREDITS absent d'OPTIONS"):
		main.queue_free()
		return
	_check(is_equal_approx(cb.position.y - gal.position.y, 162.0) and is_equal_approx(cb.position.x, gal.position.x), "credits : CREDITS pas 162 px sous CARD GALLERY (%s / %s)" % [cb.position, gal.position]) # OptionsScene.cs:55-57
	_check(Rect2(0, 0, 1920, 1080).encloses(Rect2(cb.position, cb.size)), "credits : bouton hors ecran")
	for c in main.find_children("*", "Control", true, false):
		if c != cb and (c is Button or c is CheckBox or c is LineEdit) and (c as Control).visible:
			_check(not (c as Control).get_global_rect().intersects(Rect2(cb.position, cb.size)), "credits : le bouton CREDITS chevauche %s" % c.name)
	cb.pressed.emit()
	await get_tree().process_frame
	_check(not main.is_fading(), "credits : l'ouverture est un Push sans transition")
	var cs = main.find_child("CreditsScreen", true, false)
	if not _check(cs != null, "credits : ecran non ouvert"):
		main.queue_free()
		return
	cs.set_process(false)
	cs.roll.node.position.y = 1180.0 # une image s'est ecoulee avant set_process(false) : retour a l'etat de depart
	cs.footer.node.position.y = 4620.0
	cs.logo.delay = 880.0
	await _wait(0.45)
	_check(cb.modulate.a < 0.05 and gal.modulate.a < 0.05, "credits : les boutons d'OPTIONS restent visibles (fondu 0,3 s)")
	_check(is_equal_approx(cs.veil.color.a, 0.7) and cs.veil.color.r == 0.0, "credits : voile noir alpha 0,7 apres 0,3 s : %s" % cs.veil.color)
	_check(cs.veil.get_global_rect() == Rect2(0, 0, 1920, 1080) and cs.get_global_rect() == Rect2(0, 0, 1920, 1080), "credits : le voile ne couvre pas l'ecran (%s)" % cs.veil.get_global_rect())
	# textes : un libelle par H1 / H2 / nom non vide de credits.json (cles a casse variable)
	var data: Dictionary = CS.load_data()
	var n_h1 := 0
	var n_h2 := 0
	var n_names := 0
	for e in CS.ci(data, "Element"):
		if CS.ci(e, "H1") != null:
			n_h1 += 1
		var paras = CS.ci(e, "Paragraph")
		for p in (paras if paras is Array else []):
			if CS.ci(p, "H2") != null:
				n_h2 += 1
			var nms = CS.ci(p, "Names")
			for n in (nms if nms is Array else []):
				if str(n) != "":
					n_names += 1
	var labels: Array = cs.find_children("*", "Label", true, false)
	var by_kind := {"h1": [], "h2": [], "name": []}
	for l in labels:
		(by_kind[str(l.get_meta("kind"))] as Array).append(l)
	_check(n_h1 == 3 and n_h2 == 16 and n_names == 45, "credits : donnees inattendues (h1 %d, h2 %d, noms %d)" % [n_h1, n_h2, n_names])
	_check((by_kind["h1"] as Array).size() == n_h1 and (by_kind["h2"] as Array).size() == n_h2 + 1 and (by_kind["name"] as Array).size() == n_names, "credits : %d H1 / %d H2 (+ pied) / %d noms affiches" % [(by_kind["h1"] as Array).size(), (by_kind["h2"] as Array).size(), (by_kind["name"] as Array).size()])
	var all_up := true
	for l in labels:
		all_up = all_up and (l as Label).text == (l as Label).text.to_upper() and (l as Label).text != ""
	_check(all_up, "credits : texte non MAJUSCULE ou vide")
	var powered: Label = cs.footer.node.find_children("*", "Label", true, false)[0]
	_check(powered.text == "POWERED BY" and powered.get_theme_color("font_color") == Color("bfca7a"), "credits : pied sans POWERED BY (%s)" % powered.text)
	for l in labels: # rien ne deborde en largeur ; axe des noms 1090 x 1,3 / 2 + 240 = 948,5 (frame APK : ~949)
		var r := Rect2((l as Label).position, (l as Label).size * (l as Label).scale) # le texte est mis a l'echelle par Label.scale (1,3 / 1,4), taille de police native
		_check(r.position.x >= 0.0 and r.end.x <= 1920.0, "credits : %s deborde en largeur %s" % [(l as Label).text, r])
		if l.get_meta("kind") != "h1":
			_check(is_equal_approx(r.position.x + r.size.x / 2.0, 948.5), "credits : axe de %s en %f (948,5 attendu)" % [(l as Label).text, r.position.x + r.size.x / 2.0])
	# defilement : le rouleau part tout de suite de y = 1180, le logo attend 8,8 s, le pied part de 4620
	_check(is_equal_approx(cs.logo.node.position.y, 170.0) and is_equal_approx(cs.roll.node.position.y, 1180.0) and is_equal_approx(cs.footer.node.position.y, 4620.0), "credits : positions de depart (logo %f, rouleau %f, pied %f)" % [cs.logo.node.position.y, cs.roll.node.position.y, cs.footer.node.position.y])
	for i in 80:
		cs._process(0.1) # 8,0 s
	_check(is_equal_approx(cs.logo.node.position.y, 170.0), "credits : le logo bouge avant 8,8 s (%f)" % cs.logo.node.position.y)
	_check(absf(cs.roll.node.position.y - (1180.0 - 800.0)) < 0.01 and absf(cs.footer.node.position.y - (4620.0 - 800.0)) < 0.01, "credits : le rouleau / le pied ne montent pas a 100 px/s (%f, %f)" % [cs.roll.node.position.y, cs.footer.node.position.y])
	_check(not cs.touch_on, "credits : glisser actif avant que le logo monte")
	for i in 15:
		cs._process(0.1) # 9,5 s
	_check(cs.logo.node.position.y < 170.0 and cs.logo.node.position.y > 90.0 and cs.touch_on, "credits : le logo ne monte pas apres 8,8 s (%f, glisser %s)" % [cs.logo.node.position.y, str(cs.touch_on)])
	# glisser : vers le haut = les trois rouleaux montent de ce delta ; vers le bas seulement si le logo est sous y = 150 ; l'appui fige le defilement
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	cs._gui_input(press)
	var mv := InputEventMouseMotion.new()
	var ry0: float = cs.roll.node.position.y
	mv.relative = Vector2(0, -30)
	cs._gui_input(mv)
	_check(absf(cs.roll.node.position.y - (ry0 - 30.0)) < 0.01, "credits : glisser vers le haut de 30 px : rouleau %f -> %f" % [ry0, cs.roll.node.position.y])
	cs._process(0.1)
	_check(absf(cs.roll.node.position.y - (ry0 - 30.0)) < 0.01, "credits : le defilement ne se fige pas pendant l'appui")
	mv.relative = Vector2(0, 20)
	cs._gui_input(mv)
	_check(absf(cs.roll.node.position.y - (ry0 - 10.0)) < 0.01, "credits : glisser vers le bas refuse alors que le logo est sous 150 (%f)" % cs.logo.node.position.y)
	var ly: float = cs.logo.node.position.y
	cs.logo.node.position.y = 200.0
	var ry1: float = cs.roll.node.position.y
	cs._gui_input(mv)
	_check(is_equal_approx(cs.roll.node.position.y, ry1), "credits : glisser vers le bas accepte alors que le logo est au-dessus de 150")
	cs.logo.node.position.y = ly
	press.pressed = false
	cs._gui_input(press)
	var ry2: float = cs.roll.node.position.y
	cs._process(0.1)
	_check(absf(cs.roll.node.position.y - (ry2 - 10.0)) < 0.01, "credits : le defilement ne repart pas au relachement")
	# le pied s'arrete a MinY = 400 (au plus un pas de depassement), le glisser est alors coupe
	for i in 700:
		if cs.footer.reached:
			break
		cs._process(0.1)
	var fy: float = cs.footer.node.position.y
	_check(cs.footer.reached and fy <= 400.0 and fy > 389.0 and not cs.touch_on, "credits : pied non arrete a 400 (y=%f, touche=%s)" % [fy, str(cs.touch_on)])
	for i in 20:
		cs._process(0.1)
	_check(is_equal_approx(cs.footer.node.position.y, fy), "credits : le pied bouge apres MinY")
	_cov("credits")
	# retour : fondu noir 1,0 s vers OPTIONS reconstruit
	cs.get_node("Back").pressed.emit()
	await _nav(main)
	_check(main.find_child("CreditsScreen", true, false) == null, "credits : ecran encore la apres le retour")
	var btns: Array = main.find_children("*", "Button", true, false).filter(func(b): return (b as Button).text == "CREDITS" or (b as Button).text == "CARD GALLERY") # les noeuds de l'ancien ecran portent encore le nom : le nouveau devient « Credits2 »
	_check(btns.size() == 2 and btns.all(func(b): return (b as Button).visible), "credits : OPTIONS n'est pas restaure (%d boutons visibles)" % btns.size())
	_cov("credits_back")
	main.queue_free()
	await get_tree().process_frame

## L6 / L7 : 8 avatars (U-C20, U-C21), repli d'un avatar retire, LoadingScene (U-A04, U-A05, G-17, G-18, W-01), shader de grisage (G-26), PointClamp (G-31).
func _check_l6_l7() -> void:
	_tag = "[l6-l7]"
	await _teardown()
	var P = load("res://godot/scripts/Profile.gd")
	# avatars : 8 dans le selecteur, bornes recalculees sur 8 (AvatarScrollComponent.cs:70-74,56), xyzax retire de la liste valide
	_check(P.PICKER.size() == 8 and not P.PICKER.has("avatar_xyzax") and not P.AVATARS.has("avatar_xyzax"), "avatars : 8 attendus, sans avatar_xyzax")
	var sc = OnlineMenus.AvatarScroll.new(P.PICKER, "avatar_xyzax")
	add_child(sc)
	_check(sc.ids.size() == 8 and sc.selected == "avatar_anererak" and is_equal_approx(sc._max_left, -8.0 * 240.0 + 1368.0), "avatars : avatar retire -> 1er avatar ; bornes %s au lieu de %s" % [sc._max_left, -8.0 * 240.0 + 1368.0])
	_check(sc._items.size() == 8 and (sc._bgs["avatar_croak"] as Control).texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "avatars : 8 vignettes en PointClamp")
	sc.queue_free()
	var cfg_path: String = ProjectSettings.globalize_path(P.SAVE_PATH)
	var had := FileAccess.file_exists(cfg_path)
	var backup := FileAccess.get_file_as_bytes(cfg_path) if had else PackedByteArray()
	P.save_profile("Zed", "avatar_xyzax")
	_check(P.load_profile()["avatar"] == "avatar_draculord", "avatars : un avatar xyzax enregistre ne revient pas tel quel (%s)" % P.load_profile()["avatar"])
	P.save_profile("Zed", "avatar_croak")
	_check(P.load_profile()["avatar"] == "avatar_croak", "avatars : un avatar valide reste")
	if had:
		var f := FileAccess.open(cfg_path, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	else:
		DirAccess.remove_absolute(cfg_path)
	_check(Server._clean_profile({"avatar": "avatar_xyzax"})["avatar"] == "" and Server._clean_profile({"avatar": "leg_avatar_kirax"})["avatar"] == "" and Server._clean_profile({"avatar": "avatar_croak"})["avatar"] == "avatar_croak", "serveur : seuls les avatars de la liste fermee passent")
	# LoadingScene : fond, sprite, 3 rupies ; puis fondu noir 1,0 s vers le titre
	MainScript.skip_loading = false
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	MainScript.skip_loading = true
	await _wait(0.1)
	var ls = main.find_child("LoadingScene", false, false)
	if _check(ls != null, "chargement : LoadingScene absente au demarrage"):
		_check((ls.get_child(0) as ColorRect).color == Color("270000"), "chargement : fond #270000")
		var spr: TextureRect = ls.find_child("Loading", false, false)
		_check(spr != null and spr.position + spr.size / 2.0 == Vector2(1070, 864) and spr.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "chargement : sprite loading en (830 + 240, 864), PointClamp")
		_check(ls.on.size() == 3 and ls.off.size() == 3 and (ls.on[2] as Control).position.x + 16.0 == 920.0 and (ls.off[0] as Control).position.y + 23.5 == 864.0, "chargement : 3 rupies de 40 px a partir de (600 + 240, 864)")
		# RupisLoadingBehavior : une rupie par pas de 0,5 s (rupia_on s'allume, rupia_off s'eteint en 0,2 s) ; apres 3 pas le sens s'inverse
		ls._t = 1.0
		ls._process(0.0)
		await _wait(0.3)
		_check(is_equal_approx((ls.on[0] as Control).modulate.a, 1.0) and is_equal_approx((ls.off[0] as Control).modulate.a, 0.0) and (ls.on[1] as Control).modulate.a == 0.0, "chargement : la 1re rupie s'allume seule")
		for i in 2:
			ls.step()
		_check(ls._fill == false and ls._index == 0, "chargement : apres 3 rupies pleines le sens s'inverse")
		ls.set_process(false)
		# la transition (noir 0,5 s, titre, 0,5 s) est deja lancee par Main : le titre arrive et l'ecran de chargement est libere
		await _wait(1.5)
		_check(main.find_child("LoadingScene", false, false) == null and _texts_of(main).has("TAP TO START"), "chargement : l'intro n'a pas remplace l'ecran de chargement")
	main.queue_free()
	await get_tree().process_frame
	# shader de grisage : formule du .frag (0,3 / 0,55 / 0,15), pas d'assombrissement ; un seul fichier pour les deux sites
	var sh: Shader = load("res://godot/scripts/CardEffect.gdshader")
	_check(sh != null and sh.code.contains("vec3(0.3, 0.55, 0.15)") and sh.code.contains("* out_color") and not sh.code.contains("0.62") and not sh.code.contains("0.65"), "shader : formule CardEffectpsTexture")
	var cu_src := FileAccess.get_file_as_string("res://godot/scripts/CardUI.gd") + FileAccess.get_file_as_string("res://godot/scripts/Main.gd")
	_check(cu_src.count("load(\"res://godot/scripts/CardEffect.gdshader\")") == 2 and not cu_src.contains("shader_type canvas_item"), "shader : un seul .gdshader pour CardUI et Main")
	if DisplayServer.get_name() != "headless": # rendu reel : couleur connue (0,8 / 0,4 / 0,2) -> gris 0,49, x opacite sur noir
		var vp := SubViewport.new()
		vp.size = Vector2i(8, 8)
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var bgc := ColorRect.new()
		bgc.color = Color.BLACK
		bgc.size = Vector2(8, 8)
		vp.add_child(bgc)
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.8, 0.4, 0.2))
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(img)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.size = Vector2(8, 8)
		var mat := ShaderMaterial.new()
		mat.shader = sh
		tr.material = mat
		vp.add_child(tr)
		for amt in [1.0, 0.0, 0.5]:
			for a in [1.0, 0.8]:
				mat.set_shader_parameter("amt", amt)
				tr.modulate.a = a
				await _wait(0.1)
				await RenderingServer.frame_post_draw
				var px: Color = vp.get_texture().get_image().get_pixel(4, 4)
				var g := 0.3 * 0.8 + 0.55 * 0.4 + 0.15 * 0.2
				var want: Color = Color(lerpf(g, 0.8, amt), lerpf(g, 0.4, amt), lerpf(g, 0.2, amt)) * a
				_check(absf(px.r - want.r) < 0.012 and absf(px.g - want.g) < 0.012 and absf(px.b - want.b) < 0.012, "shader : amt %s opacite %s -> %s au lieu de %s" % [amt, a, px, want])
		vp.queue_free()
	# PointClamp : fonds de menu (ControlsFactory.CreateBackground) en NEAREST
	var m2 = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(m2)
	await _wait(0.2)
	var bgt = m2.get_children().filter(func(c): return c is TextureRect)
	_check(not bgt.is_empty() and (bgt[0] as TextureRect).texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "PointClamp : le fond du titre n'est pas NEAREST")
	m2.queue_free()
	await get_tree().process_frame
	_cov("l6_l7")

## Ecrans multijoueur de l'APK (OnlineMenus.gd) : MultiplayerScene, ChangeNameAvatar, MenuOnline, WithFriends, boite d'erreur, salle d'attente,
## PASS AND PLAY, compte a rebours. Le profil reel (user://profile.cfg) est sauvegarde puis remis en place.
func _texts_of(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)

func _tb_by_texture(root: Node, suffix: String) -> TextureButton:
	for b in root.find_children("*", "TextureButton", true, false):
		var t = (b as TextureButton).texture_normal
		if t != null and str(t.resource_path).ends_with(suffix):
			return b
	return null

## Boutons a libelle (bg_bt_multi) de l'ecran courant, par texte.
func _label_buttons(root: Node) -> Dictionary:
	var out := {}
	for b in root.find_children("*", "TextureButton", true, false):
		if b.get_child_count() > 0 and b.get_child(0) is Label and (b.get_child(0) as Label).name == "Label":
			out[(b.get_child(0) as Label).text] = b
	return out

func _check_online_menus() -> void:
	_tag = "[online-menus]"
	await _teardown()
	var Profile = load("res://godot/scripts/Profile.gd")
	var cfg_path: String = ProjectSettings.globalize_path(Profile.SAVE_PATH)
	var backup := PackedByteArray()
	if FileAccess.file_exists(cfg_path):
		backup = FileAccess.get_file_as_bytes(cfg_path)
		DirAccess.remove_absolute(cfg_path)
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	# MultiplayerScene : deux boutons avec eventail de bosses
	main.show_multi()
	await _wait(0.2)
	var po = main.find_child("PLAY ONLINE", true, false)
	var pp = main.find_child("PLAY WITH FRIENDS", true, false)
	if _check(po != null and pp != null, "multi : boutons PLAY ONLINE / PLAY WITH FRIENDS"):
		_check(po.get_children().filter(func(c): return c is TextureRect).size() == 4 and pp.get_children().filter(func(c): return c is TextureRect).size() == 2, "multi : eventails de 4 et 2 bosses")
		_check(is_equal_approx(po.position.x + 252.0, 1260.0) and is_equal_approx(pp.position.x + 252.0, 660.0) and is_equal_approx(po.position.y + 200.0, 540.0), "multi : boutons centres en (1260,540) et (660,540)")
		po.button_down.emit()
		_check((po.get_node("Title") as Label).get_theme_color("font_color") == Color("cdb15f"), "multi : titre dore pendant l'appui")
		po.button_up.emit()
		_check((po.get_node("Title") as Label).get_theme_color("font_color") == Color.WHITE, "multi : titre blanc au relachement")
		# sans pseudo enregistre : ChangeNameAvatarScene d'abord, sans fleche de retour
		po.pressed.emit()
		await _nav(main)
		var scroll = main.find_child("AvatarScroll", true, false)
		if _check(scroll != null, "profil : selecteur d'avatars absent au premier passage"):
			_check(scroll.ids.size() == 8 and not scroll.ids.has("avatar_none") and not scroll.ids.has("avatar_xyzax"), "profil : 8 avatars reguliers, ni avatar_none ni avatar_xyzax (mecene)")
			_check(_tb_by_texture(main, "back_bt.webp") == null, "profil : pas de fleche de retour au premier passage")
			_check(str(main.profile["name"]).begins_with("player_") and str(main.profile["name"]).length() == 11, "profil : pseudo par defaut player_xxxx : %s" % main.profile["name"])
			_check(_texts_of(main).has("INSERT USERNAME") and _texts_of(main).has("SELECT AVATAR"), "profil : libelles APK")
			var old_av := str(scroll.selected)
			scroll.select("avatar_gorgona" if old_av != "avatar_gorgona" else "avatar_croak")
			await _wait(0.45)
			var new_av := str(scroll.selected)
			_check(is_equal_approx((scroll._items[new_av] as Control).scale.x, 0.9) and is_equal_approx((scroll._items[old_av] as Control).scale.x, 0.7), "profil : avatar choisi a l'echelle 0,9, l'ancien a 0,7")
			var edit: LineEdit = main.find_child("Entry", true, false)
			edit.text = "Zed"
			_tb_by_texture(main, "ok_bt.webp").pressed.emit()
			await _wait(0.2)
			var saved: Dictionary = Profile.load_profile()
			_check(saved["name"] == "Zed" and saved["avatar"] == new_av and Profile.has_profile(), "profil : OK n'enregistre pas le profil : %s" % str(saved))
			_cov("menus_profile")
	# MenuOnlineScene : WORLDWIDE (liste des salons publics), CHANGE USER/AVATAR (avec fleche), WITH FRIENDS
	var lb := _label_buttons(main)
	if _check(lb.has("WORLDWIDE") and lb.has("WITH FRIENDS") and lb.has("CHANGE USER/AVATAR"), "menu en ligne : boutons %s" % str(lb.keys())):
		var b0: TextureButton = lb["WORLDWIDE"]
		_check(is_equal_approx(b0.position.x + 309.5, 960.0) and is_equal_approx(b0.position.y + 88.5, 388.8), "menu en ligne : WORLDWIDE en (960, 388,8)")
		main.server_host = "ws://127.0.0.1:1" # aucun serveur : la liste doit le dire (pas de boite d'erreur APK)
		b0.pressed.emit()
		await _nav(main)
		_check(main.find_child("MessageBox", true, false) == null, "WORLDWIDE : la boite « Unable to join public rooms » ne doit plus s'ouvrir")
		var pt := _texts_of(main)
		_check(pt.has("PUBLIC GAMES") and pt.has("HOST") and pt.has("FREE") and pt.has("PACKS") and main.find_child("CreatePublic", true, false) != null, "WORLDWIDE : liste publique absente %s" % str(pt))
		_check(_tb_by_texture(main, "back_bt.webp") != null, "WORLDWIDE : fleche de retour absente")
		await _wait(OnlineMenus.PUBLIC_UNREACHABLE_S + 1.0)
		_check(_texts_of(main).has("UNABLE TO REACH THE SERVER"), "WORLDWIDE : serveur injoignable non signale : %s" % str(_texts_of(main)))
		_cov("menus_public_unreachable")
		_tb_by_texture(main, "back_bt.webp").pressed.emit()
		await _wait(0.2)
		lb = _label_buttons(main)
		_check(lb.has("WORLDWIDE") and not main.online._watching and not main.online.connected, "WORLDWIDE : la fleche ne ramene pas au menu en ligne / la liaison reste ouverte")
		lb["CHANGE USER/AVATAR"].pressed.emit()
		await _nav(main)
		_check(_tb_by_texture(main, "back_bt.webp") != null and (main.find_child("Entry", true, false) as LineEdit).text == "Zed", "profil (depuis le menu) : fleche de retour et pseudo enregistre")
		_tb_by_texture(main, "back_bt.webp").pressed.emit()
		await _wait(0.2)
		_label_buttons(main)["WITH FRIENDS"].pressed.emit()
	await _nav(main)
	# WithFriendsOnlineScene : NEW GAME / ROOM CODE, saisie du code qui apparait en fondu
	var wf := _label_buttons(main)
	if _check(wf.has("NEW GAME") and wf.has("ROOM CODE"), "amis : boutons %s" % str(wf.keys())):
		var entry: LineEdit = main.find_child("Entry", true, false)
		_check(entry != null and entry.modulate.a == 0.0 and not entry.editable, "amis : la saisie du code est cachee au depart")
		wf["ROOM CODE"].pressed.emit()
		await _wait(0.7)
		_check(entry.modulate.a > 0.99 and entry.editable and entry.placeholder_text == "INSERT ROOM CODE", "amis : ROOM CODE ne fait pas apparaitre la saisie")
		entry.text = "ab"
		entry.text_changed.emit("ab")
		_check(entry.text == "ab", "amis : le code reste tel que saisi (sensible a la casse)")
		_tb_by_texture(main, "ok_bt.webp").pressed.emit() # 2 lettres : « Invalid Code » sans reseau
		await get_tree().process_frame
		var mb2 = main.find_child("MessageBox", true, false)
		_check(mb2 != null and _texts_of(mb2).has("Invalid Code"), "amis : code invalide : boite « Invalid Code »")
		if mb2 != null:
			(mb2.get_node("Ok") as TextureButton).pressed.emit()
			await get_tree().process_frame
		wf["NEW GAME"].pressed.emit()
		await _nav(main)
		_check(_texts_of(main).has("HOW MANY PLAYERS?"), "amis : NEW GAME n'ouvre pas le choix du nombre de joueurs")
		_cov("menus_friends")
	# Tools of Hero-Kind : les Objets ne se jouent que derriere la case wiki (sans elle la tuile est grisee, « tools » reste inerte pour l'APK)
	var saved_decks: Array = main.apk_decks.duplicate()
	var saved_ext: bool = main.use_extensions
	main.apk_decks = ["tools"]
	main.use_extensions = false
	_check(not (main._active_sets() as Array).has("tools") and not (main._active_sets() as Array).has("tools-wiki"), "case wiki decochee : la tuile Tools n'ajoute aucun paquet")
	main.use_extensions = true
	_check((main._active_sets() as Array).has("tools") and (main._active_sets() as Array).has("tools-wiki"), "case wiki cochee : Tools ajoute tools + tools-wiki")
	# Implements of Destruction (iod) et cartes wiki du Player's Choice : meme regle, derriere la case wiki
	main.apk_decks = ["players-choice"]
	main.use_extensions = false
	_check(not (main._active_sets() as Array).has("players-choice-wiki"), "case wiki decochee : Player's Choice n'ajoute pas players-choice-wiki")
	main.use_extensions = true
	_check(main._active_sets() == ["players-choice"], "Player's Choice conserve le paquet APK")
	main.apk_decks.append("players-choice-wiki")
	_check(main._active_sets() == ["players-choice", "players-choice-wiki"], "Les six cartes wiki sont facultatives")
	main.apk_decks = ["iod"]
	_check((main._active_sets() as Array).has("iod"), "tuile Implements of Destruction : ajoute le paquet iod")
	# variantes de jeu (livret TNL) : une case par variante dans SELECT EXPANSIONS, seulement avec la case wiki ; jetons « -wiki » dans les paquets
	main.variants = ["hard", "choose"]
	main.use_extensions = false
	_check(not (main._active_sets() as Array).has("hard-wiki"), "case wiki decochee : les variantes ne sont pas envoyees")
	main.use_extensions = true
	_check((main._active_sets() as Array).has("hard-wiki") and (main._active_sets() as Array).has("choose-wiki") and not (main._active_sets() as Array).has("classic-wiki"), "case wiki cochee : variantes cochees = jetons dans les paquets")
	main.variants = []
	main.show_setup(2, "solo")
	await _wait(0.2)
	_check(main.find_child("Variants", true, false) != null and main.find_child("Variant_unlimited", true, false) != null and not (main.find_child("Variant_hard", true, false) as CheckBox).button_pressed, "SELECT EXPANSIONS : cinq variantes, decochees par defaut")
	(main.find_child("Variant_machinations", true, false) as CheckBox).button_pressed = true
	_check(main.variants == ["machinations"] and (main._active_sets() as Array).has("machinations-wiki"), "SELECT EXPANSIONS : cocher une variante l'ajoute")
	# les variantes cochees survivent a un rechargement ; un profil sans la cle (ancien) donne []
	_check(Profile.load_variants() == ["machinations"], "variantes : cochee puis enregistree dans le profil")
	main.variants = []
	main.variants = Profile.load_variants()
	main.show_setup(2, "solo")
	await _wait(0.2)
	_check((main.find_child("Variant_machinations", true, false) as CheckBox).button_pressed, "variantes : restaurees a la reouverture de SELECT EXPANSIONS")
	(main.find_child("Variant_machinations", true, false) as CheckBox).button_pressed = false
	_check(Profile.load_variants() == [], "variantes : decochee puis enregistree vide")
	main.variants = []
	main.use_extensions = false
	main.show_setup(2, "solo")
	await _wait(0.2)
	_check(main.find_child("Variants", true, false) == null, "SELECT EXPANSIONS : sans la case wiki, aucune variante offerte")
	main.use_extensions = true
	main.apk_decks = saved_decks
	main.use_extensions = saved_ext
	# PLAY WITH FRIENDS (remplace PASS AND PLAY) : profil existant -> WITH FRIENDS (NEW GAME / ROOM CODE) ; plus de partie a sieges tous humains sur un ecran
	main.show_multi()
	await _wait(0.2)
	_check(main.find_child("PASS AND PLAY", true, false) == null, "multi : PASS AND PLAY doit avoir disparu")
	main.find_child("PLAY WITH FRIENDS", true, false).pressed.emit()
	await _nav(main)
	_check(_texts_of(main).has("NEW GAME") and _texts_of(main).has("ROOM CODE"), "multi : PLAY WITH FRIENDS ouvre NEW GAME / ROOM CODE")
	_cov("menus_play_with_friends")
	main._clear()
	await get_tree().process_frame
	# salle d'attente : 4 lignes, hote en or, « WAITING... », OK pour l'hote seulement avec plus d'un humain
	var o = main.online
	o.match_id = "ABCD"
	o.player_id = 0
	o.is_host = true
	main.show_waiting()
	await get_tree().process_frame
	var seat := func(n, av, w, d): return {"name": n, "bot": false, "connected": true, "avatar": av, "wins": w, "defeats": d}
	var free := {"name": null, "bot": false, "connected": false, "avatar": "", "wins": 0, "defeats": 0}
	o.lobby_changed.emit({"status": "open", "numPlayers": 4, "host": 0, "seats": [seat.call("Alice", "avatar_croak", 3, 1), free, free, free]})
	var rows: Array = main.menus._rows
	if _check(rows.size() == 4, "salle : 4 lignes"):
		_check((rows[0]["name"] as Label).text == "Alice" and (rows[0]["wins"] as Label).text == "3" and (rows[0]["defeats"] as Label).text == "1", "salle : ligne de l'hote")
		_check((rows[1]["name"] as Label).text == "WAITING..." and ((rows[1]["avatar"] as TextureRect).texture as Texture2D).resource_path.ends_with("avatar_none.webp"), "salle : siege libre = WAITING... + avatar_none")
		_check(((rows[0]["avatar"] as TextureRect).texture as Texture2D).resource_path.ends_with("avatar_croak.webp"), "salle : avatar du joueur")
		_check((rows[0]["name"] as Label).get_theme_color("font_color") == Color("cdb15f") and (rows[1]["name"] as Label).get_theme_color("font_color") == Color.WHITE, "salle : ligne de l'hote en or")
		_check(main.menus._wait_ok.disabled and main.menus._wait_bots.visible, "salle : OK cache avec un seul humain, START WITH BOTS pour l'hote")
		o.lobby_changed.emit({"status": "open", "numPlayers": 4, "host": 0, "seats": [seat.call("Alice", "avatar_croak", 3, 1), seat.call("Bob", "avatar_robobo", 0, 2), free, free]})
		await _wait(0.4)
		_check((rows[1]["name"] as Label).text == "Bob" and not main.menus._wait_ok.disabled and main.menus._wait_ok.modulate.a > 0.99, "salle : OK pour l'hote avec 2 humains")
		o.is_host = false
		o.lobby_changed.emit({"status": "open", "numPlayers": 4, "host": 0, "seats": [seat.call("Alice", "avatar_croak", 3, 1), seat.call("Bob", "avatar_robobo", 0, 2), free, free]})
		_check(main.menus._wait_ok.disabled and not main.menus._wait_bots.visible, "salle : ni OK ni START WITH BOTS pour un invite")
	var wt := _texts_of(main)
	_check(wt.has("ROOM CODE:") and wt.has("ABCD") and wt.has("WAITING FRIENDS..."), "salle : code et titre")
	_cov("menus_waiting")
	# compte a rebours (CountDownEntity)
	var cd = load("res://godot/scripts/CountDown.gd").new(o)
	main.add_child(cd)
	o.current_G = {"gameOver": null, "turnDeadline": int(Time.get_unix_time_from_system() * 1000.0) + 7500}
	o.current_awaited = [0]
	o.clock_offset_ms = 0
	var rem: int = cd.remaining()
	_check(rem >= 7 and rem <= 8, "compte a rebours : %d s restantes pour mon siege" % rem)
	cd._process(0.0)
	await _wait(0.4)
	_check(cd._digits.text == str(rem) and cd.modulate.a > 0.99, "compte a rebours : chiffres et fondu")
	o.current_awaited = [1]
	_check(cd.remaining() == -1, "compte a rebours : cache quand ce n'est pas mon siege")
	o.current_awaited = [0]
	o.current_G["gameOver"] = {"winner": 0}
	_check(cd.remaining() == -1, "compte a rebours : cache en fin de partie")
	_cov("menus_countdown")
	o.current_G = {}
	o.match_id = ""
	o.is_host = false
	main.queue_free()
	await get_tree().process_frame
	DirAccess.remove_absolute(cfg_path)
	if backup.size() > 0:
		var f := FileAccess.open(cfg_path, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()

## WORLDWIDE contre un VRAI serveur (dans le processus) : la liste affiche le salon public cree par un autre client (titre, hote, sieges libres / total, packs),
## un salon prive n'y figure pas, JOIN rejoint la salle (salle d'attente), la fleche de la salle d'attente ramene a la liste, CREATE PUBLIC GAME cree un salon visible des autres.
func _check_public_lobby() -> void:
	_tag = "[public-lobby]"
	await _teardown()
	var sess_path: String = ProjectSettings.globalize_path(OnlineClient.SESSION_PATH)
	var sess_backup := PackedByteArray()
	if FileAccess.file_exists(sess_path):
		sess_backup = FileAccess.get_file_as_bytes(sess_path)
	var srv = Server.new()
	srv.auto_start = false
	srv.bot_delay_ms = 0
	srv.rooms_push_interval_ms = 50
	add_child(srv)
	var prng := RandomNumberGenerator.new()
	prng.randomize()
	var url := ""
	for _i in 20:
		var port := prng.randi_range(20000, 40000)
		if srv.start(port) == OK:
			url = "ws://127.0.0.1:%d" % port
			break
	if not _check(url != "", "lobby public : aucun port libre pour le serveur de test"):
		srv.queue_free()
		return
	var other := OnlineClient.new() # « un autre client » : l'hote du salon public
	other.host = url
	other.player_name = "Hosty"
	other.player_avatar = "avatar_croak"
	other.count_results = false
	add_child(other)
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	main.server_host = url
	main.profile = {"name": "Zed", "avatar": "avatar_gorgona"}
	main.online.count_results = false
	main.menus.show_online()
	await _wait(0.2)
	_label_buttons(main)["WORLDWIDE"].pressed.emit()
	await _nav(main)
	# liste vide : message clair, pas de ligne
	var empty_ok := await _wait_until(func(): return _texts_of(main).any(func(t): return str(t).begins_with("NO PUBLIC GAMES YET")), 5.0)
	_check(empty_ok and main.find_children("Room_*", "Control", true, false).is_empty(), "lobby public : liste vide non signalee %s" % str(_texts_of(main)))
	# un salon prive (jamais liste) puis un public cree par l'autre client
	var priv := OnlineClient.new()
	priv.host = url
	priv.player_name = "Secret"
	priv.count_results = false
	add_child(priv)
	_check(await priv.create_lobby(3, []), "lobby public : creation du salon prive")
	_check(await other.create_lobby(3, ["players-choice"], 0, true, "Duel du soir"), "lobby public : creation du salon public")
	var code: String = other.match_id
	var row_ok := await _wait_until(func(): return main.find_child("Room_" + code, true, false) != null, 5.0)
	if _check(row_ok, "lobby public : le salon public n'apparait pas dans la liste (push `rooms`)"):
		var row = main.find_child("Room_" + code, true, false)
		var rt := _texts_of(row)
		_check(rt.has("Duel du soir") and rt.has("Hosty") and rt.has("2/3") and rt.has("PC") and row.find_child("Join", true, false) != null, "lobby public : ligne %s" % str(rt))
		_check(main.find_child("Room_" + priv.match_id, true, false) == null, "lobby public : un salon prive est liste")
		_check(not (main.find_child("Status", true, false) as Label).visible, "lobby public : message « liste vide » encore affiche")
		# filtre : un texte absent masque la ligne (message dedie), le titre (sans casse) la garde
		var flt := main.find_child("Filter", true, false) as LineEdit
		flt.text = "zzz"
		flt.text_changed.emit("zzz")
		await _wait(0.1)
		_check(main.find_child("Room_" + code, true, false) == null and (main.find_child("Status", true, false) as Label).visible and (main.find_child("Status", true, false) as Label).text == "NO MATCHING GAMES", "lobby public : le filtre ne masque pas la ligne")
		flt.text = "DUEL"
		flt.text_changed.emit("DUEL")
		await _wait(0.1)
		_check(main.find_child("Room_" + code, true, false) != null and not (main.find_child("Status", true, false) as Label).visible, "lobby public : le filtre sur le titre doit garder la ligne")
		flt.text = ""
		flt.text_changed.emit("")
		row = main.find_child("Room_" + code, true, false)
		_cov("menus_public_filter")
		# JOIN : rejoint la salle publique d'un autre client -> salle d'attente existante
		(row.find_child("Join", true, false) as TextureButton).pressed.emit()
		var o = main.online
		await _wait_until(func(): return o.match_id == code, 5.0)
		await _nav(main)
		_check(o.match_id == code and o.player_id == 1 and bool(srv.get_room(code).seats[1]["taken"]) and str(srv.get_room(code).seats[1]["name"]) == "Zed", "lobby public : JOIN n'a pas pris le siege 1 de la salle de l'autre client (%s)" % o.match_id)
		var wt := _texts_of(main)
		_check(wt.has("Duel du soir") and wt.has(code), "lobby public : JOIN n'ouvre pas la salle d'attente %s" % str(wt))
		_check(await _wait_until(func(): return main.menus._rows.size() == 4 and (main.menus._rows[0]["name"] as Label).text == "Hosty" and (main.menus._rows[1]["name"] as Label).text == "Zed", 5.0), "lobby public : salle d'attente sans l'hote et moi")
		_cov("menus_public_join")
		# fleche de la salle d'attente : retour a la liste (pas a WITH FRIENDS), siege libere
		_tb_by_texture(main, "back_bt.webp").pressed.emit()
		await _wait(0.3)
		_check(main.find_child("CreatePublic", true, false) != null and _texts_of(main).has("PUBLIC GAMES"), "lobby public : la fleche de la salle d'attente ne ramene pas a la liste")
		_check(await _wait_until(func(): return not bool(srv.get_room(code).seats[1]["taken"]), 5.0), "lobby public : le siege n'est pas libere au depart")
		_check(await _wait_until(func(): return main.find_child("Room_" + code, true, false) != null, 8.0), "lobby public : la liste ne revient pas apres le retour (reconnexion)")
	# CREATE PUBLIC GAME : meme parcours que NEW GAME (nombre de joueurs puis extensions) puis salon visible des autres
	main.find_child("CreatePublic", true, false).pressed.emit()
	await _nav(main)
	_check(_texts_of(main).has("HOW MANY PLAYERS?"), "CREATE PUBLIC GAME : pas de choix du nombre de joueurs")
	main.players = 3
	_tb_by_texture(main, "back_bt.webp").pressed.emit()
	await _wait(0.2)
	_check(_texts_of(main).has("PUBLIC GAMES"), "CREATE PUBLIC GAME : la fleche du choix de joueurs ne ramene pas a la liste")
	main.find_child("CreatePublic", true, false).pressed.emit()
	await _nav(main)
	main.players = 3
	main.show_setup(3, "public")
	await _wait(0.2)
	_tb_by_texture(main, "ok_bt.webp").pressed.emit()
	var mine = main.online
	await _wait_until(func(): return mine.match_id != "", 5.0)
	await _nav(main)
	_check(mine.match_id != "" and mine.player_id == 0 and bool(mine.is_host) and mine.public_room, "CREATE PUBLIC GAME : salon non cree (%s)" % mine.match_id)
	var made = srv.get_room(mine.match_id)
	_check(made != null and made.public and made.title == "Zed's game" and main.find_child("RoomTitle", true, false) != null and (main.find_child("RoomTitle", true, false) as LineEdit).text == "Zed's game", "CREATE PUBLIC GAME : salon public a titre par defaut attendu")
	# l'hote renomme sa salle depuis la salle d'attente (perte du focus = validation) ; le serveur nettoie
	var rt_edit := main.find_child("RoomTitle", true, false) as LineEdit
	rt_edit.text = "  Nouveau titre  "
	rt_edit.focus_exited.emit()
	_check(await _wait_until(func(): return made.title == "Nouveau titre" and rt_edit.text == "Nouveau titre", 5.0), "salle d'attente : le titre modifie n'est pas pris (%s)" % made.title)
	_cov("menus_public_title")
	_cov("menus_public_create")
	# l'autre client le voit dans la liste du serveur
	var seen := OnlineClient.new()
	seen.host = url
	add_child(seen)
	var lists: Array = []
	seen.rooms_received.connect(func(rs): lists.append(rs))
	seen.watch_rooms()
	_check(await _wait_until(func(): return not lists.is_empty() and (lists.back() as Array).any(func(e): return e["code"] == mine.match_id and e["title"] == "Nouveau titre"), 5.0), "CREATE PUBLIC GAME : le salon n'est pas dans la liste d'un autre client")
	seen.unwatch_rooms()
	for c in [seen, priv, other]:
		c._forget()
		c.queue_free()
	mine._forget()
	main.queue_free()
	await get_tree().process_frame
	srv.stop()
	srv.queue_free()
	if sess_backup.size() > 0:
		var fa := FileAccess.open(sess_path, FileAccess.WRITE)
		fa.store_buffer(sess_backup)
		fa.close()
	elif FileAccess.file_exists(sess_path):
		DirAccess.remove_absolute(sess_path)

## Partie en ligne a 3 humains contre un VRAI serveur : bulle « IS PLAYING! » des adversaires attendus, bulle « HAS PLAYED A... » d'un coup distant,
## message « X has left the game. » quand un adversaire part (il en reste un autre), puis fin de partie quand le dernier adversaire part.
## Onglet web en arriere-plan (requestAnimationFrame suspendu) : au retour, l'etat qui ouvre MA defausse d'ouverture arrive dans une image de ~25 s.
## Les minuteries du bandeau (_disc_intro) creees dans cette image expirent aussitot, avant l'heure d'arrivee de leur carte : sans rien d'autre, la main
## doit quand meme finir par afficher ses 7 cartes (defaut vu en ligne : les 2 sorts manquaient jusqu'au premier clic).
func _check_disc_after_sleep() -> void:
	_tag = "[disc-after-sleep]"
	await _teardown()
	Engine.time_scale = 1.0
	var loc := GameManager.new() # moteur local : fabrique les etats que le serveur diffuserait (2 humains, siege 1 = moi)
	add_child(loc)
	loc.start_new_game(2, 2, ["base"])
	var cli := OnlineClient.new() # jamais connecte : on lui pose les etats a la main
	add_child(cli)
	cli.current_G = loc.G.duplicate(true)
	gm = OnlineGameManager.new()
	add_child(gm)
	gm.setup_online(cli, 1)
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = false
	board.setup(gm, func(): pass)
	var push := func():
		cli.current_G = loc.G.duplicate(true)
		cli.state_received.emit()
	await _wait(0.3)
	for pid in [0, 1]:
		var pk: Array = loc.legal_moves(pid).filter(func(m): return m["type"] == "pickBoss")
		if pk.size() > 0:
			loc.apply_move(pid, pk[0])
	push.call() # boss choisis, main donnee : c'est la defausse du siege 0 (la donne de 7 cartes joue chez moi)
	for _k in 200:
		await _wait(0.05)
		if not board._flow_busy():
			break
	_check(_hand_hidden() == 0 and _hand_cards().size() == 7, "precondition : main de 7 cartes visible apres la donne (%d cachees sur %d)" % [_hand_hidden(), _hand_cards().size()])
	loc.apply_move(0, {"type": "openingDiscard", "args": [0, 1]})
	if not _check(str((loc.G.get("pendingChoice", {}) as Dictionary).get("type", "")) == "opening-discard" and int(loc.G["pendingChoice"]["playerId"]) == 1, "precondition : defausse du siege 1 attendue"):
		await _teardown()
		loc.queue_free()
		cli.queue_free()
		return
	OS.delay_msec(1500) # onglet en arriere-plan : l'image suivante recoit un delta de 1,5 s (plus que le 0,98 s de la derniere carte du bandeau)
	await get_tree().process_frame
	push.call() # l'etat attendu arrive dans cette longue image, comme au retour au premier plan
	await _wait(2.0) # aucune interaction
	_check(board._is_opening_discard_for_me(), "defausse : le bandeau du siege 1 n'est pas ouvert")
	_check(_hand_cards().size() == 7 and _hand_hidden() == 0, "defausse apres retour au premier plan : %d carte(s) cachee(s) sur %d sans interaction (draw_hide %s, disc_shown %s, timers %s)" % [_hand_hidden(), _hand_cards().size(), str(board._draw_hide), str(board._disc_shown.keys()), str(board._disc_timers.keys())])
	_cov("disc_after_sleep")
	await _teardown()
	loc.queue_free()
	cli.queue_free()
	await get_tree().process_frame

func _check_online_game() -> void:
	_tag = "[online-game]"
	await _teardown()
	var sess_path: String = ProjectSettings.globalize_path(OnlineClient.SESSION_PATH)
	var sess_backup := PackedByteArray()
	if FileAccess.file_exists(sess_path):
		sess_backup = FileAccess.get_file_as_bytes(sess_path)
	var srv = Server.new()
	srv.auto_start = false
	srv.bot_delay_ms = 0
	add_child(srv)
	var prng := RandomNumberGenerator.new()
	prng.randomize()
	var url := ""
	for _i in 20:
		var port := prng.randi_range(20000, 40000)
		if srv.start(port) == OK:
			url = "ws://127.0.0.1:%d" % port
			break
	if not _check(url != "", "partie en ligne : aucun port libre"):
		srv.queue_free()
		return
	var guests: Array = []
	for nm in ["Bobby", "Cara"]:
		var c := OnlineClient.new()
		c.host = url
		c.player_name = nm
		c.count_results = false
		add_child(c)
		guests.append(c)
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	main.server_host = url
	main.profile = {"name": "Zed", "avatar": "avatar_gorgona"}
	main.online.count_results = false
	main.online.host = url
	# N-B33 : salle d'attente dont la salle est fermee -> « Room closed » (match_id deja vide) ; OK ramene a WITH FRIENDS
	_check(await main.online.create_lobby(3, []), "salle fermee : creation")
	main.show_waiting()
	await _wait(0.2)
	srv._close_room(main.online.match_id)
	_check(await _wait_until(func(): return _texts_of(main).has("Room closed"), 5.0), "salle fermee : « Room closed » attendu %s" % str(_texts_of(main)))
	(main.find_child("Ok", true, false) as TextureButton).pressed.emit()
	await _nav(main)
	_check(_texts_of(main).has("NEW GAME") and main.find_child("MessageBox", true, false) == null, "salle fermee : OK doit ramener a WITH FRIENDS %s" % str(_texts_of(main)))
	_cov("online_room_closed")
	await _wait_until(func(): return not main.online.connected, 5.0) # leave_match ferme la liaison apres le depart de `leave`
	# N-B32 : liaison perdue pour de bon en salle d'attente (WaitingRoomBaseScene.OnDisconnect) -> NETWORK ERROR ; l'APK dit toujours « public room », salle privee comprise
	_check(await main.online.create_lobby(3, []), "liaison perdue : creation")
	main.show_waiting()
	await _wait(0.2)
	main.online._want_open = false
	main.online._ws.close()
	_check(await _wait_until(func(): return not main.online.connected, 5.0), "liaison perdue : la liaison reste ouverte")
	main.menus._on_waiting_error("connexion perdue") # ce que la minuterie WAIT_LINK_GRACE_S appelle quand la liaison n'est pas revenue
	_check(_texts_of(main).has("NETWORK ERROR") and _texts_of(main).has("Unable to join public room"), "liaison perdue : « NETWORK ERROR / Unable to join public room » attendu %s" % str(_texts_of(main)))
	(main.find_child("Ok", true, false) as TextureButton).pressed.emit()
	await _nav(main)
	_check(_texts_of(main).has("NEW GAME") and main.find_child("MessageBox", true, false) == null, "liaison perdue : OK doit ramener a WITH FRIENDS %s" % str(_texts_of(main)))
	_cov("online_link_lost_waiting")
	# N-A46 : client et serveur de versions differentes -> « Game updated. » (aucune salle n'est creee ni rejointe)
	main.online.protocol_version += 1
	main.menus.join_room("abcd")
	_check(await _wait_until(func(): return _texts_of(main).any(func(t): return str(t).begins_with("Game updated.")), 5.0), "version : « Game updated. » attendu %s" % str(_texts_of(main)))
	(main.find_child("Ok", true, false) as TextureButton).pressed.emit()
	await _wait(0.3)
	main.online.protocol_version -= 1
	_cov("online_version_mismatch")
	_check(await main.online.create_lobby(3, []), "partie en ligne : creation")
	_check(await guests[0].join_lobby(main.online.match_id, "Bobby") and await guests[1].join_lobby(main.online.match_id, "Cara"), "partie en ligne : jonctions")
	main.online.start_match() # l'hote lance avec OK (plus de demarrage automatique)
	_check(await _wait_until(func(): return not main.online.current_G.is_empty(), 5.0), "partie en ligne : pas d'etat")
	main.start_online_match()
	await _wait(0.3)
	var b = main.board
	if not _check(b != null and is_instance_valid(b), "partie en ligne : pas de plateau"):
		return
	_check(b._apk_flow() and not b.btn_advance.visible, "N-B18 : en ligne, flux APK (pas de bouton GO, le heros avance apres la barre de 3 s)")
	# phase de boss : les deux adversaires sont attendus -> deux bulles « IS PLAYING! »
	_check(await _wait_until(func(): return b._playing.size() == 2, 5.0), "IS PLAYING : une bulle par adversaire attendu (%d)" % b._playing.size())
	_check(_texts_of(b).filter(func(t): return str(t).ends_with("PLAYING!")).size() == 2, "IS PLAYING : texte absent %s" % str(_texts_of(b)))
	_cov("online_is_playing")
	# N-B51 : le nom affiche est l'alias du siege (Boss.UIName), pas le nom du boss ; N-B52 : en ligne seul MON siege elimine declenche la defaite
	var pls: Dictionary = b.game_manager.G["players"]
	_check(b._ui_name(0, pls[0]["boss"]) == "Zed" and b._ui_name(1, pls[1]["boss"]) == "Bobby" and b._ui_name(2, pls[2]["boss"]) == "Cara", "N-B51 : alias des sieges en ligne (%s)" % str([b._ui_name(0, pls[0]["boss"]), b._ui_name(1, pls[1]["boss"]), b._ui_name(2, pls[2]["boss"])]))
	var mine := {"phase": "build", "players": {0: {"eliminated": true}, 1: {"eliminated": false}, 2: {"eliminated": false}}}
	var theirs := {"phase": "build", "players": {0: {"eliminated": false}, 1: {"eliminated": true}, 2: {"eliminated": true}}}
	_check(b._all_humans_dead(mine) and not b._all_humans_dead(theirs) and not b._all_humans_dead({"phase": "adventure", "players": mine["players"]}), "N-B52 : en ligne, defaite seulement si MON siege est elimine")
	# N-B53 : le donjon adverse affiche suit le joueur actif
	var gfoe: Dictionary = b.game_manager.G
	var old_active = gfoe.get("activePlayer")
	for want in [2, 1]:
		gfoe["activePlayer"] = want
		b._foe_follow_seen = -9
		b._update_foe(gfoe)
		_check(b.foe_pid == want, "N-B53 : en ligne le donjon adverse suit le joueur actif (voulu %d, affiche %d)" % [want, b.foe_pid])
	gfoe["activePlayer"] = old_active
	# N-B20 : PauseScene(showTutorialAndGallery = !activateTimeOuts) : pas de CARD GALLERY dans le menu en jeu en ligne
	b._open_game_menu()
	await _wait(0.4)
	var pause_btns: Array = _buttons(b._popup).map(func(x): return (x as Button).text)
	_check(pause_btns == ["RESUME", "SETTINGS", "QUIT GAME"], "menu en jeu en ligne : boutons %s (sans CARD GALLERY)" % str(pause_btns))
	b._close_menu()
	await _wait(0.2)
	_cov("online_pause_no_gallery")
	# un coup distant : la bulle de coup remplace « IS PLAYING! » de cet adversaire
	var spell: Dictionary = (CardDB.spells[0] as Dictionary).duplicate(true)
	main.online.remote_play.emit({"n": 99, "seat": 1, "move": {"type": "playSpell", "args": [0]}, "card": spell})
	await _wait(0.2)
	_check(b._notice_cur.has(1) and is_instance_valid(b._notice_cur[1]) and not b._playing.has(1), "bulle distante : « HAS PLAYED A SPELL » attendue pour le siege 1 (playing=%s)" % str(b._playing.keys()))
	_cov("online_remote_notice")
	# un adversaire quitte : il reste un autre humain -> simple message, la partie continue
	guests[0].leave_match()
	_check(await _wait_until(func(): return main.find_child("MessageBox", true, false) != null, 5.0), "depart : message absent")
	_check(_texts_of(main).has("Bobby has left the game.") and main.board != null, "depart : « Bobby has left the game. » attendu %s" % str(_texts_of(main)))
	(main.find_child("Ok", true, false) as TextureButton).pressed.emit()
	await _wait(0.2)
	_check(main.board != null and is_instance_valid(main.board) and main.find_child("MessageBox", true, false) == null, "depart : OK doit garder la partie")
	# le dernier adversaire part : fin de partie, OK ramene au titre
	guests[1].leave_match()
	_check(await _wait_until(func(): return _texts_of(main).any(func(t): return str(t).begins_with("No players to play with.")), 5.0), "depart : « No players to play with. » attendu %s" % str(_texts_of(main)))
	(main.find_child("Ok", true, false) as TextureButton).pressed.emit()
	await _wait(0.4)
	_check(main.board == null or not is_instance_valid(main.board), "depart : OK doit quitter la partie")
	_cov("online_player_left")
	for c in guests:
		c._forget()
		c.queue_free()
	main.queue_free()
	await get_tree().process_frame
	srv.stop()
	srv.queue_free()
	if sess_backup.size() > 0:
		var fa := FileAccess.open(sess_path, FileAccess.WRITE)
		fa.store_buffer(sess_backup)
		fa.close()
	elif FileAccess.file_exists(sess_path):
		DirAccess.remove_absolute(sess_path)

## Attend `cond` (horloge reelle) ; faux apres `timeout_s`.
func _wait_until(cond: Callable, timeout_s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if (Time.get_ticks_msec() - t0) / 1000.0 > timeout_s:
			return false
		await get_tree().process_frame
	return true

## Ecran de fin : bandeau du vainqueur (nom, IS THE WINNER!, boss agrandi, 10 cristaux, OK), « YOU LOSE » avec la pierre tombale ;
## boss elimine = pierre tombale RIP a la place du sprite.
func _check_gameover_banner() -> void:
	_tag = "[gameover]"
	await _new_game()
	board.set_process(false)
	var G: Dictionary = gm.G
	var boss = G["players"][0].get("boss")
	G["gameOver"] = {"winner": 0, "reason": "souls"}
	var m0: int = AudioManager.rec.size()
	board.refresh()
	await get_tree().process_frame
	var ev: Array = AudioManager.rec.slice(m0)
	_check(ev.has("sting:sting_player_win") and not ev.has("sting:sting_player_lose"), "fin gagnee : sting_player_win attendu (WinnerScene.cs:125), vu %s" % str(ev))
	_check(AudioManager.duck_gain() < 1.0, "fin gagnee : la musique doit baisser sous le sting (AudioService.cs:159)")
	await _wait(0.7) # la voix du boss part 0,5 s apres le sting (WinnerScene.cs:127-130)
	ev = AudioManager.rec.slice(m0)
	_check(ev.has("sfx:" + AudioManager.boss_voice(str((boss as Dictionary).get("id", "")), "victory")), "fin gagnee : voix de victoire du boss absente, vu %s" % str(ev))
	var gb = board._gameover
	if _check(gb != null and is_instance_valid(gb), "fin : bandeau absent"):
		_check(gb.title_label.text == str((boss as Dictionary).get("name", "")), "fin : nom du vainqueur %s" % gb.title_label.text)
		_check(not board.phase_banner.visible, "victoire : la plaque de phase doit rester masquée")
		_check(gb.get_node_or_null("WinnerText") != null and gb.get_node_or_null("BossSprite") != null, "fin : « IS THE WINNER! » ou boss absent")
		_check(gb._crystals.size() == 10, "fin : %d cristaux (10 attendus)" % gb._crystals.size())
		var centroid := Vector2.ZERO
		for crystal in gb._crystals:
			centroid += crystal.position
		_check((centroid / 10.0).distance_to(Vector2(960, 648)) < 0.01, "fin : centre de rotation des cristaux")
		var p0: Vector2 = (gb._crystals[0] as Control).position
		gb._process(0.4)
		_check(not (gb._crystals[0] as Control).position.is_equal_approx(p0), "fin : les cristaux ne tournent pas")
		_check(gb.find_children("*", "Label", true, false).size() == 1, "fin : texte parasite (score ?) sur le bandeau")
		var q0 := quit_calls
		var m1: int = AudioManager.rec.size() # B32 : OK joue select a l'appui (ControlsFactory.cs:263), rien au relachement
		gb.ok_btn.button_down.emit()
		_check(AudioManager.rec.slice(m1).filter(func(e): return str(e).begins_with("sfx:")) == ["sfx:ui_button_select"], "fin : OK doit jouer ui_button_select a l'appui, vu %s" % str(AudioManager.rec.slice(m1)))
		m1 = AudioManager.rec.size()
		gb.ok_btn.pressed.emit()
		_check(AudioManager.rec.slice(m1).filter(func(e): return str(e).begins_with("sfx:")).is_empty(), "fin : OK ne doit rien jouer au relachement")
		_check(quit_calls == q0 + 1, "fin : OK n'appelle pas la sortie (ecran titre)")
	await _new_game()
	board.set_process(false)
	G = gm.G
	for player in G["players"].values():
		for slot in player["dungeon"]:
			var room = BossEngine.active_room(slot)
			if room != null:
				room["faceDown"] = false
	G["phase"] = "adventure"
	board.refresh()
	G["phase"] = "end"
	G["gameOver"] = {"winner": 1, "reason": "wounds"}
	m0 = AudioManager.rec.size()
	board.refresh()
	await get_tree().process_frame
	await _wait(0.7)
	ev = AudioManager.rec.slice(m0)
	_check(ev.has("sting:sting_player_lose") and not ev.any(func(e): return str(e).begins_with("sfx:boss_")), "fin perdue : sting_player_lose seul attendu (LoseScene.cs:21, pas de voix), vu %s" % str(ev))
	gb = board._gameover
	_check(gb != null and gb.title_label.text.contains("YOU LOSE") and gb.get_node_or_null("Tombstone") != null, "fin : ecran perdu (YOU LOSE + tombe) absent")
	_check(board.phase_banner.visible and board.phase_banner.texture != null and board.phase_banner.texture.resource_path.ends_with("/adventure_phase.webp"), "défaite solo : plaque ADVENTURE absente sous le voile")
	_cov("gameover_banner")
	# boss elimine : pierre tombale
	await _new_game()
	board.set_process(false)
	G = gm.G
	G["players"][1]["eliminated"] = true
	G["players"][1]["manuallyKilled"] = true # fixture : elimination sans blessures = IsManuallyKilled (Boss.IsAlive est recalcule en direct)
	board.refresh()
	var spr: TextureRect = board._lane[0]["sprite"]
	_check(spr.texture == board._tex(board.UI_DIR + "bosses_tombstone.webp"), "boss mort : pas de pierre tombale RIP")
	_cov("tombstone")

## Traversee d'un heros (APK HeroCardEntity) : sa carte reste a l'entree, un personnage et un coeur de PV traversent le donjon, la salle visitee
## grossit puis reprend sa taille quand le heros part.
func _check_crossing_ui() -> void:
	_tag = "[crossing]"
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var dng: Array = me["dungeon"]
	dng.clear()
	for i in 3:
		var r: Dictionary = (CardDB.rooms[i] as Dictionary).duplicate(true)
		r["isRoom"] = true
		r["faceDown"] = false
		dng.push_front([r])
	var hero: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
	(me["entrance"] as Array).clear()
	(me["entrance"] as Array).append(hero)
	G["phase"] = "adventure"
	_reveal_all(G)
	G.erase("buildWindow")
	var hp0: int = BossEngine.hero_hp(hero)
	G["adventure"] = {"playerId": 0, "hero": hero, "roomIndex": 1, "hp": hp0 - 2, "pause": "post-damage"}
	board.refresh()
	await _wait(1.8)
	var pawn = board._hero_pawn
	if _check(pawn != null and is_instance_valid(pawn), "traversee : pas de personnage de heros dans le donjon"):
		var hp_lbl = (pawn as Control).find_child("Hp", true, false)
		_check(pawn.find_child("HeroHeart", true, false) != null and hp_lbl != null and (hp_lbl as Label).text == str(hp0 - 2), "traversee : coeur de PV du heros absent ou faux")
	var toks: Array = board._ent_tok.get(0, [])
	_check(toks.size() == 1 and toks[0] != null and is_instance_valid(toks[0]), "traversee : la carte du heros doit rester a l'entree")
	var hit: Control = board._slot_at(0, 1)
	_check(hit != null and absf(hit.scale.x - board.ROOM_FOCUS_SCALE) < 0.03, "traversee : la salle visitee n'a pas grossi")
	var other: Control = board._slot_at(0, 0)
	_check(other != null and absf(other.scale.x - 1.0) < 0.01, "traversee : une autre salle a change de taille")
	G.erase("adventure")
	(me["entrance"] as Array).clear()
	board.refresh()
	await _wait(0.6)
	_check(hit != null and absf(hit.scale.x - 1.0) < 0.03, "traversee : la salle ne reprend pas sa taille apres le depart du heros")
	_check(board._hero_pawn == null or not is_instance_valid(board._hero_pawn), "traversee : le personnage reste apres le depart du heros")
	board.skip_animations = true
	_cov("crossing")

## Une salle de l'aventure en partie solo = deplacement (1,0 x vitesse) + barre de 3 s, rien d'autre (GamePlayBaseScene.cs:215,861-871 : la fin de la barre va droit a NextStep) ;
## carte de heros qui quitte la file : fondu de 0,5 s (HeroesQueueComponent.cs:297) ; PV du coeur : fondu de texte 0,25 + 0,25 s (UpdatableTextBlock.cs:24,32-43).
func _check_adventure_timing() -> void:
	_tag = "[adv-timing]"
	Engine.max_fps = 60 # headless sans limite : delta et horloge murale (max, _process) divergent a chaque image et la barre de 3 s se vide en ~2,2 s
	for speed in [1.0, 0.5]:
		await _new_game()
		board.skip_animations = false
		board._speed = speed
		var G: Dictionary = gm.G
		var me: Dictionary = G["players"][0]
		var foe: Dictionary = G["players"][1]
		(foe["hand"] as Array).clear()
		(foe["dungeon"] as Array).clear()
		var dng: Array = me["dungeon"]
		dng.clear()
		for i in 3:
			var r: Dictionary = (CardDB.rooms[i] as Dictionary).duplicate(true)
			r["isRoom"] = true
			r["faceDown"] = false
			dng.push_front([r])
		var hero: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
		(me["entrance"] as Array).clear()
		(me["entrance"] as Array).append(hero)
		G["phase"] = "adventure"
		G.erase("buildWindow")
		G["adventure"] = {"playerId": 0, "hero": hero, "roomIndex": 0, "hp": 99, "pause": "post-damage"}
		G["adventurePausePassed"] = {}
		G["activePlayer"] = 0
		board.refresh()
		var stamps: Array = []
		var last: int = 0
		var t0 := Time.get_ticks_msec()
		while stamps.size() < 2 and Time.get_ticks_msec() - t0 < 16000:
			await get_tree().process_frame
			var adv: Dictionary = G.get("adventure", {})
			if adv.is_empty():
				break
			var ri: int = int(adv.get("roomIndex", 0))
			if ri != last:
				last = ri
				stamps.append(Time.get_ticks_msec())
		if _check(stamps.size() == 2, "salle (vitesse %.1f) : deux pas attendus, %d vus" % [speed, stamps.size()]):
			var dt: float = float(stamps[1] - stamps[0]) / 1000.0
			var want: float = 3.0 + 1.0 * speed
			_check(absf(dt - want) <= 0.25, "salle (vitesse %.1f) : %.2f s mesures, %.2f s attendues (deplacement + barre de 3 s)" % [speed, dt, want])
	# carte de heros qui quitte la file : fondu 0,5 s
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	var G2: Dictionary = gm.G
	var me2: Dictionary = G2["players"][0]
	var h0: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
	var h1: Dictionary = (CardDB.heroes[6] as Dictionary).duplicate(true)
	(me2["entrance"] as Array).clear()
	me2["entrance"] = [h0, h1]
	board.refresh()
	await _wait(0.1)
	var par: Control = (board._lane[1] as Dictionary)["entrance"].get_parent()
	me2["entrance"] = [h1]
	board.refresh()
	await _wait(0.25)
	var ghosts: Array = par.get_children().filter(func(c): return c is Control and c.has_meta("hk") and (c as Control).modulate.a < 1.0)
	if _check(ghosts.size() == 1, "file des heros : la carte partie doit s'estomper (%d)" % ghosts.size()):
		var ga: float = (ghosts[0] as Control).modulate.a
		_check(ga > 0.2 and ga < 0.8, "file des heros : fondu a mi-course attendu vers 0,5 (%.2f)" % ga)
		await _wait(0.45)
		_check(not is_instance_valid(ghosts[0]), "file des heros : la carte partie doit disparaitre apres 0,5 s")
	# PV du coeur : fondu de texte
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	board._speed = 0.5
	var G3: Dictionary = gm.G
	var me3: Dictionary = G3["players"][0]
	var dng3: Array = me3["dungeon"]
	dng3.clear()
	for i in 3:
		var r3: Dictionary = (CardDB.rooms[i] as Dictionary).duplicate(true)
		r3["isRoom"] = true
		r3["faceDown"] = false
		dng3.push_front([r3])
	var hero3: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
	(me3["entrance"] as Array).clear()
	(me3["entrance"] as Array).append(hero3)
	G3["phase"] = "adventure"
	_reveal_all(G3)
	G3.erase("buildWindow")
	board.refresh()
	G3["adventure"] = {"playerId": 0, "hero": hero3, "roomIndex": 0, "hp": 10, "pause": "post-damage"} # pas de refresh : le pas est joue a la main
	board._animate_step(hero3, 0, -1, 0, 10, 8)
	var lbl: Label = board._hero_pawn_hp
	if _check(lbl != null, "PV du heros : pas d'etiquette"):
		var dimmed := false
		var a_at_change := 1.0
		var tt0 := Time.get_ticks_msec()
		while is_instance_valid(lbl) and lbl.text != "8" and Time.get_ticks_msec() - tt0 < 4000:
			dimmed = dimmed or (lbl.modulate.a < 0.9 and lbl.text == "10")
			await get_tree().process_frame
		if is_instance_valid(lbl):
			a_at_change = lbl.modulate.a
		_check(is_instance_valid(lbl) and lbl.text == "8", "PV du heros : le texte n'a jamais change")
		_check(dimmed and a_at_change < 0.35, "PV du heros : l'ancien texte doit s'estomper avant que le nouveau n'entre (estompe %s, opacite au changement %.2f)" % [str(dimmed), a_at_change])
		await _wait_until(func(): return not is_instance_valid(lbl) or lbl.modulate.a > 0.99, 3.0) # images lentes : le fondu suit delta, pas l'horloge murale
		_check(is_instance_valid(lbl) and lbl.modulate.a > 0.99, "PV du heros : le texte doit etre revenu a pleine opacite (%.2f)" % (lbl.modulate.a if is_instance_valid(lbl) else -1.0))
	Engine.max_fps = 0
	board.skip_animations = true
	_cov("adventure_timing")

## Petites animations : coeur qui monte (degats), cristal qui s'allume, pioche au centre, notice « HAS PLAYED A SPELL ».
func _check_effects() -> void:
	_tag = "[effects]"
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	board._show_floating_dmg(board._lane[1]["platform"], 2)
	var heart = board._ui_layer.find_child("HeartFx", true, false)
	_check(heart != null, "coeur de degats absent")
	board.refresh()
	var seen_hand: int = (me["hand"] as Array).size()
	var drawn := _take_spell("BMA053")
	await get_tree().process_frame
	_check(drawn >= 0 and board._ui_layer.find_child("DrawnCard", true, false) != null, "pioche : pas de carte au centre pour un nouveau sort en main (main %d)" % seen_hand)
	var in_flight: Array = _hand_cards().filter(func(c): return not c.visible)
	_check(in_flight.size() == 1, "pioche : la carte piochee doit rester cachee dans la main pendant son vol (%d cachee(s))" % in_flight.size())
	await _wait(3.6) # glisse 0,5 s + retournement 0,5 s + attente 2 s + arrivee 0,3 s (DrawCardEmitter.cs:147-165)
	_check(board._ui_layer.find_child("DrawnCard", true, false) == null and _hand_cards().all(func(c): return c.visible), "pioche : la carte piochee n'a pas rejoint la main")
	board._notice_reset()
	board._notice_ai(1, {"type": "playSpell", "args": []})
	var notice = board._ui_layer.find_child("Notice", true, false)
	var texts: Array = notice.find_children("*", "Label", true, false).map(func(l): return (l as Label).text) if notice != null else []
	_check(texts == ["HAS PLAYED A", "SPELL"], "notice adverse : %s" % str(texts))
	board._notice_reset()
	board._notice_ai(0, {"type": "playSpell", "args": []}) # mon propre coup : pas de notice
	await _wait(0.1)
	board.skip_animations = true
	_cov("effects")

## Notice « HAS PLAYED A SPELL » : 2,95 s filmees depuis le debut du fondu d'entree, disparition d'une image a l'autre (temps de jeu = somme des delta).
func _check_notice_ai_duration() -> void:
	_tag = "[notice-ai-duration]"
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	for type in ["playSpell", "activateRoom"]:
		board._notice_reset()
		board._notice_ai(1, {"type": type, "args": []})
		var t := 0.0
		var a_285 := -1.0
		var a_305 := -1.0
		while t < 3.05:
			await get_tree().process_frame
			t += get_process_delta_time() * Engine.time_scale
			var nt = board._ui_layer.find_child("Notice", true, false)
			var a: float = (nt as Control).modulate.a if nt != null and is_instance_valid(nt) and not nt.is_queued_for_deletion() else 0.0
			if t <= 2.85:
				a_285 = a
			a_305 = a
		_check(a_285 > 0.8, "notice adverse %s : alpha %.2f a 2,85 s (attendu > 0,8)" % [type, a_285])
		_check(a_305 == 0.0, "notice adverse %s : encore visible a 3,05 s (alpha %.2f)" % [type, a_305])
	var room: Dictionary = CardDB.rooms.filter(func(c): return c["id"] == "BMA011")[0].duplicate(true) # Specter's Sanctum (g2_t3)
	room["faceDown"] = true
	gm.G["players"][board.foe_pid]["dungeon"] = [[room]]
	board.refresh()
	await get_tree().process_frame
	room["faceDown"] = false
	board.refresh()
	var shown: CardUI
	for child in (board._foe_slots.back() as Control).get_children():
		if child is CardUI and child.card_dict.get("id") == "BMA011":
			shown = child
	if _check(is_instance_valid(shown) and shown.scale.y > 1.3, "salle revelee : la carte doit partir de la taille agrandie"):
		await _wait(1.1)
		var notice: Control = board._ui_layer.find_child("Notice", true, false)
		_check(is_equal_approx(shown.scale.y, 1.0) and is_instance_valid(notice) and notice.modulate.a > 0.8, "la salle doit avoir repris sa taille alors que la notice reste visible")
	board.skip_animations = true
	_cov("notice_ai_duration")

## Emetteurs ApkParticles qui emettent sous `root`.
func _emitting(root: Node) -> Array:
	return root.find_children("*", "ApkParticles", true, false).filter(func(e): return (e as ApkParticles).emitting)

## Particules de l'APK (ApkParticles = CreateBackParticles) : pioche, heros qui entre, ecran de victoire ; aucune sur une carte simplement jouable.
## (Defausse d'ouverture, salle ciblable, emplacement survole : verifies dans _act_discard, _check_target_spots, _check_drag_and_zoom.)
func _check_apk_particles() -> void:
	_tag = "[particles]"
	await _new_game()
	board.set_process(false)
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	board.refresh()
	await get_tree().process_frame
	_check(board.hand_layer.find_children("*", "ApkParticles", true, false).is_empty() and _emitting(board).is_empty(), "particules : une carte simplement jouable ne doit rien emettre (%d emetteur(s))" % _emitting(board).size())
	# pioche : emet de la creation de la carte jusqu'a son arrivee en main (DrawCardEmitter.cs:153, CardManagerComponent.cs:108)
	board.skip_animations = false
	_take_spell("BMA053")
	await get_tree().process_frame
	var fx: Array = _emitting(board._ui_layer)
	if _check(fx.size() == 1, "particules : la carte piochee doit emettre (%d emetteur(s))" % fx.size()):
		var e: ApkParticles = fx[0]
		_check(e.amount == ApkParticles.AMOUNT and not e.local_coords and e.texture != null and e.texture.resource_path.ends_with("ui/particle_01.webp"), "particules : reglages (texture, coordonnees monde, quantite)")
		_check(is_equal_approx(e.lifetime * (1.0 - e.lifetime_randomness), 1.5) and is_equal_approx(e.lifetime, 3.0), "particules : vie 1,5-3 s (ParticlesFactory.cs:13-14)")
		_check(e.emission_points.size() == 400 and e.emission_normals.size() == 400, "particules : contour du rectangle en 4 x 100 points")
		var holder := e.get_parent().get_child(e.get_index() + 1) as Control # l'emetteur est juste derriere la carte piochee
		_check(is_equal_approx(absf(e.emission_points[0].x) * 2.0, holder.size.x * ApkParticles.ECHELLE), "particules : emetteur = 0,9 x la carte")
		var v_ok := true
		for v in e.emission_normals:
			v_ok = v_ok and v.x >= -102.01 and v.x <= -41.99 and v.y >= -102.01 and v.y <= -41.99 # [-1,7 ; -0,7] x 60 px/s, haut-gauche
		_check(v_ok, "particules : vitesse par axe dans [-102 ; -42] px/s")
	await _wait(3.6) # vol 0,5 s + retournement 0,5 s + attente 2 s + arrivee 0,3 s
	_check(_emitting(board._ui_layer).is_empty(), "particules : la pioche arrivee en main ne doit plus emettre")
	board.skip_animations = true
	# heros qui entre dans le donjon du joueur actif (HeroesQueueComponent.cs:105-107, 142-145)
	var hero: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
	(me["entrance"] as Array).clear()
	(me["entrance"] as Array).append(hero)
	G["phase"] = "adventure"
	_reveal_all(G)
	G["adventure"] = {"playerId": 0, "hero": hero, "roomIndex": -1, "hp": 4, "pause": null}
	board.refresh()
	await get_tree().process_frame
	var hfx: Array = _emitting(board._lane[1]["root"])
	_check(hfx.size() == 1 and (hfx[0] as Node).name == "HeroFx", "particules : le heros qui entre dans mon donjon doit emettre (%d emetteur(s))" % hfx.size())
	_check(_emitting(board._lane[0]["root"]).is_empty(), "particules : le donjon adverse n'a pas de heros qui entre")
	G["adventure"] = {}
	G["phase"] = "build"
	board.refresh()
	_check(_emitting(board._lane[1]["root"]).is_empty(), "particules : plus de heros dans le donjon, plus d'emission (HeroesQueueComponent.cs:293-296)")
	# ecran de victoire du joueur local : emission continue derriere « IS THE WINNER! » (WinnerScene.cs:63-74) ; l'ecran perdu n'en a pas
	G["gameOver"] = {"winner": 0, "reason": "souls"}
	board.refresh()
	await get_tree().process_frame
	var wfx: Array = _emitting(board._gameover)
	_check(wfx.size() == 1 and (wfx[0] as Node).name == "WinnerFx" and (wfx[0] as Node).get_index() < board._gameover.get_node("WinnerText").get_index(), "particules : l'ecran de victoire doit emettre derriere le titre (%d emetteur(s))" % wfx.size())
	await _new_game()
	board.set_process(false)
	gm.G["gameOver"] = {"winner": 1, "reason": "wounds"}
	board.refresh()
	await get_tree().process_frame
	_check(board._gameover != null and board._gameover.find_children("*", "ApkParticles", true, false).is_empty(), "particules : l'ecran perdu ne doit pas emettre")
	_cov("apk_particles")

## Animations de l'APK ajoutees apres coup : defausse de la main (DrawCardEmitter.cs:113-145), inclinaison au glisser
## (CardRotationBehavior), lerp de survol (CardMoveBehavior), reordonnancement de la ville (VerticalScrollQueueComponent.CreateReorderTask), particules du panneau adverse actif.
func _check_apk_anims() -> void:
	_tag = "[anims]"
	await _new_game()
	board.set_process(false)
	board.skip_animations = false
	board.refresh()
	var draw_rect: Rect2 = board._draw_rect(0, 1)
	_check(draw_rect.get_center().distance_to(Vector2(944.959, 540)) < 0.01, "pioche : centre projete de la carte unique")
	_check(draw_rect.size.distance_to(Vector2(350.942, 489.314)) < 0.01, "pioche : dimensions projetees de la carte unique")
	var left_draw: Rect2 = board._draw_rect(0, 2)
	var right_draw: Rect2 = board._draw_rect(1, 2)
	_check(left_draw.end.x < right_draw.position.x and left_draw.size.x > right_draw.size.x, "pioche : profondeur et ordre des cartes")
	var carousel_band: Control = board._carousel_band(board)
	var shade := carousel_band.get_child(0) as ColorRect
	_check(is_equal_approx(shade.color.a, 0.8), "carrousel : opacite de CreateBackPanel")
	for line in carousel_band.get_children().slice(1):
		_check(line.color == Color("997722") and line.size.y == 2, "carrousel : filet or de deux pixels")
	carousel_band.queue_free()
	var me: Dictionary = gm.G["players"][0]
	var hand: Array = me["hand"]
	# une carte jouee (aucun coup de defausse) ne s'envole pas vers la defausse
	hand.pop_back()
	board.refresh()
	_check(get_tree().get_nodes_in_group("discarded_card").is_empty(), "defausse : une carte partie sans coup de defausse ne doit pas etre animee")
	# une carte defaussee par un choix : vol, particules allumees des le depart, derriere la carte
	hand.pop_back()
	board._discard_move = true
	board.refresh()
	var flying: Array = get_tree().get_nodes_in_group("discarded_card")
	if _check(flying.size() == 1, "defausse : la carte defaussee doit s'envoler (%d carte(s))" % flying.size()):
		var fxd: Array = _emitting(board._ui_layer)
		_check(fxd.size() == 1 and (fxd[0] as Node).get_index() + 1 == (flying[0] as Node).get_index(), "defausse : les particules doivent emettre des le depart, derriere la carte (%d emetteur(s))" % fxd.size())
		board._draw_clear()
		await get_tree().process_frame
		_check(get_tree().get_nodes_in_group("discarded_card").is_empty(), "defausse : un changement de siege doit couper le vol")
	_cov("discard_anim")
	# CardRotationBehavior : rotation Y = dx x 0,005 par image, bornee a 22,5 deg, retombe a 0 a l'arret
	var pv := Control.new()
	pv.size = Vector2(175, 244)
	add_child(pv)
	board._drag = {"preview": pv}
	pv.position.x = 100.0
	board._drag_tilt()
	pv.position.x = 200.0
	board._drag_tilt()
	_check(is_equal_approx(pv.scale.x, cos(0.3927)), "inclinaison : 100 px par image = borne 22,5 deg (scale.x %.4f)" % pv.scale.x)
	pv.position.x = 190.0
	board._drag_tilt()
	_check(is_equal_approx(pv.scale.x, cos(0.05)), "inclinaison : 10 px par image = 0,05 rad (scale.x %.4f)" % pv.scale.x)
	board._drag_tilt()
	_check(is_equal_approx(pv.scale.x, 1.0), "inclinaison : la carte arretee se redresse")
	board._drag = {}
	pv.queue_free()
	_cov("drag_tilt")
	# CardRotationBehavior.cs:86-96 : le centre glisse vers le doigt a 18 x dt par image (30 % a 60 Hz), jusqu'a l'atteindre, puis il le suit
	var pl := Control.new()
	pl.size = Vector2(175, 244)
	add_child(pl)
	pl.position = Vector2(0, 0)
	pl.scale = Vector2.ONE * 2.4
	board._drag = {"preview": pl, "frames": [], "pull": true, "goal": Vector2(300, 0)}
	board._drag_tilt(1.0 / 60.0)
	_check(is_equal_approx(pl.scale.y, 2.1984), "extraction : zoom de 2,4 vers 1 en 16 ms")
	_check(absf(pl.position.x - 90.0) < 0.01 and bool(board._drag["pull"]), "attraction : 18 x dt = 30 %% du chemin par image (x %.2f)" % pl.position.x)
	for _i in 60:
		board._drag_tilt(1.0 / 60.0)
	_check(pl.scale.is_equal_approx(Vector2.ONE), "extraction : retour a la taille de la main")
	_check(pl.position == Vector2(300, 0) and not bool(board._drag["pull"]), "attraction : le centre doit atteindre le doigt puis le suivre (x %.3f)" % pl.position.x)
	board._drag = {}
	pl.queue_free()
	_cov("drag_pull")
	# CardMoveBehavior : lerp 0,009 x ms par image (14,4 % a 16 ms), arret au seuil de 0,1 pixel
	var plane := TextureRect.new()
	plane.size = Vector2(350,488)
	add_child(plane)
	var rotation := plane.create_tween()
	CardUI.flip_half(rotation, plane, plane, 350.0, 0.25, false)
	CardUI.flip_half(rotation, plane, plane, 350.0, 0.25, true)
	await _wait(0.125)
	var projection := plane.material as ShaderMaterial
	_check(projection != null and (plane.get_global_transform() * Vector2(projection.get_shader_parameter("projection_center"))).distance_to(Vector2(960,540)) < 0.1, "retournement : centre de projection commun au plateau")
	_check(projection != null and float(projection.get_shader_parameter("half_depth")) > 0.05 and plane.scale.x < 0.9, "retournement : perspective du dos")
	await _wait(0.25)
	projection = plane.material as ShaderMaterial
	_check(projection != null and float(projection.get_shader_parameter("half_depth")) < -0.05 and plane.scale.x < 0.9, "retournement : perspective de la face")
	await _wait(0.25)
	_check(plane.material == null and is_equal_approx(plane.scale.x, 1.0), "retournement : restauration de la carte")
	plane.queue_free()
	var mv := Control.new()
	add_child(mv)
	for sample in [[8.33,0.072],[16.67,0.144],[33.33,0.297],[125.0,1.0]]:
		_check(is_equal_approx(CardUI.move_amount(sample[0] / 1000.0), sample[1]), "CardMoveBehavior %s ms" % sample[0])
	CardUI.lerp_vers(mv, "position:y", 100.0)
	await _wait(0.1)
	_check(mv.position.y > 40.0 and mv.position.y < 90.0, "survol : le lerp doit etre en cours apres 0,1 s (%.1f)" % mv.position.y)
	await _wait(0.95)
	_check(absf(mv.position.y - 100.0) <= 0.1, "survol : le lerp doit atteindre sa cible (%.1f)" % mv.position.y)
	mv.queue_free()
	_cov("hover_lerp")
	# ville : un heros reste en ville quand le premier part (leurre) : il glisse a sa nouvelle place au lieu de sauter
	var town: Array = []
	for k in 3:
		town.append((CardDB.heroes[k] as Dictionary).duplicate(true))
	gm.G["town"] = town.duplicate()
	board.refresh()
	await _wait(0.2)
	gm.G["town"] = [town[0], town[1]] # le plus recent (en haut) part : les deux autres remontent
	board.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var c0 := board.town_container.get_child(0) as Control
	_check(c0.position.y > 1.0, "ville : le heros restant doit glisser vers sa place (y %.1f)" % c0.position.y)
	await _wait(0.8)
	_check(is_equal_approx(c0.position.y, 0.0), "ville : le heros doit finir a sa place (y %.1f)" % c0.position.y)
	_cov("town_reorder")
	# panneau adverse actif : particules (3 joueurs = barre d'adversaires)
	await _teardown()
	CardDB._rng.seed = 424242
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = 424242
	gm.start_new_game(3, 1, ["base"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = true
	board.setup(gm, func(): quit_calls += 1)
	board.set_process(false)
	await _wait(0.2)
	gm.G["activePlayer"] = 1
	board.refresh()
	await _wait(0.1)
	var ffx: Array = _emitting(board.opp_box)
	_check(ffx.size() == 1 and (ffx[0] as Node).get_parent().get_meta("pid") == 1, "panneau adverse : seul l'adversaire actif doit emettre (%d emetteur(s))" % ffx.size())
	if not ffx.is_empty():
		var bt := (ffx[0] as Node).get_parent() as Control
		_check(is_equal_approx(absf((ffx[0] as ApkParticles).emission_points[0].x) * 2.0, bt.size.x * ApkParticles.ECHELLE), "panneau adverse : emetteur = 0,9 x le panneau")
	gm.G["activePlayer"] = 0
	board.refresh()
	_check(_emitting(board.opp_box).is_empty(), "panneau adverse : plus d'emission quand le joueur actif est un autre")
	_cov("foe_particles")

## Fenetres a l'horloge murale : Godot plafonne delta (~0,13 s) quand les images sont lentes (web, onglet en arriere-plan, ~1 image/s) ; une
## fenetre de 3 s durait alors 20-30 s. Ici delta est minuscule mais 0,3 s reelles passent entre deux images : la barre doit suivre l'horloge.
## Une ligne de journal / un siege qui passe ne rouvre pas la fenetre (l'APK ne remet la barre a zero qu'a un pas du heros ou un sort).
func _check_window_clock() -> void:
	_tag = "[window-clock]"
	var gi := await _adventure_window_setup()
	if not _check(gi >= 0, "horloge : Giant Size introuvable"):
		return
	board.win_time_scale = 0.5 # fenetre de 1,5 s
	var G: Dictionary = gm.G
	var n := 0
	for i in 12:
		OS.delay_msec(300)
		(G["log"] as Array).append("ligne de journal %d" % i) # un autre siege a agi : ne doit pas rouvrir la fenetre
		board._process(0.01)
		n += 1
		if i == 1:
			_check(str(G["adventure"].get("pause")) == "post-damage" and board._win_bar.visible and absf(board._win_bar.frac - 0.6) < 0.2, "horloge : apres 0,6 s reelles la barre doit etre a ~60 %% (frac %.2f, pause %s)" % [board._win_bar.frac, str(G["adventure"].get("pause"))])
		if str(G["adventure"].get("pause")) != "post-damage":
			break
	_check(str(G["adventure"].get("pause")) == "pre-exit" and n >= 4 and n <= 7, "horloge : la fenetre de 1,5 s doit finir en 4-7 images lentes de 0,3 s (%d images, pause %s)" % [n, str(G["adventure"].get("pause"))])
	_cov("window_clock")

## I-05 : un clic (deplacement, appui, relachement) sur une salle de la main ne fait rien (ni ciblage ni pose) ; le geste complet appui / glisser /
## relachement la pose sur l'emplacement libre, meme si un rafraichissement (coup de l'IA) tombe entre l'appui et le relachement (la carte appuyee
## etait alors detruite et le geste perdu).
func _check_single_click() -> void:
	_tag = "[single-click]"
	for variant in ["plain", "refresh-mid-drag"]:
		await _new_game()
		var me: Dictionary = gm.G["players"][0]
		var hand: Array = me["hand"]
		var idx := -1
		for i in hand.size():
			if bool((hand[i] as Dictionary).get("isRoom", false)) and not bool((hand[i] as Dictionary).get("advanced", false)):
				idx = i
				break
		if not _check(idx >= 0, "geste simple : aucune salle en main"):
			return
		for k in 2: # deux salles de meme type en donjon : la salle de la main peut aller sur l'une, l'autre ou l'emplacement libre
			var host: Dictionary = (hand[idx] as Dictionary).duplicate(true)
			host["faceDown"] = false
			(me["dungeon"] as Array).push_front([host])
		board.refresh()
		await get_tree().process_frame
		await get_tree().process_frame
		var n_targets := _n_build_targets(0, idx)
		if not _check(n_targets >= 3, "geste simple (%s) : %d emplacements seulement" % [variant, n_targets]):
			return
		var dsize: int = (me["dungeon"] as Array).size()
		var pos: Vector2 = (_hand_cards()[idx] as CardUI).get_global_rect().get_center()
		await _mouse(pos, false, true) # survol
		await _mouse(pos, true, false)
		await _mouse(pos, false, false)
		await get_tree().process_frame
		_check(board._tgt.is_empty() and board._popup_kind == "" and (me["dungeon"] as Array).size() == dsize and (me["hand"] as Array).size() == hand.size(), "geste simple (%s) : un clic sur la salle de la main a agi" % variant)
		var to := _room_drop_pos(idx)
		if not _check(to.x >= 0.0, "geste simple (%s) : aucun emplacement libre pour la salle" % variant):
			return
		pos = (_hand_cards()[idx] as CardUI).get_global_rect().get_center()
		await _mouse(pos, false, true)
		await _mouse(pos, true, false)
		for k in range(1, 7):
			await _mouse(pos.lerp(to, float(k) / 6.0), false, true, MOUSE_BUTTON_MASK_LEFT)
			if variant == "refresh-mid-drag" and k == 3:
				board.refresh() # l'IA a joue entre l'appui et le relachement
				await get_tree().process_frame
		await _mouse(to, false, false)
		await get_tree().process_frame
		_check((me["dungeon"] as Array).size() == dsize + 1, "geste simple (%s) : le glisser sur l'emplacement libre n'a pas construit (donjon %d -> %d)" % [variant, dsize, (me["dungeon"] as Array).size()])
		_cov("single_click_" + variant)

## U-A01 / X-P33 : largeur utile de l'APK = clamp(ratio x 1080, 1440, 1920) (ViewportManagerExtensions, EdgeAlignmentComponent) ; la maquette 1920 est recentree, les elements
## colles aux bords suivent les bords de la fenetre ; un 4:3 reste jouable (vrais evenements souris decales par Vp.to_view).
func _check_viewport() -> void:
	_tag = "[viewport]"
	var win := get_window()
	# 1) regle de largeur (ratio de fenetre -> largeur utile) : 4:3, 16:10, 16:9, 21:9, portrait
	for c in [[4.0 / 3.0, 1440.0], [1600.0 / 1000.0, 1728.0], [1920.0 / 1080.0, 1920.0], [2560.0 / 1080.0, 1920.0], [1440.0 / 1080.0, 1440.0], [0.5, 1440.0], [1366.0 / 768.0, 1920.0]]:
		_check(is_equal_approx(Vp.width_for(float(c[0])), float(c[1])), "largeur utile : ratio %.3f -> %.1f au lieu de %.1f" % [float(c[0]), Vp.width_for(float(c[0])), float(c[1])])
	# 1a) BackEase de l'APK (M17 / B24) : bornes exactes, depassement maximal ~1,177 pour l'amplitude 0,6 en sortie (TRANS_BACK de Godot : ~1,10)
	_check(is_equal_approx(UiKit.back_ease(0.0, 0.6, true), 0.0) and is_equal_approx(UiKit.back_ease(1.0, 0.6, true), 1.0) and is_equal_approx(UiKit.back_ease(0.5, 0.5, false), 0.125 - 0.25), "BackEase : bornes / milieu faux")
	var bmax := 0.0
	for k in 101:
		bmax = maxf(bmax, UiKit.back_ease(k / 100.0, 0.6, true))
	_check(bmax > 1.15 and bmax < 1.2, "BackEase 0,6 : depassement %.3f hors de 1,15..1,2" % bmax)

	# 1b) un ecran plus large que la fenetre utile doit etre mis en bandes noires, pas etire (« keep_aspect » n'existe pas : la valeur valide est « keep »)
	_check(win.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP, "stretch/aspect : %d au lieu de KEEP (project.godot : « keep »)" % win.content_scale_aspect)
	# 2) aides de bord a 1920 / 1728 / 1440 : [largeur, centre, gauche, droite, decalage gauche, decalage droit, decalage droit + terme proportionnel de 300]
	for c in [[1920.0, 0.0, 0.0, 1920.0, 0.0, 0.0, 0.0], [1728.0, -96.0, 96.0, 1824.0, 96.0, -96.0, -96.0 + 300.0 * 192.0 / 1440.0], [1440.0, -240.0, 240.0, 1680.0, 240.0, -240.0, -240.0 + 100.0]]:
		Vp.set_width(float(c[0]))
		_check(win.content_scale_size == Vector2i(int(c[0]), 1080), "content_scale_size %s au lieu de %dx1080" % [win.content_scale_size, int(c[0])])
		_check(is_equal_approx(Vp.centre_offset(), float(c[1])) and is_equal_approx(Vp.left_edge(), float(c[2])) and is_equal_approx(Vp.right_edge(), float(c[3])), "bords a %d : centre %.1f / gauche %.1f / droite %.1f" % [int(c[0]), Vp.centre_offset(), Vp.left_edge(), Vp.right_edge()])
		_check(is_equal_approx(Vp.limited_left_edge(), float(c[2])) and is_equal_approx(Vp.limited_right_edge(), float(c[3])), "bords limites a %d" % int(c[0]))
		_check(is_equal_approx(Vp.shift_left(), float(c[4])) and is_equal_approx(Vp.shift_right(), float(c[5])) and is_equal_approx(Vp.shift_right(300.0), float(c[6])), "decalages a %d : gauche %.1f / droite %.1f / droite+300 %.2f" % [int(c[0]), Vp.shift_left(), Vp.shift_right(), Vp.shift_right(300.0)])
		_check(is_equal_approx(Vp.to_canvas(Vp.to_view(Vector2(500, 300))).x, 500.0), "to_view / to_canvas ne sont pas inverses a %d" % int(c[0]))
	Vp.set_width(1920.0)
	_check(win.content_scale_size == Vector2i(1920, 1080), "retour a 1920 : content_scale_size %s" % win.content_scale_size)
	# 3) plateau a 1920 : aucun decalage ; puis fenetre 4:3 (1440) : les colonnes / le boss suivent les bords, le reste reste centre
	await _new_game()
	var edge_nodes: Array = Vp._edges.filter(func(n): return is_instance_valid(n) and board.is_ancestor_of(n))
	_check(edge_nodes.size() >= 20, "plateau : %d elements colles aux bords (20 attendus au moins)" % edge_nodes.size())
	var base_x := {}
	for n in edge_nodes:
		base_x[n] = (n as Control).position.x
		_check(is_equal_approx((n as Control).position.x, Vp.base_x(n)), "1920 : %s decale de %.2f" % [(n as Control).name, (n as Control).position.x - Vp.base_x(n)])
	var plat: Control = board._lane[1]["platform"]
	var gear: Control = board.top_menu_btn
	var plat_x := plat.get_global_rect().position.x
	Vp.set_width(1440.0) # fenetre 4:3
	await get_tree().process_frame
	await get_tree().process_frame
	_check(is_equal_approx(get_viewport().canvas_transform.origin.x, -240.0), "canvas_transform x %.1f au lieu de -240" % get_viewport().canvas_transform.origin.x)
	_check(is_equal_approx(board._town_header.get_global_rect().position.x, Vp.left_edge()), "4:3 : la colonne de gauche n'est pas au bord gauche (%.1f)" % board._town_header.get_global_rect().position.x)
	_check(gear.get_global_rect().end.x <= Vp.right_edge() + 0.5 and gear.get_global_rect().position.x >= Vp.left_edge(), "4:3 : l'engrenage sort de la fenetre %s" % gear.get_global_rect())
	_check(is_equal_approx(plat.get_global_rect().position.x, plat_x + Vp.shift_right(300.0)), "4:3 : l'estrade du boss n'a pas suivi le bord droit + 300 (%.1f)" % plat.get_global_rect().position.x)
	_check(plat.get_global_rect().end.x <= Vp.right_edge() + 0.5, "4:3 : l'estrade du boss sort de la fenetre")
	_check(board.discard_btn.get_global_rect().position.x >= Vp.left_edge() - 0.5, "4:3 : la defausse sort de la fenetre")
	# un vrai clic sur une carte doit passer a 4:3 : le relachement (_input) et l'appui (_gui_input) sont compares dans le meme repere
	var clicked := [false]
	var hc: CardUI = _hand_cards()[0]
	var on_click := func(_d): clicked[0] = true
	hc.card_clicked.connect(on_click)
	var hr := hc.get_global_rect()
	await _click_at(Vector2(hr.position.x + 25.0, hr.get_center().y))
	_check(clicked[0], "4:3 : un clic sur une carte de la main n'est pas reconnu")
	if is_instance_valid(hc) and hc.card_clicked.is_connected(on_click):
		hc.card_clicked.disconnect(on_click)
	var win_rect := Rect2(Vp.left_edge(), 0.0, Vp.width, 1080.0)
	for c in _hand_cards(): # largeur seulement : le bas des cartes de la main depasse l'ecran (APK)
		var cr := (c as Control).get_global_rect()
		_check(cr.position.x >= win_rect.position.x - 0.5 and cr.end.x <= win_rect.end.x + 0.5, "4:3 : une carte de la main sort de la fenetre %s" % cr)
	for sl in board._dungeon_slots:
		if (sl as Control).visible:
			_check(win_rect.encloses((sl as Control).get_global_rect()), "4:3 : un emplacement sort de la fenetre %s" % (sl as Control).get_global_rect())
	# BubbleEntity / CountDownEntity : collees au bord droit (marge de l'APK : 1458 / 1150 + shift_right) et dans la fenetre
	var bub: Control = board._playing_bubble(1, 0)
	var cdn: Control = preload("res://godot/scripts/CountDown.gd").new(null)
	board.add_child(cdn)
	await get_tree().process_frame
	_check(is_equal_approx(bub.position.x, 1458.0 + Vp.shift_right()) and bub.get_global_rect().end.x - 20.0 <= Vp.right_edge() + 0.5, "4:3 : la bulle IS PLAYING ne suit pas le bord droit (%s)" % bub.get_global_rect())
	_check(is_equal_approx(cdn.position.x, 1150.0 + Vp.shift_right()), "4:3 : le compte a rebours ne suit pas le bord droit (%.1f)" % cdn.position.x)
	bub.queue_free()
	cdn.queue_free()
	# jouable : un clic ne fait rien, un vrai glisser (evenements fenetre decales) pose la salle sur l'emplacement libre
	var me: Dictionary = gm.G["players"][0]
	var hand: Array = me["hand"]
	var idx := -1
	for i in hand.size():
		if bool((hand[i] as Dictionary).get("isRoom", false)) and not bool((hand[i] as Dictionary).get("advanced", false)) and gm.can_build_room_at(0, i, (me["dungeon"] as Array).size()):
			idx = i
			break
	if _check(idx >= 0, "4:3 : aucune salle posable en main"):
		var to := _room_drop_pos(idx)
		var dsize: int = (me["dungeon"] as Array).size()
		var pos: Vector2 = (_hand_cards()[idx] as CardUI).get_global_rect().get_center()
		await _mouse(pos, false, true)
		await _mouse(pos, true, false)
		await _mouse(pos, false, false)
		_check((me["dungeon"] as Array).size() == dsize and board._popup_kind == "", "4:3 : un clic sur la salle de la main a agi")
		pos = (_hand_cards()[idx] as CardUI).get_global_rect().get_center()
		await _drag(pos, to)
		await get_tree().process_frame
		_check((me["dungeon"] as Array).size() == dsize + 1, "4:3 : le glisser sur l'emplacement libre n'a pas construit (donjon %d -> %d)" % [dsize, (me["dungeon"] as Array).size()])
		await _drain()
		if board.btn_pass.is_visible_in_tree(): # un clic fenetre sur DONE passe par le vrai routage souris decale
			var ph0 := str(gm.G.get("phase"))
			var done0: int = int((gm.G["players"][0] as Dictionary).get("buildsThisTurn", 0))
			await _click_at(board.btn_pass.get_global_rect().get_center())
			await get_tree().process_frame
			_check(str(gm.G.get("phase")) != ph0 or int((gm.G["players"][0] as Dictionary).get("buildsThisTurn", 0)) != done0 or board._popup_kind != "" or not board.btn_pass.is_visible_in_tree(), "4:3 : le clic sur DONE n'est pas arrive")
	# retour a 1920 : les elements redeviennent a leur place d'origine
	Vp.set_width(1920.0)
	await get_tree().process_frame
	for n in edge_nodes:
		if is_instance_valid(n):
			_check(is_equal_approx((n as Control).position.x, float(base_x[n])), "retour a 1920 : %s a %.2f au lieu de %.2f" % [(n as Control).name, (n as Control).position.x, float(base_x[n])])
	_check(win.content_scale_size == Vector2i(1920, 1080) and is_zero_approx(get_viewport().canvas_transform.origin.x), "retour a 1920 : fenetre / canvas_transform")
	_cov("viewport")

## Choix du boss : l'IA ne prend jamais le boss tire pour le joueur (elle attend que l'humain ait le sien), puis tire au hasard parmi le reste.
func _check_boss_race() -> void:
	_tag = "[boss-race]"
	await _teardown()
	CardDB._rng.seed = 99
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = 99 # Match._ready l'a randomise : le tirage du boss doit etre reproductible
	gm.start_new_game(2, 1, ["base"])
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = false # rotation reelle ; board._process tourne (l'IA joue)
	Engine.time_scale = ANIM_TIME_SCALE
	board.setup(gm, func(): quit_calls += 1)
	var ai_mv = AI.pick_move(gm, 1)
	if not _check(ai_mv != null and str(ai_mv["type"]) == "pickBoss", "course : l'IA ne propose pas de pickBoss"):
		return
	var want: String = board._boss_pick_id
	var t := 0.0
	while not board._boss_ready and t < 12.0:
		await _wait(0.1)
		t += 0.1
		_check(gm.G["players"][1].get("boss") == null, "course : l'IA a pris un boss avant le joueur")
	_check(board._boss_ready and gm.G["players"][1].get("boss") == null, "course : l'IA n'attend pas le joueur apres l'arret")
	board._confirm_btn.pressed.emit()
	await _wait(1.0) # l'IA joue a 0,5 s
	var me_boss = gm.G["players"][0].get("boss")
	var foe_boss = gm.G["players"][1].get("boss")
	_check(me_boss != null and str((me_boss as Dictionary).get("id", "")) == want, "course : le boss tire n'est pas revenu au joueur")
	_check(foe_boss != null and str((foe_boss as Dictionary).get("id", "")) != want, "course : l'IA a pris le meme boss que le joueur")
	_cov("boss_race")

## Choix sur le plateau (Centipede Tunnel : echange de 2 salles, y compris chez l'adversaire) : une fois resolu, plus aucune zone doree ni voile,
## et la barre de temps n'est plus figee. Les entrees portent leur coup (mv) : _target_sync ferme le ciblage quand il n'est plus legal.
func _check_choice_target() -> void:
	_tag = "[choice-target]"
	await _new_game()
	board.set_process(false)
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var cent: Dictionary = {}
	for r in CardDB.rooms:
		if str((r as Dictionary).get("id", "")) == "BMA033":
			cent = (r as Dictionary).duplicate(true)
	if not _check(not cent.is_empty(), "choix plateau : BMA033 introuvable"):
		return
	cent["isRoom"] = true
	(me["hand"] as Array).append(cent)
	board.refresh()
	if not _check(gm.build_room_at(0, (me["hand"] as Array).size() - 1, (me["dungeon"] as Array).size()), "choix plateau : Centipede Tunnel non construit"):
		return
	gm.apply_move(0, {"type": "passBuild", "args": []})
	board.refresh()
	await get_tree().process_frame
	for _k in 12: # fenetre de sorts : l'IA y joue (capacite de salle) et resout son propre choix avant la revelation de Centipede Tunnel
		var apc: Dictionary = G.get("pendingChoice", {})
		if (apc.is_empty() and not G.has("buildWindow")) or int(apc.get("playerId", -1)) == 0:
			break
		board._process(0.6)
	var pc: Dictionary = G.get("pendingChoice", {})
	if not _check(str(pc.get("type", "")) == "swap-rooms" and int(pc.get("playerId", -1)) == 0 and board._tgt.has("choice") and board._tgt_spots.size() > 0, "choix plateau : pas de ciblage des salles a echanger (%s)" % str(pc.get("type"))):
		return
	var foe_rooms := 0
	for s in board._tgt_spots:
		var e: Dictionary = (board._tgt["entries"] as Array)[int((s["ids"] as Array)[0])]
		if int((e.get("spot", {}) as Dictionary).get("pid", 0)) != 0:
			foe_rooms += 1
	_check(foe_rooms > 0, "choix plateau : aucune salle adverse proposee")
	# resolu hors de l'UI (autre siege, moteur) : au rafraichissement suivant le ciblage disparait
	var mv: Dictionary = (gm.legal_moves(0).filter(func(m): return m["type"] == "resolveChoice")[0] as Dictionary).duplicate(true)
	gm.apply_move(0, mv)
	board.refresh()
	await get_tree().process_frame
	var pc2: Dictionary = G.get("pendingChoice", {})
	_check(board._tgt.is_empty() or (not pc2.is_empty() and int(pc2.get("playerId", -1)) == 0), "choix plateau : ciblage encore ouvert apres la resolution")
	if board._tgt.is_empty():
		_check(board._tgt_layer == null and board._tgt_spots.is_empty(), "choix plateau : zones dorees / voile restes apres la resolution")
		_check(not board._win_paused(), "choix plateau : la barre de temps reste figee apres la resolution")
	_cov("choice_target_cleared")

## Lot L4 : titre = description de la source (P-A37), selecteur a N cartes (P-C13), Hellcow (P-C31), survol de la main (P-C12), fermeture au relachement (P-C45),
## cadre partage (X-P01), ordre de rafraichissement (P-A09).
func _check_l4_board() -> void:
	_tag = "[l4]"
	await _new_game()
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	# --- P-A37 : le moteur publie sourceId / pickCount ; le titre du choix est la description de la carte source
	var src: Dictionary = {}
	for r in CardDB.rooms:
		if str((r as Dictionary).get("description", "")) != "" and CardDB.rooms.filter(func(x): return str((x as Dictionary).get("name", "")) == str((r as Dictionary).get("name", ""))).size() == 1:
			src = r
			break
	G["pendingChoice"] = {"type": "ui-test", "playerId": 0, "message": "%s: choose" % str(src.get("name", "")), "optional": true, "options": [{"card": CardDB.rooms[0]}, {"card": CardDB.rooms[1]}]}
	gm._stamp_choices()
	var pc: Dictionary = G["pendingChoice"]
	_check(str(pc.get("sourceId", "")) == str(src.get("id", "")) and not pc.has("pickCount"), "sourceId : %s au lieu de %s" % [str(pc.get("sourceId", "")), str(src.get("id", ""))])
	board.refresh()
	await get_tree().process_frame
	var want := str(src.get("description", "")).strip_edges().to_upper()
	var got := " ".join((_texts_of(board._popup) as Array).map(func(t): return str(t).replace("\n", " ")))
	_check(want != "" and got.find(want) >= 0, "titre du choix : « %s » absent des textes du selecteur (%s)" % [want.left(40), got.left(80)])
	G["pendingChoice"] = {"type": "dracolich-discard", "playerId": 0, "options": [{"handIndices": [0, 1]}, {"handIndices": [0, 2]}, {"handIndices": [1, 2]}]}
	gm._stamp_choices()
	_check(int(G["pendingChoice"].get("pickCount", 1)) == 2, "pickCount : Dracolich Lair doit publier 2")
	G["pendingChoice"] = {}
	board._popup_close()
	# --- P-C13 : N cartes designees dans UNE fenetre (Xyzax : 2 cartes de la defausse), le moteur recoit les 2 designations
	var disc: Array = []
	for i in 3:
		disc.append((CardDB.rooms[i] as Dictionary).duplicate(true))
	(G["decks"] as Dictionary)["roomDiscard"] = disc
	G["pendingChoice"] = {"type": "recover-card", "playerId": 0, "bossName": "Xyzax", "message": "Xyzax: choose a card from the discard (2 remaining)", "remaining": 2, "options": RoomAbilities.discard_card_options(G, "any")}
	gm._stamp_choices()
	_check(int(G["pendingChoice"].get("pickCount", 1)) == 2 and str(G["pendingChoice"].get("sourceId", "")) != "", "pickCount / sourceId de Xyzax absents")
	var h0: int = (me["hand"] as Array).size()
	board.refresh()
	await get_tree().process_frame
	var btn: Button = board._popup.get_node_or_null("CardsContinue") if board._popup != null else null
	var cards: Array = board._popup.get_children().filter(func(c): return c is CardUI) if btn != null else []
	if _check(btn != null and cards.size() == 3, "selecteur a 2 cartes : %d cartes au carrousel" % cards.size()):
		(cards[0] as CardUI).card_clicked.emit(null)
		_check(not btn.visible, "selecteur a 2 cartes : CONTINUE apres une seule carte")
		(cards[1] as CardUI).card_clicked.emit(null)
		_check(btn.visible and btn.text == "CONTINUE" and _glow(cards[0]) and _glow(cards[1]), "selecteur a 2 cartes : deux cartes choisies sans CONTINUE ni halo")
		(cards[2] as CardUI).card_clicked.emit(null) # une 3e remplace la plus ancienne (CardSelectorComponent.cs:128-134)
		_check(not _glow(cards[0]) and _glow(cards[1]) and _glow(cards[2]), "selecteur a 2 cartes : la plus ancienne n'est pas remplacee")
		btn.pressed.emit()
		for _f in 8:
			await get_tree().process_frame
		_check((me["hand"] as Array).size() == h0 + 2 and (G["decks"]["roomDiscard"] as Array).size() == 1 and board._multi.is_empty(), "selecteur a 2 cartes : main %d -> %d, defausse %d (2 cartes attendues)" % [h0, (me["hand"] as Array).size(), (G["decks"]["roomDiscard"] as Array).size()])
		_check((G.get("pendingChoice", {}) as Dictionary).is_empty() and board._popup_kind == "", "selecteur a 2 cartes : la fenetre reste ouverte")
		_cov("cards_multi_e2e")
	# --- P-C31 : Hellcow, deux cartes touchees s'echangent, CONTINUE valide l'ordre
	G["pendingChoice"] = {"type": "rearrange-dungeon", "step": "order", "picked": [], "playerId": 0, "bossName": "Hellcow", "message": "Hellcow: rearrange",
		"options": [{"roomIndex": 0, "card": CardDB.rooms[0]}, {"roomIndex": 1, "card": CardDB.rooms[1]}, {"roomIndex": 2, "card": CardDB.rooms[2]}]}
	board.refresh()
	await get_tree().process_frame
	btn = board._popup.get_node_or_null("CardsContinue") if board._popup != null else null
	cards = board._popup.get_children().filter(func(c): return c is CardUI) if btn != null else []
	if _check(btn != null and cards.size() == 3 and btn.visible and btn.text == "CONTINUE", "Hellcow : selecteur de reordonnement absent (CONTINUE toujours present)"):
		var x0: float = (cards[0] as Control).position.x
		var x2: float = (cards[2] as Control).position.x
		(cards[0] as CardUI).card_clicked.emit(null)
		(cards[2] as CardUI).card_clicked.emit(null)
		await _wait(0.8)
		_check(absf((cards[0] as Control).position.x - x2) < 1.0 and absf((cards[2] as Control).position.x - x0) < 1.0, "Hellcow : les deux cartes ne se sont pas echangees")
		_check(not _glow(cards[0]) and not _glow(cards[2]), "Hellcow : la selection doit etre videe apres l'echange")
		_cov("rearrange_swap")
	var items := [{"ri": 0}, {"ri": 1}, {"ri": 2}]
	_check(board._rearrange_picks([0, 1, 2], items) == [2, 1, 0] and board._rearrange_picks([2, 1, 0], items) == [0, 1, 2], "Hellcow : ordre -> designations du moteur (fond d'abord)")
	G["pendingChoice"] = {}
	board._popup_close()
	# --- P-C45 : TouchOutBehavior, le doigt LEVE hors de la zone ferme ; un appui dehors ramene dedans ne ferme pas
	var t := UiKit.TouchOut.new()
	var inside := func(p: Vector2): return Rect2(100, 100, 100, 100).has_point(p)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.global_position = Vector2(150, 150)
	_check(not t.feed(ev, inside), "TouchOut : un appui ne doit pas fermer")
	var mv := InputEventMouseMotion.new()
	mv.button_mask = MOUSE_BUTTON_MASK_LEFT
	mv.global_position = Vector2(500, 500)
	t.feed(mv, inside)
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT
	rel.pressed = false
	rel.global_position = Vector2(500, 500)
	_check(t.feed(rel, inside), "TouchOut : relachement hors zone = fermeture")
	ev.global_position = Vector2(500, 500)
	t.feed(ev, inside)
	mv.global_position = Vector2(150, 150)
	t.feed(mv, inside)
	rel.global_position = Vector2(150, 150)
	_check(not t.feed(rel, inside), "TouchOut : un appui dehors ramene dedans avant le relachement ne ferme pas")
	# selecteur de cartes annulable : appui puis relachement hors de la bande = SKIP
	G["pendingChoice"] = {"type": "ui-test", "playerId": 0, "message": "Pick", "optional": true, "options": [{"card": CardDB.rooms[0]}, {"card": CardDB.rooms[1]}]}
	board.refresh()
	await get_tree().process_frame
	if _check(board._popup_kind == "choice" and board._popup != null, "relachement hors bande : pas de selecteur"):
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = Vector2(960, 1040)
		press.global_position = press.position
		board._popup.gui_input.emit(press)
		_check(not (G.get("pendingChoice", {}) as Dictionary).is_empty(), "relachement hors bande : l'APPUI ne doit pas fermer")
		var up := press.duplicate() as InputEventMouseButton
		up.pressed = false
		board._popup.gui_input.emit(up)
		await get_tree().process_frame
		_check((G.get("pendingChoice", {}) as Dictionary).is_empty(), "relachement hors bande : le selecteur annulable doit se fermer (SKIP)")
		_cov("release_outside")
	# --- P-C12 : la carte survolee grossit (x 1,2 / 0,5) et la main s'ecarte
	await _new_game()
	board.skip_animations = false
	board.refresh()
	var hc := _hand_cards()
	var n := hc.size()
	if _check(n >= 5, "survol : main trop courte (%d)" % n):
		var rest_x: Array = hc.map(func(c): return (c as Control).position.x)
		var rest_s: float = (hc[2] as Control).scale.x
		(hc[2] as CardUI).set_hovered(true) # CardHoverBehavior (le curseur reel n'existe pas en headless : _tick_hand_hover lit get_global_mouse_position)
		await _wait(1.0)
		_check(absf((hc[2] as Control).scale.x - rest_s * 2.4) < 0.02, "survol : echelle %.3f au lieu de %.3f (x 1,2 / 0,5)" % [(hc[2] as Control).scale.x, rest_s * 2.4])
		var t1: Array = board._fan_target(1, n, 2)
		var t3: Array = board._fan_target(3, n, 2)
		var t2: Array = board._fan_target(2, n, 2)
		_check(float(t2[0].y) + board._fan_sz.y / 2.0 == board.HAND_CY + board.HAND_SEL_Y and float(t1[1]) == 0.0 and float(t3[1]) == 0.0, "survol : la carte choisie monte a HAND_SEL_Y et ses voisines se redressent")
		_check((hc[1] as Control).position.x < float(rest_x[1]) and (hc[3] as Control).position.x > float(rest_x[3]), "survol : les voisines ne s'ecartent pas")
		(hc[2] as CardUI).set_hovered(false)
		await _wait(1.0)
		_check(absf((hc[2] as Control).scale.x - rest_s) < 0.02 and absf((hc[1] as Control).position.x - float(rest_x[1])) < 1.0, "survol : la main ne se remet pas en place")
		_cov("hover_fan")
	# --- X-P01 : un seul cadre partage, fondu de 0,3 s
	var b0 := CardBorder.attach(self, Vector2.ZERO, Vector2(350, 488), 350.0)
	b0.set_style(CardBorder.Style.YELLOW_GLOW, true)
	await _wait(0.15)
	_check(b0.modulate.a > 0.2 and b0.modulate.a < 0.8, "cadre : fondu entrant en cours a 0,15 s (%.2f)" % b0.modulate.a)
	await _wait(0.4)
	_check(is_equal_approx(b0.modulate.a, 1.0), "cadre : fondu entrant termine (%.2f)" % b0.modulate.a)
	b0.set_style(CardBorder.Style.NONE, true)
	await _wait(0.5)
	_check(is_equal_approx(b0.modulate.a, 0.0), "cadre : fondu sortant termine (%.2f)" % b0.modulate.a)
	var bs := CardBorder.attach(self, Vector2.ZERO, Vector2(175, 244), 175.0)
	bs.set_style(CardBorder.Style.YELLOW, false)
	_check(bs.is_scaled() and bs.size.x > 0.0, "cadre : la carte de la main (0,5) prend la variante _scaled")
	b0.queue_free()
	bs.queue_free()
	_cov("card_border")
	# --- P-A09 : toute la chaine de rafraichissement (DoNextStepAndRefresh, GamePlayBaseScene.cs:838-879 : controles, panneau, main, panneau gauche) tient dans UN
	# appel synchrone : aucune image ne s'intercale, l'ordre des sous-etapes n'est donc pas observable (c'est le seul ecart avec les taches chainees de l'APK).
	await _new_game()
	var coins0: String = board.sidebar_boss_label.text
	var p0: Dictionary = gm.G["players"][0]
	(p0["hand"] as Array).pop_back()
	var frames0 := Engine.get_process_frames()
	board.refresh()
	_check(Engine.get_process_frames() == frames0 and _hand_cards().size() == (p0["hand"] as Array).size() and board.sidebar_boss_label.text == coins0, "rafraichissement : doit etre synchrone (main %d / %d)" % [_hand_cards().size(), (p0["hand"] as Array).size()])
	_cov("refresh_sync")

## --only=extras : toutes les verifications supplementaires sans les parties aleatoires (isole une regression de l'enchainement).
func _check_extras() -> void:
	await _extra_checks()

func _extra_checks() -> void:
	await _check_stacks()
	await _check_boss_flip()
	await _check_boss_carousel()
	await _check_boss_race()
	await _check_main_flow()
	await _check_hand_room()
	await _check_wiki_ui()
	await _check_windows()
	await _check_stack_hold()
	await _check_stack_counter()
	await _check_stack_two_ai()
	await _check_stack_ai_after()
	await _check_hand_pause()
	await _check_spell_drop_parity()
	await _check_room_fade()
	await _check_boss_glow()
	await _check_town_slide()
	await _check_bait_hidden()
	await _check_bait_order()
	await _check_bait_4p()
	await _check_done_to_bait()
	await _check_freed_targets()
	await _check_pawn_scale()
	await _check_ai_entry_window()
	await _check_ai_window_after_death()
	await _check_ai_window_post_damage()
	await _check_gameover_delay()
	await _check_hero_crossing_fades()
	await _check_flip_over_old()
	await _check_ai_refresh()
	await _check_spell_choice_then_bar()
	await _check_freeze_stack_timing()
	await _check_gameover_hidden()
	await _check_hidden_hurt()
	await _check_late_fades()
	await _check_speeds()
	await _check_window_clock()
	await _check_single_click()
	await _check_viewport()
	await _check_choice_target()
	await _check_drag_and_zoom()
	await _check_zoom_gestures()
	await _check_stack_drag()
	await _check_count_carousel()
	await _check_pass_fast()
	await _check_side_panels()
	await _check_done_and_warning()
	await _check_review_fixes()
	await _check_turn_order()
	await _check_pending_slide()
	await _check_bait_empty()
	await _check_apk_gaps()
	await _check_gallery()
	await _check_menu_flow()
	await _check_shipped_menus()
	await _check_credits()
	await _check_online_menus()
	await _check_l6_l7()
	await _check_public_lobby()
	await _check_disc_after_sleep()
	await _check_online_game()
	await _check_gameover_banner()
	await _check_apk_particles()
	await _check_apk_anims()
	await _check_l4_board()
	await _check_tutorial()
	await _check_tut_levelup()
	await _check_tut_decks()
	await _check_effects()
	await _check_notice_ai_duration()
	await _check_crossing_ui()
	await _check_audio()
	_tag = "[base]"
	await _new_game()
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	board.refresh()
	# LEVEL UP : zoom du boss au-dessus du bouton ; il survit a un refresh (l'IA joue, state_changed) et part au clic suivant
	board.levelup_btn.button_down.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	board.refresh()
	await get_tree().process_frame
	if _check(board._zoom != null and is_instance_valid(board._zoom), "LEVEL UP : pas de zoom du boss (ou efface par un refresh)"):
		_check(Rect2(0, 0, 1920, 1082).encloses(Rect2(board._zoom.position, board._zoom.size)), "LEVEL UP : zoom hors ecran %s" % Rect2(board._zoom.position, board._zoom.size)) # bas a 1082 : B37, la carte de l'APK est 2 px plus bas que 1080 (image_diff levelup_button_tap)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		board._input(click)
		_check(board._zoom == null, "LEVEL UP : le zoom reste apres un clic")
	# Main : cartes 175x244 en eventail (CardPositionComponent de l'APK) a 1920x1080
	var cards := _hand_cards()
	if _check(not cards.is_empty(), "main vide a l'ecran"):
		_check((cards[0] as Control).size.is_equal_approx(Vector2(175, 244)), "carte de main %s != 175x244" % (cards[0] as Control).size)
		_check_fan(cards)
	_check(board.extra_bar.get_child_count() == 0 or not board.extra_bar.visible, "bouton non-APK visible en partie de base")
	# 1) Sort sans cible : se joue en le glissant au-dessus de la main (aucun bouton « Sort : ... » ; un clic ne fait rien, I-05)
	var idx := _take_spell("BMA050") # Motivation : phase de construction, sans cible
	_foe_rooms(G)
	board.refresh() # le griser de la carte suit l'etat (une salle adverse rend le sort jouable)
	if _check(idx >= 0, "BMA050 introuvable dans la pioche de sorts"):
		var n_before := (me["hand"] as Array).size()
		var legal := gm.legal_moves(0).filter(func(m): return m["type"] == "playSpell" and int(m["args"][0]) == idx)
		if _check(legal.size() == 1, "BMA050 : %d coups playSpell (1 attendu)" % legal.size()):
			(_hand_cards()[idx] as CardUI).card_clicked.emit(null)
			await get_tree().process_frame
			_check((me["hand"] as Array).size() == n_before and board._popup_kind == "" and board._tgt.is_empty(), "clic sur le sort : une carte de la main ne doit rien jouer")
			_check(_drag_card(idx, Vector2(960, 420)), "glisser du sort sans cible impossible")
			await get_tree().process_frame
			_check((me["hand"] as Array).size() == n_before - 1, "glisser du sort : la carte n'a pas ete jouee")
			_check(board._popup_kind == "", "popup inattendu pour un sort sans cible")
			await _drain()
	# 2) Sort a cible multiple : lache hors d'une cible il ne se joue pas (la carte revient), lache sur un heros il est joue
	var town: Array = G["town"]
	while town.size() < 2: # le tour 1 peut commencer avec la ville vide : on y met deux heros pour avoir plusieurs cibles
		town.append((CardDB.heroes[town.size()] as Dictionary).duplicate(true))
	idx = _take_spell("BMA051")
	if _check(idx >= 0, "BMA051 introuvable dans la pioche de sorts"):
		var n2 := (me["hand"] as Array).size()
		_check(_drag_card(idx, Vector2(960, 420)), "glisser du sort a cibles multiples impossible")
		await get_tree().process_frame
		_check((me["hand"] as Array).size() == n2 and board._tgt.is_empty(), "sort a cibles multiples lache hors cible : il ne doit pas etre joue")
		var sp_moves := gm.legal_moves(0).filter(func(m): return m["type"] == "playSpell" and int(m["args"][0]) == idx)
		_check(sp_moves.size() == town.size(), "BMA051 : %d cibles pour %d heros en ville" % [sp_moves.size(), town.size()])
		if not sp_moves.is_empty():
			_check(_drag_card(idx, _spell_drop_pos(sp_moves[0])), "glisser du sort sur sa cible impossible")
			await get_tree().process_frame
			_check((me["hand"] as Array).size() == n2 - 1, "sort lache sur sa cible : il doit etre joue")
		await _drain()
	# 3) Capacite de salle : halo + clic gauche sur la salle (aucun bouton « Capacite : ... »)
	if str(G.get("phase", "")) == "adventure" and not gm.apk_active_hero():
		_check(board._my_moves(0).all(func(m): return not (str(m["type"]) in BoardUI.NO_HERO_BLOCKED)), "aventure sans heros actif : l'interface humaine offre encore un sort / une capacite")
		G["apkSkippedHero"] = gm.active_player() # sans heros actif l'interface humaine n'offre aucune capacite (voir _check_apk_hero_gate) : on en suppose un
	var done := false
	for rid in Match.ACTIVATABLE_ROOMS:
		if not str(rid).begins_with("BMA") or done:
			continue
		var proto: Dictionary = {}
		for r in CardDB.rooms:
			if str((r as Dictionary).get("id", "")) == rid:
				proto = (r as Dictionary).duplicate(true)
				break
		if proto.is_empty():
			continue
		proto["faceDown"] = false
		proto.erase("usedThisTurn")
		(me["dungeon"] as Array).push_front([proto])
		board.refresh()
		var acts: Array = board._my_moves(0).filter(func(m): return m["type"] == "activateRoom" and int(m["args"][0]) == 0)
		if acts.is_empty():
			(me["dungeon"] as Array).pop_front()
			board.refresh()
			continue
		done = true
		var slot: DungeonSlot = null
		for sl in board._dungeon_slots:
			if (sl as DungeonSlot).slot_index == 0 and not (sl as DungeonSlot).current_stack.is_empty():
				slot = sl
		if _check(slot != null, "salle activable %s : aucun emplacement" % rid) and _check(slot.activatable, "salle activable %s : pas de halo" % rid):
			var log_n := (G.get("log", []) as Array).size()
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			slot._gui_input(ev)
			await get_tree().process_frame
			if _check(board._zoom != null and board._zoom.has_meta("ability"), "clic sur la salle %s : pas de zoom au 1er appui" % rid): # APK : 1er appui = zoom
				var tap := InputEventMouseButton.new()
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.pressed = true
				tap.position = board._zoom.get_global_transform() * (board._zoom.get_meta("ability")["rect"] as Rect2).get_center()
				board._input(tap) # 2e appui, sur la bordure de capacite
				await get_tree().process_frame
			var changed: bool = (G.get("log", []) as Array).size() != log_n or bool((proto).get("usedThisTurn", false)) or board._popup_kind != "" or not (G.get("pendingChoice", {}) as Dictionary).is_empty()
			_check(changed, "clic gauche sur la salle %s : capacite non declenchee" % rid)
			if board._popup_kind == "choice": # la capacite ouvre un choix : il s'affiche en popup centre, avec un bouton par option
				_check(not _buttons(board._popup).is_empty(), "choix en attente : popup sans bouton")
			await _drain()
	_check(done, "aucune salle activable trouvee pour le test de clic")
	board._popup_close()
	await _check_target_spots()
	# 4) Menu engrenage : ouvre une fenetre (ne quitte PAS), OK referme
	var q0 := quit_calls
	board._on_menu_pressed()
	_check(board._popup_kind == "menu" and quit_calls == q0, "engrenage : menu non ouvert ou sortie directe")
	board._close_menu()
	_check(board._popup_kind == "", "menu non referme")
	# 5) QUIT GAME : confirmation, NO revient au menu, YES quitte
	await _quit_transition()

func _check_quit_transition() -> void:
	await _new_game()
	board.set_process(false)
	await _quit_transition()

func _quit_transition() -> void:
	var q0 := quit_calls
	board._on_menu_pressed()
	await get_tree().process_frame
	var quit_btn: Button = null
	for b in _buttons(board._popup):
		if (b as Button).text == "QUIT GAME":
			quit_btn = b
	if _check(quit_btn != null, "bouton QUIT GAME absent"):
		quit_btn.pressed.emit()
		_check(board._popup_kind == "quit" and quit_calls == q0, "confirmation de sortie absente")
		for lane in board._lane:
			_check(not lane.slots.visible and not lane.entrance.visible and lane.bg.visible, "QUIT : couloir pendant le fondu")
		var cb: Array = board._popup.find_children("*", "TextureButton", true, false)
		(cb[0] as BaseButton).pressed.emit() # CANCEL
		await get_tree().process_frame
		_check(board._popup_kind == "menu" and quit_calls == q0, "NO : retour au menu attendu")
		for lane in board._lane:
			_check(lane.slots.visible and lane.entrance.visible, "CANCEL : couloir non restaure")
		var opening: Tween = board._open_quit_confirm()
		await opening.finished
		await get_tree().process_frame
		for lane in board._lane:
			_check(lane.slots.visible and lane.entrance.visible, "QUIT : couloir absent en fin de fondu")
		cb = board._popup.find_children("*", "TextureButton", true, false)
		(cb[1] as BaseButton).pressed.emit() # QUIT
		await get_tree().process_frame
		_check(quit_calls == q0 + 1, "YES : callback de sortie non appele")


# ---------------------------------------------------------------------------------------------------------------------
# Audio (lot 1.4) : rien ne s'entend en headless ; on verifie ce qu'AudioManager recoit (espion `rec`) contre la table de l'APK.
# Chaque ligne cite le C# (apk-original/decompiled/DBMGame) dont elle est tiree ; docs/reference/AUDIO_MATRIX.md detaille la matrice.
# ---------------------------------------------------------------------------------------------------------------------

## Attend la fin de l'animation de heros en cours (le temps de jeu est accelere : on compte les images, pas les secondes).
func _wait_anim() -> void:
	await get_tree().process_frame
	for i in 900:
		if not board._animating_hero:
			return
		await get_tree().process_frame

func _audio_since(m: int) -> Array:
	return AudioManager.rec.slice(m)

## X-M60 : le tutoriel melange ses paquets avec DbmRandom(2832) comme l'APK. Reference : tools/apk-oracle --seed 2832 --players 2 (DBMRandom d'origine), tete de file en premier,
## puis GameBoardExtensions.PrioritizeQueueCards (cartes imposees devant, le reste dans l'ordre).
func _check_tut_decks() -> void:
	_tag = "[tut_decks]"
	await _teardown()
	var D = load("res://godot/tests/tut_decks_data.gd")
	var m := GameManager.new()
	add_child(m)
	m.start_tutorial()
	var want_rooms := _prioritized(D.ROOMS, m.TUT_ROOMS)
	var want_spells := _prioritized(D.SPELLS, m.TUT_SPELLS)
	var want_heroes := _prioritized(D.HEROES, m.TUT_HEROES)
	var d: Dictionary = m.G["decks"]
	var got_rooms: Array = (d["rooms"] as Array).map(func(c): return str((c as Dictionary)["id"]))
	var got_spells: Array = (d["spells"] as Array).map(func(c): return str((c as Dictionary)["id"]))
	var got_heroes: Array = (d["heroes"] as Array).map(func(c): return str((c as Dictionary)["id"]))
	got_heroes.reverse()
	var got_epics: Array = (d["epics"] as Array).map(func(c): return str((c as Dictionary)["id"]))
	got_epics.reverse()
	got_heroes.append_array(got_epics) # file de l'APK : ordinaires puis epiques (orderby HeroType)
	got_rooms.reverse()
	got_spells.reverse()
	for k in [["salles", got_rooms, want_rooms], ["sorts", got_spells, want_spells], ["heros", got_heroes, want_heroes]]:
		var g: Array = k[1]
		var w: Array = k[2]
		var at := 0
		while at < mini(g.size(), w.size()) and g[at] == w[at]:
			at += 1
		_check(g == w, "tutoriel : pioche de %s differente de l'APK des le rang %d (%d / %d cartes) : %s au lieu de %s" % [k[0], at, g.size(), w.size(), str(g.slice(at, at + 3)), str(w.slice(at, at + 3))])
	m.queue_free()
	await get_tree().process_frame
	_cov("tut_decks")

## PrioritizeQueueCards (GameBoardExtensions.cs:207-218) : chaque numero impose, dans l'ordre, retire le premier exemplaire de la file et le met devant.
func _prioritized(order: Array, first: Array) -> Array:
	var rest := order.duplicate()
	var out: Array = []
	for id in first:
		out.append(id)
		rest.remove_at(rest.find(id))
	out.append_array(rest)
	return out

func _check_audio() -> void:
	_tag = "[audio]"
	if cfg["only"] == "audio":
		# La campagne passe déjà par le titre et la flèche Retour.
		var main = load("res://godot/scenes/Main.tscn").instantiate()
		add_child(main)
		await _wait(0.3)
		main.show_title()
		await get_tree().process_frame
		main.show_options()
		await get_tree().process_frame
		var back := main.get_node("Back") as BaseButton
		back.button_down.emit()
		back.pressed.emit()
		await _nav(main)
		main.queue_free()
		await get_tree().process_frame
	var am = AudioManager
	# 1. fichiers : les 42 SFX et les 2 musiques existent, et tout ce que la campagne a demande existe
	_check(am.SFX_NAMES.size() == 42, "audio : %d SFX listes (42 attendus, Audio.cs)" % am.SFX_NAMES.size())
	for n in am.SFX_NAMES:
		_check(ResourceLoader.exists(am.SFX_DIR + n + ".wav"), "audio : %s.wav absent" % n)
	for n in ["music_main", "music_dungeon_v3"]:
		_check(ResourceLoader.exists(am.MUSIC_DIR + n + ".mp3"), "audio : %s.mp3 absent" % n)
	for e in am.rec:
		var kv: PackedStringArray = str(e).split(":", true, 1)
		var dir: String = am.MUSIC_DIR if kv[0] == "music" else am.SFX_DIR
		var ext := ".mp3" if kv[0] == "music" else ".wav"
		_check(ResourceLoader.exists(dir + kv[1] + ext), "audio : demande inconnue « %s »" % e)
		if not _fails.is_empty():
			break
	for n in am.SFX_NAMES:
		_check(am._cache.has(am.SFX_DIR + n + ".wav") and am._cache[am.SFX_DIR + n + ".wav"] != null, "audio : %s non precharge (LoadingScene.cs:54-56)" % n)
	# 2. volumes et voix
	var target_db := -3.0103 if OS.has_feature("web") else 0.0
	for voice in am._voices:
		_check(absf(voice.volume_db - target_db) < 0.01 and voice.bus == &"SFX", "audio : gain des effets mono")
	_check(is_zero_approx(am._music.volume_db), "audio : gain du lecteur stereo")
	_check(is_equal_approx(am.music_volume, 1.0), "audio : volume musique %s (APK : 1.0, GameSettings.cs:36 / Game.cs:98)" % am.music_volume)
	_check(am._voices.size() == 10 and am.VOICES == 10, "audio : %d voix (10 attendues, AudioService.cs:97)" % am._voices.size())
	# 3. table salle -> son (CardAssetService.cs:328-360 + RoomCategory des donnees APK)
	var room_want := {"BMA010": "sfx_room_fall", "BMA027": "sfx_room_fall", "BMA012": "sfx_room_monster_med", "BMA009": "sfx_room_undead", "BMA011": "sfx_room_undead",
		"BMA028": "sfx_room_physical", "BMA013": "sfx_room_monster_lrg", "BMA037": "sfx_room_monster_lrg", "BMA023": "sfx_room_magic", "BMA029": "sfx_room_magic",
		"THK021": "sfx_room_physical", "": "sfx_room_physical", "RMB999": "sfx_room_physical"}
	for k in room_want:
		_check(am.room_sfx(k) == room_want[k], "audio : salle « %s » -> %s (attendu %s)" % [k, am.room_sfx(k), room_want[k]])
	var cat_total := 0
	am.room_category("")
	for id in am._room_cat:
		cat_total += 1 if int(am._room_cat[id]) > 0 else 0
	_check(cat_total == 31, "audio : %d salles categorisees (31 dans BaseDeck, lues dans data.json)" % cat_total)
	# A-02 : 10 sons simultanes au plus (boucles comprises), le NOUVEAU son est abandonne (SoundBank.cs:128-145)
	var m_cap: int = am.rec.size()
	for _i in 14:
		am.play_sfx("ui_card_slide_general")
	var playing := 0
	for v in am._voices:
		playing += 1 if (v as AudioStreamPlayer).playing else 0
	_check(playing <= 10 and am.rec.slice(m_cap).has("dropped:ui_card_slide_general"), "audio : au plus 10 voix, le nouveau son est abandonne (%d en lecture)" % playing)
	# 4. voix des boss (CardAssetService.cs:246-300, BossInfo.IsMale) : BMA001-005 masculins, BMA006-008 et KSA001-007 feminins dans les donnees APK
	for id in ["BMA001", "BMA002", "BMA003", "BMA004", "BMA005", "BMA006", "BMA007", "BMA008",
			"KSA001", "KSA002", "KSA003", "KSA004", "KSA005", "KSA006", "KSA007", "TNL001"]:
		var voice := "female" if id.begins_with("KSA") or id in ["BMA006", "BMA007", "BMA008"] else "male"
		for kind in ["intro", "hurt", "death", "victory"]:
			_check(am.boss_voice(id, kind) == "boss_%s_%s" % [voice, kind], "audio : voix de %s, %s" % [id, kind])
	# 5. baisse de la musique sous un sting (AudioService.cs:153-164, 209-225) : x0,5 puis retour lineaire en 2 s
	am._duck_left = 0.0
	am.play_sting("sting_levelup")
	_check(is_equal_approx(am.duck_gain(), 0.5), "audio : gain %s au debut du sting (0,5 attendu)" % am.duck_gain())
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.5)), "audio : le bus Music ne baisse pas de 6 dB")
	am._process(1.0)
	_check(is_equal_approx(am.duck_gain(), 0.75), "audio : gain %s apres 1 s (0,75 attendu)" % am.duck_gain())
	am._process(1.5)
	_check(is_equal_approx(am.duck_gain(), 1.0) and is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), 0.0), "audio : la musique ne revient pas a 1.0 apres 2 s")
	# 6. boucle a compteur (AudioService.cs:129-143, 166-176)
	am.play_loop("sfx_sparklecard")
	am.play_loop("sfx_sparklecard")
	_check(am.loop_count("sfx_sparklecard") == 2 and am._loops.size() == 1, "audio : deux demandes de boucle = une seule instance")
	am.stop_loop("sfx_sparklecard")
	_check(am.loop_count("sfx_sparklecard") == 1, "audio : la boucle doit continuer tant qu'un demandeur reste")
	am.stop_loop("sfx_sparklecard")
	_check(am.loop_count("sfx_sparklecard") == 0 and am._loops.is_empty(), "audio : la boucle ne s'arrete pas au dernier demandeur")
	# 7. evenements du plateau : un jeu neuf, chaque geste note ce que l'APK joue
	await _new_game()
	board.set_process(false)
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var m: int = am.rec.size()
	var saved_dungeon: Array = me.dungeon
	for room_id in room_want:
		# Chaque arrivée est indépendante du test de saturation à dix voix.
		for player in am._voices:
			player.stop()
		await get_tree().process_frame
		me.dungeon = [[{"id": room_id}]]
		m = am.rec.size()
		board._hero_arrive(0, 0)
		_check(_audio_since(m) == ["sfx:char_hero_move", "sfx:" + room_want[room_id]],
			"audio : arrivée dans %s, événements %s" % [room_id, _audio_since(m)])
	me.dungeon = saved_dungeon
	m = am.rec.size()
	board.levelup_btn.button_down.emit() # TopRightPanelEntity.cs:155 (pas de son propre) -> GamePlayBaseScene.cs:779,1272 : zoom = ui_card_slide_up, pas le sting
	await get_tree().process_frame
	var ev := _audio_since(m)
	_check(ev == ["sfx:ui_card_slide_up"], "LEVEL UP : %s (ui_card_slide_up seul attendu)" % str(ev))
	m = am.rec.size()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	board._input(click)
	ev = _audio_since(m)
	_check(ev == ["sfx:ui_card_slide_down"], "fermeture du zoom : %s (ui_card_slide_down attendu, GamePlayBaseScene.cs:1267)" % str(ev))
	# bulle « HAS PLAYED A » de l'adversaire (BubblesPlayerEmitter.cs:115)
	m = am.rec.size()
	board._notice_reset()
	board._show_notice("SPELL")
	_check(_audio_since(m) == ["sfx:sfx_activatecard"], "bulle adverse : %s (sfx_activatecard attendu)" % str(_audio_since(m)))
	# main : survol d'une carte puis de la suivante, puis sortie (CardPositionComponent.cs:73-100)
	for p in am._voices: # les sons precedents occupent encore les 10 voix : le nouveau serait abandonne (A-02)
		p.stop()
	m = am.rec.size()
	board._hand_last = -1
	board._hand_hover(2, true)
	board._hand_hover(2, false)
	board._hand_hover(3, true)
	await get_tree().process_frame
	board._hand_hover(1, true)
	board._hand_hover(1, false)
	await get_tree().process_frame
	ev = _audio_since(m)
	_check(ev == ["sfx:ui_shuffle_left", "sfx:ui_shuffle_left", "sfx:ui_shuffle_right", "sfx:ui_card_slide_general"], "survol de la main : %s" % str(ev))
	# M9 : carrousel central, meme regle que la main (CardPositionComponent.cs:79-98 via CarouselShowEntity.cs:26)
	for p in am._voices:
		p.stop()
	m = am.rec.size()
	board._slide_last = -1
	board._slide_pick(2)
	board._slide_pick(3)
	board._slide_pick(1)
	board._slide_unhover(board._slide_gen)
	await get_tree().process_frame
	await get_tree().process_frame
	ev = _audio_since(m)
	_check(ev == ["sfx:ui_shuffle_left", "sfx:ui_shuffle_left", "sfx:ui_shuffle_right", "sfx:ui_card_slide_general"], "survol du carrousel central : %s" % str(ev))
	# B31 : le 1er relachement de PASS TURN ne fait que lever le drapeau (DoneButtonEntity.cs:118-143), StopAndHideButton (cs:164) ne joue select que quand le tour passe
	if board._pass_turn_mode() and board._can_still_build(gm.legal_moves(0)):
		m = am.rec.size()
		board._pass_raised_key = ""
		board._on_pass_pressed()
		ev = _audio_since(m)
		_check(not ev.has("sfx:ui_button_select"), "PASS TURN, 1er appui : %s (aucun ui_button_select attendu)" % str(ev))
		board._warn_hide()
	# arrivee du heros dans une salle (HeroCrossingBehavior.cs:72-76) : move + son de categorie, meme sans degats ; PV perdus = hurt, rendus = buff
	var dng: Array = me["dungeon"]
	dng.clear()
	var ids := ["BMA010", "BMA013", "BMA023"]
	for rid in ids:
		var r: Dictionary = CardDB.rooms.filter(func(x): return str((x as Dictionary).get("id", "")) == rid)[0].duplicate(true)
		r["isRoom"] = true
		r["faceDown"] = false
		dng.append([r])
	var hero: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
	(me["entrance"] as Array).clear()
	(me["entrance"] as Array).append(hero)
	G["phase"] = "adventure"
	_reveal_all(G)
	G.erase("buildWindow")
	var hp0: int = BossEngine.hero_hp(hero)
	board.skip_animations = false
	Engine.time_scale = ANIM_TIME_SCALE
	m = am.rec.size()
	G["adventure"] = {"playerId": 0, "hero": hero, "roomIndex": -1, "hp": hp0, "pause": "pre"}
	board.refresh()
	await _wait_anim()
	ev = _audio_since(m)
	_check(ev.has("sfx:char_hero_intro") and not ev.has("sfx:char_hero_move"), "entree du heros : %s (char_hero_intro seul attendu, GamePlayBaseScene.cs:932-934)" % str(ev))
	# [salle, PV, sons attendus, nombre de char_hero_move] : debut de pas + arrivee quand la salle change (HeroCrossingBehavior.cs:70,75), aucun si seuls les PV changent
	var step_want := [[0, hp0, ["sfx_room_fall"], 2], [1, hp0, ["sfx_room_monster_lrg"], 2], [2, hp0 - 1, ["sfx_room_magic", "char_hero_hurt"], 2], [2, hp0, ["sfx_spell_buff"], 0]]
	for sw in step_want:
		m = am.rec.size()
		(G["adventure"] as Dictionary)["roomIndex"] = sw[0]
		(G["adventure"] as Dictionary)["hp"] = sw[1]
		board.refresh()
		await _wait_anim()
		ev = _audio_since(m)
		for w in sw[2]:
			_check(ev.has("sfx:" + str(w)), "heros en salle %d (pv %d) : %s absent de %s" % [sw[0], sw[1], w, str(ev)])
		_check(ev.count("sfx:char_hero_move") == int(sw[3]), "heros en salle %d (pv %d) : %d char_hero_move attendus, vu %s" % [sw[0], sw[1], sw[3], str(ev)])
	# derniere traversee : le heros atteint le boss mort (APK : hurt puis death, voix selon IsMale)
	var boss_id: String = str(((me["boss"] as Dictionary) if me["boss"] != null else {}).get("id", ""))
	G.erase("adventure")
	(me["entrance"] as Array).clear()
	me["eliminated"] = true
	me["manuallyKilled"] = true # fixture : elimination sans blessures = IsManuallyKilled (Boss.IsAlive est recalcule en direct)
	board.refresh()
	await _wait(0.4)
	m = am.rec.size()
	board._hero_pawn = null
	board._play_hero_crossing_animation({"pid": 0, "hero": hero, "initialHp": hp0, "killed": false, "deathIndex": -1})
	await _wait_anim()
	ev = _audio_since(m)
	for w in ["sfx:char_hero_attack", "sfx:" + am.boss_voice(boss_id, "hurt"), "sfx:" + am.boss_voice(boss_id, "death")]:
		_check(ev.has(w), "hero contre boss mort : %s absent de %s" % [w, str(ev)])
	# B35 : un donjon hors ecran (3 joueurs et plus) joue ses sons de heros sans pion (HeroCrossingBehavior.cs:70-117)
	m = am.rec.size()
	board._hidden_step_sounds(0, -1, -1)
	board._hidden_step_sounds(0, -1, 0)
	board._hidden_crossing_sounds({"pid": 0, "killed": false})
	board._hidden_crossing_sounds({"pid": 0, "killed": true})
	await _wait(1.5)
	ev = _audio_since(m)
	for w in ["char_hero_intro", "sfx_room_fall", "char_hero_attack", "char_hero_death", am.boss_voice(boss_id, "hurt")]:
		_check(ev.has("sfx:" + w), "donjon hors ecran : %s absent de %s" % [w, str(ev)])
	_check(ev.count("sfx:char_hero_move") == 3, "donjon hors ecran : 3 char_hero_move attendus (depart + arrivee + traversee), vu %s" % str(ev))
	Engine.time_scale = 1.0
	board.skip_animations = true
	# toute la campagne : musiques, construction (la salle posee se retourne face cachee, BuildRoomHandSceneBehavior.cs:182), clics ; jamais ui_card_flip (aucun appelant dans l'APK)
	for want in ["music:music_main", "music:music_dungeon_v3", "sfx:ui_card_slide_down", "sfx:ui_button_select", "sfx:ui_button_goback"]:
		_check(am.rec.has(want), "audio : %s jamais demande pendant la campagne" % want)
	_check(not am.rec.has("sfx:ui_card_flip"), "audio : ui_card_flip n'est joue nulle part dans l'APK")
	for e in am.rec:
		_cov("snd:" + str(e))
	_cov("audio")

# ---------------------------------------------------------------------------------------------------------------------
# Tutoriel (TutorialOverlay) : jeu de bout en bout par de vrais gestes
# ---------------------------------------------------------------------------------------------------------------------

## Avance le plateau ET le tutoriel de `secs` secondes de jeu (images de dt s) : l'horloge du tutoriel est manuelle (manual = true).
func _tut_pump(ov, secs: float, dt := 0.1) -> void:
	var t := 0.0
	while t < secs:
		t += dt
		if board != null and is_instance_valid(board):
			board._process(dt)
		if is_instance_valid(ov):
			ov.step(dt)
		await get_tree().process_frame

## Etiquette de la bulle de la scene courante (la derniere etiquette arcadepix 25).
func _tut_label(ov) -> Label:
	var out: Label = null
	if not is_instance_valid(ov) or ov._scene == null:
		return out
	for l in ov._scene.find_children("*", "Label", true, false):
		if (l as Label).get_theme_font_size("font_size") == 25 and not l.is_queued_for_deletion():
			out = l
	return out

func _tut_text(ov) -> String:
	var lb := _tut_label(ov)
	return lb.text if lb != null else ""

## Fait defiler la scene modale courante par de vrais taps (un tap saute la frappe, le suivant passe a la bulle suivante) ; rend les textes complets lus.
## typing : verifie aussi que la frappe est progressive avant le 1er tap.
func _tut_scene(ov, typing := false) -> Array:
	var seen: Array = []
	var n := 0
	var first := true
	var sc: int = ov._scene.get_instance_id() if ov._scene != null else 0 # une seule scene : la suivante (declenchee juste apres) est lue par un autre appel
	while is_instance_valid(ov) and sc != 0 and ov._scene != null and ov._scene.get_instance_id() == sc and n < 200:
		n += 1
		if not ov._tap_wait:
			await _tut_pump(ov, 0.3)
			var lb2 := _tut_label(ov)
			if typing and first and lb2 != null and not ov._tap_wait:
				_check(lb2.visible_characters >= 0 and lb2.visible_characters < lb2.text.length(), "tutoriel : la frappe n'est pas progressive (%s / %d)" % [lb2.visible_characters, lb2.text.length()])
			first = false
		if ov._tap_wait and ov._scene != null and ov._scene.get_instance_id() == sc:
			var lb := _tut_label(ov)
			_check(lb != null and lb.visible_characters == -1, "tutoriel : un tap attendu alors que la frappe n'est pas finie")
			if lb != null:
				_check(lb.get_minimum_size().y <= lb.size.y + 1.0 and lb.position.x >= 0.0 and lb.position.x + lb.size.x <= 1920.0 and lb.position.y >= 0.0, "tutoriel : le texte deborde de sa bulle (%s, %s)" % [lb.get_minimum_size(), Rect2(lb.position, lb.size)])
			seen.append(_tut_text(ov))
			await _tut_tap_rules(ov, sc)
		await _tut_tap()
		await _tut_pump(ov, 0.1)
	_check(not is_instance_valid(ov) or ov._scene == null or ov._scene.get_instance_id() != sc, "tutoriel : la scene ne se ferme pas par des taps (%s)" % str(seen))
	return seen

## T-B33 : la scene attend un tap ; seul un appui dans le rectangle 1440 x 1080 de l'APK (x de 240 a 1680 en repere F), sans glissement de plus de 10 unites, la fait avancer (backTouch de TutorialBaseScene).
## Tap dans la bande de gauche / de droite, et glissement de 30 unites : rien ne bouge. L'etat compare : scene, texte, attente de tap.
func _tut_tap_rules(ov, sc: int) -> void:
	var before := [sc, _tut_text(ov), ov._tap_wait]
	var probes := {
		"bande gauche": [Vector2(140, 540), Vector2(140, 540)],
		"bande droite": [Vector2(1780, 540), Vector2(1780, 540)],
		"glissement de 30": [Vector2(960, 540), Vector2(990, 540)],
	}
	for k in probes:
		await _mouse(probes[k][0], true, false)
		if probes[k][1] != probes[k][0]:
			await _mouse(probes[k][1], false, true, MOUSE_BUTTON_MASK_LEFT)
		await _mouse(probes[k][1], false, false)
		var now := [ov._scene.get_instance_id() if is_instance_valid(ov) and ov._scene != null else 0, _tut_text(ov) if is_instance_valid(ov) else "", ov._tap_wait if is_instance_valid(ov) else false]
		if not _check(now == before, "tutoriel : %s ne doit rien faire avancer (%s -> %s)" % [k, str(before), str(now)]):
			return

## Tap de la boucle : l'appui bouge de 5 unites (< TapThreshold 10) et doit rester un tap, sinon les scenes ne se ferment plus.
func _tut_tap() -> void:
	await _mouse(Vector2(960, 540), true, false)
	await _mouse(Vector2(965, 540), false, true, MOUSE_BUTTON_MASK_LEFT)
	await _mouse(Vector2(965, 540), false, false)

func _tut_card_node(idx: int) -> CardUI:
	for c in board.hand_layer.get_children():
		if c is CardUI and not c.is_queued_for_deletion() and (c as CardUI).hand_index == idx:
			return c
	return null

## Glisse la carte de main `idx` jusqu'a `to` (appui, mouvements, relachement).
func _tut_drag(idx: int, to: Vector2) -> void:
	var node := _tut_card_node(idx)
	if not _check(node != null, "tutoriel : carte %d absente de la main affichee" % idx):
		return
	var start := node.get_global_rect().get_center()
	await _mouse(start, true, false)
	for k in range(1, 7):
		await _mouse(start.lerp(to, float(k) / 6.0), false, true, MOUSE_BUTTON_MASK_LEFT)
	await _mouse(to, false, false)

func _tut_hand_ids() -> Array:
	return (gm.G["players"][0]["hand"] as Array).map(func(c): return str((c as Dictionary).get("id", "")))

func _tut_btn(root: Node, text: String) -> BaseButton:
	for b in root.find_children("*", "BaseButton", true, false):
		if b is Button and (b as Button).text == text:
			return b
		for l in b.find_children("*", "Label", true, false):
			if (l as Label).text == text:
				return b
	return null

func _tut_step_texts(key: String) -> Array:
	var T = TutorialScript.TEXT
	match key:
		"intro1": return [T["page01"][0], T["page02"][0], T["page03"][0]]
		"intro2": return [T["page04"][0], T["page05"][0], T["page08"][0] + T["page08"][1]]
		"discard": return [TutorialScript.DISCARD_TEXT]
		"build1": return T["page13"]
		"done1": return T["page18"]
		"build2": return T["page19"]
		"done2": return [TutorialScript.HIT_DONE]
		"firstdraw": return T["page19_a"]
		"bait": return [T["page20"][0], T["page21"][0]]
		"build3": return T["page16"]
		"done3": return [TutorialScript.HIT_DONE]
		"adv22": return T["page22"]
		"adv23": return T["page23"]
		"adv24": return T["page24"]
		"adv25": return T["page25"]
		"adv26": return T["page26"]
		"adv27": return T["page27"]
		"adv28": return T["page28"]
		"adv29": return T["page29"]
		"lvl": return [T["page30"][0], T["page31"][0]]
	return []

func _check_tutorial() -> void:
	_tag = "[tutorial]"
	await _teardown()
	var cfg_path: String = ProjectSettings.globalize_path(Profile.SAVE_PATH)
	var backup := PackedByteArray()
	var had := FileAccess.file_exists(cfg_path)
	if had:
		backup = FileAccess.get_file_as_bytes(cfg_path)
		DirAccess.remove_absolute(cfg_path)
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	await _tut_launch_flag(main)
	await _tut_play(main)
	main.queue_free()
	await get_tree().process_frame
	board = null
	gm = null
	if had:
		var f := FileAccess.open(cfg_path, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	else:
		DirAccess.remove_absolute(cfg_path)
	_cov("tutorial")

## GamePlayTutScene.cs:362-371 : le LEVEL UP s'insere une seule fois et les scenes suivantes tournent encore. Plateau de tutoriel monte a la main, sans image entre le montage et le test
## (aucune etape ne demarre seule) ; toutes les etapes sont marquees faites, puis la scene p30 / p31 est jouee au tour 1 (fenetre restreinte) : la surcouche doit survivre,
## les restrictions rester en place, et tomber seulement quand la fenetre (NumberOfTurns == 0) est finie.
func _check_tut_levelup() -> void:
	_tag = "[tut_levelup]"
	await _teardown()
	gm = GameManager.new()
	add_child(gm)
	gm.start_tutorial()
	gm.apply_move(0, {"type": "pickBoss", "args": ["BMA003"]})
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = true
	var ov = TutorialScript.new()
	board.mount_tutorial(ov)
	board.setup(gm, func(): quit_calls += 1)
	board.set_process(false)
	ov.manual = true
	for k in TutorialScript.STEPS:
		ov._done[k] = true
	gm.G["turn"] = 1
	board.skip_animations = false
	for pid in [0, 1]:
		gm.G["players"][pid]["leveledUp"] = true
	ov._done.erase("lvl")
	ov._poll()
	ov._clocks(0.75)
	ov._poll()
	_check(ov._scene == null, "tutoriel : le LEVEL UP interrompt le retournement")
	ov._clocks(0.1)
	ov._poll()
	_check(ov._scene != null, "tutoriel : bandeau absent apres la revelation")
	await _tut_pump(ov, 0.1)
	var seen: Array = await _tut_scene(ov)
	_check(seen == _tut_step_texts("lvl"), "tutoriel : textes du LEVEL UP %s" % str(seen))
	_check(ov._lvl_playing and not ov.gate("choice") and not ov.gate("run"), "tutoriel : choix avant la sortie des portraits")
	await _wait(1.75)
	_check(ov._lvl_playing and not ov.gate("choice"), "tutoriel : choix pendant le retour du bandeau")
	await _wait(0.55)
	_check(ov.gate("choice") and board._lvl_seen.get(0, false) and board._lvl_seen.get(1, false), "tutoriel : double niveau non termine")
	_check(is_instance_valid(ov) and not ov._finished and ov._lvl_done, "tutoriel : le LEVEL UP au tour 1 termine la surcouche (les etapes restantes ne tourneraient plus)")
	if is_instance_valid(ov):
		_check(board.tutorial_gate.is_valid() and ov._restricted() and ov.gate("levelup") == true, "tutoriel : garde absente apres le LEVEL UP au tour 1")
		await _tut_pump(ov, 0.2)
		_check(is_instance_valid(ov) and not ov._finished, "tutoriel : la surcouche tombe avant la fin de la fenetre restreinte")
		gm.G["turn"] = 2
		await _tut_pump(ov, 0.2)
		_check(not is_instance_valid(ov) or ov._finished, "tutoriel : la surcouche reste apres la fenetre restreinte")
		_check(not board.tutorial_gate.is_valid(), "tutoriel : la garde reste apres la fenetre restreinte")
	_cov("tut_levelup")

## Drapeau de premier lancement : la boite TUTORIAL apparait au 1er SINGLE PLAYER (jamais ensuite), la garde du plateau est vide hors tutoriel.
func _tut_launch_flag(main) -> void:
	_check(Profile.first_gameplay(), "tutoriel : sans profil, le drapeau de premier lancement doit etre vrai")
	main.show_menu()
	await _nav(main)
	var solo := _tut_btn(main, "SINGLE PLAYER")
	if not _check(solo != null, "tutoriel : bouton SINGLE PLAYER introuvable"):
		return
	solo.pressed.emit()
	await get_tree().process_frame
	var box = main.find_child("ConfirmationBox", true, false)
	if _check(box != null, "tutoriel : pas de boite au 1er SINGLE PLAYER"):
		var txt := _texts_of(box)
		_check(txt.has("TUTORIAL") and txt.has("DO YOU WANT TO PLAY A TUTORIAL GAME?"), "tutoriel : textes de la boite %s" % str(txt))
		_check(box.find_child("Ok", true, false) != null and box.find_child("Cancel", true, false) != null, "tutoriel : boutons OK / CANCEL de la boite")
		(box.find_child("Cancel", true, false) as BaseButton).pressed.emit()
		await _nav(main)
		_check(not Profile.first_gameplay(), "tutoriel : CANCEL doit consommer le drapeau")
		_check(_texts_of(main).has("HOW MANY PLAYERS?"), "tutoriel : CANCEL doit mener a HOW MANY PLAYERS?")
	main.show_menu()
	await _nav(main)
	_tut_btn(main, "SINGLE PLAYER").pressed.emit()
	await get_tree().process_frame
	_check(main.find_child("ConfirmationBox", true, false) == null, "tutoriel : la boite ne revient pas apres CANCEL")
	await _nav(main)
	# partie normale : garde vide, aucun tutoriel
	main.start_match(2)
	await _wait(0.3)
	var b = main.board
	if _check(b != null, "tutoriel : partie normale absente"):
		_check(not b.tutorial_gate.is_valid() and b.find_children("TutorialOverlay", "", true, false).is_empty(), "tutoriel : la partie normale porte un tutoriel / une garde")
		_check(b._tg("run") == true and b._tg("input", null) == true and b._tg("drag", 0) == true and str(b._tg("boss", [], "")) == "" and b._tg("levelup") == true, "tutoriel : la garde vide doit tout laisser passer")
	main.show_menu()
	await _nav(main)

func _tut_play(main) -> void:
	# OPTIONS -> TUTORIAL : lance aussi le tutoriel (et le drapeau reste faux)
	main.show_options()
	await _nav(main)
	var ob := _tut_btn(main, "TUTORIAL")
	if _check(ob != null, "tutoriel : bouton TUTORIAL absent des OPTIONS"):
		ob.pressed.emit()
		await _wait(0.3)
		_check(main.board != null and not main.board.find_children("TutorialOverlay", "", true, false).is_empty(), "tutoriel : OPTIONS > TUTORIAL ne lance pas le tutoriel")
	main.show_menu()
	await _nav(main)
	# boite de premier lancement : OK lance le tutoriel
	Profile.set_first_gameplay(true)
	_tut_btn(main, "SINGLE PLAYER").pressed.emit()
	await get_tree().process_frame
	var box = main.find_child("ConfirmationBox", true, false)
	if not _check(box != null, "tutoriel : boite absente (drapeau remis a vrai)"):
		return
	(box.find_child("Ok", true, false) as BaseButton).pressed.emit()
	await _wait(0.3)
	_check(not Profile.first_gameplay(), "tutoriel : OK doit consommer le drapeau")
	board = main.board
	gm = main.game_manager
	if not _check(board != null, "tutoriel : pas de plateau apres OK"):
		return
	var ovs: Array = board.find_children("TutorialOverlay", "", true, false)
	if not _check(ovs.size() == 1, "tutoriel : %d surcouches" % ovs.size()):
		return
	var ov = ovs[0]
	ov.manual = true
	board.skip_animations = true
	board.set_process(false)
	var texts := {}
	var t0 := Time.get_ticks_msec()
	var probed := {}
	var last_sig := ""
	var stuck := 0
	var post := 0
	for it in 5000:
		if not _fails.is_empty() or not _log.errors.is_empty():
			break
		if not is_instance_valid(ov):
			if post == 0:
				probed["turn_end"] = int(gm.G.get("turn", 0))
			post += 1
			if post > 400 or gm.G.get("gameOver") != null: # le jeu continue normalement apres le tutoriel
				break
			board._process(0.21)
			await get_tree().process_frame
			_act_simple()
			continue
		await _tut_pump(ov, 0.1)
		if not is_instance_valid(ov):
			continue
		var G: Dictionary = gm.G
		var me: Dictionary = G["players"][0]
		if ov._done.has("lvl") and not probed.has("lvl_turn"):
			probed["lvl_turn"] = int(G.get("turn", 0))
		var sig := JSON.stringify([G.get("phase"), G.get("turn"), (G.get("log", []) as Array).size(), ov._done.size(), ov._scene != null, (me["hand"] as Array).size(), (G.get("stack", []) as Array).size(), G.get("pendingChoice", {})])
		stuck = stuck + 1 if sig == last_sig else 0
		last_sig = sig
		if stuck > 250:
			_fail("tutoriel : partie bloquee (%s) etapes=%s adv=%s" % [sig.left(160), str(ov._done.keys()), str((G.get("adventure", {}) as Dictionary).get("roomIndex"))])
			break
		if ov._scene != null:
			var key: String = str(ov._done.keys().back()) if not ov._done.is_empty() else ""
			if key == "discard" and not texts.has("discard"): # le voile capte les taps : une carte cliquee sous la scene n'est pas choisie
				await _tut_click_card(0)
				_check(board.discard_pick.is_empty(), "tutoriel : un tap sur une carte sous la scene a choisi la carte")
			var seen: Array = await _tut_scene(ov, key == "intro1" and not texts.has("intro1"))
			if not texts.has(key):
				texts[key] = seen
			continue
		var phase := str(G.get("phase", ""))
		if phase == "boss" and me.get("boss") == null:
			if board._boss_ready and board._confirm_btn.visible:
				_check(board._boss_pick_id == "BMA003", "tutoriel : le carrousel doit s'arreter sur King Croak (%s)" % board._boss_pick_id)
				board._confirm_btn.pressed.emit()
			continue
		if ov._discard_pending():
			if ov._done.has("discard") and not probed.has("discard"):
				probed["discard"] = true
				await _tut_discard(ov)
			continue
		var fid: String = ov._forced_id()
		# GamePlayTutScene.cs:178-179,233-247 : en aventure la main est libre (ForcedToExtractCard null, IsLocked faux) sauf pendant les fenetres du boss humain (p22 / p23)
		if fid == "" and ov._restricted() and phase == "adventure" and not ov._hit_state() and not (me["hand"] as Array).is_empty():
			var mine: bool = gm.active_player() == 0
			if not probed.has("free:" + str(mine)):
				probed["free:" + str(mine)] = true
				_check(ov.gate("drag", 0) == (not mine) and ov._free_hand() == (not mine), "tutoriel : main %s en aventure (tour du boss %s)" % ["verrouillee attendue" if mine else "libre attendue", "humain" if mine else "adverse"])
		if fid != "":
			await _tut_forced(ov, fid, probed)
			continue
		if ov._hit_state():
			await _tut_hit(ov, probed)
			continue
		if ov._restricted() and (phase == "setup" or phase == "build") and int(me.get("buildsThisTurn", 0)) >= 1 and board.pass_shown() and board.btn_pass.is_visible_in_tree() and gm.active_player() == 0:
			await _click_at(board.btn_pass.get_global_rect().get_center())
			continue
		if not ov._restricted() and not G.get("gameOver"): # reste de la partie : plus aucune consigne, le joueur simule joue
			_act_simple()
	var dt_real := (Time.get_ticks_msec() - t0) / 1000.0
	print("UISMOKE tutoriel : %.1fs, etapes %s" % [dt_real, str(texts.keys())])
	for key in texts:
		var want: Array = _tut_step_texts(key)
		_check(not want.is_empty() and texts[key] == want, "tutoriel : etape %s : textes %s au lieu de %s" % [key, str(texts[key]), str(want)])
	var order := ["intro1", "intro2", "discard", "build1", "done1", "build2", "done2", "firstdraw", "bait", "build3", "done3", "adv22", "adv23", "adv26", "adv27", "adv28", "adv29", "adv25", "lvl"]
	for k in order:
		# adv25 (blessure de l'IA) est exigee comme les autres : graine fixe, le sort BMA041 joue a l'entree donne +3 PV au mage 068 (Match.gd / BossEngine.spend_hero_health_bonus),
		# il survit au donjon de l'IA et devient sa blessure au tour 1 ; l'overlay la capte sur l'etat (blessure + tour), pas sur une fenetre de quelques ms.
		_check(texts.has(k), "tutoriel : l'etape %s n'a jamais ete montree" % k)
	var seen_order: Array = texts.keys().filter(func(k): return order.has(k))
	_check(seen_order == order, "tutoriel : ordre des etapes %s au lieu de %s" % [str(seen_order), str(order)])
	_check(not is_instance_valid(ov), "tutoriel : la surcouche reste apres le LEVEL UP")
	_check(probed.has("free:true") and probed.has("free:false"), "tutoriel : main d'aventure non sondee (%s)" % str(probed.keys()))
	# 5 salles = 3 au plus pendant NumberOfTurns == 0 : le LEVEL UP de la partie scriptee vient apres toutes les autres etapes, qui ont donc pu tourner
	_check(int(probed.get("lvl_turn", 0)) > 1, "tutoriel : LEVEL UP au tour %s, dans la fenetre restreinte" % str(probed.get("lvl_turn")))
	# T-A07 / T-A31 : la partie reelle (graine 2832 + FixedAI) suit le deroule de l'APK, aucun saut defensif ne doit etre declenche
	print("UISMOKE tutoriel : sauts defensifs = %d %s" % [TutorialScript.skips.size(), str(TutorialScript.skips)])
	_check(TutorialScript.skips.is_empty(), "tutoriel : sauts defensifs declenches %s" % str(TutorialScript.skips))
	_check(gm.G.get("gameOver") != null or int(gm.G.get("turn", 0)) > int(probed.get("turn_end", 99)), "tutoriel : la partie ne continue pas apres le LEVEL UP (tour %s)" % gm.G.get("turn"))
	_check(not board.tutorial_gate.is_valid() and board._tg("run") == true, "tutoriel : la garde reste apres le LEVEL UP")

## Clic de souris sur la partie gauche (jamais recouverte) de la carte de main `idx` : atteint la bonne carte meme dans l'eventail / la rangee de defausse.
func _tut_click_card(idx: int) -> void:
	var node := _tut_card_node(idx)
	if _check(node != null, "tutoriel : carte %d absente de la main affichee" % idx):
		var r: Rect2 = node.get_global_rect()
		var at := Vector2(r.position.x + 25.0, r.get_center().y)
		var mv := InputEventMouseMotion.new() # une vraie souris survole la carte avant de cliquer : la carte levee doit rester cliquable
		mv.position = Vp.to_view(at)
		mv.global_position = mv.position
		get_viewport().push_input(mv, true)
		for _i in 20:
			await get_tree().process_frame
		await _click_at(at)

func _tut_hint_text(ov) -> String:
	if ov._hint == null or not is_instance_valid(ov._hint):
		return ""
	var ls: Array = ov._hint.find_children("*", "Label", true, false)
	return (ls[0] as Label).text if not ls.is_empty() else ""

## Defausse d'ouverture : seules les 2 cartes designees se choisissent (jamais deselectionnees), les autres affichent une moquerie du boss.
func _tut_discard(ov) -> void:
	var hand: Array = gm.G["players"][0]["hand"]
	var rights: Array = []
	var wrongs: Array = []
	for i in hand.size():
		if TutorialScript.CARD_DISCARD.has(str((hand[i] as Dictionary).get("id", ""))):
			rights.append(i)
		else:
			wrongs.append(i)
	if not _check(rights.size() == 2 and hand.size() == 7, "tutoriel : defausse : %d cartes designees dans une main de %d" % [rights.size(), hand.size()]):
		return
	_check(ov._ptrs.size() == 2, "tutoriel : defausse : %d mains sur les cartes designees (2 attendues)" % ov._ptrs.size())
	await _tut_click_card(int(wrongs[0]))
	_check(board.discard_pick.is_empty() and TutorialScript.WRONG_PICK.has(_tut_hint_text(ov)), "tutoriel : defausse : une mauvaise carte doit etre refusee avec une moquerie (%s)" % _tut_hint_text(ov))
	await _tut_click_card(int(rights[0]))
	_check(board.discard_pick.size() == 1 and TutorialScript.RIGHT_PICK.has(_tut_hint_text(ov)), "tutoriel : defausse : la bonne carte doit etre choisie avec un encouragement (%s)" % _tut_hint_text(ov))
	_check(not board._confirm_btn.visible, "tutoriel : defausse : CONTINUE visible avec une seule carte")
	await _tut_click_card(int(rights[0]))
	_check(board.discard_pick.size() == 1, "tutoriel : defausse : la carte choisie ne se deselectionne pas")
	await _tut_pump(ov, 0.7)
	_check(ov._ptrs.size() == 1, "tutoriel : defausse : la main de la carte choisie doit disparaitre (%d restantes)" % ov._ptrs.size())
	await _tut_click_card(int(rights[1]))
	_check(board.discard_pick.size() == 2 and _tut_hint_text(ov) == TutorialScript.CLICK_CONTINUE, "tutoriel : defausse : 2e carte -> HIT CONTINUE, MINION (%s)" % _tut_hint_text(ov))
	await _tut_click_card(int(wrongs[1]))
	_check(board.discard_pick.size() == 2, "tutoriel : defausse : une 3e carte ne se choisit pas")
	_check(board._confirm_btn.visible, "tutoriel : defausse : CONTINUE absent avec 2 cartes")
	await _click_at(board._confirm_btn.get_global_rect().get_center())
	await _tut_pump(ov, 0.1)
	_check(ov._fade < 1.0 and not board.hand_layer.visible, "tutoriel : main prematuree apres la defausse")
	_check(ov._hint == null, "tutoriel : bulle CONTINUE residuelle")
	await _tut_pump(ov, 0.2)
	_check(board.hand_layer.visible, "tutoriel : main absente apres le fondu")
	var ids := _tut_hand_ids()
	_check(ids.size() == 5 and not ids.has("BMA026") and not ids.has("BMA055"), "tutoriel : defausse : la main doit garder 5 cartes sans BMA026 / BMA055 (%s)" % str(ids))

## Carte imposee : une mauvaise carte / DONE verrouille -> rappel de la consigne ; la bonne carte se glisse sur son emplacement (ou sur le heros pour le sort).
func _tut_forced(ov, fid: String, probed: Dictionary) -> void:
	var G: Dictionary = gm.G
	var me: Dictionary = G["players"][0]
	var hand: Array = me["hand"]
	var fi: int = ov._hand_idx(fid)
	var spell: bool = fid == TutorialScript.SPELL
	var dsize: int = (me["dungeon"] as Array).size()
	var to: Vector2 = board._lane[0]["entrance"].get_global_rect().get_center() if spell else (board._dungeon_slots[maxi(0, DUNGEON_N - dsize - 1)] as Control).get_global_rect().get_center()
	var key := "%s:%s" % [G.get("phase"), fid]
	if spell and not ov._done.has("adv27"):
		return # les scenes p26 puis p27 passent d'abord (la partie est figee)
	if not probed.has(key):
		probed[key] = true
		var page: String = "page27" if spell else ("page13" if str(G.get("phase")) == "setup" else ("page19" if G.get("setupForced") != null and int(G.get("turn", 0)) == 0 else "page16"))
		var want: String = TutorialScript.TEXT[page][0]
		var n_hand := hand.size()
		# une autre carte de la main : ni glissable ni cliquable (le clic ne fait rien, le glisser rappelle la consigne)
		var other := -1
		for i in hand.size():
			if i != fi:
				other = i
				break
		await _tut_click_card(other)
		# I-05 : un clic ne joue rien ; le rappel (InvalidCardPlayed) vient de l'extraction de la mauvaise carte, testee juste apres par le glisser
		_check(board._popup_kind == "" and board._tgt.is_empty() and hand.size() == n_hand, "tutoriel : %s : un clic sur une autre carte ne joue rien" % key)
		if not spell:
			# CardExtractBehavior.Update (cs:178-182, 216, 231) : ExtractCard n'est appele que doigt au-dessus de y 797 ; un clic (y > 797, cartes au repos des y 843) ne rappelle rien, le rappel vient du doigt qui monte (glisser, juste apres)
			_check(ov._scene == null, "tutoriel : %s : un clic sous la limite de la main (y 797) ne doit pas rappeler la consigne" % key)
		if ov._scene != null:
			await _tut_scene(ov)
		await _tut_drag(other, to)
		await _tut_pump(ov, 0.3)
		_check(board._drag.is_empty() and hand.size() == n_hand and (me["dungeon"] as Array).size() == dsize and (G.get("stack", []) as Array).is_empty(), "tutoriel : %s : une autre carte ne doit pas se glisser" % key)
		if spell: # GamePlayTutScene.ShowReinforcementScene n'a pas de cas aventure : une mauvaise carte est seulement refusee
			_check(ov._scene == null, "tutoriel : %s : pas de rappel en aventure (ShowReinforcementScene)" % key)
		elif _check(ov._scene != null, "tutoriel : %s : pas de rappel de la consigne apres une mauvaise carte" % key):
			var seen := await _tut_scene(ov)
			_check(seen == [want], "tutoriel : %s : rappel %s au lieu de %s" % [key, str(seen), want])
		if not spell and board.pass_shown() and board.btn_pass.is_visible_in_tree():
			var ph0 := str(G.get("phase"))
			await _click_at(board.btn_pass.get_global_rect().get_center())
			await _tut_pump(ov, 0.3)
			_check(str(G.get("phase")) == ph0 and hand.size() == n_hand, "tutoriel : %s : DONE doit rester bloque" % key)
			if _check(ov._scene != null, "tutoriel : %s : DONE bloque sans rappel de la consigne" % key):
				var seen2 := await _tut_scene(ov)
				_check(seen2 == [want], "tutoriel : %s : rappel de DONE %s au lieu de %s" % [key, str(seen2), want])
		if spell:
			# relache loin du heros : rien ne se joue
			await _tut_drag(fi, Vector2(300, 300))
			await _tut_pump(ov, 0.2)
			_check((G.get("stack", []) as Array).is_empty() and ov._hand_idx(fid) >= 0, "tutoriel : %s : un sort lache loin du heros ne doit pas se jouer" % key)
			# la consigne se rejoue au bout de NAG secondes sans geste
			await _tut_pump(ov, TutorialScript.NAG + 0.5)
			if _check(ov._scene != null, "tutoriel : %s : la consigne n'est pas rejouee apres %d s" % [key, int(TutorialScript.NAG)]):
				var seen3 := await _tut_scene(ov)
				_check(seen3 == [want], "tutoriel : %s : rappel p27 %s" % [key, str(seen3)])
		return
	var n0 := hand.size()
	if spell: # MyHand_CardDropped + FindTargetByPosition : lache hors de la main mais loin du heros, le sort ne se joue pas (cs:51-79)
		await _tut_drag(fi, Vector2(1300, 330))
		await _tut_pump(ov, 0.2)
		_check(ov._hand_idx(fid) >= 0 and (G.get("stack", []) as Array).is_empty(), "tutoriel : %s : le sort lache loin du heros ne doit pas se jouer" % key)
	await _tut_drag(fi, to)
	await _tut_pump(ov, 0.2)
	if spell:
		_check(ov._hand_idx(fid) < 0, "tutoriel : %s : le sort glisse sur le heros n'est pas parti de la main" % key)
	else:
		_check(hand.size() == n0 - 1 and (me["dungeon"] as Array).size() == dsize + 1, "tutoriel : %s : la salle n'est pas construite (main %d -> %d, donjon %d -> %d)" % [key, n0, hand.size(), dsize, (me["dungeon"] as Array).size()])

## Hero 064 dans BMA027 : la partie attend le joueur ; la consigne se rejoue a chaque tour de la barre (3 s) ; un tap sur la salle ouvre sa description (p24), un tap sur la capacite frappe.
func _tut_hit(ov, probed: Dictionary) -> void:
	var G: Dictionary = gm.G
	if not probed.has("hit"):
		probed["hit"] = true
		var hfx: Array = _emitting(board._lane[1]["root"]) # tut_75..82 : particules dorees autour de la carte du heros (HeroesQueueComponent.cs:105-107, 142-145)
		_check(hfx.size() == 1 and (hfx[0] as Node).name == "HeroFx", "tutoriel : le heros de l'aventure doit emettre des particules (%d emetteur(s))" % hfx.size())
		# menu pause ouvert : la scene de base est en pause (GamePlayTutScene.cs:121-128), la minuterie du rappel ne court pas et aucune scene ne s'ouvre
		board._open_game_menu()
		var hold0: float = ov._hold_t
		await _tut_pump(ov, TutorialScript.NAG + 1.0)
		_check(board._modal_open() and ov._scene == null and is_equal_approx(ov._hold_t, hold0), "tutoriel : sous le menu pause la minuterie du rappel court encore (%s -> %s, scene %s)" % [hold0, ov._hold_t, ov._scene != null])
		board._close_menu()
		await _tut_pump(ov, 0.1)
		var adv0: Dictionary = (G["adventure"] as Dictionary).duplicate()
		adv0.erase("hero")
		await _tut_pump(ov, TutorialScript.NAG - 1.0)
		var adv1: Dictionary = (G["adventure"] as Dictionary).duplicate()
		adv1.erase("hero")
		_check(adv0 == adv1 and ov._hit_state(), "tutoriel : le heros avance alors que la consigne attend le joueur")
		await _tut_pump(ov, 1.5)
		if _check(ov._scene != null, "tutoriel : la consigne de la salle n'est pas rejouee apres un tour de barre (3 s)"):
			var seen := await _tut_scene(ov)
			_check(seen == [TutorialScript.TEXT["page23"][0]], "tutoriel : rappel p23 %s" % str(seen))
		return
	if ov._scene != null:
		return
	var sl: Control = ov._slot_node(0)
	if not _check(sl != null, "tutoriel : salle BMA027 absente"):
		return
	await _click_at(sl.get_global_rect().get_center())
	await _tut_pump(ov, 0.3)
	if board._zoom == null:
		return
	if not _check(ov._scene != null, "tutoriel : le tap sur la salle n'ouvre pas la scene p24"):
		return
	var seen2 := await _tut_scene(ov)
	_check(seen2 == TutorialScript.TEXT["page24"], "tutoriel : p24 %s" % str(seen2))
	# OnRoomDetailShow verrouille CardDetailBehavior (BaseZoomComponent.cs:115) : un toucher hors du zoom ne le ferme pas, seule la capacite le fait
	await _click_at(Vector2(1500, 600))
	await _tut_pump(ov, 0.2)
	_check(board._zoom != null and is_instance_valid(board._zoom), "tutoriel : apres p24 le zoom de la salle doit rester ouvert (verrouille) apres un toucher ailleurs")
	if board._zoom == null:
		return
	var ab: Rect2 = board._zoom.get_meta("ability")["rect"]
	await _click_at(board._zoom.get_global_transform() * ab.get_center())
	await _tut_pump(ov, 0.3)
	_check(not ov._hit_state(), "tutoriel : le tap sur la capacite n'a pas frappe le heros")

## Temps de jeu (somme des delta d'image, comme les tweens) jusqu'a ce que `cond` soit vrai ; -1 si `max_s` depasse. Jamais l'horloge murale : une image lente la decale.
func _game_until(cond: Callable, max_s: float) -> float:
	var tg := 0.0
	while not cond.call():
		if tg > max_s:
			return -1.0
		await get_tree().process_frame
		tg += get_process_delta_time()
	return tg

## B25 : carrousel « HOW MANY PLAYERS? » (CarrouselInfiniteComponent + CarrouselDragBehavior.cs:59-121) : l'indice suit le pointeur a 0,004 / px, le retour tend a 20 % de l'ecart par image,
## le son et la selection suivent l'indice arrondi, la liste est celle de l'APK (2, 3, 4, 2, 3, 4) et boucle.
func _check_count_carousel() -> void:
	_tag = "[carrousel-joueurs]"
	AudioManager.rec_enabled = true
	# valeurs pures : Math.Round au pair, nombre d'images du retour (0,8^k x ecart <= 0,05)
	_check(UiKit.round_even(0.5) == 0 and UiKit.round_even(1.5) == 2 and UiKit.round_even(2.5) == 2 and UiKit.round_even(-0.5) == 0 and UiKit.round_even(2.51) == 3 and UiKit.round_even(5.4) == 5, "carrousel : Math.Round (arrondi au pair)")
	_check(UiKit.carousel_frames(1.0) == 14 and UiKit.carousel_frames(0.4) == 10 and UiKit.carousel_frames(0.05) == 0 and UiKit.carousel_frames(0.06) == 1 and UiKit.carousel_frames(-0.5) == 11, "carrousel : images du retour (14 pour 1,0, 10 pour 0,4, 0 sous 0,05)")
	var main = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	main.show_solo_count()
	await _wait(0.5)
	if not _check(main._cfans.size() == 6 and main.players == 2 and is_zero_approx(main._cidx), "carrousel : liste de 6 eventails (2, 3, 4, 2, 3, 4) et indice 0 a l'ouverture (%d, %d, %s)" % [main._cfans.size(), main.players, str(main._cidx)]):
		main.queue_free()
		return
	var nums: Array = main._cfans.map(func(f): return int((f as Control).get_meta("fan")))
	_check(nums == [2, 3, 4, 2, 3, 4], "carrousel : ordre de la liste %s" % str(nums))
	var f0: Control = main._cfans[0]
	var f1: Control = main._cfans[1]
	var f5: Control = main._cfans[5]
	_check(f0.position.is_equal_approx(Vector2(960.0, 626.0)) and f1.position.is_equal_approx(Vector2(1342.0, 595.0)) and f5.position.is_equal_approx(Vector2(582.0, 595.0)), "carrousel : rangs au repos (centre, droite, gauche) : %s %s %s" % [f0.position, f1.position, f5.position])
	var y := 600.0
	var x0 := 960.0
	# glisser de 100 px vers la gauche : indice 0,4, tout suit le pointeur (decIndex 0,6 entre les rangs 1 et 2)
	await _mouse(Vector2(x0, y), true, false)
	await _mouse(Vector2(x0 - 50.0, y), false, true, MOUSE_BUTTON_MASK_LEFT)
	await _mouse(Vector2(x0 - 100.0, y), false, true, MOUSE_BUTTON_MASK_LEFT)
	_check(absf(main._cidx - 0.4) < 1e-4, "carrousel : l'indice suit le pointeur a 0,004 par pixel (%s au lieu de 0,4)" % str(main._cidx))
	_check(f0.position.is_equal_approx(Vector2(960.0 - 378.0 * 0.4, 626.0 - 31.0 * 0.4)) and absf(f0.modulate.a - 1.0) < 1e-4, "carrousel : la carte du centre suit (%s)" % f0.position)
	_check(main.players == 2 and main._cmode == 1, "carrousel : sous la moitie, le choix ne change pas")
	var m0: int = AudioManager.rec.size()
	await _mouse(Vector2(x0 - 100.0, y), false, false)
	var t := await _game_until(func(): return main._cmode == 0, 3.0) # retour a l'entier : 10 images de 1/60 s
	_check(t >= 0.0 and t <= 10.0 / 60.0 + 0.25 and is_zero_approx(main._cidx) and main.players == 2, "carrousel : retour a 0 en %.2f s de jeu (indice %s)" % [t, str(main._cidx)])
	_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:ui_shuffle")).is_empty(), "carrousel : pas de son quand l'indice arrondi ne change pas")
	# glisser de 300 px : indice 1,2 -> le 3 est choisi des 0,5, son _left, retour a 1
	m0 = AudioManager.rec.size()
	await _mouse(Vector2(x0, y), true, false)
	await _mouse(Vector2(x0 - 300.0, y), false, true, MOUSE_BUTTON_MASK_LEFT)
	_check(absf(main._cidx - 1.2) < 1e-4 and main.players == 3 and (main._cfans[1] as Control).get_meta("sel") and not (main._cfans[0] as Control).get_meta("sel"), "carrousel : le 3 est choisi des que l'indice arrondi passe a 1 (indice %s, joueurs %d)" % [str(main._cidx), main.players])
	await _mouse(Vector2(x0 - 300.0, y), false, false)
	t = await _game_until(func(): return main._cmode == 0, 3.0)
	_check(t >= 0.0 and is_equal_approx(main._cidx, 1.0) and (main._cfans[1] as Control).position.is_equal_approx(Vector2(960.0, 626.0)), "carrousel : retour a 1, la carte du 3 au centre (%s)" % str(main._cidx))
	_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:ui_shuffle")) == ["sfx:ui_shuffle_left"], "carrousel : un seul son ui_shuffle_left, vu %s" % str(AudioManager.rec.slice(m0)))
	# glisser vers la droite depuis 1 : indice -0,6 -> 5,4 (la liste boucle), le 4 est choisi
	await _mouse(Vector2(x0, y), true, false)
	await _mouse(Vector2(x0 + 400.0, y), false, true, MOUSE_BUTTON_MASK_LEFT)
	_check(absf(main._cidx - 5.4) < 1e-4 and main.players == 4, "carrousel : la liste boucle (indice %s, joueurs %d)" % [str(main._cidx), main.players])
	await _mouse(Vector2(x0 + 400.0, y), false, false)
	await _game_until(func(): return main._cmode == 0, 3.0)
	_check(is_equal_approx(main._cidx, 5.0) and main.players == 4, "carrousel : retour a 5 (4 joueurs)")
	# tap sur le cote droit (plus d'un sixieme de la largeur du centre) : un pas, de 5 vers 6 = 0 ; la selection passe par « aucune » (indice arrondi 6) comme l'APK
	m0 = AudioManager.rec.size()
	await _mouse(Vector2(1400.0, y), true, false)
	await _mouse(Vector2(1400.0, y), false, false)
	t = await _game_until(func(): return main._cmode == 0, 3.0)
	_check(t >= 0.0 and is_zero_approx(main._cidx) and main.players == 2, "carrousel : un tap a droite avance d'un pas en bouclant (indice %s, joueurs %d)" % [str(main._cidx), main.players])
	_check(AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:ui_shuffle")) == ["sfx:ui_shuffle_left", "sfx:ui_shuffle_right"], "carrousel : tap 5 -> 0 : _left puis _right au bouclage, vu %s" % str(AudioManager.rec.slice(m0)))
	# fleche gauche : un pas vers l'arriere (0 -> 5), ignoree pendant le retour
	main._count_step(-1)
	main._count_step(1) # ignoree : le retour est en cours
	await _game_until(func(): return main._cmode == 0, 3.0)
	_check(is_equal_approx(main._cidx, 5.0) and main.players == 4, "carrousel : fleche gauche = un pas, une 2e touche pendant le retour est ignoree (indice %s)" % str(main._cidx))
	# un appui hors du collider 1200 x 400 ne fait rien
	await _mouse(Vector2(200.0, 200.0), true, false)
	_check(main._cmode == 0, "carrousel : un appui hors du collider ne prend pas la main")
	await _mouse(Vector2(200.0, 200.0), false, false)
	main.queue_free()
	await get_tree().process_frame

## B25 : le zoom d'une pile (CarrouselVerticalComponent + CarrouselDragBehavior vertical, SlotDetailEntity.cs:77-101) : 0,004 par pixel quelle que soit l'echelle, retour a 20 % par image.
func _check_stack_drag() -> void:
	_tag = "[pile-glisser]"
	await _new_game()
	var me: Dictionary = gm.G["players"][0]
	var r: Dictionary = (CardDB.rooms[0] as Dictionary).duplicate(true)
	r["faceDown"] = false
	(me["dungeon"] as Array).append([r, r.duplicate(true), r.duplicate(true)])
	board.refresh()
	for i in 3:
		await get_tree().process_frame
	board.skip_animations = false
	board._slot_zoom(0, (me["dungeon"] as Array).size() - 1)
	await _wait(0.6)
	if not _check(board._zoom != null and board._zoom.has_meta("stack"), "pile : le zoom de la pile ne s'ouvre pas"):
		return
	var st: Dictionary = board._zoom.get_meta("stack")
	var c: Vector2 = ((st["rect"] as Rect2).get_center())
	var m0: int = AudioManager.rec.size()
	await _mouse(c, true, false)
	await _mouse(c - Vector2(0, 50.0), false, true, MOUSE_BUTTON_MASK_LEFT) # 50 px vers le haut : indice 0,2
	await _mouse(c - Vector2(0, 100.0), false, true, MOUSE_BUTTON_MASK_LEFT)
	_check(absf(float(st["idx"]) - 0.4) < 1e-4, "pile : l'indice suit le pointeur a 0,004 par pixel (%s au lieu de 0,4)" % str(st["idx"]))
	await _mouse(c - Vector2(0, 100.0), false, false)
	var t := await _game_until(func(): return is_zero_approx(float(st["idx"])), 3.0) # retour a 0 : 10 images
	_check(t >= 0.0 and t <= 10.0 / 60.0 + 0.25, "pile : retour a la carte 0 en %.2f s de jeu (10 images attendues, pas 0,15 s fixe)" % t)
	await _mouse(c, true, false)
	await _mouse(c - Vector2(0, 300.0), false, true, MOUSE_BUTTON_MASK_LEFT) # 1,2 -> arrondi 1
	await _mouse(c - Vector2(0, 300.0), false, false)
	t = await _game_until(func(): return is_equal_approx(float(st["idx"]), 1.0), 3.0)
	_check(t >= 0.0 and AudioManager.rec.slice(m0).filter(func(e): return str(e).begins_with("sfx:ui_shuffle")) == ["sfx:ui_shuffle_left"], "pile : la carte 1 est choisie avec un son ui_shuffle_left, vu %s" % str(AudioManager.rec.slice(m0)))
	board.skip_animations = true

## B29 : l'ancien GO_FAST n'existe plus ; PASS_FAST ne sert que hors du flux de l'APK (plusieurs humains sur le meme ecran) ; solo et en ligne, aucune attente apres la barre de 3 s.
func _check_pass_fast() -> void:
	_tag = "[pass-fast]"
	await _new_game()
	var consts: Dictionary = board.get_script().get_script_constant_map()
	_check(not consts.has("GO_FAST") and is_equal_approx(float(consts["PASS_FAST"]), 0.45), "B29 : GO_FAST supprime, PASS_FAST = 0,45 s (hotseat seulement)")
	_check(board._apk_flow(), "B29 : un seul humain hors ligne = flux de l'APK (PASS_FAST jamais lu)")
	_check(is_equal_approx(float(consts["WINDOW_ADVENTURE"]), 3.0) and is_equal_approx(float(consts["WINDOW_STACK"]), 6.0), "B29 : barres de 3 s (aventure) et 6 s (pile), seules attentes du flux de l'APK")

## B18 : colonnes laterales (CreateColorPanel(SidePanelsBackColor, 0,85) : TopLeftPanelEntity.cs:110, OneOpponentDetail.cs:71, ChallengerDetail.cs:61). Mesure sur 42 frames APK : fond identique a 0 niveau pres ;
## l'ecart de luminosite etait en haut de la colonne droite : le panneau (des y 60) est PAR-DESSUS la barre haute (SidePanelLayer apres la couche Alpha), qui est a y 0, et la plaque de l'engrenage a y 0.
func _check_side_panels() -> void:
	_tag = "[panneaux-lateraux]"
	await _new_game()
	var panels: Array = board.get_children().filter(func(c): return c is ColorRect and (c as ColorRect).material == UiKit.premult_mat())
	if not _check(panels.size() == 2, "panneaux lateraux : %d panneaux a fusion premultipliee (2 attendus)" % panels.size()):
		return
	_check(is_equal_approx((panels[0] as ColorRect).color.a, 0.85) and (panels[0] as ColorRect).color.is_equal_approx(Color(UiKit.SIDE_PANELS, 0.85)), "panneaux lateraux : #180a18 a 0,85")
	_check(Rect2((panels[0] as ColorRect).position, (panels[0] as ColorRect).size) == Rect2(0, 0, 183, 1080), "panneau gauche : 183 x 1080 en (0, 0) (%s)" % str((panels[0] as ColorRect).get_rect()))
	var right := panels[1] as ColorRect
	_check(Rect2(right.position.x - Vp.shift_right(), right.position.y, right.size.x, right.size.y) == Rect2(1709, 60, 211, 1020), "panneau droit : OneOpponentDetail + ChallengerDetail, 211 de large des y 60 (%s)" % str(right.get_rect()))
	var bars: Array = board.get_children().filter(func(c): return c is TextureRect and (c as TextureRect).texture != null and str((c as TextureRect).texture.resource_path).ends_with("/bg_top.webp"))
	if _check(bars.size() == 1, "barre haute : %d" % bars.size()):
		_check((bars[0] as Control).position == Vector2.ZERO, "barre haute : en (0, 0) sans decalage (CreateInGameTopBar), pas (0, 1) : %s" % str((bars[0] as Control).position))
		_check((bars[0] as Control).get_index() < right.get_index(), "barre haute dessous le panneau droit (couche Alpha avant SidePanelLayer)")
	var gear: Array = board.find_children("*", "TextureRect", true, false).filter(func(c): return (c as TextureRect).texture != null and str((c as TextureRect).texture.resource_path).ends_with("/bt_options.webp"))
	if _check(gear.size() == 1, "plaque de l'engrenage : %d" % gear.size()):
		_check(is_zero_approx((gear[0] as Control).get_global_rect().position.y), "plaque de l'engrenage : haut a y 0 (frames APK : gris jusqu'a la rangee 60), pas y -2 (%s)" % str((gear[0] as Control).get_global_rect().position.y))
