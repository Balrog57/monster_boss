extends Control
## Main — menus clones de l'APK 2.2.6 (maquette 1920x1080 : coordonnees absolues relevees sur docs/reference/*.png).
## Ecran titre (TAP TO START) -> menu 2x2 -> HOW MANY PLAYERS? -> SELECT EXPANSIONS ; OPTIONS ; RULES.
## SINGLE PLAYER : 2/3/4 joueurs = vous + 1 a 3 IA ; 5/6 joueurs seulement avec Crash Landing coche (Match.setup_error).
## MULTIPLAYER : PLAY ONLINE / PLAY WITH FRIENDS (salon prive a code de 4 lettres) ; ecrans dans OnlineMenus.gd (clones de l'APK).
## IN-APP STORE supprime -> RULES ; tout est gratuit et debloque.
## WORLDWIDE (hors APK) : liste des salons publics du serveur, sans comptes ; CREATE PUBLIC GAME = NEW GAME avec le mode « public ».

## Extensions du wiki hors APK (proposees d'emblee, `use_extensions`). Seuls les paquets de CardDB.SHIPPED_SETS sont proposes (tuiles et _active_sets).
const EXT_PACKS := ["next-level", "minibosses", "crash-landing", "iod", "players-choice-wiki"]
## Paquet de l'APK dont les cartes ne se jouent QUE derriere la case wiki (Tools of Hero-Kind : l'APK ne les joue pas) : grise sans la case.
const WIKI_GATED := ["tools"]
## Paquets de l'APK (ExpansionScene) : le jeu de base est toujours present, les autres se combinent librement.
## Boutique supprimee. Tools utilise les effets du wiki.
const APK_DECKS := [
	{"id": "tools", "name": "TOOLS OF HERO KIND", "info": "20 item cards", "playable": true, "art": "tools_of_hero_front", "desc": "Adds 20 Item cards. One Item is revealed each turn: Heroes carry Power-Ups, and killing them earns the Reward. Includes 4 Rooms and 1 Spell."},
	{"id": "players-choice", "name": "THE PLAYER'S CHOICE", "info": "7 bosses, 3 epic heroes, 1 spell", "playable": true, "art": "the_players_choice_front",
		"details": ["7; NEW BOSSES", "3; NEW HEROS", "1; NEW SPELL"], # LocalMarket.cs:130-137 (Details, Info, DetailsExpanded)
		"desc": "An 11-card digital mini-expansion that includes seven new Bosses, three challenging Epic Heroes, and a game-changing Spell. These hard-to-find cards were only printed once, so we're bringing them back in digital form for your enjoyment!"},
	{"id": "hidden-heroes", "name": "HIDDEN HEROES", "info": "+40 new heroes", "playable": true, "art": "hidden_heroes_front",
		"details": ["40; NEW HEROES"], # LocalMarket.cs:139-148
		"desc": "For years a quiet group of mysterious heroes has labored in the shadows of Arcadia's dungeons. They've taken the quests others wouldn't take, slain the most terrifying monsters, braved the most gruesome traps. These Hidden Heroes have done Arcadia's dirty work, and now their time has finally come. An unlockable set of alternate Heroes defined by 40 backers of Digital Boss Monster Kickstarter campaign."},
	# Extension du wiki hors APK (livret docs/rules « The Next Level » + FAQ) : paquets de heros TNL (noirs, hybrides), defausse amorcee, main de depart de 7.
	{"id": "next-level", "name": "THE NEXT LEVEL", "info": "13 bosses, 43 rooms, 17 spells, 42 heroes - wiki", "playable": true, "art": "next_level_front",
		"details": ["115; NEW CARDS", "13; NEW BOSSES"]},
	# Extension du wiki hors APK, selectionnable seule (en plus de la bascule « Extensions du wiki » qui active tous les paquets wiki).
	{"id": "crash-landing", "name": "CRASH LANDING", "info": "3 bosses, 13 rooms, 5 spells, 12 heroes - wiki", "playable": true, "art": "crash_landing_front",
		"details": ["33; NEW CARDS", "5-6; PLAYERS"],
		"desc": "3 bosses, 13 rooms, 5 spells and 12 heroes. Unlocks 5 and 6 player games with compatible expansions: nobody is eliminated, and the game ends at 10 souls or when both hero decks run out."},
	# Extension du wiki hors APK (livret « Rise of the Minibosses » + guide officieux) : minibosses (niveaux 1-3), Coins, paquet de heros RMB, 3 Coins au depart.
	{"id": "minibosses", "name": "MINIBOSSES", "info": "12 bosses, 42 rooms, 15 spells, 42 heroes, 10 minibosses - wiki", "playable": true, "details": ["10; MINIBOSSES", "12; BOSSES"]},
	# Mini-extension du wiki hors APK (2017) : 24 Objets + 5 Boss, jouee par IodAbilities (meme mecanique d'Objets que Tools of Hero-Kind). Sans Crash Landing, les Objets Explorer et Banseer Bivan sont ecartes.
	{"id": "iod", "name": "IMPLEMENTS OF DESTRUCTION", "info": "5 bosses, 24 items - wiki", "playable": true, "details": ["5; BOSSES", "24; ITEMS"]},
	{"id": "players-choice-wiki", "name": "PLAYER'S CHOICE WIKI", "info": "4 rooms, 1 spell, 1 epic hero", "playable": true, "details": ["4; ROOMS", "1; SPELL", "1; EPIC HERO"], "desc": "Six extra cards from the wiki. Select The Player's Choice separately for the original 11 digital cards."},
]

const GameManager = preload("res://godot/scripts/GameManager.gd")
const OnlineClient = preload("res://godot/scripts/OnlineClient.gd")
const OnlineGameManager = preload("res://godot/scripts/OnlineGameManager.gd")
const Profile = preload("res://godot/scripts/Profile.gd")
const UiKit = preload("res://godot/scripts/UiKit.gd")
const CardGallery = preload("res://godot/scripts/CardGallery.gd")
const OnlineMenus = preload("res://godot/scripts/OnlineMenus.gd")
const CountDown = preload("res://godot/scripts/CountDown.gd")
const Variants = preload("res://godot/scripts/Variants.gd")
const CreditsScreen = preload("res://godot/scripts/CreditsScreen.gd")
const LoadingScene = preload("res://godot/scripts/LoadingScene.gd")
const TutorialOverlay = preload("res://godot/scripts/TutorialOverlay.gd")

const UI := "res://assets/ui/"
const FONT_A := "res://assets/fonts/arcadepix.fnt"   # texte plein (bandeaux, ON/OFF)
const FONT_B := "res://assets/fonts/arcadepix2.fnt"  # texte strie (boutons, libelles)
const GOLD := Color("cdb15f")
const LINK_DEAD_S := 20.0 # liaison de partie coupee depuis ce delai : modale « Connection problem » (sinon Godot reconnecte seul)
## Carrousel « HOW MANY PLAYERS? » : cartes de chaque éventail dans l'ordre de ControlsFactory.BossCardsDeck (:379-427).
## 5 et 6 (Crash Landing) : pas de frame APK, les trois boss CRL.
const FANS := {2: ["BMA006", "BMA002"], 3: ["BMA007", "BMA004", "BMA005"], 4: ["BMA007", "BMA002", "BMA001", "BMA006"], 5: ["CRL002", "CRL001"], 6: ["CRL001", "CRL002", "CRL003"]}

var game_manager: GameManager
var online: OnlineClient
var board: Control
var menus: OnlineMenus
var _web_packs := false
var _mounted := {}
var use_extensions := true # plus de case dans OPTIONS : jamais lu des reglages (les tests le posent)
var apk_decks: Array = [] # ids des paquets APK coches (voir APK_DECKS)
var variants: Array = [] # variantes de jeu du livret TNL cochees dans SELECT EXPANSIONS (Variants.IDS), seulement si use_extensions ; enregistrees dans le profil (Profile.load_variants)
var server_host := "http://127.0.0.1:8000"
var players := 2 # choix courant de « HOW MANY PLAYERS? »
var _setup_players := 2 # nombre de joueurs de l'ecran SELECT EXPANSIONS (pour le message d'erreur 5-6)
var dyn_root: Control # contenu redessine a chaque clic (eventails, tuiles)
var _tiles_live := false # l'ecran SELECT EXPANSIONS est affiche : glissement horizontal des tuiles (ExpansionScrollComponent)
var _tiles_box: Control
var _tx := 0.0 # x du defilement des tuiles (0 = debut)
var _tvel := 0.0
var _tdrag := false
var _tmoved := 0.0
var _tile_min := 0.0 # MaxLeft = -n x 331 + 1440 x 0,95 (ExpansionScrollComponent.cs:63) ; au-dela de 4 tuiles seulement
var _tile_scale := {} # id -> echelle courante de la tuile (1 ou 1,1 : selection, PurchaseItemButton.cs:20-33)
var _gray: ShaderMaterial
var _fade_layer: CanvasLayer # voile noir des transitions : survit a _clear()
var _fading := false
var profile := {"name": "Player", "avatar": "avatar_draculord"}
static var skip_loading := false # tests : pas de LoadingScene (le titre est affiche tout de suite)

func _ready() -> void:
	Vp.make_stage(self) # maquette 1920 x 1080 centree dans la fenetre (largeur utile 1440..1920, Vp.gd)
	game_manager = GameManager.new()
	add_child(game_manager)
	online = OnlineClient.new()
	add_child(online)
	menus = OnlineMenus.new(self)
	online.evicted.connect(_on_seat_taken)
	online.session_lost.connect(_on_session_lost)
	online.link_changed.connect(_on_link_changed)
	online.player_left.connect(_on_player_left)
	if OS.has_feature("web"):
		var origin = JavaScriptBridge.eval("window.location.origin")
		if origin != null and str(origin) != "" and str(origin) != "null":
			server_host = str(origin)
		_keep_screen_on()
		_touch_fullscreen_landscape()
		_web_packs = bool(JavaScriptBridge.eval("!!window.webAssets"))
		if _web_packs:
			JavaScriptBridge.eval("window.webAssets.start('cards')")
	var settings := Profile.load_settings()
	if not OS.has_feature("web") and settings.has("host") and str(settings["host"]) != "": # web : toujours l'origine de la page (un hote enregistre par une ancienne session ne compte pas)
		server_host = str(settings["host"])
	apk_decks = (settings.get("decks", []) as Array).filter(func(d): return _deck_playable(str(d)))
	variants = Profile.load_variants()
	profile = Profile.load_profile()
	Profile.check_force_play_tutorial() # Game.cs:119
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 128
	add_child(_fade_layer)
	if skip_loading: # tests : directement le titre, voile noir -> titre (0,5 s)
		show_title()
		var veil := ColorRect.new()
		veil.color = Color.BLACK
		veil.size = Vector2(Vp.width, 1080) # la couche du voile est dans la fenetre, pas dans la scene centree
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_layer.add_child(veil)
		var tw := create_tween()
		tw.tween_property(veil, "color:a", 0.0, 0.5)
		tw.tween_callback(veil.queue_free)
	else:
		_boot_loading()
	if OS.has_feature("web") and not OS.is_userfs_persistent(): # S-02 : navigation privee ou stockage bloque, user:// (IndexedDB) ne survit pas a l'onglet
		var warn := UiKit.label(_fade_layer, "Browser storage is blocked: settings and profile will not be saved.", 30, Color("ffb347"), Vector2(Vp.centre_offset(), 1020), 1920.0, UiKit.FONT_A, HORIZONTAL_ALIGNMENT_CENTER)
		var wt := warn.create_tween()
		wt.tween_interval(8.0)
		wt.tween_property(warn, "modulate:a", 0.0, 1.0)
		wt.tween_callback(warn.queue_free)

## Game.cs:56 -> LoadingScene (LoadingScene.cs:42-58) : l'ecran de chargement reste le temps de charger les ressources lourdes, puis To(IntroScene, ColorFade noir 1,0 s) = `go`.
## Godot charge a la demande : on prechauffe ici ce que l'intro et le menu lisent (IntroScene.Initialize) ; la transition de 1,0 s (0,5 s de fondu sur l'ecran de chargement) est celle de l'APK.
func _boot_loading() -> void:
	add_child(LoadingScene.new())
	await get_tree().process_frame
	for p in ["backgrounds/intro_bg.webp", "backgrounds/menu_bg.webp", "gradients/candle.webp", "gradients/monster_eyes.webp", "navigation/bm_logo.webp", "gradients/logo_small.webp", "gradients/torch.webp"]:
		load(UI + p)
	go(show_title)

## Window.AddFlags(KeepScreenOn) (AndroidActivity.cs:52) : API Screen Wake Lock du navigateur, seulement si elle existe (contexte securise, navigateur recent).
## Le verrou est rendu par le navigateur quand l'onglet est masque : on le redemande au retour (visibilitychange) et au premier appui si la 1re demande a ete refusee.
func _keep_screen_on() -> void:
	JavaScriptBridge.eval("(function(){var n=navigator;if(!('wakeLock' in n))return false;var s=null;var r=function(){if(s&&!s.released)return;n.wakeLock.request('screen').then(function(l){s=l;}).catch(function(){});};document.addEventListener('visibilitychange',function(){if(document.visibilityState==='visible')r();});document.addEventListener('pointerdown',r);r();return true;})()")
	JavaScriptBridge.eval("document.addEventListener('contextmenu',function(e){e.preventDefault();})") # le clic droit ne fait rien (I-06) : pas de menu du navigateur par-dessus le jeu

## I-22, AndroidActivity.cs:12-15 (ScreenOrientation.Landscape) + HideSoftKeys (immersif) : sur appareil tactile seulement (rien sur bureau), au premier appui
## (le plein ecran exige un geste de l'utilisateur) : plein ecran puis verrou paysage ; l'API est absente ou refuse (iOS, Firefox) -> echec silencieux.
func _touch_fullscreen_landscape() -> void:
	JavaScriptBridge.eval("(function(){if(!('ontouchstart' in window)||!window.matchMedia('(pointer: coarse)').matches)return;var go=function(){window.removeEventListener('pointerup',go,true);window.removeEventListener('touchend',go,true);try{var e=document.documentElement;var r=(e.requestFullscreen||e.webkitRequestFullscreen||function(){return Promise.reject();}).call(e);Promise.resolve(r).then(function(){return screen.orientation.lock('landscape');}).catch(function(){});}catch(x){}};window.addEventListener('pointerup',go,true);window.addEventListener('touchend',go,true);})()")

func _clear() -> void:
	for c in get_children():
		if c != game_manager and c != online and c != _fade_layer:
			c.queue_free()
	board = null
	_tiles_live = false
	_count_live = false
	if _ctw != null:
		_ctw.kill() # le retour du carrousel ne doit plus toucher des eventails liberes
	_cfans.clear()
	_cmode = 0

func _deck_playable(id: String) -> bool:
	for d in APK_DECKS:
		if str((d as Dictionary)["id"]) == id:
			return bool((d as Dictionary)["playable"]) and CardDB.is_shipped(id)
	return false

func _active_sets() -> Array:
	# Les paquets du wiki ne comptent que si use_extensions (vrai par defaut, faux seulement dans les tests).
	var sets: Array = apk_decks.filter(func(d): return CardDB.is_shipped(str(d)) and (use_extensions or not (EXT_PACKS.has(d) or WIKI_GATED.has(d))))
	if sets.has("tools") and CardDB.is_shipped(ThkAbilities.SET_ID):
		sets.append(ThkAbilities.SET_ID) # case wiki cochee : les Objets et les salles THK se jouent (ThkAbilities)
	if use_extensions:
		for v in Variants.IDS:
			if variants.has(v):
				sets.append(Variants.token(v)) # variantes de jeu : jetons « <id>-wiki » dans `sets` (Match.new_match les range dans G.variants ; salons : create.sets)
	return sets

# --- transitions ----------------------------------------------------------------

## ColorFadeTransition(noir, NormalTransitionsTime 1,0 s) des Push / Pop entre menus : noir 0 -> 1 en 0,5 s sur l'ecran source, `swap` change d'ecran, puis noir 1 -> 0 en 0,5 s,
## lineaire (DBMBaseScene.cs:19 ; ColorFadeTransition.cs:40-47,61 ; ScreenTransition.cs:28,109). Une transition en cours refuse tout nouvel ordre (ScreenContextManager.cs:233-236).
## Les Push / Pop / To sans transition = coupure nette (ScreenContextManager.cs:237-240 ; fleche de retour : ControlsFactory.cs:238 ; Expansions -> partie : ExpansionScene.cs:117-128) appellent show_* directement.
func go(swap: Callable) -> void:
	if _fading:
		return
	_fading = true
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.size = Vector2(Vp.width, 1080)
	_fade_layer.add_child(veil) # mouse_filter STOP par defaut : aucun clic pendant la transition
	var tw := create_tween()
	tw.tween_property(veil, "color:a", 1.0, 0.5)
	tw.tween_callback(func():
		swap.call()
		if not is_instance_valid(veil):
			_fading = false
			return
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE) # W-19 : le nouvel ecran est deja visible, un clic pendant l'eclaircie ne doit pas etre avale par le voile
	tw.tween_property(veil, "color:a", 0.0, 0.5)
	tw.tween_callback(func():
		veil.queue_free()
		_fading = false) # la navigation reste refusee jusqu'a la fin du fondu (ScreenContextManager.cs:233-236,372-400)

func is_fading() -> bool:
	return _fading

## Echap = touche Retour Android (AndroidActivity.cs:52-71 : NavigatedBack de la scene ouverte). Boite modale d'abord (OK / CANCEL : MessageBoxScene.cs:138-152),
## puis la fleche « Back » visible la plus haute de l'arbre (menus, credits, regles, galerie, reglages en jeu), sinon le plateau (BoardUI.back_pressed).
## Un champ de saisie qui a le focus garde la touche.
func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and _count_live and not _fading and (k.keycode == KEY_LEFT or k.keycode == KEY_RIGHT):
		get_viewport().set_input_as_handled()
		_count_step(1 if k.keycode == KEY_RIGHT else -1) # CarrouselDragBehavior.cs:74-85 : flechees maintenues = un pas apres l'autre
		return
	if k == null or not k.pressed or k.echo or k.keycode != KEY_ESCAPE or _fading:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var target: Node = null
	for n in ["DeckPopup", "ConfirmationBox", "MessageBox"]:
		var box := find_child(n, true, false)
		if box != null and not box.is_queued_for_deletion():
			target = box if n == "DeckPopup" else box.find_child("Cancel" if n == "ConfirmationBox" else "Ok", true, false)
			break
	if target == null:
		var backs := find_children("Back", "TextureButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion())
		if not backs.is_empty():
			target = backs.back()
		elif board != null and is_instance_valid(board) and board.has_method("back_pressed"):
			get_viewport().set_input_as_handled()
			board.back_pressed()
			return
	if target is BaseButton:
		get_viewport().set_input_as_handled()
		(target as BaseButton).pressed.emit()
	elif target != null: # fenetre « ? » des paquets : un clic hors de la boite la ferme
		get_viewport().set_input_as_handled()
		target.queue_free()

# --- widgets ---------------------------------------------------------------

const BG_OFFSET := Vector2(-2, 0)

func _bg(path: String) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # ControlsFactory.CreateBackground : AddressMode.PointClamp
	if ResourceLoader.exists(path):
		t.texture = load(path)
	# Les fonds font 1920 x 1081 et l'APK les pose a taille native, centres (Origin centre) : plus de squash 1081 -> 1080 ; decalage mesure sur les frames (menu, titre, carte du monde)
	t.position = BG_OFFSET
	t.size = t.texture.get_size() if t.texture != null else Vector2(1920, 1081)
	# PointClamp prolonge le dernier texel dans la marge due au décalage.
	if t.texture != null and t.position.x + t.size.x < 1920.0:
		var strip := AtlasTexture.new()
		strip.atlas = t.texture
		strip.region = Rect2(t.size.x - 1, 0, 1, t.size.y)
		var edge := TextureRect.new()
		edge.texture = strip
		edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		edge.position = Vector2(t.size.x, 0)
		edge.size = Vector2(1920.0 - t.position.x - t.size.x, t.size.y)
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_child(edge)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

# --- widgets APK (positions absolues en 1920x1080) -------------------------------

func _font(path: String) -> Font:
	return load(path) as Font

var _atlas_material: ShaderMaterial

func _atlas_blend() -> ShaderMaterial:
	if _atlas_material == null:
		_atlas_material = ShaderMaterial.new()
		_atlas_material.shader = preload("res://godot/scripts/AtlasBlend.gdshader")
	return _atlas_material

func _tex(path: String, pos: Vector2, sz: Vector2 = Vector2.ZERO) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(UI + path)
	if path in ["gradients/candle.webp", "gradients/torch.webp", "gradients/logo_small.webp", "gradients/monster_eyes.webp", "navigation/bm_logo.webp"]:
		t.material = _atlas_blend()
	if sz != Vector2.ZERO:
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.size = sz
	t.position = pos
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## Texte centre dans le rectangle (pos, sz).
func _lbl(text: String, size: int, color: Color, pos: Vector2, sz: Vector2, font: String = FONT_B, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font(font))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = pos
	l.size = sz
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Zone cliquable invisible.
func _hit(pos: Vector2, sz: Vector2, cb: Callable, sfx: String = "ui_button_select") -> Button:
	var b := Button.new()
	for n in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(n, StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = sz
	if sfx != "":
		b.button_down.connect(func(): AudioManager.play_sfx(sfx)) # le son part a l'appui, pas au relachement (ButtonBaseEntity.SetPressedState :185)
	b.pressed.connect(cb)
	return b

func _img_btn(normal: String, pressed: String, pos: Vector2, cb: Callable, sz: Vector2 = Vector2.ZERO, sfx: String = "ui_button_select") -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load(UI + normal)
	b.texture_pressed = load(UI + pressed)
	if sz != Vector2.ZERO:
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.size = sz
	b.position = pos
	b.button_down.connect(func(): AudioManager.play_sfx(sfx)) # ButtonBaseEntity.SetPressedState (:185)
	b.pressed.connect(cb)
	return b

## BlinkBehavior (WaveEngine) : opacite lineaire 0 -> 1 en `d` s puis 1 -> 0 en `d` s, en boucle (BlinkBehavior.cs:36-60).
var _eye_blink: Tween
var _tap_blink: Tween

func _blink(n: CanvasItem, d: float) -> Tween:
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "modulate:a", 1.0, d)
	tw.tween_property(n, "modulate:a", 0.0, d)
	return tw

## Decor commun (menu_bg + torches + logo) ; back = fleche verte en haut a gauche (Callable invalide = pas de fleche).
## Logo : CreateLogo(false) = logo_small a taille native, haut-centre a y = 10 (ControlsFactory.cs:292-315 ; MainMenuScene, OptionsScene, PlayerNumberScene... tous l'utilisent).
## online : ExpansionScene en ligne = multiplayer_bg, sans torches (ExpansionScene.cs:76-103).
func _apk_screen(back: Callable, online: bool = false) -> void:
	_clear()
	add_child(_bg(UI + ("backgrounds/multiplayer_bg.webp" if online else "backgrounds/menu_bg.webp")))
	for x in ([] if online else [712.5, 994.5]): # torch.webp 221 x 253 centree en (583 | 865 ; 820) + 240 (ControlsFactory.CreateTorch)
		add_child(_tex("gradients/torch.webp", Vector2(x, 693.5))) # torches statiques (ControlsFactory.cs:330-344), aucun scintillement
	add_child(_tex("gradients/logo_small.webp", Vector2(616, 10)))
	if back.is_valid():
		# CreateEmptyBackButton place le centre du sprite de 121 x 98 en (80, 70).
		var bk := _img_btn("buttons/back_bt.webp", "buttons/back_bt_pressed.webp", Vector2(19.5, 21), back, Vector2.ZERO, "ui_button_goback")
		bk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		bk.material = _atlas_blend()
		bk.name = "Back"
		add_child(bk)
		Vp.edge(bk, Vp.LEFT) # ControlsFactory.CreateEmptyBackButton (cs:243-254) : bord gauche

func _band(text: String) -> void:
	add_child(_tex("gradients/bg_txt.webp", Vector2(394, 298)))
	add_child(_lbl(text, 21, GOLD, Vector2(394, 298), Vector2(1132, 64), FONT_A))

func _ok_btn(cb: Callable) -> void:
	var ok := _img_btn("buttons/ok_bt.webp", "buttons/ok_bt_pressed.webp", Vector2(1697, 960), cb)
	add_child(ok)
	Vp.edge(ok, Vp.RIGHT) # ControlsFactory.CreateOkButton (cs:264-268) : bas / bord droit

# --- ecran titre -------------------------------------------------------------------

func show_title() -> void:
	_clear()
	AudioManager.play_music("music_main")  # APK IntroScene
	add_child(_bg(UI + "backgrounds/intro_bg.webp"))
	for x in [620, 1290]:
		var c := _tex("gradients/candle.webp", Vector2(x, 680) - Vector2(391, 391) * 0.5) # CreateCandle : Origin = Center
		add_child(c)
	var eyes := _tex("gradients/monster_eyes.webp", Vector2(955, 760) - Vector2(114, 53) * 0.5)
	eyes.modulate.a = 0.0 # invisibles au depart : BlinkBehavior(5 s), Opacity MinOpacity 0 (IntroScene.cs:49-55, BlinkBehavior.cs:36-60)
	add_child(eyes)
	_eye_blink = _blink(eyes, 5.0)
	add_child(_tex("navigation/bm_logo.webp", Vector2(534, 80))) # taille native 852 x 344, haut-centre a (960, 80) : CreateLogo(true)
	var tap := _lbl("TAP TO START", 21, Color("bfca7a"), Vector2(547, 598), Vector2(400, 43), FONT_A)
	tap.scale = Vector2(2, 2) # IntroScene.cs:57 : CreateArcadepixTB, echelle 2
	tap.modulate.a = 0.0
	add_child(tap)
	_tap_blink = _blink(tap, 0.3) # BlinkBehavior(0,3 s) (IntroScene.cs:59)
	var tap_hit := _hit(Vector2.ZERO, Vector2(1920, 1080), func(): go(show_menu), "")
	tap_hit.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS # le titre part a l'appui (IntroScene.cs:66,69-73,111-112)
	add_child(tap_hit) # IntroScene.cs:107-114 (ColorFade 1,0 s) ; aucun son au tap (IntroScene.cs ne joue que la musique, :84)

# --- menu principal ----------------------------------------------------------

## Bouton pierre noire (button.webp) : sprite a taille native 504 x 192, coin haut-gauche a `pos` ; icone a ipos (relatif au sprite, isz = taille si redimensionnee) ; texte centre en x = tcx, releves par correlation sur 11_menu.png
## (sprites en (458|988, 314|524), icones boss/multi/options en (489,369) (1014,377) (482,581)).
func _stone_btn(text: String, icon: String, ipos: Vector2, tcx: float, pos: Vector2, cb: Callable, isz: Vector2 = Vector2.ZERO) -> void:
	var b := _img_btn("buttons/button.webp", "buttons/button_pressed.webp", pos, cb)
	var ic := _tex("navigation/" + icon, ipos, isz)
	b.add_child(ic)
	# ButtonWithDecoratorEntity.cs:39 conserve les avances de la police native.
	var lb := _lbl(text, 21, Color.WHITE, Vector2(tcx - 249, 7.5), Vector2(332, 120), FONT_A)
	lb.scale = Vector2.ONE * 1.5
	b.add_child(lb)
	# appui : texte et icone descendent de 3 px, pas de changement de couleur (ButtonWithDecoratorEntity.cs:49-51)
	var ic_y := ic.position.y
	var lb_y := lb.position.y
	b.button_down.connect(func():
		ic.position.y = ic_y + 3.0
		lb.position.y = lb_y + 3.0)
	b.button_up.connect(func():
		if b.get_global_rect().has_point(b.get_global_mouse_position()):
			b.texture_normal = b.texture_pressed # StayPressed (ButtonBaseEntity.cs:201) : le bouton reste enfonce pendant le fondu
		else: # relache hors du bouton : SetReleasedState pose le texte 3 px AU-DESSUS de l'origine (ButtonWithDecoratorEntity.cs:54-57)
			ic.position.y = ic_y - 3.0
			lb.position.y = lb_y - 3.0)
	add_child(b)

## Seul l'export Web fractionné diffère les textures. Ne jamais interroger
## CardDB avant le montage : il mémorise aussi les recherches infructueuses.
func _with_pack(key: String, action: Callable) -> Callable:
	if not _web_packs or _mounted.has(key):
		return action
	return _open_with_pack.bind(key, action)

func _open_with_pack(key: String, action: Callable) -> void:
	if _fading:
		return
	if not _mounted.has(key):
		_fading = true
		JavaScriptBridge.eval("window.webAssets.start('%s')" % key)
		var query := "window.webAssets.percent('%s')" % key
		var percent := int(JavaScriptBridge.eval(query))
		var overlay := ColorRect.new()
		overlay.color = Color(0, 0, 0, 0.8)
		overlay.size = Vector2(Vp.width, 1080)
		_fade_layer.add_child(overlay)
		var label := menus._t("", 2.0, GOLD, Vector2(0, 450), Vp.width, HORIZONTAL_ALIGNMENT_CENTER)
		overlay.add_child(label)
		var cancel := UiKit.stone_button(overlay, "CANCEL", Vector2(Vp.width / 2.0 - 273, 560))
		cancel.pressed.connect(overlay.queue_free)
		while percent >= 0 and percent < 100:
			label.text = "LOADING %s... %d%%" % [key.to_upper(), percent]
			await get_tree().create_timer(0.1).timeout
			if not is_instance_valid(overlay) or overlay.is_queued_for_deletion():
				_fading = false
				return
			percent = int(JavaScriptBridge.eval(query))
		if percent < 0 or not ProjectSettings.load_resource_pack("/%s.zip" % key, false):
			label.text = "DOWNLOAD FAILED. PLEASE TRY AGAIN."
			await overlay.tree_exited
			_fading = false
			return
		_mounted[key] = true
		overlay.queue_free()
		_fading = false
	action.call()

func show_menu() -> void:
	online.stop_lobby_poll()
	online.stop_state_poll()
	# aucune musique ici : l'APK ne lance music_main qu'a IntroScene.cs:84 (ecran titre, show_title) et ne l'arrete jamais
	_apk_screen(func(): go(show_title)) # la fleche du menu appelle NavigatedBack = Pop ColorFade (MainMenuScene.cs:49-54,199-202)
	_stone_btn("SINGLE PLAYER", "boss_icon.webp", Vector2(31, 55), 294.25, Vector2(458, 314), _with_pack("cards", _solo_pressed)) # MainMenuScene.cs:84-87
	_stone_btn("MULTIPLAYER", "boss_multi_icon.webp", Vector2(26, 63), 328.625, Vector2(988, 314), _with_pack("cards", go.bind(show_multi))) # MainMenuScene.cs:92-104
	_stone_btn("OPTIONS", "options_icon.webp", Vector2(24, 57), 269.125, Vector2(458, 524), func():
		_logo_stale = false
		go(show_options)) # MainMenuScene.cs:107-112
	_stone_btn("RULES", "rules_icon.webp", Vector2(23, 46), 308, Vector2(988, 524), _with_pack("rules", go.bind(show_rules)), Vector2(96, 96)) # icone 64 -> 96 px : encre 80 px de haut comme inapp_icon (60 x 81) ; emplacement du store : MainMenuScene.cs:114-119

# --- solo : HOW MANY PLAYERS? -------------------------------------------------

## SINGLE PLAYER (MainMenuScene.cs:60-88) : au 1er lancement l'APK propose le tutoriel (OK -> GamePlayTutScene sans transition ; CANCEL -> drapeau a faux, puis le choix
## du nombre de joueurs) ; ensuite le bouton va directement a HOW MANY PLAYERS?.
func _solo_pressed() -> void:
	if not Profile.first_gameplay():
		go(show_solo_count)
		return
	_confirm_box("TUTORIAL", "DO YOU WANT TO PLAY A TUTORIAL GAME?", start_tutorial, func():
		Profile.set_first_gameplay(false)
		go(show_solo_count))

## ConfirmationBoxScene : meme boite que OnlineMenus.msg_box (voile 0,7, bande winner_bg, titre dore sur bg_txt, message x 1,5) avec deux boutons OK / CANCEL
## (ConfirmationBoxScene.cs : centres a 0,35 et 0,65 de la largeur, 0,56 de la hauteur = (744 ; 604,8) et (1176 ; 604,8)).
func _confirm_box(title: String, text: String, ok: Callable, cancel: Callable) -> Control:
	var dim := ColorRect.new()
	dim.name = "ConfirmationBox"
	dim.color = Color(0, 0, 0, 0.7)
	dim.size = Vector2(1920, 1080)
	add_child(dim)
	UiKit.cross_fade_in(dim)
	dim.add_child(_tex("gradients/winner_bg.webp", Vector2(960.0 - 956.5, 486.0 - 94.0), Vector2(1913.0, 188.0)))
	dim.add_child(_tex("gradients/bg_txt.webp", Vector2(394, 75.6 - 32.0)))
	var tl := menus._t(title.to_upper(), 2.0, GOLD, Vector2(394, 75.6 - 32.0), 1132.0, HORIZONTAL_ALIGNMENT_CENTER)
	tl.size.y = 64.0
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dim.add_child(tl)
	var ml := menus._t(text, 1.5, Color.WHITE, Vector2(160, 480.6 - 40.0), 1600.0, HORIZONTAL_ALIGNMENT_CENTER)
	ml.size.y = 80.0
	ml.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ml.name = "Message"
	dim.add_child(ml)
	for spec in [["Ok", "OK", 744.0, ok], ["Cancel", "CANCEL", 1176.0, cancel]]:
		var cb: Callable = spec[3]
		var b := TextureButton.new()
		b.texture_normal = load(UI + "ingame/bt_apply_effects.webp")
		b.texture_pressed = load(UI + "ingame/bt_apply_effects_pressed.webp")
		b.position = Vector2(float(spec[2]) - 200.0, 604.8 - 51.5)
		b.focus_mode = Control.FOCUS_NONE
		b.name = str(spec[0])
		var l := menus._t(str(spec[1]), 1.5, Color.WHITE, Vector2.ZERO, 400.0, HORIZONTAL_ALIGNMENT_CENTER)
		l.size.y = 103.0
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		b.button_down.connect(func():
			AudioManager.play_sfx("ui_button_select")
			l.position.y += 3.0) # shiftTextWhenPressed (ButtonWithLabelEntity.cs:25-28 ; ConfirmationBoxScene.cs:91)
		b.button_up.connect(func(): l.position.y -= 3.0)
		b.pressed.connect(func():
			dim.queue_free()
			cb.call())
		dim.add_child(b)
	return dim

## Partie tutoriel (GamePlayTutScene) : pioches forcees (GameManager.start_tutorial), TutorialOverlay monte sur le plateau AVANT setup().
func start_tutorial() -> void:
	Profile.set_first_gameplay(false) # GamePlayTutScene.cs:79-86 : le constructeur consomme le drapeau
	_clear()
	game_manager.start_tutorial()
	_open_board(game_manager, true)

## mode : "solo" (vous + IA), "online" (NEW GAME : salon prive, nombre de sieges),
## "public" (CREATE PUBLIC GAME de WORLDWIDE : meme parcours, salon visible dans la liste).
func show_solo_count(mode: String = "solo", keep: bool = false) -> void:
	if not keep:
		players = 2 # PlayerNumberScene.cs:32 : la selection repart de 2 a chaque entree ; la fleche de SELECT EXPANSIONS (Pop) garde le choix
	_apk_screen(func(): _count_back(mode))
	_band("HOW MANY PLAYERS?")
	players = mini(players, Match.max_players(_active_sets())) # 5-6 : seulement si Crash Landing est coche
	dyn_root = Control.new()
	add_child(dyn_root)
	_draw_fans()
	_fan_entry()
	_ok_btn(func(): go(func(): show_setup(players, mode))) # PlayerNumberScene.cs:48-54 (ColorFade 1,0 s)
	_count_live = true

## Cartouche sombre a bord colore (le decor du menu est clair) ; police par defaut (accents et guillemets absents de arcadepix).
func _note_box(node_name: String, text: String, border: Color, font_color: Color, pos: Vector2, sz: Vector2) -> Panel:
	var box := Panel.new()
	box.name = node_name
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.07, 0.94)
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	box.add_theme_stylebox_override("panel", sb)
	box.position = pos
	box.size = sz
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", font_color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = sz - Vector2(24, 0)
	l.position = Vector2(12, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return box

func _count_back(mode: String) -> void:
	match mode:
		"online": show_friends()
		"public": menus.show_public()
		_: show_menu()

var _count_live := false # ecran « HOW MANY PLAYERS? » affiche : le carrousel reagit aux fleches et au glisser
const COUNT_BASE := Vector2(960.0, 626.0)   # centre du carrousel (PlayerNumberSelectionEntity) ; cartes de cote calees sur la frame APK au pixel pres (decalage mesure par recouvrement des 3 eventails : -378 / +382 et y -31 au lieu des +-380 / -30 du C#, rotations et pivot des cartes)
const COUNT_SLOTS := [Vector2(0, 120), Vector2(-378, -31), Vector2(0, 0), Vector2(382, -31), Vector2(0, 120)] # CarrouselInfiniteComponent.InitializeValues : positions, echelles, ordres, opacites des 5 rangs
const COUNT_SCALES := [0.0, 0.7, 0.77, 0.7, 0.0]
const COUNT_ORDERS := [1.0, 0.9, 0.0, 0.9, 1.0]
const COUNT_OPAC := [0.0, 1.0, 1.0, 1.0, 0.0]
const COUNT_DRAG := 0.004 # CarrouselDragBehavior.cs:59-118 : 0,004 indice par pixel ; 1 px virtuel = 1 px a 1920 x 1080 (StretchMode.Uniform sur 1440 x 1080, Game.cs:26-49)
const COUNT_TAP_SLOP := 16.0 # un appui qui bouge moins est un tap (TouchTap) : MoveLeft / MoveRight selon le cote (PlayerNumberSelectionEntity.cs:85-103)
var _cfans: Array = [] # un eventail par carte de la liste de l'APK (la couronne x 2 : 2, 3, 4, 2, 3, 4)
var _cidx := 0.0 # CarrouselComponent.Index : flottant, circulaire sur _cfans.size()
var _clast := 0 # lastIndex : dernier indice arrondi, il declenche le son et la selection
var _cmode := 0 # CarrouselDragStates : 0 repos (Pressed), 1 glisser (Draggin), 2 retour anime (Released / MoveLeft / MoveRight)
var _cdrag_x := 0.0
var _cdrag_i0 := 0.0
var _ctw: Tween
var _cgold: Label
var _cgold_bg: TextureRect

## Fleche gauche / droite (CarrouselDragBehavior.cs:74-85) : seulement au repos, une touche maintenue enchaine les pas.
func _count_step(d: int) -> void:
	if _cmode == 0:
		_count_move(d)

## MoveLeft / MoveRight : l'indice bouge de 0,01 puis revient a l'entier du dessous / du dessus (cs:86-103).
func _count_move(d: int) -> void:
	_cmode = 2
	_count_set(_cidx + 0.01 * float(d))
	_count_settle(int(ceilf(_cidx)) if d > 0 else int(floorf(_cidx)))

## DoCarouselIndexAnimation (cs:109-121) : l'indice tend vers `dest` de 20 % de l'ecart par image, calage a 0,05 ; puis retour au repos.
func _count_settle(dest: int) -> void:
	_ctw = UiKit.tween_index(self, _cidx, float(dest), _count_set)
	if _ctw == null:
		_cmode = 0
	else:
		_ctw.finished.connect(func(): _cmode = 0)

## CarrouselDragBehavior.cs:59-118 : appui dans le collider 1200 x 400 = l'indice suit le pointeur (0,004 par pixel) ; relache = retour a l'entier le plus proche ;
## un tap sur le cote gauche / droit (a plus de 1/6 de la largeur du centre) = un pas.
func _count_drag(ev: InputEvent) -> void:
	var rect := Rect2(360, 425, 1200, 400)
	if not (ev is InputEventMouse):
		return
	var p: Vector2 = (make_input_local(ev) as InputEventMouse).position # repere de la maquette 1920 x 1080
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			if _cmode == 0 and not _fading and rect.has_point(p):
				_cmode = 1
				_cdrag_x = p.x
				_cdrag_i0 = _cidx
		elif _cmode == 1:
			_cmode = 2
			if absf(p.x - _cdrag_x) < COUNT_TAP_SLOP and absf(p.x - COUNT_BASE.x) > rect.size.x / 6.0:
				_count_move(1 if p.x > COUNT_BASE.x else -1)
			else:
				_count_settle(UiKit.round_even(_cidx))
	elif ev is InputEventMouseMotion and _cmode == 1:
		_count_set(_cdrag_i0 + (_cdrag_x - p.x) * COUNT_DRAG)

## CarrouselComponent.Index (cs:30-47) : modulo la taille de la liste, puis UpdateValues (cs:98-141) : le son et la selection suivent l'indice ARRONDI.
func _count_set(v: float) -> void:
	if _cfans.is_empty():
		return
	_cidx = fposmod(v, float(_cfans.size()))
	var r := UiKit.round_even(_cidx)
	if r != _clast:
		AudioManager.play_sfx("ui_shuffle_left" if r > _clast else "ui_shuffle_right") # cs:123-131 (le passage 5 -> 0 de la couronne joue donc _right, comme l'APK)
		_clast = r
		_count_select(r)
	_count_layout()

## IndexChanged (PlayerNumberSelectionEntity.cs:65-81) : la carte `r` est choisie (Select), les autres rendues ternes (UnSelect) ; chiffre dore au centre.
func _count_select(r: int) -> void:
	var ring := _count_ring()
	if r < _cfans.size():
		players = int(ring[r % ring.size()])
		_cgold.text = str(players)
	for j in _cfans.size():
		var old: Control = _cfans[j]
		var sel := j == r
		if bool(old.get_meta("sel")) == sel:
			continue
		var f := _count_make(j, sel, float(old.get_meta("u")))
		f.z_index = old.z_index
		dyn_root.add_child(f)
		dyn_root.remove_child(old)
		old.queue_free()
		_cfans[j] = f
		var tw := f.create_tween() # ScaleEffectBehavior 0,3 s : 0,7 -> 1 a la selection, 1 -> 0,7 sinon ; chiffre lateral en fondu de 0,1 s (PlayerNumberDeckEntity.cs:62-63)
		tw.tween_method(func(u: float):
			f.set_meta("u", u)
			_count_layout(), float(f.get_meta("u")), 1.0 if sel else 0.7, 0.3)
		if not sel:
			var num: Control = f.get_node("Num")
			num.modulate.a = 0.0
			num.create_tween().tween_property(num, "modulate:a", 1.0, 0.1)

## Place les 4 cartes visibles (CarrouselComponent.UpdateValues + ApplyEffects) : position, echelle, ordre et opacite interpoles entre deux rangs voisins.
func _count_layout() -> void:
	var n := _cfans.size()
	if n == 0:
		return
	var base := int(_cidx)
	var dec := 1.0 - (_cidx - float(base)) # decIndex
	for f in _cfans:
		(f as Control).visible = false
	for e in 4:
		var f: Control = _cfans[posmod(base - 1 + e, n)] # cardIndex = (int)index + 1 - 2
		f.visible = true
		f.position = COUNT_BASE + (COUNT_SLOTS[e] as Vector2).lerp(COUNT_SLOTS[e + 1], dec)
		f.scale = Vector2.ONE * lerpf(COUNT_SCALES[e], COUNT_SCALES[e + 1], dec) * float(f.get_meta("u")) / float(f.get_meta("nat"))
		f.modulate.a = lerpf(COUNT_OPAC[e], COUNT_OPAC[e + 1], dec)
		f.z_index = roundi((1.0 - lerpf(COUNT_ORDERS[e], COUNT_ORDERS[e + 1], dec)) * 10.0) # LocalDrawOrder : le plus petit est devant

## Un eventail de la liste : choisi (ouvert, 300,7 px de haut a l'echelle 0,77) ou terne (ferme, 190 px a 0,7 x 0,7), avec le chiffre blanc au-dessus.
func _count_make(j: int, sel: bool, u: float) -> Control:
	var ring := _count_ring()
	var n: int = int(ring[j % ring.size()])
	var f := _fan(Vector2.ZERO, 300.7 if sel else 190.0, FANS[n], sel)
	f.set_meta("fan", n)
	f.set_meta("sel", sel)
	f.set_meta("u", u) # echelle de l'eventail lui-meme (ScaleEffectBehavior, 0,7 -> 1)
	f.set_meta("nat", 0.77 if sel else 0.49) # echelle totale (rang x eventail) a laquelle ses pixels ont ete mesures
	if not sel:
		var num := _lbl(str(n), 32, Color.WHITE, Vector2(-36, -181), Vector2(80, 44), FONT_A) # arcadepix blanc (PlayerNumberDeckEntity.cs:66) ; 32 px donne l'encre 21 x 21 mesuree sur la capture APK (a 42 px : 28 x 28)
		num.name = "Num"
		f.add_child(num)
	return f

## Nombres proposes : 2-4, plus 5-6 quand Crash Landing est coche.
func _count_ring() -> Array:
	return [2, 3, 4, 5, 6] if Match.max_players(_active_sets()) >= 5 else [2, 3, 4]

## Carrousel (4 | 2 | 3, ou 6 | 2 | 3 ... avec 5-6) : l'eventail du centre est le choix courant (colore), les autres sont ternes. La liste est celle de l'APK
## (PlayerNumberSelectionEntity : 2, 3, 4, 2, 3, 4) ; l'indice flottant `_cidx` place chaque eventail a chaque changement (voir _count_layout).
func _draw_fans() -> void:
	if _ctw != null:
		_ctw.kill()
	_cmode = 0
	for c in dyn_root.get_children():
		dyn_root.remove_child(c)
		c.queue_free()
	var ring := _count_ring()
	_cidx = float(ring.find(players))
	_clast = int(_cidx)
	_cfans.clear()
	for j in ring.size() * 2:
		var f := _count_make(j, j == _clast, 1.0 if j == _clast else 0.7)
		dyn_root.add_child(f)
		_cfans.append(f)
	_cgold_bg = _tex("navigation/bg_number.webp", Vector2(921.5, 367.9)) # PlayerNumberSelectionEntity.cs:55-60 : centre (960 ; 626,4 - 220), 77 x 77
	_cgold_bg.z_index = 20
	dyn_root.add_child(_cgold_bg)
	_cgold = _lbl(str(players), 63, GOLD, Vector2(918.5, 365.9), Vector2(77, 77), FONT_A)
	_cgold.z_index = 20
	dyn_root.add_child(_cgold)
	_count_layout()

## Entree de l'ecran : PlayerNumberScene.Start -> HideNumber (0,1 s) puis ScaleIn 0,7 -> 1 (0,3 s, CubicEase) puis ExpandTask (0,3 s, BackEase Out 0,6)
## (PlayerNumberScene.cs:60 ; PlayerNumberDeckEntity.cs:68,73-82 ; ControlsFactory.cs:408-420).
func _fan_entry() -> void:
	for f in dyn_root.get_children():
		if not f.has_meta("sel") or not bool(f.get_meta("sel")):
			continue
		f.set_meta("u", 0.7) # l'eventail choisi grossit de 0,7 a 1 (ScaleEffectBehavior : _count_layout lit « u »)
		_count_layout()
		f.create_tween().tween_method(func(u: float):
			f.set_meta("u", u)
			_count_layout(), 0.7, 1.0, 0.3).set_delay(0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		var tw := f.create_tween().set_parallel(true)
		for t in f.get_children():
			if not t.has_meta("close"):
				continue
			var cl: Array = t.get_meta("close")
			var open_pos: Vector2 = t.position
			var open_rot: float = t.rotation
			t.position = cl[0]
			t.rotation = cl[1]
			UiKit.tween_back(tw, t, "position", open_pos, 0.3, 0.6, true).set_delay(0.4)
			UiKit.tween_back(tw, t, "rotation", open_rot, 0.3, 0.6, true).set_delay(0.4)

func _fan(c: Vector2, h: float, ids: Array, sel: bool) -> Control:
	var root := Control.new()
	root.position = c
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# OpponentsExpandBehavior.cs : les listes a 4 cartes servent quel que soit le nombre (InitializeValues tourne avant la liste), la selection est « ouverte ».
	var sep := 50.0 * (0.78 if sel else 0.6) # separation 50, a l'echelle des captures APK
	var offs := [Vector2(0, 0), Vector2(sep if sel else sep / 3, 0), Vector2(-sep if sel else -sep / 3, sep / 4), Vector2(sep * 2 if sel else sep / 3, sep / 4)]
	var rots := [-0.15, 0.2, -0.35, 0.35] if sel else [-0.1, 0.05, -0.2, 0.15]
	var order := [0.31, 0.32, 0.3, 0.33] # LocalDrawOrder : le plus petit est devant
	var idx := range(mini(ids.size(), 4))
	idx.sort_custom(func(x, y): return order[x] > order[y]) # le fond d'abord
	for k in idx:
		var path: String = CardDB.card_image(str(ids[k]), "boss")
		var t := TextureRect.new()
		t.texture = load(path)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.size = Vector2(h * 0.717, h)
		t.pivot_offset = t.size / 2
		t.position = -t.size / 2 + offs[k]
		t.rotation = rots[k]
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if sel: # etat ferme (OpponentsExpandBehavior.InitializeValues : close / closeRotations) pour l'entree
			t.set_meta("close", [-t.size / 2 + [Vector2(0, 0), Vector2(sep / 3, 0), Vector2(-sep / 3, sep / 4), Vector2(sep / 3, sep / 4)][k], [-0.1, 0.05, -0.2, 0.15][k]])
		if not sel:
			t.material = _gray_mat() # carte desactivee : Amount 0 et opacite 0,8 (CardAttributesComponent.cs:90-97 ; pentes mesurees ~0,8 sur la frame APK, sans assombrissement)
			t.modulate.a = 0.8
		root.add_child(t)
	return root

## Gris de CardMaterial (Amount 0) : meme shader que les cartes (CardEffect.gdshader) ; l'opacite se pose par modulate (x outColor du .frag).
func _gray_mat() -> ShaderMaterial:
	if _gray == null:
		_gray = ShaderMaterial.new()
		_gray.shader = load("res://godot/scripts/CardEffect.gdshader")
		_gray.set_shader_parameter("amt", 0.0)
	return _gray

# --- SELECT EXPANSIONS ------------------------------------------------------------

func _is_wiki(d: Dictionary) -> bool:
	return EXT_PACKS.has(d["id"])

## Ne presenter que les paquets jouables dans cette configuration.
func _tile_listed(d: Dictionary) -> bool:
	var id := str(d["id"])
	if not use_extensions and (_is_wiki(d) or WIKI_GATED.has(id)):
		return false
	return CardDB.is_shipped(id)

func show_setup(num_players: int, mode: String = "solo") -> void:
	_apk_screen(func(): show_solo_count(mode, true), mode == "online" or mode == "public")
	_band("SELECT EXPANSIONS")
	_setup_players = num_players
	_tx = 0.0
	_tvel = 0.0
	_tmoved = 0.0
	_tile_scale.clear()
	dyn_root = Control.new()
	add_child(dyn_root)
	_tiles_live = true
	if use_extensions and num_players <= 4:
		add_child(_note_box("Hint56", "For 5-6 players, select Crash Landing and go back.", GOLD, Color.WHITE, Vector2(560, 892), Vector2(800, 52)))
	_draw_tiles()
	_draw_variants()
	_ok_btn(func():
		if Match.setup_error(num_players, _active_sets()) != "":
			return # 5-6 joueurs avec un paquet non pris en charge : le message est affiche, on ne lance rien
		if mode == "online" or mode == "public":
			await menus.create_room(num_players, mode == "public")
		else:
			start_match(num_players))

## Variantes de jeu (livret TNL, section « Play variants ») : une case par variante sous les tuiles, decochees par defaut, offertes seulement si use_extensions (vrai par defaut).
func _draw_variants() -> void:
	if not use_extensions:
		return
	var row := Control.new()
	row.name = "Variants"
	add_child(row)
	var title := _lbl("PLAY VARIANTS", 20, GOLD, Vector2(30, 972), Vector2(300, 30), FONT_A, HORIZONTAL_ALIGNMENT_LEFT)
	row.add_child(title)
	for i in Variants.IDS.size():
		var vid: String = Variants.IDS[i]
		var cb := CheckBox.new()
		cb.name = "Variant_" + vid
		cb.text = str(Variants.NAMES[vid])
		cb.tooltip_text = str(Variants.HELP[vid])
		cb.button_pressed = variants.has(vid)
		cb.add_theme_font_size_override("font_size", 18)
		cb.position = Vector2(30 + 310 * i, 1004)
		cb.toggled.connect(func(on: bool):
			if on and not variants.has(vid):
				variants.append(vid)
			elif not on:
				variants.erase(vid)
			Profile.save_variants(variants))
		row.add_child(cb)

## Tuiles de LocalMarket.Expansions (ExpansionScene.cs:39-44) : alignees a gauche (centre de la premiere en x 455, pas de 331, ExpansionScrollComponent.cs:57-59), le jeu de base
## est toujours present et n'a pas de tuile ; les paquets du wiki suivent seulement avec l'option. Glissement horizontal avec inertie des 4 tuiles (:73-75).
func _draw_tiles() -> void:
	if dyn_root.has_node("Tiles"):
		var old := dyn_root.get_node("Tiles")
		dyn_root.remove_child(old)
		old.queue_free()
	var err_note := dyn_root.get_node_or_null("SetupError")
	if err_note != null:
		dyn_root.remove_child(err_note)
		err_note.queue_free()
	_tiles_box = Control.new()
	_tiles_box.name = "Tiles"
	_tiles_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tiles_box.position.x = _tx
	dyn_root.add_child(_tiles_box)
	var tiles: Array = APK_DECKS.filter(_tile_listed)
	_tile_min = minf(0.0, -float(tiles.size()) * 331.0 + 1368.0) if tiles.size() >= 4 else 0.0
	for i in tiles.size():
		_draw_tile(tiles[i], Vector2(312.5 + 331.0 * i, 405.0))
	var err := Match.setup_error(_setup_players, _active_sets())
	if err != "":
		dyn_root.add_child(_note_box("SetupError", err, Color("e0584c"), Color("ff9a8f"), Vector2(300, 872), Vector2(1320, 76)))

func _draw_tile(d: Dictionary, pos: Vector2) -> void:
	var id := str(d["id"])
	var on := apk_decks.has(id)
	var w := 285.0
	var h := 453.0
	var holder := Control.new() # la tuile entiere (fond, illustration, bande, details) grossit autour de son centre : PurchaseItemButton.cs:20-33
	holder.position = pos
	holder.size = Vector2(w, h)
	holder.pivot_offset = Vector2(w, h) / 2.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tiles_box.add_child(holder)
	var target := 1.1 if on else 1.0
	var cur: float = _tile_scale.get(id, target)
	holder.scale = Vector2.ONE * cur
	if not is_equal_approx(cur, target): # l'APK change d'abord le fond puis lance l'echelle (SelectExpansion), cubique EaseInOut 0,3 s
		holder.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).tween_property(holder, "scale", Vector2.ONE * target, 0.3)
	_tile_scale[id] = target
	holder.add_child(_tex("expansions/bg_expansion_selected.webp" if on else "expansions/bg_expansion.webp", Vector2.ZERO, Vector2(w, h)))
	if d.has("art"):
		var art := _tex("expansions/%s.webp" % d["art"], Vector2(15, 13), Vector2(249, 304))
		holder.add_child(art)
	else: # extension du wiki sans couverture : pas d'illustration, le nom tient lieu de couverture
		holder.add_child(_lbl(str(d["name"]), 26, GOLD, Vector2(14, 20), Vector2(257, 280), FONT_A))
	if d.has("details"): # PurchaseItemButton.cs:94-103 + PurchaseDetailEntity.cs : police arcadepix x1 (capitales de 14 px = pas de 14), « + » or, nombre or x 1,2, libelle blanc, a (-60, 60 + 14 n) du centre
		var n := 0
		for line in d["details"]:
			var parts: PackedStringArray = str(line).split(";")
			var y := 350.0 + 17.0 * n # APK : pas de 14 = hauteur des capitales (lignes jointives) ; 17 evite que les 3 lignes de The Player's Choice se chevauchent (aucune capture APK ne les montre)
			var x := 25.0
			var adv := 18.0 + 18.0 * parts[0].length() # num += num * Text.Length (:23)
			holder.add_child(_lbl("+", 19, GOLD, Vector2(x, y), Vector2(40, 24), FONT_A, HORIZONTAL_ALIGNMENT_LEFT))
			holder.add_child(_lbl(parts[0], 23, GOLD, Vector2(x + 18.0, y - 3.0), Vector2(100, 28), FONT_A, HORIZONTAL_ALIGNMENT_LEFT))
			holder.add_child(_lbl(parts[1], 19, Color.WHITE, Vector2(x + adv, y), Vector2(260, 24), FONT_A, HORIZONTAL_ALIGNMENT_LEFT))
			n += 1
	elif not _is_wiki(d): # les infos des paquets du wiki sont trop longues : elles sont dans la fenetre « ? »
		holder.add_child(_lbl(str(d.get("info", "")).to_upper(), 17, Color.WHITE, Vector2(14, 322), Vector2(257, 62), FONT_A))
	# Zones cliquables hors de la tuile agrandie ; aucun son (ExpansionScrollComponent ne joue rien) ; un glissement n'est pas un clic (TouchTap)
	var toggle := func():
		if _tmoved >= 12.0:
			return
		if apk_decks.has(id):
			apk_decks.erase(id)
		else:
			apk_decks.append(id)
		Profile.save_settings(server_host, use_extensions, apk_decks)
		_draw_tiles()
	_tiles_box.add_child(_hit(pos, Vector2(w, h - 70), toggle, ""))
	holder.add_child(_lbl("?", 30, GOLD, Vector2(w / 2 - 25, h - 58), Vector2(50, 50))) # sous les 3 lignes de details (la « ? » est un ajout hors APK)
	_tiles_box.add_child(_hit(pos + Vector2(w / 2 - 35, h - 63), Vector2(70, 56), func(): _deck_popup(d)))

## Glissement des tuiles (ExpansionScrollComponent.TouchMoved :190-206, Update :208-240) : ressort 0,4 hors bornes, inertie x 0,9 ; la course depasse de 200 px.
func _input(ev: InputEvent) -> void:
	if _count_live:
		_count_drag(ev)
	if not _tiles_live or _tile_min >= 0.0:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var p := get_local_mouse_position()
		if ev.pressed and p.y > 400.0 and p.y < 880.0:
			_tdrag = true
			_tmoved = 0.0
			_tvel = 0.0
		elif not ev.pressed:
			_tdrag = false
	elif ev is InputEventMouseMotion and _tdrag and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_tmoved += absf(ev.relative.x)
		_tvel = ev.relative.x
		_set_tx(_tx + ev.relative.x)

func _set_tx(v: float) -> void:
	_tx = clampf(v, _tile_min - 200.0, 200.0)
	if _tiles_box != null and is_instance_valid(_tiles_box):
		_tiles_box.position.x = _tx

func _process(delta: float) -> void:
	if not _tiles_live or _tdrag:
		return
	var f := minf(delta, 0.1) * 60.0
	if _tx > 0.0:
		_set_tx(lerpf(_tx, 0.0, 1.0 - pow(0.6, f)))
	elif _tx < _tile_min:
		_set_tx(lerpf(_tx, _tile_min, 1.0 - pow(0.6, f)))
	elif absf(_tvel) > 0.01:
		_set_tx(_tx + _tvel * f)
		_tvel *= pow(0.9, f)

func _deck_popup(d: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.name = "DeckPopup"
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(1920, 1080)
	add_child(dim)
	var close := func(): dim.queue_free()
	dim.add_child(_hit(Vector2.ZERO, Vector2(1920, 1080), close))
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.06, 0.97)
	sb.border_color = GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	p.add_theme_stylebox_override("panel", sb)
	p.position = Vector2(397, 205)
	p.size = Vector2(1126, 657)
	dim.add_child(p)
	if d.has("art"):
		dim.add_child(_tex("expansions/%s.webp" % d["art"], Vector2(440, 240), Vector2(310, 378)))
	dim.add_child(_lbl(str(d["name"]), 36, GOLD, Vector2(790, 235), Vector2(620, 60), FONT_A, HORIZONTAL_ALIGNMENT_LEFT))
	var desc := _lbl(str(d.get("desc", d.get("info", ""))).to_upper(), 24, Color.WHITE, Vector2(790, 310), Vector2(660, 400), FONT_A, HORIZONTAL_ALIGNMENT_LEFT)
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	dim.add_child(desc)
	dim.add_child(_img_btn("expansions/close_panel.webp", "expansions/close_panel_pressed.webp", Vector2(1418, 220), close))

func start_match(num_players: int) -> void:
	_clear()
	game_manager.start_new_game(num_players, 1, _active_sets())
	_open_board(game_manager)

func _open_board(gm: GameManager, tutorial := false) -> void:
	var board_scene = load("res://godot/scenes/Board.tscn")
	board = board_scene.instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.spread_ai = not tutorial # tutoriel : parties scriptees, on garde le pilotage synchrone
	if tutorial:
		board.mount_tutorial(TutorialOverlay.new())
	board.setup(gm, func(): _leave_board(gm)) # APK LeaveGameplayScene : retour a l'ecran titre (fin de partie : OK ; menu : QUIT GAME)

# --- multi : voir OnlineMenus.gd (MultiplayerScene, MenuOnlineScene, WithFriends, ChangeNameAvatar, salle d'attente) -----

func show_multi() -> void:
	menus.show_multi()

func show_profile() -> void:
	menus.show_profile()

func show_friends() -> void:
	menus.show_friends()

func show_waiting() -> void:
	menus.show_waiting()

## Un autre onglet a repris notre siege (OnlineClient.evicted) : session oubliee, pas de reconnexion ; on previent puis retour au menu.
func _on_seat_taken() -> void:
	menus.msg_box("SEAT TAKEN ELSEWHERE", "This seat is now used in another tab", func(): go(show_menu))

## Sortie du plateau. En ligne, on quitte aussi la salle et on ferme la liaison (APK Dispose -> onlineService.Disconnect(), GamePlayMOScene.cs:58-68) ;
## sans cela le serveur garde le siege et repond `busy` au prochain create / join. Partie en cours : le siege passe a l'IA (Server.gd `leave`).
func _leave_board(gm: GameManager) -> void:
	if gm is OnlineGameManager:
		online.leave_match()
	show_title()

## Le plateau affiche une partie en ligne encore ouverte (pas terminee).
func _online_game_open() -> bool:
	if board == null or not is_instance_valid(board):
		return false
	var gm = board.get("game_manager")
	return gm is OnlineGameManager and gm.G.get("gameOver") == null

## Session perdue pendant la partie (serveur redemarre, salle expiree ou fermee) : modale de l'APK puis sortie (GamePlayMOScene.cs:92-95, 121-138).
func _on_session_lost() -> void:
	if not _online_game_open() or get_node_or_null("MessageBox") != null:
		return
	var gm: GameManager = board.get("game_manager")
	var text: String = menus.VERSION_MSG if str(online.last_error_code) == "version" else "The connection with the server was lost." # onglet perime face a un serveur mis a jour (N-A46)
	menus.msg_box("Connection problem", text, func(): _leave_board(gm))

## Coupure transitoire : Godot reconnecte seul (resume), l'APK sortait. On le dit au joueur.
func _on_link_changed(up: bool) -> void:
	if not _online_game_open():
		return
	var lbl := board.get_node_or_null("Reconnecting")
	if up:
		if lbl != null:
			lbl.queue_free()
	elif lbl == null:
		lbl = UiKit.label(board, "Reconnecting...", 42, Color("cdb15f"), Vector2(560, 12), 800.0, UiKit.FONT_A, HORIZONTAL_ALIGNMENT_CENTER)
		lbl.name = "Reconnecting"
		lbl.z_index = 100
	if not up: # coupure qui dure : meme modale que l'APK (OnDisconnect, GamePlayMOScene.cs:92-95)
		get_tree().create_timer(LINK_DEAD_S).timeout.connect(func(): if not online.connected: _on_session_lost())

## Un autre humain quitte la partie (OnlineFlowManager.OnPlayerLeaveGame, GamePlayMOScene.cs:96-119). S'il en reste un autre : simple message ;
## sinon la partie s'arrete : victoire par abandon apres plus de 2 tours, sinon rien n'est gagne (la defaite posee au debut est retiree dans les deux cas).
func _on_player_left(seat: int, pname: String) -> void:
	if not _online_game_open():
		return
	var gm: GameManager = board.get("game_manager")
	if bool(((gm.G.get("players", {}) as Dictionary).get(seat, {}) as Dictionary).get("eliminated", false)):
		return # APK : `!player.IsAlive`, pas de message
	var humans := 0
	for s in online.current_seats:
		if s is Dictionary and s.get("name") != null and not bool(s.get("bot", false)) and not bool(s.get("left", false)):
			humans += 1
	if humans > 1:
		menus.msg_box("", pname.left(15) + " has left the game.")
		return
	var won := int(gm.G.get("turn", 0)) > 2
	if online.count_results:
		Profile.record_desertion(won, online.match_id)
	menus.msg_box("", "You win by desertion.\n The game will now end." if won else "No players to play with.\n The game will now end.", func(): _leave_board(gm))

func start_online_match() -> void:
	_clear()
	var ogm := OnlineGameManager.new()
	add_child(ogm)
	ogm.setup_online(online, online.player_id)
	online.start_state_poll()
	_open_board(ogm)
	for i in online.current_seats.size(): # un depart recu avant l'ouverture du plateau (onglet en arriere-plan) a ete ignore par _on_player_left
		var s = online.current_seats[i]
		if i != online.player_id and s is Dictionary and bool(s.get("left", false)):
			_on_player_left(i, str(s.get("name", "")))
	# Compte a rebours de l'APK (CountDownEntity) a la place du chiffre simple de BoardUI.
	if board.get("timer_label") != null:
		board.timer_label.visible = false
	board.add_child(CountDown.new(online))

# --- options / regles ------------------------------------------------------------

## OptionsScene.Resume (:117-123) remplace le logo apres chaque retour d'un ecran fils (REGLAGES, GALERIE, CREDITS), mais `fadeLogo` reste lie a l'ancien : le logo ne s'estompe plus
## (le fantome visible sous le voile des frames 06_credits_t10 / 07_credits_t20 de l'APK) et ne fait plus de fondu a l'entree. Vrai apres un retour, faux a l'entree depuis le menu.
var _logo_stale := false

func show_options(from_credits: bool = false) -> void:
	if from_credits:
		_logo_stale = true
	var is_web := OS.has_feature("web")
	var host: LineEdit = null if is_web else LineEdit.new() # web : pas de champ (les lambdas ci-dessous captureraient un noeud libere : erreur « Lambda capture was freed » a chaque sortie d'OPTIONS)
	if host != null:
		host.text = server_host
	var leave := func():
		if not is_web and is_instance_valid(host):
			server_host = host.text
		Profile.save_settings(server_host, use_extensions, apk_decks)
		show_menu()
	_apk_screen(leave)
	var decor := get_children() # fond, torches, logo, fleche (et les noeuds d'avant, deja condamnes) : tout ce qui s'ajoute ensuite = commandes d'OPTIONS (masquees par CREDITS)
	# 4 boutons empiles (OptionsScene.cs:55-103) : centre x 960, y 356,4 + 162 n (haut = centre - 72).
	var save_host := func():
		if not is_web and is_instance_valid(host):
			server_host = host.text # chaque sortie d'OPTIONS reconstruit l'ecran : on garde le champ serveur
		Profile.save_settings(server_host, use_extensions, apk_decks)
	var tut := UiKit.stone_button(self, "TUTORIAL", Vector2(687, 284.4))
	tut.name = "Tutorial"
	tut.pressed.connect(_with_pack("cards", func():
		save_host.call()
		start_tutorial())) # OptionsScene.cs:62-67 : To(GamePlayTutScene) sans transition
	var sett := UiKit.stone_button(self, "SETTINGS", Vector2(687, 446.4))
	sett.name = "Settings"
	sett.pressed.connect(func():
		save_host.call()
		go(show_settings)) # OptionsScene.cs:68-79 : Push ColorFade noir NormalTransitionsTime
	var gal := UiKit.stone_button(self, "CARD GALLERY", Vector2(687, 608.4))
	gal.name = "CardGallery"
	gal.pressed.connect(_with_pack("cards", func():
		go(func():
			var g := CardGallery.new()
			g.closed.connect(func():
				_logo_stale = true
				(gal.get_meta("unpress") as Callable).call()) # OnDesactivatingScene : IsPressed = false
			add_child(g)))) # OptionsScene.cs:85-90 (ColorFade 1,0 s)
	var cred := UiKit.stone_button(self, "CREDITS", Vector2(687, 770.4))
	cred.name = "Credits"
	cred.pressed.connect(func():
		save_host.call()
		_open_credits(decor, [tut, sett, gal, cred])) # OptionsScene.cs:91-102
	if from_credits: # OptionsScene.ShowButtons(true) (:150-153) : boutons en cascade (0 / 0,1 / 0,2 / 0,3 s), fondu 0,3 s + glisse de 0,2 s (BackEase Out) ; le fondu du logo vise l'ancien (Resume)
		_options_buttons_in([tut, sett, gal, cred], null)
	if host != null: # web : le serveur est toujours celui qui sert la page (window.location.origin)
		host.add_theme_font_size_override("font_size", 16)
		host.position = Vector2(1440.0, 1034) # (hors APK) coin bas droit
		Vp.edge(host, Vp.RIGHT)
		host.size = Vector2(440, 36)
		host.tooltip_text = "Multiplayer server"
		add_child(host)

## SETTINGS (SettingsScene.cs:58-106) : MUSIC / SOUND / GAME SPEED aux y 360 / 480 / 600 ; la fleche pop SANS transition vers OPTIONS (NavigatedBack :133-145).
func show_settings() -> void:
	_apk_screen(func():
		_logo_stale = true
		show_options())
	_toggle_row(360, "MUSIC", ["ON", "OFF"], 0 if AudioManager.music_on else 1, func(i: int): AudioManager.set_music_on(i == 0))
	_toggle_row(480, "SOUND", ["ON", "OFF"], 0 if AudioManager.sfx_on else 1, func(i: int): AudioManager.set_sfx_on(i == 0))
	_toggle_row(600, "GAME SPEED", ["SLOW", "NORMAL", "FAST"], Profile.load_speed(), func(i: int): Profile.save_speed(i))

## Push SANS transition (OptionsScene.cs:100-102) : OPTIONS reste dessine derriere le voile, ses boutons et son logo sont masques (ShowButtons(false), :101) ;
## retour = fondu noir 1,0 s vers OPTIONS (CreditsScene.cs:132).
func _open_credits(decor: Array, buttons: Array) -> void:
	var logo := _logo_node()
	for c in get_children():
		if c is CanvasItem and not decor.has(c) and not buttons.has(c):
			(c as CanvasItem).visible = false # champ serveur : hors APK
	# ShowButtons(false) (OptionsScene.cs:143-147) : logo en fondu de 0,5 s ; chaque bouton s'estompe (0,3 s) puis glisse de 50 px vers la gauche en 0,2 s (BackEase In, amplitude 0,5)
	if logo != null and not _logo_stale:
		logo.create_tween().tween_property(logo, "modulate:a", 0.0, 0.5)
	for b in buttons:
		var tw := (b as Control).create_tween()
		tw.tween_property(b, "modulate:a", 0.0, 0.3)
		UiKit.tween_back(tw, b, "position:x", (b as Control).position.x - 50.0, 0.2, 0.5, false) # BackEase amplitude 0,5 (OptionsScene.cs:143-146)
	var cs := CreditsScreen.new()
	cs.closed.connect(func(): go(func(): show_options(true)))
	add_child(cs)

func _logo_node() -> TextureRect:
	for c in get_children():
		if c is TextureRect and (c as TextureRect).texture != null and (c as TextureRect).texture.resource_path.ends_with("logo_small.webp"):
			return c
	return null

func _options_buttons_in(buttons: Array, logo: TextureRect) -> void:
	if logo != null:
		logo.modulate.a = 0.0
		logo.create_tween().tween_property(logo, "modulate:a", 1.0, 0.5)
	for i in buttons.size():
		var b: Control = buttons[i]
		var x := b.position.x
		b.modulate.a = 0.0
		b.position.x = x - 50.0
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "modulate:a", 1.0, 0.3).set_delay(0.1 * i)
		UiKit.tween_back(tw, b, "position:x", x, 0.2, 0.5, true).set_delay(0.1 * i) # BackEase amplitude 0,5 (OptionsScene.cs:137-140)

## Rangee de segments facon APK : voir UiKit.draw_toggle.
func _toggle_row(y: int, text: String, opts: Array, sel: int, cb: Callable) -> void:
	UiKit.toggle_row(self, y, text, opts, sel, cb)

## Visionneuse des regles : voir RulesViewer.gd (menu principal seulement).
func show_rules(tab: int = 0) -> void:
	_clear()
	var v := RulesViewer.new()
	v.tab = tab
	v.free_on_close = false # reste a l'ecran pendant le fondu au noir (source du ColorFade) ; show_menu -> _clear() la libere au changement d'ecran
	v.closed.connect(func(): go(show_menu)) # sortie en ColorFade comme les autres ecrans du menu
	add_child(v)
