extends Node
## Capture des ecrans du jeu Godot pour comparaison avec les frames de l'APK (docs/reference/apk_orig/, voir INDEX.md).
## A lancer FENETRE (le moteur de rendu headless ne capture pas) :
##   godot --path src/frontend --resolution 1920x1080 res://godot/tests/CaptureScreens.tscn [-- --out=<dossier>]
## Sortie : docs/reference/godot_screens/godot_<nom de la frame APK>.png (hors de src/, donc hors du pck web).
## Parties graine fixe, etats injectes dans GameManager.G (meme technique que ui_smoke.gd), souris reelle (push_input) pour glisser / appui long.

const GameManager = preload("res://godot/scripts/GameManager.gd")
const MainScript = preload("res://godot/scripts/Main.gd")
const OUT_DIR := "res://../../docs/reference/godot_screens"

var out_dir := ""
var want_size := Vector2i.ZERO # --resolution WxH de la ligne de commande
var size_warned := false
var only := ""   # --only=online : seulement les ecrans multijoueur
var gm: GameManager
var board
var main_scene
var n_shots := 0

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _frames(n: int = 4) -> void:
	for i in n:
		await get_tree().process_frame

func _zrect() -> String: # cadre du zoom en cours (repere F) : pile = carte du dessus
	var z: Control = board._zoom if board != null and is_instance_valid(board._zoom) else null
	if z == null:
		return "pas de zoom"
	var c: Control = z.get_child(0) as Control if z.has_meta("stack") else z
	var r: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
	return "ZRECT x%d..%d y%d..%d (%dx%d)" % [r.position.x, r.end.x, r.position.y, r.end.y, r.size.x, r.size.y]

var _web_images := {}

func _shot(name: String, settle_frames := 3, batch := false) -> void:
	print("SHOT ", name, " ", _zrect())
	if settle_frames > 0:
		await _frames(settle_frames)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image() # taille native de la fenetre (--resolution) : plus de remise a l'echelle en 1920 x 1080
	if want_size != Vector2i.ZERO and img.get_size() != want_size and not size_warned:
		size_warned = true
		push_error("capture : fenetre %s au lieu de --resolution %s (le systeme a borne la taille ?)" % [img.get_size(), want_size])
		print("SIZE MISMATCH: ", img.get_size(), " != ", want_size)
	if OS.has_feature("web"):
		# Differer la compression entre les trois instants du meme mouvement
		# pour ne pas avancer l'horloge du leurre pendant l'encodage PNG.
		print("BM_FRAME ", name, " ", Engine.get_process_frames())
		_web_images[name] = img
		if not batch and name not in ["reveal_rooms_flipped_faceup_after_done", "bait_phase_heroes_flying_to_dungeons"]:
			for key in _web_images:
				var data := Marshalls.raw_to_base64((_web_images[key] as Image).save_png_to_buffer())
				for offset in range(0, data.length(), 49152):
					print("BM_PNG ", data.substr(offset, 49152))
				print("BM_END ", key)
			_web_images.clear()
	else:
		DirAccess.make_dir_recursive_absolute(out_dir)
		img.save_png("%s/godot_%s.png" % [out_dir, name])
	n_shots += 1
	print("Captured: ", name)

func _ready() -> void:
	MainScript.skip_loading = true # le titre direct ; _loading_shots montre la LoadingScene
	CardDB.ship_all = false
	out_dir = ProjectSettings.globalize_path(OUT_DIR)
	var ca := OS.get_cmdline_args()
	var ri := ca.find("--resolution")
	if ri >= 0 and ri + 1 < ca.size():
		var wh := ca[ri + 1].split("x")
		if wh.size() == 2:
			want_size = Vector2i(int(wh[0]), int(wh[1]))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7)
	AudioServer.set_bus_mute(0, true)
	await _wait(0.3)
	if only == "states":
		await _states()
		await _lot6b_shots()
		await _teardown()
		get_tree().quit(0)
		return
	if only == "extra":
		await _extra_boards()
		get_tree().quit(0)
		return
	if only == "sequence":
		await _sequences()
		get_tree().quit(0)
		return
	if only == "book":
		CardDB.ship_all = true
		var ids := CardData.BOOK_FACES.keys()
		ids.sort()
		for i in ids.size():
			var data := CardDB.get_card_data(ids[i]) as CardData
			var face := TextureRect.new()
			face.texture = data.texture
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.position = Vector2(10 + 320 * (i % 6) + (160 if i >= 6 else 0), 64 + 480 * int(i / 6))
			face.size = Vector2(300, 424)
			add_child(face)
		await _shot("minibosses_book")
		get_tree().quit(0)
		return
	if only == "banner":
		await _adventure_banner()
		get_tree().quit(0)
		return
	if only == "phases":
		await _phases()
		print("PHASE SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "board":
		await _board_shots()
		print("BOARD SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "opp": # panneaux adverses 3-4 joueurs (pas de frame APK : verrou payant), zooms boss / pile / defausse
		await _opp_shots()
		print("OPP SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "gesture": # zooms de l'APK declenches par le geste (clic = tap, survol = main tenue)
		await _gesture_shots()
		print("GESTURE SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "zoom": # zooms de pile / boss / file d'entree, defausse en carrousel, coeurs sur les cartes
		await _zoom_shots()
		print("ZOOM SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "leftovers": # restes du plateau : decalage des boss (X-M06), ombres (X-P06), barre de DONE (G-20), survol de la main (P-C07)
		await _leftovers_shots()
		print("LEFTOVERS SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "plateau_tuto": # defausse d'ouverture animee (P-C01 / P-C16 / P-C27), main triee (P-C10), bulle du tutoriel
		await _plateau_tuto_shots()
		print("PLATEAU TUTO SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "lot6b": # lot 6b : engrenage APK, file d'entree (echelle des suivants), bouton DONE timer, horloge de la barre, coeur de soin, cadre du panneau adverse, zoom de la ville
		await _lot6b_shots()
		print("LOT6B SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "lot2b": # lot 2b : main (survol / glissement), pulsation de DONE, bulles, halo vert de la salle source, lueur de niveau, ville, pile, 2e art
		await _lot2b_shots()
		print("LOT2B SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "lot6c": # lot 6c : menus (logo, reglages, joueurs, expansions, galerie)
		await _lot6c_shots()
		print("LOT6C SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "lot3": # lot 3 : carrousel joueurs (eventails), SELECT EXPANSIONS (details sous les tuiles), QUIT GAME?, galerie (detail 1,8x)
		await _lot3_shots()
		print("LOT3 SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "menus": # menus + ecrans de fin (iteration rapide sur l'interface)
		await _menus()
		await _end_screens()
		print("MENU + END SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "states":
		await _states()
		print("STATE SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "big": # 5-6 joueurs (Crash Landing) : selecteur, erreur d'extension, salle d'attente, plateau
		await _big_games()
		print("BIG GAME SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "online":
		await _online_menus()
		print("ONLINE SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	if only == "tutorial":
		await _tutorial_shots()
		print("TUTORIAL SCREENS CAPTURED: ", n_shots)
		get_tree().quit(0)
		return
	await _menus()
	await _online_menus()
	await _board_shots()
	await _states()
	await _adventure_banner()
	await _phases()
	await _end_screens()
	await _tutorial_shots()
	await _lot3_shots() # quit2, mp_newgame
	await _gesture_shots() # zooms au geste (appui long / tap)
	await _lot6b_shots() # file d'entree, DONE a minuterie, horloge de la barre
	await _extra_boards()
	await _sequences()
	print("ALL GODOT SCREENS CAPTURED: ", n_shots)
	if not OS.has_feature("web"):
		get_tree().quit(0) # Playwright ferme lui-meme la page Web et son contexte audio

# ---------------------------------------------------------------------------------------------------------------------
# Menus (menu principal, carrousel joueurs...)
# ---------------------------------------------------------------------------------------------------------------------

## LoadingScene (LoadingScene.cs) : pas de frame APK (l'ecran n'est pas dans les captures BlueStacks) ; deux instants, rupies eteintes puis allumees.
func _loading_shots() -> void:
	var ls = load("res://godot/scripts/LoadingScene.gd").new() # seule, sans le fondu de Main (qui l'assombrit des le 1er instant)
	add_child(ls)
	await _wait(0.1)
	await _shot("loading_screen_start")
	ls.step()
	await _wait(0.3)
	await _shot("loading_screen_first_rupia_on")
	ls.queue_free()
	await _frames(2)

func _title_shot(key: String, eye_seconds: float, tap_seconds: float) -> void:
	# BlinkBehavior.cs remet chaque minuterie a zero independamment.
	# Echantillonner les deux phases sans inclure le temps de compression PNG.
	main_scene.show_title()
	main_scene._eye_blink.pause()
	main_scene._tap_blink.pause()
	main_scene._eye_blink.custom_step(eye_seconds)
	main_scene._tap_blink.custom_step(tap_seconds)
	await _shot(key, 1)

func _menus() -> void:
	await _loading_shots()
	main_scene = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main_scene)
	await _wait(0.5)
	await _title_shot("take_115", 0.355, 0.133)
	await _title_shot("title_screen_after_gameover_ok_returns_here_no_score_panel", 3.775, 0.136)
	main_scene.show_menu() # l'APK montre le menu 2x2 (l'ecran titre TAP TO START est celui d'avant)
	await _wait(0.4)
	await _shot("menu_main_single_multiplayer_options_store")
	await _take_series([116])
	main_scene.show_solo_count()
	await _wait(2.0) # l entree (eventail choisi 0,4 s, cartes ouvertes a 0,7 s) avance par image : au chargement (~1 i/s) 0,4 s reelle n en montre qu une partie ; la frame APK est l etat pose
	await _shot("menu_player_count_entry")
	main_scene.show_options()
	await _wait(0.4)
	await _shot("menu_options")
	var old_speed := Profile.load_speed()
	Profile.save_speed(2) # FAST : etat de la frame 03_settings.png
	main_scene.show_settings() # OPTIONS > SETTINGS (SettingsScene.cs) : 03_settings.png
	await _wait(0.4)
	await _shot("menu_settings_music_sound_game_speed")
	Profile.save_speed(old_speed) # le profil de l'utilisateur n'est pas modifie par la capture
	main_scene._logo_stale = true # retour de REGLAGES a OPTIONS (OptionsScene.Resume : logo remplace), comme le parcours de l'APK avant 05_credits_t1
	main_scene.show_options()
	await _wait(0.4)
	await _shot("take_119")
	main_scene.find_child("Credits", true, false).pressed.emit() # OPTIONS > CREDITS (CreditsScreen.gd) : debut, puis defilement avance a la main (_process(dt)) : positions de l'APK, 26 s, 50 s (pied arrete a y = 400)
	var cs = main_scene.find_child("CreditsScreen", true, false)
	cs.set_process(false) # le defilement ne depend pas du temps reel : positions reproductibles a l'image pres
	var t_cs := 0.0
	# 10,57 s et 21,15 s de defilement = positions (mesurees au pixel pres) des frames 06_credits_t10 / 07_credits_t20 de l'APK, dont l'horloge de jeu n'etait pas la reelle (BlueStacks)
	for stop_name in [[0.6, 0], [10.57, 10], [14.6, 14], [21.15, 20], [26.6, 26], [50.6, 50]]:
		var stop: float = stop_name[0]
		while t_cs < stop - 0.001:
			cs._process(0.01)
			t_cs += 0.01
		await _wait(0.6 if stop_name[1] == 0 else 0.1) # fondus (voile, logo) en temps reel
		await _shot("menu_credits_start" if stop_name[1] == 0 else "menu_credits_scrolled_%ds" % stop_name[1])
	main_scene.show_options()
	await _wait(0.4)
	await _shot("take_123")
	main_scene.show_menu()
	await _wait(0.4)
	await _shot("take_133")
	await _title_shot("take_143", 3.885, 0.016)
	main_scene.show_rules() # RULES (remplace l'IN-APP STORE) : pas de frame APK, comparaison au menu 2x2 / aux autres ecrans a fleche
	await _wait(0.4)
	await _shot("menu_rules")
	main_scene.queue_free()
	main_scene = null
	await _frames()

func _lot6c_shots() -> void:
	main_scene = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main_scene)
	await _wait(0.8)
	main_scene.show_menu()
	await _wait(0.6)
	await _shot("lot6c_menu")
	main_scene.show_solo_count()
	await _wait(0.6)
	await _shot("lot6c_players")
	main_scene.show_settings()
	await _wait(0.5)
	await _shot("lot6c_settings")
	main_scene.apk_decks = ["players-choice", "hidden-heroes"]
	main_scene.show_setup(2)
	await _wait(0.6)
	await _shot("lot6c_expansions")
	main_scene.use_extensions = true
	main_scene.show_setup(2)
	await _wait(0.6)
	await _shot("lot6c_expansions_wiki")
	main_scene.use_extensions = false
	main_scene.queue_free()
	main_scene = null
	await _frames()
	var g = load("res://godot/scripts/CardGallery.gd").new()
	add_child(g)
	await _wait(0.8)
	await _shot("lot6c_gallery")
	var tile = g.scroll.get_node("Grid").get_child(0)
	g.show_detail(tile.get_meta("card"), tile.texture, tile.get_global_rect())
	await _wait(0.5)
	await _shot("lot6c_gallery_detail")
	g.free()
	await _frames()

func _lot3_shots() -> void:
	main_scene = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main_scene)
	await _wait(0.5)
	main_scene.show_solo_count()
	await _wait(2.0) # idem ligne 189 : attendre l etat pose
	await _shot("menu_player_count_carousel_4_left_2_center_3_right")
	main_scene.players = 3
	main_scene._draw_fans()
	await _wait(0.2)
	await _shot("lot3_player_count_3_center")
	main_scene.players = 4
	main_scene._draw_fans()
	await _wait(0.2)
	await _shot("lot3_player_count_4_center")
	main_scene.apk_decks = ["players-choice", "hidden-heroes"]
	main_scene.use_extensions = false # mp_newgame compare uniquement les tuiles de l'APK
	main_scene.show_setup(2)
	await _wait(0.4)
	await _shot("mp_newgame")
	main_scene.queue_free()
	main_scene = null
	await _frames()
	await _quit_board()
	board._on_menu_pressed()
	await _wait(0.4)
	board._open_quit_confirm()
	await _wait(0.5)
	await _shot("quit2")
	board._popup_close()
	var menu_g = load("res://godot/scripts/CardGallery.gd").new()
	board.add_child(menu_g)
	await _frames(6)
	var tile = menu_g.scroll.get_node("Grid").get_child(0)
	menu_g.show_detail(tile.get_meta("card"), tile.texture, tile.get_global_rect())
	await _wait(0.5)
	await _shot("lot3_gallery_detail_1_8x")
	menu_g.free()
	await _teardown()

## 3-4 joueurs : colonne droite de TopRightPanelEntity (vignettes CollapsedOpponentDetail, panneau ExpandedOpponentDetail). Pas de frame APK : seul le C# fait foi.
func _opp_shots() -> void:
	for n in [3, 4]:
		await _new_game(424242, "", n, 1)
		for pid in range(1, n):
			var q: Dictionary = gm.G["players"][pid]
			for k in pid:
				(q["wounds"] as Array).append({"wounds": 1})
			for k in 2 * pid + 1:
				(q["souls"] as Array).append({"souls": 1})
		_hand_n(5, 1)
		await _settle()
		await _shot("opp_%dp_collapsed_vignettes_right_column" % n)
		if n == 3:
			board.opp_box.get_child(0).pressed.emit() # vignette deja choisie : second appui = panneau etendu
			await _wait(0.8)
			await _shot("opp_3p_expanded_panel_open")
			board.opp_box.get_child(1).pressed.emit() # autre adversaire : le panneau suit
			await _wait(0.4)
			await _shot("opp_3p_second_opponent_selected_expanded_follows")
		await _teardown()
	await _new_game(424242, "", 3, 1, ["base", "minibosses"]) # compteur COINS adverse : dans le panneau etendu (foe_group masque a 3-4 joueurs)
	await _settle()
	board.opp_box.get_child(0).pressed.emit()
	await _wait(0.8)
	await _shot("opp_3p_minibosses_coins_in_expanded_panel")
	await _teardown()

## Lot 2a : zoom de pile de salles, du boss (seul puis avec sorts gardes), de la file d'entree (1 puis 3 heros), defausse en carrousel, coeurs de valeur.
func _zoom_shots() -> void:
	await _new_game()
	_heroes_town(3)
	_dungeon_fill(_me(), 3)
	_dungeon_fill(_foe(), 3)
	_hand_n(5, 1)
	for k in 2: # piles de 3 salles
		((_me()["dungeon"] as Array)[0] as Array).push_back(_room_proto("trap", false, 1 + k))
		((_foe()["dungeon"] as Array)[1] as Array).push_back(_room_proto("monster", false, 1 + k))
	await _settle()
	board._slot_zoom(0, 0)
	await _wait(0.8)
	await _shot("zoom_room_stack_mine_3_cards")
	board._zoom_hide()
	board._slot_zoom(1, 1)
	await _wait(0.8)
	await _shot("zoom_room_stack_opponent_3_cards")
	board._zoom_hide()
	board._boss_zoom(1)
	await _wait(0.8)
	await _shot("zoom_boss_mine_alone")
	board._zoom_hide()
	board._boss_zoom(0)
	await _wait(0.8)
	await _shot("zoom_boss_opponent_alone")
	board._zoom_hide()
	var sp := _take("spells")
	_me()["untilEndSpells"] = [{"card": sp}, {"card": _take("spells")}]
	board._boss_zoom(1)
	await _wait(0.8)
	await _shot("zoom_boss_mine_with_kept_spells_stack")
	board._zoom_hide()
	var q: Array = _me()["entrance"]
	q.clear()
	q.append(CardDB.heroes[0].duplicate(true))
	await _settle()
	board._queue_clicked(1, q)
	await _wait(0.8)
	await _shot("zoom_queue_single_hero_mine")
	board._zoom_hide()
	for i in 2:
		q.append(CardDB.heroes[i + 1].duplicate(true))
	(q[1] as Dictionary)["hp"] = int((q[1] as Dictionary).get("hp", 4)) + 2
	await _settle()
	board._queue_clicked(1, q)
	await _wait(2.0)
	await _shot("slideshow_queue_3_heroes_mine_hero_hp_heart")
	board._slide_hide()
	await _wait(0.8)
	var rd: Array = (gm.G["decks"]["roomDiscard"] as Array)
	for i in 5:
		rd.append(_take("rooms"))
	(gm.G["decks"]["spellDiscard"] as Array).append(_take("spells"))
	board._on_discard_pile_pressed()
	await _wait(2.0)
	await _shot("carousel_discard_pile_rooms_then_spells")
	board._slide_hide()
	await _wait(0.8)
	# coeurs : Monster's Ballroom (degats = nombre de salles Monster) entoure de monstres
	var bal: Dictionary = {}
	for r in CardDB.rooms:
		if str((r as Dictionary).get("id", "")) == "BMA020":
			bal = (r as Dictionary).duplicate(true)
			bal["isRoom"] = true
			bal["faceDown"] = false
	_dungeon_fill(_me(), 3)
	((_me()["dungeon"] as Array)[0] as Array).clear()
	((_me()["dungeon"] as Array)[0] as Array).push_back(bal)
	((_me()["dungeon"] as Array)[1] as Array).clear()
	((_me()["dungeon"] as Array)[1] as Array).push_back(_room_proto("monster"))
	((_me()["dungeon"] as Array)[2] as Array).clear()
	((_me()["dungeon"] as Array)[2] as Array).push_back(_room_proto("monster", false, 1))
	await _settle()
	await _shot("hearts_room_damage_ballroom_gold_heart_hero_hp_heart")
	await _teardown()

## Clic de souris reel (appui + relachement, une image entre) : un tap de l'APK = un clic.
func _click(pos: Vector2) -> void:
	await _mouse(pos, false, true)
	await _mouse(pos, true, false)
	await _mouse(pos, false, false)

## Zooms de l'APK declenches par le GESTE de l'APK a la souris (tap = clic, survol = main tenue) : memes noms de frames que les captures APK, suffixe `_geste`.
func _gesture_shots() -> void:
	await _new_game()
	_heroes_town(3)
	_dungeon_fill(_me(), 3)
	_dungeon_fill(_foe(), 3)
	_hand_n(6, 2)
	_me()["boss"] = _boss_dict("BMA001")
	_foe()["boss"] = _boss_dict("BMA003")
	var heroes: Array = CardDB.heroes.filter(func(h): return not bool((h as Dictionary).get("epic", false)))
	_me()["entrance"] = [(heroes[0] as Dictionary).duplicate(true)]
	_foe()["entrance"] = [(heroes[3] as Dictionary).duplicate(true)]
	await _settle()
	for r in CardDB.rooms: # APK : la carte survolee (3e de la main) est Succubus Spa (BMA012)
		if str((r as Dictionary).get("id", "")) == "BMA012":
			var sp: Dictionary = (r as Dictionary).duplicate(true)
			sp["isRoom"] = true
			sp["faceDown"] = false
			(_me()["hand"] as Array)[2] = sp
	await _settle()
	# L'appui long de la premiere manche se joue avant toute salle revelee.
	# La suite de ce scenario garde ses trois salles pour les gestes sur le plateau.
	# tap sur une salle de mon donjon (CardStackSlotComponent_TouchTap -> DungeonFrame_ShowRoomSlotDetail)
	# APK : la salle tapee est la 5e emplacement (zoom centre en x 1288, DungeonFrame_ShowRoomSlotDetail : x de l'emplacement) et c'est Brainsucker Hive (BMA021)
	_dungeon_fill(_me(), 5)
	var bh: Dictionary = {}
	for r in CardDB.rooms:
		if str((r as Dictionary).get("id", "")) == "BMA021":
			bh = (r as Dictionary).duplicate(true)
			bh["isRoom"] = true
			bh["faceDown"] = false
	await _settle()
	var k5 := 0
	for i in board._dungeon_slots.size():
		if absf((board._dungeon_slots[i] as Control).get_global_rect().get_center().x - 1288.0) < absf((board._dungeon_slots[k5] as Control).get_global_rect().get_center().x - 1288.0):
			k5 = i
	((_me()["dungeon"] as Array)[k5] as Array).clear()
	((_me()["dungeon"] as Array)[k5] as Array).push_back(bh)
	await _settle()
	await _click((board._dungeon_slots[k5] as Control).get_global_rect().get_center())
	await _wait(0.8)
	await _shot("tap_own_dungeon_room_brainsucker_hive_zoom_geste")
	await _click(Vector2(960, 150)) # le clic suivant ferme
	await _wait(0.5)
	_dungeon_fill(_me(), 3)
	await _settle()
	# tap sur une salle de l'adversaire
	var fslots: Array = board._foe_slots.filter(func(sl): return (sl as Control).visible and not (sl as Control).find_children("*", "CardUI", true, false).is_empty())
	if not fslots.is_empty():
		await _click((fslots[0] as Control).get_global_rect().get_center())
		await _wait(0.8)
		await _shot("tap_opponent_dungeon_room_zoom_geste")
		await _click(Vector2(960, 150))
		await _wait(0.5)
	# tap sur un heros de la ville (TopLeftPanel_ShowHeroInTown)
	var town_cards: Array = board.town_container.get_children().filter(func(c): return not c.is_queued_for_deletion())
	await _click((town_cards[1] as Control).get_global_rect().get_center())
	await _wait(0.8)
	await _shot("tap_hero_in_town_zoom_left_geste")
	await _click(Vector2(960, 150))
	await _wait(0.5)
	# tap sur le bouton LEVEL UP (TopRightPanel_ShowChallengerBossDetail)
	await _click(board.levelup_btn.get_global_rect().get_center())
	await _wait(0.8)
	await _shot("levelup_button_tap_shows_boss_card_zoom_with_levelup_text_geste")
	await _click(Vector2(960, 150))
	await _wait(0.5)
	await _teardown()

## 5-6 joueurs (lot 2.4b) : pas de frame APK, captures de controle de lisibilite.
func _lot2b_shots() -> void:
	await _new_game()
	_heroes_town(3)
	_dungeon_fill(_me(), 3)
	_dungeon_fill(_foe(), 3)
	_hand_n(6, 2)
	_me()["leveledUp"] = true
	board._lvl_seen[0] = true
	await _settle()
	await _shot("lot2b_board_town_order_levelup_glow_hand_rest")
	board._hand_hover(2, true) # CardPositionComponent.Refresh : toute la main se replace autour de la carte survolee
	await _wait(0.8)
	await _shot("lot2b_hand_hover_card3_neighbors_open")
	board._hand_hover(2, false)
	await _wait(0.8)
	board.skip_animations = false
	board._pulse_t = 4.9
	board._tick_pulse(0.2) # DoneButtonEntity : PulseBehavior(halt_button_pulse, 3) toutes les 5 s
	await _wait(0.8)
	await _shot("lot2b_done_button_pulse_rings")
	board._warn_show()
	await _wait(0.6)
	await _shot("lot2b_pass_warning_bubble_entered")
	board._warn_hide()
	board._notice_reset()
	board._show_notice("SPELL", null, {}, 1, [0]) # CreatePlayAgainstBubble
	await _wait(1.2)
	await _shot("lot2b_has_played_a_spell_against_bubble_pulse")
	board._notice_reset()
	board.skip_animations = true
	var ents: Array = []
	for i in [0, 2]:
		var ix: int = i
		ents.append({"label": "Room %d" % ix, "spot": {"k": "room", "pid": 0, "idx": ix}, "cb": func(): pass})
	board._target_list("Test - choose a Room", "Choose a Room", ents, func(): board._target_end(), {"k": "room", "pid": 0, "idx": 1})
	await _wait(0.8)
	await _shot("lot2b_target_source_green_glow_targets_yellow_scaled")
	board._target_end()
	var sp := _take("spells")
	gm.G["stack"] = [{"id": "spell-x", "type": "spell", "playerId": 1, "card": sp, "target": {"targetPlayerId": 0, "roomIndex": 1}, "resolved": false}]
	await _settle()
	get_viewport().warp_mouse(Vector2(board.STACK_CX, 498))
	await _wait(0.3)
	board._tick_stack_hover()
	await _wait(0.2)
	await _shot("lot2b_stack_card_hover_red_border_and_target")
	gm.G["stack"] = []
	await _settle()
	var proto: Dictionary = CardDB.spells.filter(func(x): return str((x as Dictionary).get("id", "")) == "BMA040")[0]
	var cp: Array = CardDB.expanded_deck([proto])
	var hand: Array = _me()["hand"]
	hand.clear()
	for c in cp:
		hand.append(c)
	await _settle()
	await _shot("lot2b_hand_two_copies_bma040_alt_art")
	print("ALT ARTS: ", cp.map(func(c): return (c as Dictionary).get("art", 0)))

func _boss_dict(id: String) -> Dictionary:
	for b in CardDB.bosses:
		if str((b as Dictionary).get("id", "")) == id:
			return (b as Dictionary).duplicate(true)
	return {}

func _leftovers_shots() -> void:
	await _new_game()
	_heroes_town(3)
	_dungeon_fill(_me(), 3)
	_dungeon_fill(_foe(), 5)
	_hand_n(8, 2)
	_me()["boss"] = _boss_dict("BMA001")
	_foe()["boss"] = _boss_dict("BMA003")
	await _settle()
	await _shot("leftovers_boss_draculord_mine_king_croak_foe") # APK : adv_t8_full_state_5_rooms_each_side (Draculord en bas, King Croak en haut)
	_foe()["boss"] = _boss_dict("KSA005")
	_me()["boss"] = _boss_dict("BMA007")
	await _settle()
	await _shot("leftovers_boss_cleopatra_mine_scythe_foe_wide")
	_me()["boss"] = _boss_dict("BMA001")
	_foe()["boss"] = _boss_dict("BMA003")
	# barre jaune de DONE (G-20) : echeance simulee a 40 s sur 70
	gm.G["turnDeadline"] = int(Time.get_unix_time_from_system() * 1000.0) + 70000
	await _settle()
	board._tick_done_bar()
	gm.G["turnDeadline"] = int(Time.get_unix_time_from_system() * 1000.0) + 40000
	board._tick_done_bar()
	await _wait(0.2)
	await _shot("leftovers_done_button_yellow_progress_bar")
	gm.G.erase("turnDeadline")
	# survol : plusieurs cartes qui se chevauchent, la plus proche du pointeur gagne
	var cards := _hand_cards()
	print("HAND ", _hand_span())
	for k in [0.15, 0.5, 0.85]:
		var c: Control = cards[3]
		var r := c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		var p := Vector2(r.position.x + r.size.x * k, r.position.y + r.size.y * 0.3)
		get_viewport().warp_mouse(p) # le pointeur reel : _tick_hand_hover lit get_global_mouse_position
		await _mouse(p, false, true, 0) # et l'evenement de survol (gui_get_hovered_control)
		await _wait(0.2)
		await _frames(3)
		board._tick_hand_hover() # la scene tourne avec set_process(false) (voir _new_game)
		print("HOVER at x=", int(p.x), " -> card ", board._hover_card.hand_index if board._hover_card != null else -1)
	for f in [0.35, 0.65]: # recouvrement des cartes 3 et 4 : la plus proche (en x) du pointeur gagne
		get_viewport().warp_mouse(Vector2(900, 300))
		await _mouse(Vector2(900, 300), false, true, 0)
		board._tick_hand_hover()
		await _wait(0.8)
		var ca: Control = cards[3]
		var cb: Control = cards[4]
		var ga := ca.get_global_transform() * (ca.size / 2.0)
		var gb := cb.get_global_transform() * (cb.size / 2.0)
		var q := ga.lerp(gb, f) + Vector2(0, 40)
		get_viewport().warp_mouse(q)
		await _mouse(q, false, true, 0)
		await _frames(2)
		board._tick_hand_hover()
		print("OVERLAP f=", f, " x=", int(q.x), " (c3 ", int(ga.x), ", c4 ", int(gb.x), ") -> card ", board._hover_card.hand_index if board._hover_card != null else -1)
	await _wait(0.6)
	board._tick_hand_hover()
	await _wait(0.5)
	await _shot("leftovers_hand_hover_nearest_card")
	await _mouse(Vector2(900, 300), false, true, 0)
	# glisser : ombre portee
	var hand: Array = _me()["hand"]
	var idx := -1
	for i in hand.size():
		if gm.can_build_room_at(0, i, (_me()["dungeon"] as Array).size()) and not bool((hand[i] as Dictionary).get("advanced", false)):
			idx = i
			break
	var card: CardUI = _hand_cards()[idx]
	var c0 := card.get_global_rect().get_center()
	await _mouse(c0, true, false)
	for k in range(1, 9):
		await _mouse(c0.lerp(Vector2(1000, 600), float(k) / 8.0), false, true, MOUSE_BUTTON_MASK_LEFT)
	await _wait(0.2)
	await _shot("leftovers_drag_card_shadow")
	await _mouse(c0, false, false)
	await _settle()
	# salle posee en attente : face cachee, agrandie, avec son ombre
	if gm.build_room_at(0, idx, (_me()["dungeon"] as Array).size()):
		board.refresh()
	await _settle()
	for sl in board._dungeon_slots:
		var cu = (sl as DungeonSlot).card_container.get_child(0).get_child(0) if (sl as DungeonSlot).card_container.get_child_count() > 0 else null
		if cu != null and cu.card_data != null and cu.card_data.face_down:
			print("PENDING scale=", cu.scale, " rest=", cu._rest_scale, " size=", cu.size, " default=", cu.default_size, " shadow=", (sl as DungeonSlot).get_children().filter(func(c): return c is TextureRect and c.is_in_group("under_card")).size())
	await _shot("leftovers_pending_room_shadow")

func _big_games() -> void:
	main_scene = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main_scene)
	await _wait(0.5)
	main_scene.use_extensions = true
	main_scene.apk_decks = ["crash-landing"]
	main_scene.players = 5
	main_scene.show_solo_count()
	await _wait(0.4)
	await _shot("big_player_count_carousel_5_center_with_crash_landing")
	main_scene.players = 6
	main_scene._draw_fans()
	await _wait(0.2)
	await _shot("big_player_count_carousel_6_center_with_crash_landing")
	main_scene.apk_decks = []
	main_scene.show_solo_count()
	await _wait(0.4)
	await _shot("big_player_count_carousel_without_crash_landing_hint")
	main_scene.apk_decks = ["crash-landing", "players-choice"]
	main_scene.show_setup(6)
	await _wait(0.4)
	await _shot("big_setup_6_players_refused_players_choice")
	main_scene.apk_decks = ["crash-landing", "hidden-heroes"]
	main_scene.show_setup(6)
	await _wait(0.4)
	await _shot("big_setup_6_players_accepted")
	main_scene.queue_free()
	main_scene = null
	await _frames()
	for n in [5, 6]:
		await _new_game(424242, "", n, 1, ["crash-landing"])
		await _settle()
		await _shot("big_board_%d_players_foe_selector" % n)
		if n == 6: # 6 heros en ville (colonne defilante) et un donjon adverse garni
			_heroes_town(6)
			_dungeon_fill(_me(), 3)
			_dungeon_fill(_foe(), 5)
			await _settle()
			await _shot("big_board_6_players_six_heroes_in_town_foe_dungeon")
		await _teardown()
	await _new_game(424242, "boss", 6, 6, ["crash-landing"])
	await _wait(0.3)
	await _shot("big_board_6_players_seat_selector")
	await _teardown()

## Ecrans multijoueur (OnlineMenus.gd) : pas de frame APK de reference, comparaison a la specification C# (MultiplayerScene, MenuOnlineScene, ...).
class FakeOnline extends RefCounted:
	var current_G := {"gameOver": null, "turnDeadline": 0}
	var current_awaited := [0]
	var current_moves := []
	var player_id := 0
	var clock_offset_ms := 0

func _label_buttons() -> Dictionary:
	var out := {}
	for b in main_scene.find_children("*", "TextureButton", true, false):
		if b.get_child_count() > 0 and b.get_child(0) is Label and (b.get_child(0) as Label).name == "Label":
			out[(b.get_child(0) as Label).text] = b
	return out

func _online_menus() -> void:
	main_scene = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main_scene)
	await _wait(0.5)
	main_scene.profile = {"name": "Zed the Wise", "avatar": "avatar_gorgona"}
	main_scene.online.match_id = "KWPF"
	main_scene.online.player_id = 0
	main_scene.show_multi()
	await _wait(0.3)
	await _shot("online_multiplayer_scene_decks_closed")
	await _wait(1.8)
	await _shot("online_multiplayer_scene_play_online_play_with_friends")
	main_scene.menus.show_online()
	await _wait(0.4)
	await _shot("online_menu_worldwide_with_friends_change_user")
	# WORLDWIDE (hors APK) : liste des salons publics ; serveur absent, les etats sont injectes comme le ferait un push `rooms`
	main_scene.server_host = "ws://127.0.0.1:1"
	main_scene.menus.show_public()
	await _wait(0.3)
	await _shot("online_worldwide_public_games_loading")
	main_scene.menus._on_rooms([])
	await _wait(0.3)
	await _shot("online_worldwide_public_games_empty")
	var rooms: Array = []
	var titles := ["Duel du soir", "Zed's game", "Crash Landing 6 players", "A very long public game title!", "Newbies welcome", "Friday night", "Hidden Heroes only", "Late night", "Casual"]
	for i in titles.size():
		rooms.append({"code": "AB%02d" % i, "title": titles[i], "host": ["Hosty", "Zed the Wise", "A very long username that never ends", "player_k3x9", "Bob", "Cara", "Dan", "Eve", "Fay"][i], "numPlayers": [2, 4, 6, 3, 4, 2, 4, 3, 2][i], "free": [1, 3, 5, 1, 2, 1, 2, 2, 1][i],
			"sets": [[], ["players-choice"], ["crash-landing", "hidden-heroes", "tools", "players-choice"], ["next-level"], ["tools", "tools-wiki"], [], ["hidden-heroes"], ["crash-landing"], []][i], "status": "open"})
	main_scene.menus._on_rooms(rooms)
	await _wait(0.3)
	await _shot("online_worldwide_public_games_list")
	main_scene.menus._pub["scroll"].scroll_vertical = 300
	await _wait(0.3)
	await _shot("online_worldwide_public_games_list_scrolled")
	await _wait(3.2) # PUBLIC_UNREACHABLE_S : plus de liaison, la liste cede la place au message
	await _shot("online_worldwide_public_games_server_unreachable")
	main_scene.menus.msg_box("NETWORK ERROR", "Game is full")
	await _wait(0.3)
	await _shot("online_message_box_network_error_game_is_full")
	main_scene.menus.show_profile(true, false)
	await _wait(0.4)
	await _shot("online_change_name_avatar")
	main_scene.find_children("*", "LineEdit", true, false)[0].grab_focus()
	await _wait(0.2)
	await _shot("online_change_name_avatar_entry_focused")
	main_scene.menus.show_friends()
	await _wait(0.4)
	await _shot("online_with_friends_new_game_room_code")
	_label_buttons()["ROOM CODE"].pressed.emit()
	await _wait(0.8)
	var e: LineEdit = main_scene.find_children("*", "LineEdit", true, false)[0] # le nom « Entry » peut etre pris par l'ecran precedent (libere en fin d'image)
	await _shot("online_with_friends_room_code_entry_empty")
	e.grab_focus()
	e.text = "KWPF"
	await _wait(0.2)
	await _shot("online_with_friends_room_code_entry_typed")
	main_scene.menus.show_friends()
	await _wait(0.4)
	await _shot("take_135")
	main_scene.show_solo_count("online")
	await _wait(0.4)
	await _shot("online_new_game_how_many_players")
	var o = main_scene.online
	o.is_host = true
	main_scene.show_waiting()
	await _wait(0.2)
	var seat := func(n, av, w, d, bot): return {"name": n, "bot": bot, "connected": true, "avatar": av, "wins": w, "defeats": d}
	var free := {"name": null, "bot": false, "connected": false, "avatar": "", "wins": 0, "defeats": 0}
	o.lobby_changed.emit({"status": "open", "numPlayers": 4, "host": 0, "seats": [seat.call("Zed the Wise", "avatar_gorgona", 12, 7, false), free, free, free]})
	await _wait(0.5)
	await _shot("online_waiting_room_host_alone_start_with_bots")
	o.lobby_changed.emit({"status": "open", "numPlayers": 4, "host": 0, "seats": [seat.call("Zed the Wise", "avatar_gorgona", 12, 7, false), seat.call("player_k3x9", "avatar_robobo", 0, 2, false), seat.call("A very long username that never ends", "avatar_croak", 105, 3, false), free]})
	await _wait(0.5)
	await _shot("online_waiting_room_three_players_ok")
	o.current_num_players = 6 # salle de 6 sieges (Crash Landing) : 6 lignes plus serrees
	main_scene.show_waiting()
	await _wait(0.2)
	o.lobby_changed.emit({"status": "open", "numPlayers": 6, "host": 0, "seats": [seat.call("Zed the Wise", "avatar_gorgona", 12, 7, false), seat.call("player_k3x9", "avatar_robobo", 0, 2, false), seat.call("A very long username that never ends", "avatar_croak", 105, 3, false), seat.call("Bot", "avatar_croak", 0, 0, true), free, free]})
	await _wait(0.5)
	await _shot("online_waiting_room_six_seats_crash_landing")
	o.current_num_players = 4
	main_scene.queue_free()
	main_scene = null
	await _frames()
	# compte a rebours sur un plateau
	await _new_game()
	var fake := FakeOnline.new()
	fake.current_G["turnDeadline"] = int(Time.get_unix_time_from_system() * 1000.0) + 42500
	var cd = load("res://godot/scripts/CountDown.gd").new(fake)
	board.add_child(cd)
	await _wait(0.6)
	await _shot("online_countdown_over_board")
	fake.current_G["turnDeadline"] = int(Time.get_unix_time_from_system() * 1000.0) + 3500
	await _wait(0.6)
	await _shot("online_countdown_under_5s")
	var pb: Control = board._playing_bubble(1, 0) # « IS PLAYING! » (BubblesFactory.CreateIsPlayingBubble) sous le compte a rebours
	board._playing[1] = pb
	await _wait(1.2)
	await _shot("online_is_playing_bubble")
	await _teardown()

# ---------------------------------------------------------------------------------------------------------------------
# Plateau
# ---------------------------------------------------------------------------------------------------------------------

func _teardown() -> void:
	Engine.time_scale = 1.0
	if board != null and is_instance_valid(board):
		board.queue_free()
	if gm != null and is_instance_valid(gm):
		gm.queue_free()
	board = null
	gm = null
	await _frames(2)

## Le geste de l'APK (CardExtractBehavior) : appui sur la carte `idx` de la main, extraction, relachement en `drop` (cf. ui_smoke._drag_card).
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

## Centre de l'emplacement libre (ou de `ti`) pouvant recevoir la salle `idx` ; (-1, -1) si aucun.
func _room_drop_pos(idx: int, ti: int = -1) -> Vector2:
	var data := {"type": "card", "hand_index": idx}
	var dsize: int = ((gm.G["players"] as Dictionary)[0]["dungeon"] as Array).size()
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
	if phase == "boss" and me.get("boss") == null and board._boss_ready:
		board._confirm_btn.pressed.emit()

## Partie neuve (graine fixe) amenee au debut de la construction du tour 1. stop_at = "boss" / "discard" : s'arrete plus tot (ecrans de debut).
func _new_game(seed_: int = 424242, stop_at := "", n_players := 2, n_humans := 1, sets := ["base"]) -> void:
	await _teardown()
	seed(seed_)
	CardDB._rng.seed = seed_
	gm = GameManager.new()
	add_child(gm)
	gm.rng.seed = seed_
	gm.start_new_game(n_players, n_humans, sets)
	board = load("res://godot/scenes/Board.tscn").instantiate()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.skip_animations = true
	board.setup(gm, func(): pass)
	await _wait(0.1)
	if stop_at == "boss":
		return
	for step in 150:
		var G: Dictionary = gm.G
		if stop_at == "discard" and board._is_opening_discard_for_me():
			_apk_bosses(n_players)
			return
		if (str(G.get("phase", "")) == "build" or (str(G.get("phase", "")) == "setup" and bool(G.get("setupBuild", false)))) and (G.get("pendingChoice", {}) as Dictionary).is_empty() and int((G["players"][0] as Dictionary).get("buildsThisTurn", 0)) == 0 and not gm.legal_moves(0).is_empty():
			board.set_process(false)
			_apk_bosses(n_players)
			return
		await _wait(0.05)
		if stop_at == "discard" and board._is_opening_discard_for_me(): # le choix peut apparaitre pendant l'attente : _act_simple le defausserait
			_apk_bosses(n_players)
			return
		_act_simple()
		board._process(0.21)
	var Gd: Dictionary = gm.G
	push_error("capture : la construction du tour 1 n'a pas ete atteinte (phase=%s pc=%s builds=%s moves=%d popup=%s)" % [Gd.get("phase"), str(Gd.get("pendingChoice", {})).substr(0, 200), (Gd["players"][0] as Dictionary).get("buildsThisTurn"), gm.legal_moves(0).size(), board._popup_kind])

## Les frames de l'APK (INDEX.md) : Draculord (nous, en bas) contre King Croak (en haut), donc meme decor de donjon et memes sprites que la reference (tools/parity/image_diff.py).
func _apk_bosses(n_players: int) -> void:
	if n_players == 2:
		_me()["boss"] = _boss_dict("BMA001")
		_foe()["boss"] = _boss_dict("BMA003")
		gm.G["xpOrder"] = [0, 1] # APK : Draculord (900 XP) joue en 1er (pastille « 1 »), King Croak (800 XP) en 2e ; le boss tire au hasard changeait l'ordre
		board._order_cache = {}
		board.refresh()

func _me() -> Dictionary:
	return gm.G["players"][0]

func _foe() -> Dictionary:
	return gm.G["players"][1]

## Cartes de la pioche (une copie) : salles ordinaires / avancees, sorts, par id ou au hasard (graine fixe).
func _take(kind: String, id := "") -> Dictionary:
	var deck: Array = gm.G["decks"][kind]
	for i in deck.size():
		if id == "" or str((deck[i] as Dictionary).get("id", "")) == id:
			return deck.pop_at(i)
	return {}

## Main de n cartes : on garde la main courante, on complete (salles / sorts en alternance) ou on retire.
func _hand_n(n: int, spells := -1) -> void:
	var hand: Array = _me()["hand"]
	while hand.size() > n:
		hand.pop_back()
	var k := 0
	while hand.size() < n:
		var kind := "spells" if (spells >= 0 and k < spells) else "rooms"
		if spells < 0:
			kind = "spells" if k % 3 == 2 else "rooms"
		hand.append(_take(kind))
		k += 1

func _heroes_town(n: int, epic := false, from := 0) -> void:
	var town: Array = gm.G["town"]
	town.clear()
	var pool: Array = CardDB.heroes.filter(func(h): return bool((h as Dictionary).get("epic", false)) == epic)
	for i in n:
		town.append((pool[(from + i) % pool.size()] as Dictionary).duplicate(true))

func _room_proto(type_: String, advanced := false, skip := 0) -> Dictionary:
	for r in CardDB.rooms:
		var d: Dictionary = r
		if str(d.get("type", "")) == type_ and bool(d.get("advanced", false)) == advanced and str(d.get("set", "base")) == "base":
			if skip == 0:
				var c: Dictionary = d.duplicate(true)
				c["isRoom"] = true
				c["faceDown"] = false
				return c
			skip -= 1
	return {}

func _dungeon_fill(pl: Dictionary, n: int, face_down := false) -> void:
	var dng: Array = pl["dungeon"]
	dng.clear()
	for i in n:
		var r := _room_proto("monster" if i % 2 == 0 else "trap", false, i / 2)
		r["faceDown"] = face_down
		dng.push_front([r])

## Etendue horizontale de la main (bords des cartes tournees) : comparee aux chiffres de INDEX.md.
func _hand_span() -> String:
	var x0 := 9999.0
	var x1 := 0.0
	for c in _hand_cards():
		var cc := c as Control
		var r := cc.get_global_transform() * Rect2(Vector2.ZERO, cc.size)
		x0 = minf(x0, r.position.x)
		x1 = maxf(x1, r.end.x)
	return "%d cartes x %d..%d" % [_hand_cards().size(), x0, x1]

## Attend la fin des vols de pioche (DrawnCard : 0,5 s d'entree + 0,5 s de retournement + 2 s d'attente + atterrissage, par image donc lent au chargement).
func _draws_done(max_s := 20.0) -> void:
	var t := 0.0
	while t < max_s and not get_tree().get_nodes_in_group("drawn_card").is_empty():
		await get_tree().process_frame
		t += get_process_delta_time()
	await _settle()

func _settle(n: int = 5) -> void:
	board.refresh()
	await _frames(n)
	await _wait(0.12)

func _mouse(pos: Vector2, pressed: bool, motion: bool, mask: int = 0) -> void:
	var ev: InputEventMouse
	if motion:
		var m := InputEventMouseMotion.new()
		m.button_mask = mask
		ev = m
	else:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev = b
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev, true)
	await get_tree().process_frame

func _hand_cards() -> Array:
	return board.hand_layer.get_children().filter(func(c): return not c.is_queued_for_deletion())

func _buttons(n: Node, out: Array = []) -> Array:
	for c in n.get_children():
		if c is BaseButton:
			out.append(c)
		_buttons(c, out)
	return out

func _board_shots() -> void:
	# --- debut de partie : choix du boss, defausse de 2 cartes
	await _new_game(424242, "boss")
	await _shot("boss_pick_carousel")
	await _new_game(424242, "discard")
	await _settle()
	await _shot("discard_hand_7cards")

	# --- tour 1 : donjons vides, main de 5
	await _new_game()
	await _settle()
	await _shot("build_t1_empty_dungeons_5_slot_outlines_room_deck_pile_in_opponent_row")

	# --- main en eventail : 5, 6, 7, 8 cartes (ville 3 heros ordinaires puis epiques)
	_heroes_town(3)
	_dungeon_fill(_me(), 2)
	_dungeon_fill(_foe(), 3)
	_hand_n(5, 1)
	await _settle()
	print("SPAN ", _hand_span())
	await _shot("build_t3_hand_5cards_mage_thief_cleric_in_town")
	_hand_n(6, 2)
	await _settle()
	print("SPAN ", _hand_span())
	await _shot("build_t5_hand_6_cards_wide_fan_playable_rooms_colored_spells_grey")
	_heroes_town(4, true)
	_dungeon_fill(_me(), 3)
	_dungeon_fill(_foe(), 4)
	_hand_n(7, 2)
	_me()["buildsThisTurn"] = 1
	_me()["passed"] = true # APK t6 : ni PASS TURN ni DONE!, main entierement grisee = j'ai deja appuye sur DONE! (le bouton s'efface, DoneButtonEntity.StopAndHideButton)
	await _settle()
	print("SPAN ", _hand_span())
	await _shot("build_t6_hand_7_cards_fan_epic_heroes_gold_cards_in_town")
	_me()["passed"] = false
	_me()["buildsThisTurn"] = 0
	_hand_n(8, 3)
	var previous_hand: Array = _me().hand
	# Tour 7 : meme main avant et pendant l'avertissement de PASS TURN.
	_me().hand = [21,13,27,22,18,54,53,43].map(_base_card)
	_arrange(_me(), [21,22,29])
	_me().dungeon[0].push_front(_base_card(24))
	_arrange(_foe(), [13,24,31,27,22])
	_foe().dungeon[2].push_front(_base_card(36))
	_foe().dungeon[4].push_front(_base_card(12))
	gm.G.town = [60,56,81,93,82].map(_base_card)
	await _settle()
	await _frames(3)
	var sc: ScrollContainer = board._town_scroll
	sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	await _frames(3)
	print("SPAN ", _hand_span())
	await _shot("build_t7_hand_8_cards_wide_fan_hero_column_overflow_scrolled")

	# --- bulle de mise en garde (PASS TURN alors qu'une salle peut etre construite)
	board._on_pass_pressed()
	await _frames(3)
	for l in board._warn.find_children("*", "Label", true, false):
		print("DBG warn label size=", (l as Label).size, " lines=", (l as Label).get_line_count(), " lh=", (l as Label).get_line_height(), " font_h=", (l as Label).get_theme_font("font").get_height(21), " text=", (l as Label).text.json_escape())
	await _shot("build_t7_pass_warning_bubble_8_card_hand_fan")
	board._warn_hide()
	_me().hand = previous_hand

	# --- carte selectionnee (survol / appui) puis glisser au-dessus d'un emplacement, puis appui long
	_hand_n(6, 2)
	_heroes_town(3)
	_dungeon_fill(_me(), 0) # APK : donjon vide, le seul emplacement libre est celui du boss (1220)
	_dungeon_fill(_foe(), 3)
	await _settle()
	var hand: Array = _me()["hand"]
	var idx := -1
	for i in hand.size():
		if gm.can_build_room_at(0, i, (_me()["dungeon"] as Array).size()) and not bool((hand[i] as Dictionary).get("advanced", false)):
			idx = i
			break
	var card: CardUI = _hand_cards()[idx]
	var c0 := card.get_global_rect().get_center()
	await _mouse(Vector2(c0.x, c0.y - 60.0), false, true, 0) # survol : la carte monte
	card.set_hovered(true) # _tick_hand_hover lit la VRAIE position du curseur (push_input ne la change pas) : on declenche le survol a la main
	await _wait(0.3)
	await _wait(1.0) # CardMoveBehavior : le lerp de survol (x 2,4, -180 px) met ~1 s a se poser
	await _shot("build_card_selected_in_hand")
	await _mouse(Vector2(1000, 400), false, true, 0)
	await _wait(0.3)
	var slot_c := Vector2(1170, 780) # centre sur le doigt
	await _mouse(c0, true, false)
	for k in range(1, 9):
		await _mouse(c0.lerp(slot_c, float(k) / 8.0), false, true, MOUSE_BUTTON_MASK_LEFT)
	await _wait(0.2)
	await _shot("build_dragging_card_over_slot_midway")
	await _mouse(c0, false, false) # annule (relache sur la main)
	_dungeon_fill(_me(), 1)
	await _settle()
	card = _hand_cards()[idx]
	c0 = card.get_global_rect().get_center()
	# I-06 : plus d'appui long sur une carte de la main (l'APK n'en a pas) : plus de captures longpress_*
	_dungeon_fill(_me(), 1)
	await _settle()

	# --- salles empilees : salle posee sur une salle visible (la plus ancienne dessine son bandeau)
	var over := _room_proto("trap", false, 1)
	((_me()["dungeon"] as Array)[0] as Array).push_back(over)
	((_foe()["dungeon"] as Array)[1] as Array).push_back(_room_proto("monster", false, 2))
	await _settle()
	await _shot("stacked_rooms_older_card_peeks_header_strip")

	# --- Level up : zoom du boss
	board._on_level_up_pressed()
	await _frames(3)
	await _shot("levelup_button_tap_shows_boss_card_zoom_with_levelup_text")
	board._zoom_hide()

func _motivation_board() -> void:
	_arrange(_me(), [21])
	_me().dungeon[0].push_front(_base_card(11))
	_arrange(_foe(), [12, 24, 36])
	_me().wounds = [{"wounds":1}]
	_foe().souls = [{"souls":1}, {"souls":1}]
	_foe().wounds = [{"wounds":1}]
	_foe().hand = []
	gm.G.setupBuild = false
	gm.G.erase("buildWindow")

func _late_dungeons(final_turn: bool) -> void:
	_arrange(_me(), [21, 22, 29])
	_me().dungeon[-1].push_front(_base_card(11))
	_me().dungeon[0].push_front(_base_card(24))
	_arrange(_foe(), [13, 24, 31, 22, 39] if final_turn else [13, 30, 31, 27, 22])
	_foe().dungeon[-1].push_front(_base_card(12))
	_foe().dungeon[-3].push_front(_base_card(36))
	if not final_turn:
		_foe().dungeon[-2].push_front(_base_card(24))
	_foe().leveledUp = true
	board._lvl_seen[1] = true
	gm.G.setupBuild = false

func _states() -> void:
	# --- fenetre d'aventure : barre de temps verte au-dessus du heros, sort dore en main
	await _new_game()
	board.win_time_scale = 1.0
	var G: Dictionary = gm.G
	var me := _me()
	var foe := _foe()
	_motivation_board()
	G.town = [_base_card(60)]
	foe.entrance = [_base_card(62)]
	me.hand = [21, 22, 13, 50].map(_base_card)
	G["phase"] = "adventure"
	# Fenetre avant l'entree du combattant dans le donjon de King Croak.
	G["adventure"] = {}
	G["activePlayer"] = 1
	await _settle()
	board._auto_pass(0.27)
	await _frames(3)
	await _shot("adv_timer_bar_full_green_above_hero_card")
	for i in 6:
		board._auto_pass(0.42)
	await _frames(2)
	await _shot("adv_timer_bar_nearly_empty")

	# --- pile de sorts au centre avec barre de temps
	await _new_game()
	board.win_time_scale = 1.0
	G = gm.G
	me = _me()
	_motivation_board()
	G.town = [60, 78, 72].map(_base_card)
	_foe().wounds.append({"wounds":1})
	me.hand = [21, 22, 13, 29].map(_base_card)
	var spell := _base_card(50)
	G["stack"] = [{"id": "spell-x-1", "type": "spell", "playerId": 0, "card": spell, "target": {}, "resolved": false}] # APK : mon Motivation, a l'echelle de la main
	G["stackPassed"] = {"1": true, 1: true}
	G["stackReturnPlayer"] = 1
	G["stackActivePlayer"] = 1
	G["activePlayer"] = 0
	await _settle()
	board._process(0.5)
	board._process(0.5)
	await _frames(3)
	await _shot("spell_stack_motivation_in_center_with_green_timer_bar")
	(G["stack"][0] as Dictionary)["playerId"] = 1 # le sort de l'adversaire arrive a l'echelle 1 (APK : 350 x 490)
	(G["stack"][0] as Dictionary)["card"] = _base_card(44)
	_late_dungeons(false)
	_me().wounds = [{"wounds":2}]
	_me().souls = [{"souls":2}]
	_foe().wounds = [{"wounds":2}, {"wounds":1}]
	_foe().souls = [{"souls":2}, {"souls":2}]
	_me().hand = [21,13,27,22,18,54,53,43].map(_base_card)
	_foe().entrance = [_base_card(90)]
	G["town"] = [60,56,84,83].map(_base_card)
	G["phase"] = "adventure" # frame APK spellbattle_has_played : plaque ADVENTURE PHASE (le sort est joue pendant la traversee)
	board.refresh()
	board._process(0.1)
	board._town_scroll.scroll_vertical = 0
	print("PHASE-DBG stack my moves: ", str(gm.legal_moves(0)).substr(0, 300))
	board._notice_reset()
	board._notice_ai(1, {"type": "playSpell", "args": []})
	await _frames(3)
	await _shot("spellbattle_has_played_a_spell_notice_top_right_exhaustion_stack")

	# --- capacite de salle adverse (notice + carte de la salle soulevee)
	await _new_game()
	_motivation_board()
	_me().dungeon[0].pop_front()
	_me().hand = [21,22,13,50].map(_base_card)
	_foe().souls.resize(1)
	gm.G.town = [80,62,60].map(_base_card)
	gm.G.activePlayer = 1
	await _settle()
	board._notice_reset()
	board._notice_ai(1, {"type": "activateRoom", "args": [0]}, _base_card(36))
	await _frames(3)
	await _shot("notice_opponent_has_played_a_room_ability_mimic_vault_glow")

	# --- heros assignes aux donjons (leurre) : cartes en eventail a l'entree des deux couloirs
	await _new_game()
	_arrange(_me(), [11])
	_me().dungeon[0].push_front(_base_card(9))
	_arrange(_foe(), [12,24,27])
	_me().hand = [21,22,13,50].map(_base_card)
	_me().entrance = [_base_card(58)]
	_foe().entrance = [76,74].map(_base_card)
	gm.G.town = [_base_card(80)]
	gm.G["phase"] = "bait"
	await _settle()
	board._notice_reset()
	await _frames(2)
	await _shot("bait_phase_heroes_assigned_to_dungeons")
	gm.G["phase"] = "build"
	_arrange(_me(), [9])
	_arrange(_foe(), [12])
	gm.G.town = [80,76].map(_base_card)
	_me().hand = [21,22,11,50].map(_base_card)
	(_me()["entrance"] as Array).clear()
	(_foe()["entrance"] as Array).clear()
	await _settle()

	# --- sort Freeze resolu : glace sur une salle adverse (la notice est partie)
	board._notice_reset()
	for sl in board._foe_slots:
		var cu: Array = (sl as Control).find_children("*", "CardUI", true, false)
		if not cu.is_empty():
			(cu[0] as CardUI).set_frozen(true)
			break
	await _frames(3)
	await _shot("spell_freeze_resolved_target_room_frozen_ice")

	# --- aventure contre le boss adverse (frames APK adv_t10 / adv_boss_dead) : phase ADVENTURE, pile de heros epiques a l'entree du donjon du haut,
	# un heros sur le boss (blessure prise), puis boss elimine (pierre tombale RIP)
	await _new_game()
	board.set_process(false)
	var G2: Dictionary = gm.G
	(_foe()["hand"] as Array).clear()
	_late_dungeons(true)
	G2.turn = 10
	_foe().souls = [56,57,58,59,61,62,63,64,65,66].map(func(i): return CardDB.soul_entry(_base_card(i)))
	_heroes_town(0)
	var ents: Array = _foe()["entrance"]
	ents.assign([81,84,95,89].map(_base_card))
	var boss_hero: Dictionary = ents[0]
	G2["phase"] = "adventure"
	G2.erase("buildWindow")
	G2["adventure"] = {"playerId": 1, "hero": boss_hero, "roomIndex": 5, "hp": 1, "pause": "post-damage"}
	G2["adventurePausePassed"] = {"1": true, 1: true}
	G2["activePlayer"] = 1
	for i in 3:
		(_foe()["wounds"] as Array).append({"name": "x", "wounds": 1})
	for i in 4:
		(_me()["wounds"] as Array).append({"name": "x", "wounds": 1})
	for i in 2:
		(_me()["souls"] as Array).append({"name": "x", "souls": 1})
	_me().hand = [21,13,27,22,18,18,15,54,53,43].map(_base_card)
	await _settle()
	board._hero_pawn = board._create_hero_pawn(boss_hero, 1)
	board.hero_crossing_layer.add_child(board._hero_pawn)
	board._hero_pawn.global_position = Vector2(1487, 277)
	await _frames(3)
	await _shot("adv_t10_cleric_reaches_boss_wound_taken_boss_wounds_x5")
	board._hero_pawn.queue_free()
	board._hero_pawn = null
	G2["adventure"] = {}
	ents.assign([95,89].map(_base_card))
	(_foe()["wounds"] as Array).append({"name": "x", "wounds": 1})
	(_foe()["wounds"] as Array).append({"name": "x", "wounds": 1})
	G2["players"][1]["eliminated"] = true
	G2["players"][1]["manuallyKilled"] = true # fixture : elimination sans blessures = IsManuallyKilled (Boss.IsAlive est recalcule en direct)
	await _settle()
	await _shot("adv_boss_dead_rip_tombstone_hero_card_stack_town_left")

	# --- menus en jeu : pause, parametres, galerie
	await _new_game()
	_hand_n(5, 1)
	await _settle()
	board._on_menu_pressed()
	await _wait(0.4) # CrossFade 0,2 s de la modale (UiKit.cross_fade_in)
	await _shot("menu_paused_resume_card_gallery_settings_quit_game")
	var menu = board._popup.find_children("*", "Control", true, false).filter(func(c): return c.get_script() != null and str(c.get_script().resource_path).ends_with("InGameMenu.gd"))[0]
	menu.page = "settings"
	menu._build()
	await _frames(4)
	await _shot("menu_settings_music_sound_game_speed_toggles_back_arrow")
	menu.page = "main"
	menu._build()
	menu._open_gallery()
	await _wait(0.8) # fondu de la modale (0,2 s) + entree des cartes : l'APK est photographie a l'arret
	await _shot("menu_card_gallery_boss_cards_grid_left_tabs")
	var g = menu.gallery
	g.select_tab(1)
	await _frames(6)
	await _shot("menu_card_gallery_room_cards_tab")
	g.close_gallery()
	board._popup_close()

func _winner_frame(seconds: float) -> void:
	# Le decagone avance d'un sommet par seconde. L'encodage des prises
	# precedentes ne doit pas determiner la position des cristaux.
	board._gameover.set_process(false)
	board._gameover._t = 0.0
	board._gameover._process(seconds)

func _end_screens() -> void:
	await _new_game()
	_hand_n(5, 1)
	gm.G["gameOver"] = {"winner": 0, "reason": "souls"}
	_foe()["eliminated"] = true # APK : le boss adverse vaincu laisse sa pierre RIP dans son couloir
	_foe()["manuallyKilled"] = true
	await _settle(8)
	await _wait(0.6)
	_winner_frame(0.574)
	await _shot("gameover_lose_opponent_is_the_winner_gold_crystals_ok_button")
	await _new_game()
	gm.G["gameOver"] = {"winner": 1, "reason": "wounds"}
	for stack in _foe()["dungeon"]:
		if not stack.is_empty():
			stack.back()["faceDown"] = false
	gm.G["phase"] = "adventure" # APK lose_rip : la plaque ADVENTURE PHASE reste affichee sous le voile de fin
	_me()["eliminated"] = true # vraie fin de partie (GameManager.gd:190) : le boss vaincu laisse sa petite pierre RIP dans son couloir (DungeonFrameEntity.cs:297-306,498-501, frame lose_rip)
	_me()["manuallyKilled"] = true # fixture : elimination sans blessures = IsManuallyKilled (Boss.IsAlive est recalcule en direct)
	for i in 5:
		(_me()["wounds"] as Array).append({"name": "Fighter", "wounds": 1})
	await _settle(8)
	await _wait(0.6)
	await _shot("gameover_lose_you_lose_tombstone")
	await _teardown()

# ---------------------------------------------------------------------------------------------------------------------
# Audit par phase (docs/reference/godot_screens/PHASES.md) : vrai flux de partie (animations actives), un cliche par moment
# ---------------------------------------------------------------------------------------------------------------------

## Attend (au plus max_s) que until() soit vrai ; le plateau tourne en temps reel (IA, fenetres chronometrees, animations).
func _until(until: Callable, max_s := 30.0) -> bool:
	board.set_process(true)
	var t := 0.0
	while t < max_s:
		if until.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return false

func _phase() -> String:
	return str(gm.G.get("phase", ""))

## Premier coup « construire » simple (emplacement libre) de la main, -1 s'il n'y en a pas.
func _plain_build() -> Dictionary:
	for m in gm.legal_moves(0):
		var d: Dictionary = m
		if str(d.get("type", "")) == "buildRoom" and (d.get("args", []) as Array).size() == 1:
			return d
	return {}

## Appuie sur DONE! (le bouton central) jusqu'a ce que pred() soit vrai : seulement quand ma pose est faite (ou pendant la fenetre de sorts avant la
## revelation, qui demande un 2e DONE!), jamais au debut de mon tour de construction ; le plateau tourne en temps reel (IA, animations).
func _done_until(pred: Callable, max_s := 30.0) -> bool:
	board.set_process(true)
	var t := 0.0
	var since := 1.0
	while t < max_s:
		if pred.call():
			return true
		var G: Dictionary = gm.G
		since += get_process_delta_time()
		if since > 0.3 and _phase() in ["setup", "build"] and (G.get("pendingChoice", {}) as Dictionary).is_empty() and (G.get("stack", []) as Array).is_empty() 				and (G.has("buildWindow") or int(_me().get("buildsThisTurn", 0)) >= 1) and gm.legal_moves(0).any(func(m): return str((m as Dictionary).get("type", "")) == "passBuild"):
			since = 0.0
			board._on_pass_pressed()
		await get_tree().process_frame
		t += get_process_delta_time()
	return false

## Sur la reference Android les deux heros sont encore en ville. La partie
## jouee dans _phases attire les deux et sert a verifier la transition en direct.
func _adventure_banner() -> void:
	await _new_game()
	_dungeon_fill(_foe(), 2)
	_dungeon_fill(_me(), 1)
	_me()["dungeon"][0].push_front(_room_proto("trap"))
	_hand_n(3)
	gm.G["town"].clear()
	for id in ["BMA074", "BMA080"]:
		for hero in CardDB.heroes:
			if hero.get("id") == id:
				gm.G["town"].append(hero.duplicate(true))
				break
	gm.G["phase"] = "adventure"
	gm.G["setupBuild"] = false
	gm.G.erase("buildWindow")
	await _settle()
	await _shot("adventure_phase_banner_start")

func _phases() -> void:
	# --- 1. choix du boss : confirmation (les autres cartes se retournent, YOU ARE <boss>)
	await _new_game(424242, "boss")
	board.skip_animations = false
	board._boss_stop()
	board.refresh() # rotation reelle (RandomBossSelectionScene)
	await _wait(2.0)
	await _shot("boss_pick_carousel_spinning_face_down")
	while not board._boss_ready:
		await _wait(0.2)
	await _wait(0.6)
	await _shot("boss_pick_stopped_you_are_boss")
	board._boss_confirm()
	await _wait(0.5)

	# --- 2. defausse d'ouverture : deux cartes choisies, bouton CONTINUE
	await _new_game(424242, "discard")
	board.skip_animations = false
	await _settle()
	board._on_hand_card_tap(1, (_me()["hand"] as Array)[1])
	board._on_hand_card_tap(4, (_me()["hand"] as Array)[4])
	await _settle()
	await _shot("discard_selected_gold_border_continue_diamond_button")

	# --- 3. construction : tour de mise en place (APK t1), puis tour de construction normal (pose face cachee, DONE!, revelation)
	await _new_game()
	board.skip_animations = false
	board.win_time_scale = 1.0
	board.set_process(false)
	await _settle()
	var mv := _plain_build()
	if mv.is_empty():
		push_error("capture phases : pas de coup de construction simple")
	else:
		gm.apply_move(0, mv)
		board.refresh()
		await _wait(0.9)
		await _shot("build_t1_first_room_placed_facedown_room_deck_back_done_button")
		# DONE valide ma salle de depart (setupBuild), l'IA pose la sienne, revelation : premier tour de construction (APK t2)
		var ok := await _done_until(func(): return _phase() == "build" and not bool(gm.G.get("setupBuild", false)) and int(_me().get("buildsThisTurn", 0)) == 0 and gm.G.get("buildWindow") == null and not _plain_build().is_empty(), 25.0)
		board.set_process(false)
		await _wait(2.5) # fin de l'animation de pioche du debut de tour
		await _draws_done() # la carte piochee reste 2 s au centre puis rejoint la main : la frame APK est prise apres
		await _settle()
		print("PHASE-DBG t2 build ok=", ok, " turn=", gm.G.get("turn"), " town=", (gm.G["town"] as Array).size())
		await _shot("build_t2_first_room_revealed_succubus_spa_both_dungeons_2heroes_town_5card_hand")
		mv = _plain_build()
		gm.apply_move(0, mv)
		board.refresh()
		await _wait(0.9)
		await _draws_done()
		await _shot("build_room_placed_facedown_done_button")
		# DONE : l'IA construit, fenetre de sorts (2e DONE), revelation, aventure
		var got := await _done_until(func(): return _phase() == "adventure", 30.0)
		await _wait(0.05)
		await _shot("reveal_rooms_flipped_faceup_after_done")
		await _wait(0.12)
		await _shot("bait_phase_heroes_flying_to_dungeons")
		# La phase logique commence avant la fin du leurre. Attendre la plaque
		# visible, y compris si plusieurs heros voyagent ou si le navigateur ralentit.
		var adventure_tex = board._tex(board.PHASE_BANNERS["adventure"])
		var banner_ready := await _until(func(): return board.phase_banner.texture == adventure_tex and board.phase_banner.position.y >= board.PHASE_BANNER_Y - 30.0, 15.0)
		if not banner_ready:
			push_error("La plaque ADVENTURE PHASE ne s'est pas affichee")
		await _shot("adventure_phase_banner_live")
		# le premier heros entre dans une salle
		var in_room := await _until(func(): return (gm.G.get("adventure", {}) as Dictionary).get("hero") != null and int((gm.G.get("adventure", {}) as Dictionary).get("roomIndex", -1)) >= 0 and board._hero_pawn != null, 20.0)
		await _wait(0.55)
		await _shot("adv_hero_in_room_witchs_kitchen_enlarged_damage_heart")
		print("PHASE-DBG got_adventure=", got, " in_room=", in_room, " adv=", str(gm.G.get("adventure", {})).substr(0, 160))
		await _wait(1.5)
		await _shot("adv_hero_in_room_next_step")
		# pause en pleine aventure
		board._on_menu_pressed()
		await _frames(4)
		await _shot("menu_paused_over_adventure_phase")
		board._close_menu()
		await _wait(0.3)
	await _teardown()

	# --- 7. capacite de salle activable (halo) pendant la traversee, avec le heros dans la salle
	await _new_game()
	board.skip_animations = false
	board.win_time_scale = 1.0
	board.set_process(false)
	var pit := {}
	for r in CardDB.rooms:
		if str((r as Dictionary).get("name", "")) == "Bottomless Pit":
			pit = (r as Dictionary).duplicate(true)
	if pit.is_empty():
		push_error("capture phases : Bottomless Pit introuvable")
	else:
		pit["isRoom"] = true
		pit["faceDown"] = false
		_dungeon_fill(_me(), 2)
		(_me()["dungeon"] as Array)[0] = [pit]
		_dungeon_fill(_foe(), 3)
		_heroes_town(3)
		var ep: Array = CardDB.heroes.filter(func(h): return bool((h as Dictionary).get("epic", false)))
		(gm.G["town"] as Array).push_front((ep[0] as Dictionary).duplicate(true)) # APK : un heros epique en ville (titre « EPIC HEROES IN TOWN », cadre or) devant 3 ordinaires
		var h2: Dictionary = (CardDB.heroes[5] as Dictionary).duplicate(true)
		(_me()["entrance"] as Array).clear()
		(_me()["entrance"] as Array).append(h2)
		var G3: Dictionary = gm.G
		G3["phase"] = "adventure"
		G3.erase("buildWindow")
		G3["adventure"] = {"playerId": 0, "hero": h2, "roomIndex": 0, "hp": 6, "pause": "post-damage"}
		G3["adventurePausePassed"] = {"1": true, 1: true}
		G3["activePlayer"] = 0
		_hand_n(5, 2)
		await _settle()
		board._town_scroll.scroll_vertical = 0 # APK : la colonne montre le heros epique du haut
		board._set_focus(0, 0)
		board._hero_pawn = board._create_hero_pawn(h2, 6)
		board.hero_crossing_layer.add_child(board._hero_pawn)
		board._hero_pawn.global_position = board._step_target(0, 0)
		await _wait(0.5)
		board._process(0.4)
		print("PHASE-DBG ability moves: ", str(gm.legal_moves(0).filter(func(m): return m["type"] == "activateRoom")))
		board._on_slot_activate(0) # capacite de salle = zoom puis appui (APK GamePlayBaseScene.cs:681-718) : 1er appui = zoom de la salle, bordure de capacite en rouge
		await _wait(0.5) # l'apparition du zoom dure 0,2 s (AppearBehavior)
		await _shot("ability_bottomless_pit_activated_red_glow_room_zoom_hero_in_room_timer_t9")
		board._zoom_hide()
		await _frames(3)
		# appui sur la notice adverse : la carte au centre, cible entouree en rouge
		var fspell := _take("spells")
		(_foe()["hand"] as Array).append(fspell)
		board._notice_reset()
		board._notice_ai(1, {"type": "playSpell", "args": [(_foe()["hand"] as Array).size() - 1, {"targetPlayerId": 0, "roomIndex": 0}]})
		await _frames(3)
		board._notice_zoom(fspell, {"k": "room", "pid": 0, "idx": 0})
		await _wait(0.3)
		await _shot("notice_tap_card_at_center_targets_red_frame")
		board._zoom_hide()
		await _frames(3)
	await _teardown()

	# --- 8. montee de niveau : 5e salle posee (tour de mise en place), revelation, banniere LEVEL UP, choix du niveau (King Croak : salle avancee)
	await _new_game()
	board.skip_animations = false
	board.win_time_scale = 1.0
	board.set_process(false)
	for b in CardDB.bosses:
		if str((b as Dictionary).get("id", "")) == "BMA003":
			_me()["boss"] = (b as Dictionary).duplicate(true)
	_dungeon_fill(_me(), 4)
	await _settle()
	mv = _plain_build()
	if not mv.is_empty():
		gm.apply_move(0, mv)
		board.refresh()
		var lv := await _done_until(func(): return bool(_me().get("leveledUp", false)), 30.0)
		await _wait(0.9)
		await _shot("levelup_banner_boss_hr_has_activated")
		print("PHASE-DBG leveledUp=", lv, " pc=", str(gm.G.get("pendingChoice", {})).substr(0, 160))
		await _wait(2.0)
		await _shot("levelup_choice_carousel_after_banner")
	await _teardown()

	# --- 8b. montee de niveau de Draculord (levelup_06..14 / levelup_selected de apk_orig2) : la main de l'adversaire est revelee, on en prend une carte
	await _new_game()
	board.skip_animations = false
	board.win_time_scale = 1.0
	board.set_process(false)
	for b in CardDB.bosses:
		if str((b as Dictionary).get("id", "")) == "BMA001":
			_me()["boss"] = (b as Dictionary).duplicate(true)
	_foe().hand = [20,17,9,55,42].map(_base_card)
	_dungeon_fill(_me(), 4)
	await _settle()
	mv = _plain_build()
	if not mv.is_empty():
		gm.apply_move(0, mv)
		board.refresh()
		var lv2 := await _done_until(func(): return bool(_me().get("leveledUp", false)), 30.0)
		await _wait(0.45)
		await _shot("levelup_draculord_banner_sliding_in")
		await _wait(0.5)
		await _shot("levelup_draculord_banner_full")
		print("PHASE-DBG draculord leveledUp=", lv2, " pc=", str(gm.G.get("pendingChoice", {})).substr(0, 160))
		await _wait(3.0)
		await _shot("levelup_draculord_choice_after_banner")
		var ch: Array = board._popup.get_children().filter(func(c): return c is CardUI) if board._popup != null else [] # le selecteur est un popup (_popup_cards), pas la main
		print("PHASE-DBG draculord choice cards=", ch.size())
		if not ch.is_empty():
			(ch[ch.size() - 1] as CardUI).card_clicked.emit(null) # derniere carte = Cave-In de levelup_selected
			await _wait(0.5)
			await _shot("levelup_draculord_card_selected_continue")
	await _teardown()

# ---------------------------------------------------------------------------------------------------------------------
# Tutoriel (TutorialOverlay) : bulles de chaque scene. Partie jouee par appels directs au plateau (les gestes reels sont dans ui_smoke --only=tutorial).
# ---------------------------------------------------------------------------------------------------------------------

## (etape, indice du texte) -> nom de la capture ; le cliche est pris quand la bulle est complete et attend un tap.
const TUTORIAL_SHOTS := {
	"intro1:0": "tutorial_intro_king_croak", "intro1:1": "tutorial_intro_arcadia", "intro2:1": "tutorial_intro_ten_souls", "intro2:2": "tutorial_intro_five_wounds",
	"discard:0": "tutorial_discard_two_cards", "build1:0": "tutorial_build_first_room", "done1:0": "tutorial_done_button",
	"bait:0": "tutorial_bait_treasures", "adv22:0": "tutorial_adventure_hero_and_damage", "adv23:0": "tutorial_hit_this_room",
	"adv23+:0": "tutorial_room_description", "adv27:0": "tutorial_drag_spell_to_hero", "adv28:0": "tutorial_spell_on_stack",
	"adv29:0": "tutorial_spell_effect", "lvl:0": "tutorial_levelup_big_dungeon", "lvl:1": "tutorial_levelup_hit_me",
	"build1:1": "tutorial_build_first_room_b", "build2:0": "tutorial_build_extra_room", "done2:0": "tutorial_done_extra", "firstdraw:0": "tutorial_room_draw",
	"bait:1": "tutorial_bait_lure", "build3:0": "tutorial_build_third_room", "done3:0": "tutorial_done_third", "adv26:0": "tutorial_soul_closer",
	"adv25:0": "tutorial_ai_wound",
}

func _tut_pump(ov, secs: float) -> void:
	var t := 0.0
	while t < secs:
		t += 0.1
		if board != null and is_instance_valid(board):
			board._process(0.1)
		if is_instance_valid(ov):
			ov.step(0.1)
		await _frames(1)

# Indices du corpus Android. Pendant la frappe, le second nombre indique
# le nombre de caracteres visibles, quelle que soit la vitesse du navigateur.
const WRITING_SAMPLES := {
	"intro1:0": [[124, 86]],
	"intro1:1": [[154, 70]],
	"intro1:2": [[176, 75]],
	"intro2:0": [[180, 86]],
	"intro2:2": [[182, 50]],
	"discard:0": [[184, 42]],
	"build1:0": [[190, 32]],
	"build1:1": [[191, 74]],
	"done1:0": [[208, 49]],
	"build2:0": [[213, 7], [214, 60]],
	"firstdraw:0": [[222, 18]],
	"bait:0": [[228, 67]],
	"bait:1": [[230, 56]],
	"build3:0": [[232, 66]],
	"adv22:0": [[240, 175]],
}
const READING_SAMPLES := {
	"intro1:2": [177],
	"intro2:2": [183],
	"discard:0": [185],
	"build1:1": [192],
	"build1:0": [198, 199, 200, 203, 205, 206],
	"done1:0": [209],
	"build2:0": [215, 216],
	"firstdraw:0": [223, 224, 225, 226, 227],
	"bait:0": [229],
	"bait:1": [231],
	"build3:0": [233],
	"adv22:0": [241, 242, 243, 244, 245],
	"adv23:0": [247, 248, 249, 250, 251, 253, 254, 255, 256, 257],
	"adv23+:0": [258, 259, 260, 261, 262, 144],
	"adv26:0": [148, 149, 150, 151, 152, 153],
	"adv27:0": [155, 156, 157, 158, 159, 160],
	"adv28:0": [162, 163, 164, 166, 167],
}
const GAP_SAMPLES := {
	"build1": [193, 194, 195, 196],
	"done1": [210, 211, 212],
	"done2": [218, 219, 220],
	"done3": [235, 236, 237, 238],
	"adv22": [239],
	"adv23": [252],
	"adv29": [170, 171],
	"adv25": [174, 175],
}

# Decalages horizontaux en pixels du doigt par rapport a son ancrage Android.
# Attendre la phase mesuree du mouvement sans modifier le sprite.
const HAND_OFFSETS := {
	148:20, 149:-14, 150:6, 151:-13, 152:2, 153:12,
	162:18, 163:-17, 164:18, 166:-19, 167:19,
}
const KING_POSES := {124:0, 154:3, 176:3, 177:3, 180:4, 182:4, 183:4}

func _king_pose(ov, id: int) -> void:
	if not KING_POSES.has(id):
		return
	for tick_index in 110:
		if int(ov._king_t * 8.0) % 7 == KING_POSES[id]:
			return
		ov.step(1.0 / 120.0)
	push_error("Pose de King Croak non atteinte")

func _take_series(ids: Array, ov = null) -> void:
	# Les prises successives du plateau montrent les anneaux de PASS TURN / DONE.
	# Avancer uniquement leur horloge pour ne pas jouer le tour suivant.
	var pulse: bool = not ids.is_empty() and ids[0] in [193, 201, 204, 207, 210, 218]
	if pulse:
		var skip: bool = board.skip_animations
		board.skip_animations = false
		board._tick_pulse(5.0)
		board.skip_animations = skip
		await _wait({201: 1.15, 207: 1.6}.get(ids[0], 0.3))
	for j in ids.size():
		if ov != null:
			ov.step(0.125)
			_king_pose(ov, ids[j])
			if HAND_OFFSETS.has(ids[j]):
				var pointer = ov._hands[0]
				for tick_index in 220:
					if absf(pointer.position.x - pointer.anchor.x - HAND_OFFSETS[ids[j]]) < 0.5:
						break
					ov.step(1.0 / 240.0)
		await _wait(0.21 if pulse else 0.125)
		await _shot("take_%03d" % ids[j], 1, j + 1 < ids.size())
	if pulse:
		await _wait(2.9)

func _writing_samples(ov, tag: String) -> void:
	# Opacite du voile mesuree sur la pierre du donjon (hors sprites).
	# Echantillonner le fondu de 200 ms sans arrondir a une image de 60 Hz.
	var instant := {"adv23:0":[246, 153], "adv26:0":[147, 151], "adv28:0":[161, 97]}
	if instant.has(tag):
		var target: float = ov.FADE_IN * instant[tag][1] / ov.VEIL.a8
		var elapsed := maxf(0.0, target - ov._fade * ov.FADE_IN)
		ov.step(elapsed)
		await _shot("take_%03d" % instant[tag][0], 1)
		ov.step(ov.FADE_IN - elapsed)
	for point in WRITING_SAMPLES.get(tag, []):
		for step_index in 500:
			if ov._tap_wait:
				break
			var visible_count := 0
			for label in ov._scene.find_children("*", "Label", true, false):
				visible_count = maxi(visible_count, label.visible_characters)
			if visible_count >= point[1]:
				break
			ov.step(1.0 / 30.0)
		_king_pose(ov, point[0])
		await _shot("take_%03d" % point[0], 1)

func _tut_scene(ov, key: String) -> void:
	var idx := 0
	var sampled := -1
	var sc: int = ov._scene.get_instance_id()
	var n := 0
	while is_instance_valid(ov) and ov._scene != null and ov._scene.get_instance_id() == sc and n < 100:
		n += 1
		var tag := "%s:%d" % [key, idx]
		if sampled != idx:
			sampled = idx
			await _writing_samples(ov, tag)
		if not ov._tap_wait:
			await _tut_pump(ov, 0.3)
			if not ov._tap_wait:
				ov.tap() # saute la frappe
				await _tut_pump(ov, 0.1)
				continue
		if TUTORIAL_SHOTS.has(tag):
			await _tut_pump(ov, 0.4) # fondu d'ouverture termine, mains en place
			await _shot(str(TUTORIAL_SHOTS[tag]))
			if tag == "intro1:1":
				# Même horloge que le jeu, un cycle entier sans pilotage par la fréquence du navigateur.
				var start: float = ov._king_t
				for sample in 7:
					var pose := int(ov._king_t * 8.0) % 7
					if ov._king.texture.region.position != ov.KING_REGIONS[pose]:
						push_error("Pose de tutoriel inattendue")
					await _shot("king_pose_%d" % pose, 1, sample < 6)
					ov.step(0.125)
				if not is_equal_approx(ov._king_t - start, 0.875):
					push_error("Duree du cycle de tutoriel incorrecte")
		await _take_series(READING_SAMPLES.get(tag, []), ov)
		if tag == "intro1:2":
			board.skip_animations = false
		idx += 1
		ov.tap()
		if tag == "intro1:2":
			# tut_15 : le dos central est aligne, avant le retournement du boss.
			# Laisser finir les tweens individuels, puis rejoindre la pause
			# qui suit la rotation, independamment du temps d'encodage.
			await _wait(board.BOSS_WAIT_TIME + board.BOSS_FLIP_TIME + 0.3)
			var spin: Tween = board._boss_tw
			if spin == null or not spin.is_valid():
				push_error("Rotation du carrousel de boss absente")
				return
			spin.pause()
			var stop_at: float = board.BOSS_WAIT_TIME + board.BOSS_FLIP_TIME + board.BOSS_SPIN_TIME
			spin.custom_step(maxf(0.0, stop_at + 0.05 - spin.get_total_elapsed_time()))
			await _shot("take_178", 1)
			spin.play()
		if ov._scene == null:
			await _between_dialogues(key)
		await _tut_pump(ov, 0.1)

## Un geste du joueur simule une fois les consignes terminees : choix en attente, reponse a la pile, construction, passe.
func _tut_free_play() -> void:
	var G: Dictionary = gm.G
	var me: Dictionary = (G["players"] as Dictionary)[0]
	if not (G.get("pendingChoice", {}) as Dictionary).is_empty():
		_act_simple()
		return
	if not (G.get("stack", []) as Array).is_empty():
		if gm.legal_moves(0).any(func(m): return m["type"] == "pass"):
			board._on_pass_pressed()
		return
	match str(G.get("phase", "")):
		"setup", "build":
			if int(me.get("buildsThisTurn", 0)) == 0:
				var hand: Array = me["hand"]
				for i in hand.size():
					if (hand[i] as Dictionary).get("isRoom", false) and gm.can_build_room_at(0, i, (me["dungeon"] as Array).size()):
						_drag_card(i, _room_drop_pos(i)) # I-05 : une carte ne se joue qu'en la glissant
						return
			if not gm.legal_moves(0).is_empty():
				board._on_pass_pressed()
				board._on_pass_pressed()
		"adventure":
			var types: Array = gm.legal_moves(0).map(func(m): return m["type"])
			if types.has("adventureNext"):
				board._on_advance_pressed()
			elif types.has("passBuild") or types.has("pass"):
				board._on_pass_pressed()

func _advance_fan(frames: int) -> void:
	# CardMoveBehavior utilise les millisecondes entieres de chaque pas.
	# Le delai reel d'un rendu Chromium peut sinon faire sauter le mouvement.
	var motions: Array[Tween] = []
	for card in _hand_cards():
		for key in ["lerp_position", "lerp_rotation_degrees", "lerp_scale"]:
			if card.has_meta(key):
				var motion: Tween = card.get_meta(key)
				if motion.is_valid():
					motion.pause()
					motions.append(motion)
	for frame in frames:
		for motion in motions:
			if motion.is_valid():
				motion.custom_step(1.0 / 60.0)

func _tutorial_shots() -> void:
	await _teardown()
	var cfg_path: String = ProjectSettings.globalize_path(Profile.SAVE_PATH)
	var had := FileAccess.file_exists(cfg_path)
	var backup := FileAccess.get_file_as_bytes(cfg_path) if had else PackedByteArray()
	main_scene = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main_scene)
	await _wait(0.5)
	main_scene.start_tutorial()
	await _wait(0.3)
	board = main_scene.board
	gm = main_scene.game_manager
	var ov = board.find_child("TutorialOverlay", true, false)
	ov.manual = true
	board.skip_animations = true
	board.set_process(false)
	var discarded := false
	var seen_keys := {}
	for it in 3000:
		await _tut_pump(ov, 0.1)
		if not is_instance_valid(ov):
			break
		var G: Dictionary = gm.G
		var me: Dictionary = G["players"][0]
		if ov._scene != null:
			var key := str(ov._done.keys().back()) # p24 (description de la salle) n'a pas d'entree propre : meme cle que p23, suffixe « + »
			if seen_keys.has(key):
				key += "+"
			seen_keys[key] = true
			await _tut_scene(ov, key)
			continue
		if str(G.get("phase", "")) == "boss" and me.get("boss") == null:
			if board._boss_ready and board._confirm_btn.visible:
				await _wait(board.BOSS_FLIP_TIME + 0.2)
				await _shot("tutorial_boss_reveal")
				board.skip_animations = true # YOU ARE KING CROAK + PLAY BOSS MONSTER! (tut_12..16 de l'APK)
				board._confirm_btn.pressed.emit()
			continue
		if ov._discard_pending():
			if ov._done.has("discard") and not discarded:
				discarded = true
				var hand: Array = me["hand"]
				var keep: Array = []
				for i in hand.size():
					if ["BMA026", "BMA055"].has(str((hand[i] as Dictionary).get("id", ""))):
						keep.append(i)
				var wrong := 0
				while keep.has(wrong):
					wrong += 1
				board._on_hand_card_tap(wrong, hand[wrong]) # mauvaise carte : moquerie du boss
				await _tut_pump(ov, 0.4)
				await _shot("tutorial_discard_wrong_card")
				board._on_hand_card_tap(int(keep[0]), hand[int(keep[0])])
				await _shot("take_186", 1)
				await _tut_pump(ov, 0.4)
				await _shot("tutorial_discard_first_pick")
				await _take_series([187,188])
				board._on_hand_card_tap(int(keep[1]), hand[int(keep[1])])
				await _tut_pump(ov, 1.0)
				await _shot("tutorial_discard_continue") # tut_26 de l'APK : CONTINUE + « HIT CONTINUE, MINION »
				board._on_discard_confirm()
				# Le controle « run » du plateau ouvre la scene avant le pas de 100 ms.
				board._process(0.0)
				if not ov._done.has("build1") or ov._scene == null:
					push_error("La scene de construction manque apres la defausse")
					return
				ov.step(ov.FADE_IN * 14.0 / ov.VEIL.a8)
				await _shot("tut_after_discard", 1)
			continue
		var fid: String = ov._forced_id()
		if fid != "":
			var hi: int = ov._hand_idx(fid)
			if hi >= 0 and not _seen_hover and fid == ov.FIRST_ROOM and ov._done.has("build1"):
				_seen_hover = true
				var pit := int(ov._hand_idx(ov.THIRD_ROOM))
				await _take_series([201])
				(_hand_cards()[pit] as CardUI).set_hovered(true)
				# tut_39 et tut_41 : le haut du Puits sans fond atteint y=502.
				_advance_fan(32)
				await _shot("take_202", 1, true)
				_advance_fan(1)
				await _shot("tut_hover_first")
				await _take_series([204])
				(_hand_cards()[pit] as CardUI).set_hovered(false)
				await _wait(0.6)
				await _take_series([207])
			if fid == "BMA041":
				if not ov._done.has("adv27"):
					continue # les scenes p26 puis p27 passent d'abord (la partie est figee)
				for m in gm.legal_moves(0):
					if str((m as Dictionary).get("type", "")) == "playSpell" and int((m["args"] as Array)[0]) == hi:
						board._do(m)
						break
			else:
				var dp := _room_drop_pos(hi)
				_drag_card(hi, dp if dp.x >= 0.0 else Vector2(960, 500))
			continue
		if ov._hit_state():
			if board._zoom == null:
				board._on_slot_activate(0) # tap sur la salle : description (scene p24)
			else:
				var ab: Dictionary = board._zoom.get_meta("ability")
				board._zoom_close()
				board._resolve_slot_ability(int(ab["di"]), ab["cands"])
				# tut_101/102 : la capacite est sur la pile apres le tap,
				# le zoom de la description (tut_100) est deja ferme.
				await _take_series([145, 146])
			continue
		if ov._restricted() and str(G.get("phase", "")) in ["setup", "build"] and int(me.get("buildsThisTurn", 0)) >= 1 and board.pass_shown():
			board._on_pass_pressed()
		elif not ov._restricted():
			_tut_free_play() # apres les consignes, le joueur simule construit jusqu'au LEVEL UP
	main_scene.queue_free()
	await _frames(2)
	board = null
	gm = null
	if had:
		var f := FileAccess.open(cfg_path, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	else:
		DirAccess.remove_absolute(cfg_path)

func _lot6b_shots() -> void:
	await _new_game()
	var g8: Dictionary = gm.G
	g8.turn = 8
	g8.phase = "adventure"
	g8.setupBuild = false
	g8.erase("buildWindow")
	g8.activePlayer = 0
	g8.town = [60, 56, 81, 83].map(_base_card)
	_late_dungeons(false)
	_me().hand = [21, 13, 27, 22, 18, 18, 54, 53, 43].map(_base_card)
	_me().wounds = [{"wounds":2}]
	_me().souls = [{"souls":2}]
	_foe().wounds = [{"wounds":2}, {"wounds":1}]
	_foe().souls = [{"souls":2}, {"souls":2}, {"souls":2}]
	_foe().entrance = [_base_card(85)]
	var invader := _base_card(89)
	_me().entrance = [invader]
	g8.adventure = {"playerId":0, "hero":invader, "roomIndex":1, "hp":7, "pause":"post-damage"}
	await _settle()
	board._town_scroll.scroll_vertical = 0
	var target: Vector2 = board._step_target(0, 1)
	board._set_focus(0, 1)
	board._hero_pawn = board._create_hero_pawn(invader, 7)
	board.hero_crossing_layer.add_child(board._hero_pawn)
	board._hero_pawn.global_position = target
	board._win_t = 0.6
	board._win_show(board.WINDOW_ADVENTURE, false)
	await _shot("lot6b_board_gear_entrance_queue")

	await _new_game()
	_heroes_town(4)
	_dungeon_fill(_me(), 3)
	_dungeon_fill(_foe(), 3)
	_hand_n(6, 2)
	_me()["boss"] = _boss_dict("BMA001")
	_foe()["boss"] = _boss_dict("BMA003")
	var heroes: Array = CardDB.heroes.filter(func(h): return not bool((h as Dictionary).get("epic", false)))
	_me()["entrance"] = [(heroes[0] as Dictionary).duplicate(true), (heroes[1] as Dictionary).duplicate(true), (heroes[2] as Dictionary).duplicate(true)]
	_foe()["entrance"] = [(heroes[3] as Dictionary).duplicate(true), (heroes[4] as Dictionary).duplicate(true)]
	await _settle()
	gm.G["turnDeadline"] = int(Time.get_unix_time_from_system() * 1000.0) + 40000
	await _settle()
	board._tick_done_bar()
	await _wait(0.5)
	await _shot("lot6b_done_button_timer_variant") # APK : build_done_button_green_after_playing_room_t4
	gm.G.erase("turnDeadline")
	# barre de temps ralentie : horloge au bout de la barre
	board._win_bar.visible = true
	board._win_bar.modulate.a = 1.0
	board._win_bar.position = Vector2(700, 600)
	board._win_bar.frac = 0.6
	board._win_bar.slowed = false
	board._win_bar_on = true
	await _wait(0.3)
	await _shot("lot6b_timebar_normal")
	board._win_bar.visible = false
	# coeur de soin et cadre jaune du panneau adverse
	board._show_floating_dmg(board.hero_crossing_layer, -2)
	var g: Control = board._challenger_glow({"k": "player", "pid": board.foe_pid}, false, board._ui_layer)
	await _wait(0.5)
	await _shot("lot6b_heal_heart_and_challenger_yellow")
	g.queue_free()
	board.skip_animations = false
	g = board._challenger_glow({"k": "player", "pid": board.foe_pid}, true, board._ui_layer)
	await _wait(0.5)
	await _shot("lot6b_challenger_red")
	g.queue_free()
	# clic sur un heros de la ville : zoom a gauche
	board.skip_animations = true
	var town_cards: Array = board.town_container.get_children().filter(func(c): return not c.is_queued_for_deletion())
	board._town_tap(town_cards[1])
	await _wait(0.4)
	await _shot("lot6b_town_hero_tap_zoom_left")

	await _hover_references()

func _hover_references() -> void:
	for opening in [true, false]:
		await _new_game()
		_me().boss = _boss_dict("BMA001")
		_foe().boss = _boss_dict("BMA003")
		var index := 2 if opening else 3
		if opening:
			_arrange(_me(), [])
			_arrange(_foe(), [12])
			_foe().dungeon[0].back().faceDown = true
			_me().hand = [21,13,12,34,54,49].map(_base_card)
			gm.G.town.clear()
			gm.G.phase = "build"
			gm.G.activePlayer = 0
		else:
			_arrange(_me(), [21,22])
			_arrange(_foe(), [12,22,31])
			_me().hand = [21,13,34,54,49].map(_base_card)
			_me().entrance = [_base_card(62)]
			_foe().entrance = [_base_card(80)]
			gm.G.town = [_base_card(56)]
			gm.G.phase = "adventure"
			gm.G.activePlayer = 1
		await _settle()
		# Chromium ne deplace pas le curseur systeme avec warp_mouse.
		# Le mouvement injecte passe par le meme controle que la souris.
		var card := _hand_cards()[index] as CardUI
		var point := card.get_global_rect().get_center()
		get_viewport().warp_mouse(point)
		await _mouse(point, false, true)
		board._tick_hand_hover()
		if board._hover_card != card:
			if is_instance_valid(board._hover_card):
				board._hover_card.set_hovered(false)
			card.set_hovered(true)
		if not opening:
			board._win_bar.visible = true
			board._win_bar.modulate.a = 1.0
			board._win_bar.position = Vector2(1184, 420)
			board._win_bar.frac = 0.6
			board._win_bar.slowed = true
			board._win_bar_on = true
		await _wait(0.9)
		if card.scale.x < 1.5:
			push_error("Apercu de carte absent")
		await _shot("longpress_succubus_spa_zoom_from_6_card_hand_first_turn_geste" if opening else "lot6b_timebar_clock_slowed")
	await _teardown()

## Defausse d'ouverture avec animations : bandeau 0,5 s (P-C27), cartes une a une apres 0,5 s sur 1 s (P-C01, P-C16).
func _plateau_tuto_shots() -> void:
	await _new_game(424242, "discard")
	board.skip_animations = false
	board.refresh()
	await _wait(0.2)
	await _shot("opening_t020_band_opening")
	await _wait(0.75)
	await _shot("opening_t100_first_cards")
	await _wait(0.6)
	await _shot("opening_t170_cards_arriving")
	await _wait(1.2)
	await _shot("opening_t300_all_cards")

# Captures hors bulle, avant la reprise de l'horloge manuelle.
var _seen_hover := false
func _between_dialogues(key: String) -> void:
	await _take_series(GAP_SAMPLES.get(key, []))
	if key == "firstdraw":
		# La bulle libere la carte revelee, puis le vol vers la main reprend.
		var holder := get_tree().get_first_node_in_group("drawn_card")
		if holder == null:
			push_error("La carte du premier tour a disparu pendant le tutoriel")
			return
		var motion: Tween = holder.get_meta("draw_motion")
		motion.play()
		await _draws_done()
		return
	if key not in ["build1","done1","done2","done3","adv23","adv23+","adv27","adv28","adv29","adv25"]:
		return
	await _shot("gap_" + key.replace("+","_detail"), 2)
	if key == "adv25":
		board._show_draw([_base_card(11)])
		await _wait(1.0)
		await _shot("tut_draw_end",0)
		board._draw_clear()
	if key == "done2":
		# La carte du tutoriel est la même que celle choisie par le scénario.
		board._show_draw([_base_card(22)])
		var draw: Tween = get_tree().get_nodes_in_group("drawn_card").back().get_meta("draw_motion")
		draw.pause()
		draw.custom_step(0.645)
		await _shot("tut_draw_flip",0)
		# TutorialFirstDrawedCardScene montre cette meme carte jusqu'au tap.
		draw.custom_step(0.355)

func _quit_board() -> void:
	await _new_game()
	_me().boss = _boss_dict("BMA003")
	_foe().boss = _boss_dict("BMA006")
	_me().hand = [_base_card(32), _base_card(22), _base_card(11)]
	_arrange(_me(), [34, 16])
	_arrange(_foe(), [21, 21])
	gm.G.town = [_base_card(66), _base_card(56)]
	await _settle()

func _new_motions(before: Array) -> Array[Tween]:
	var motions: Array[Tween] = []
	for tw in get_tree().get_processed_tweens():
		if not before.has(tw) and tw.is_valid():
			tw.pause()
			motions.append(tw)
	return motions

func _step_motions(motions: Array[Tween], seconds: float) -> void:
	for tw in motions:
		if tw.is_valid():
			tw.custom_step(seconds)

func _sequences() -> void:
	await _teardown()
	main_scene = load("res://godot/scenes/Main.tscn").instantiate()
	add_child(main_scene)
	await _wait(0.5)
	main_scene.show_options()
	await _wait(0.35)
	await _shot("options_enter",0)
	main_scene.show_setup(2,"online")
	await _wait(0.6)
	await _shot("online_expansions_free")
	main_scene.queue_free()
	main_scene = null
	await _new_game()
	# levelup_06..14 : une meme partie, du retournement au choix de Cave-In.
	_me().hand = [32,25].map(_base_card)
	_arrange(_me(), [18,16,27,30,16])
	_arrange(_foe(), [13,25,12])
	_foe().dungeon[1].push_front(_base_card(24))
	_foe().dungeon[0].push_front(_base_card(12))
	_foe().dungeon[0].back().faceDown = true
	_me().dungeon[0].back().faceDown = true
	_me().wounds = [_base_card(62)]
	for player in [_me(),_foe()]:
		player.souls = [CardDB.soul_entry(_base_card(56)),CardDB.soul_entry(_base_card(68))]
	gm.G.town = [80,66,56].map(_base_card)
	_foe().hand = [20,17,9,55,42].map(_base_card)
	_foe().hand.back().art = 2
	gm.G.phase = "build"
	gm.G.setupBuild = false
	gm.G.activePlayer = 1
	_me().buildsThisTurn = 1
	await _settle()
	board.skip_animations = false
	_me().dungeon[0].back().faceDown = false
	_foe().dungeon[0].back().faceDown = false
	var before := get_tree().get_processed_tweens()
	board.refresh()
	var reveal := _new_motions(before)
	_step_motions(reveal, 0.12)
	await _shot("levelup_pre_choice",0,true)
	var choices := []
	for card in _foe().hand:
		choices.append({"card":card})
	before = get_tree().get_processed_tweens()
	board._popup_cards("choice",board._source_title("BMA001","LEVEL UP"),choices)
	var cards: Array = board._popup.get_children().filter(func(node): return node is CardUI)
	var opening := _new_motions(before)
	# Piloter la distribution avec les memes seuils et interpolations que
	# _deal_choices, sans laisser l'encodage PNG avancer la coroutine.
	var deal: Tween = board._popup.get_meta("deal")
	deal.kill()
	_step_motions(reveal, 0.34)
	_step_motions(opening, 0.34)
	await _shot("levelup_band",0,true)
	_step_motions(reveal, 0.27)
	_step_motions(opening, 0.27)
	var rank := 0
	var moving: Array[Tween] = []
	var banner: Array[Tween] = []
	for tick in 90:
		var seconds := tick / 60.0
		if rank < cards.size() and seconds >= board._carousel_card_delay(rank, cards.size()):
			before = get_tree().get_processed_tweens()
			board._attach_choice(cards, rank)
			moving.append_array(_new_motions(before))
			rank += 1
		if tick == 15:
			before = get_tree().get_processed_tweens()
			board._show_levelup(0, _me().boss)
			banner = _new_motions(before)
		_step_motions(reveal, 1.0 / 60.0)
		_step_motions(moving, 1.0 / 60.0)
		_step_motions(banner, 1.0 / 60.0)
		if tick == 11:
			await _shot("levelup_flight",0,true)
		if tick == 29:
			await _shot("levelup_arrival",0,true)
	await _shot("levelup_full",0)
	_step_motions(banner, board.LEVELUP_S)
	await _shot("levelup_choice",1)
	var options: Array = board._popup.get_children().filter(func(node): return node is CardUI)
	(options.back() as CardUI).card_clicked.emit(null)
	await _wait(0.4)
	await _shot("levelup_selected",1)
	await _new_game()
	_me().boss = _boss_dict("BMA003")
	_foe().boss = _boss_dict("BMA002")
	_hand_n(2)
	await _settle()
	board._on_menu_pressed()
	await _wait(0.4)
	await _shot("take_140")
	await _quit_board()
	var fade: Tween = board._open_quit_confirm()
	fade.pause()
	fade.custom_step(1.0 / 60.0)
	await _shot("quit_enter", 1)
	await _new_game()
	_hand_n(5)
	board.skip_animations = false
	gm.G.gameOver = {"winner":0,"reason":"souls"}
	_foe().eliminated = true
	_foe().manuallyKilled = true
	board.refresh()
	await _wait(0.45)
	_winner_frame(0.303)
	await _shot("winner_enter",0)
	await _teardown()

# Chaque ligne décrit un état observable de la référence, jamais un résultat attendu.
# Ordre des salles depuis le boss, puis main, taille de la ville et geste éventuel.
const EXTRA_STATES := {
	40: [[12,24,31],[21,22,29],[22,13,29,54],2],
	0: [[13,24,31,27],[21,22,29],[22,13,29,27,54,53],3],
	1: [[13,30,31,27,22],[21,22,29],[21,13,27,22,18,18,54,53,43],4],
	2: [[13,24,31,27,22],[21,22,29],[21,13,27,18,54,53,43],4],
	3: [[13,30,31,22],[21,22,29],[21,13,27,22,18,18,15,54,53,43],4],
	5: [[13,24,31],[21,22,24],[22,13,29,54],1],
	6: [[12,24,36],[21],[22,22,13,50],2],
	7: [[12,24],[11],[22,22,13,50],1],
	9: [[13,24,31],[21,22,24],[22,13,29,54],1],
	10: [[13,24,31],[21,22,24],[22,13,29,54],1],
	11: [[13,24,31,22],[21,22,29,39],[22,13,29,27,54,18,50,53,43],1],
	12: [[12,24,36],[21],[22,22,13,50],1],
	14: [[13,24,31],[21,22,24],[22,13,29,54],1],
	15: [[12,24,31],[21,22],[22,13,29,54],2],
	16: [[13,24,31,27],[21,22,29],[22,13,27,54,53],3],
	17: [[13,24,31],[21,22,24],[22,13,29,54],1],
	18: [[13,24,31,27,22],[21,22,29],[22,13,27,18,53,43],3],
	19: [[13,24,31,27,22],[21,22,29],[22,27,18,54,53],1],
	20: [[13,24,31,27],[21,22,29],[22,13,27,54,53],3],
	21: [[12,24,31],[21,22],[22,13,29,54],2],
	22: [[12,24,36],[21],[22,22,13,50],1],
	24: [[12,24],[12,18],[31,20,50,45],1],
	25: [[12,24,22],[12,18,9],[31,20,50,45],1],
	27: [[12,24],[21,22,31],[22,13,29,54],2],
	28: [[12,24,31],[21,22],[22,13,29,54],2],
	32: [[12,24,27],[11],[22,22,13,21,50],2],
	34: [[12,24,36],[21],[22,22,13,50],2],
	35: [[12,24,31],[21,22],[22,13,29,54],3],
	36: [[13,24,31],[21,22,24],[22,13,29,54],3],
	37: [[13,24,31,27],[21,22,29],[22,13,27,54,53],3],
	38: [[],[],[21,9,22,50,46],0],
	39: [[12,24,36],[21,22],[21,13,29],3],
	41: [[],[],[9,21,22,50,46],0],
	42: [[12],[9],[21,22,11,50],2],
	43: [[],[],[9,21,22,50,46],0],
	44: [[],[],[22,9,22,50,46],0],
	45: [[12,11],[9,11],[21,22,50],2],
	46: [[],[],[22,9,22,50,46],0],
	47: [[],[],[22,9,22,50,46],0],
	48: [[12,24,36],[21],[22,22,13,50],3],
	49: [[12,24],[21,22],[22,13,29,54],3],
	51: [[12],[22],[22,22,50],3],
	55: [[12],[9],[21,22,11,50,46],2],
	56: [[12],[9],[21,22,11,50,46],2],
	57: [[12,24],[11],[22,22,13,50],4],
	58: [[12,24,27],[11],[22,22,13,21,50],1],
	59: [[12,24],[12,18],[31,20,9,50,45],3],
	61: [[12,24],[12,18,9],[31,20,50,45],3],
	62: [[12,24,22],[12,18,9],[31,20,31,50,45],2],
	63: [[12,24,31],[21,22],[22,13,29,24,54],3],
	64: [[12,24],[11],[22,22,13,21,50],3],
	65: [[12,24,31],[21,22],[22,13,29,24,54],3],
	66: [[13,24,31],[21,22,24],[22,13,29,27,54,53],2],
	69: [[13,24,31,27],[21,22,29],[22,13,27,18,54,53,43],4],
	73: [[],[],[31,12,20,9,50,45],0],
	74: [[12,22,22],[21],[21,22,13,29,50],3],
	75: [[13,24,31,27,22],[21,22,29],[21,13,27,18,54,53,43],4],
	76: [[12,22,22],[21],[21,22,11,13],3],
	77: [[12,24,31],[21,22],[21,13,29,54],3],
	78: [[12,24,31],[21,22],[22,13,29,24,54],3],
	79: [[12],[9],[21,22,50,46],0],
	83: [[13,24,31],[21,22],[21,13,29,54,53],1],
	84: [[12,24,36],[21],[22,22,13,50],3],
	85: [[12,24],[12],[31,20,9,50,45],3],
	86: [[],[],[9,12,22,50],0],
	87: [[13,24,31,27],[21,22,29],[21,13,27,54,53,43],2],
	88: [[12,24,31],[21,22],[22,13,29,54],2],
	89: [[],[],[22,9,12,50,46],0],
	91: [[13,24,31,27],[21,22,29],[21,13,27,54,53,43,43],2],
	99: [[12,24,36],[21,22],[21,13,29],3],
	100: [[12,24,36],[21,22],[21,13,29,54,49],2],
	101: [[12,24,36],[21,22],[21,13,29,54,49],2],
	103: [[12],[9],[21,22,11,50,46],2],
	104: [[12],[9],[21,22,11,50,46],2],
	105: [[12,24,36],[21],[22,22,13,50],3],
	107: [[12,24,36],[21],[22,22,13,29],3],
	110: [[13,24,31,27],[21,22,29],[22,13,27,18,54,53,43],3],
	112: [[13,24,31],[21,22],[21,13,29,27,54,53],3],
	114: [[12,24],[11],[22,22,13,50],3]
}

func _base_card(number: int) -> Dictionary:
	var id := "BMA%03d" % number
	var pool: Array = CardDB.rooms if number < 40 else (CardDB.spells if number < 56 else CardDB.heroes)
	for c in pool:
		if c.id == id:
			var card: Dictionary = c.duplicate(true)
			if number < 40:
				card.isRoom = true
				card.faceDown = false
			elif number < 56:
				card.isSpell = true
			return card
	push_error("Carte de reference absente " + id)
	return {}

func _arrange(player: Dictionary, ids: Array) -> void:
	player.dungeon.clear()
	for number in ids:
		player.dungeon.push_front([_base_card(number)])

func _hold_card(index: int, pos: Vector2, frames: int) -> void:
	var c: CardUI = _hand_cards()[index]
	board._press = {"card": c, "idx": index, "pos": c.get_global_rect().get_center()}
	board._drag_begin()
	if board._drag.is_empty():
		(_hand_cards()[index] as CardUI).set_hovered(true)
	else:
		board._drag_move(pos)
		# Le traitement automatique du plateau est suspendu dans cette scène.
		for i in frames:
			board._drag_tilt(1.0 / 60.0)
		board._drag_move(pos)

func _extra_boards() -> void:
	for key in EXTRA_STATES:
		await _new_game()
		var spec: Array = EXTRA_STATES[key]
		_arrange(_me(), spec[1])
		_arrange(_foe(), spec[0])
		_me().hand = spec[2].map(_base_card)
		_foe().hand = [_base_card(50)]
		_heroes_town(spec[3], key in [11,18,19,69,87,91,110])
		var g: Dictionary = gm.G
		g.setupBuild = spec[0].is_empty()
		g.phase = "build"
		g.activePlayer = 0
		g.erase("buildWindow")
		if key in [79,83,87]:
			g.activePlayer = 1
		if key == 40:
			g.turn = 4
			_me().dungeon[2].back().faceDown = true
			_me().buildsThisTurn = 1
		if key in [38,41,43,44,46,47,73,86,89] and _foe().dungeon.is_empty():
			_arrange(_foe(),[12])
			_foe().dungeon[0].back().faceDown = true
			g.setupBuild = false
		if key in [75,83,87,112]:
			_foe().dungeon[-1].push_front(_base_card(12))
			_foe().dungeon[-3].push_front(_base_card(36))
		if key in [39,75,83,87,99,100,101,112]:
			_me().dungeon[-1].push_front(_base_card(11))
		if key in [39,99,100,101]:
			g.town = [78,72].map(_base_card)
		if key == 39:
			_me().dungeon[0].back().faceDown = true
			_me().buildsThisTurn = 1
		if key == 83:
			g.town = [_base_card(60)]
		if key == 87:
			g.town = [60,56].map(_base_card)
		if key == 112:
			g.town = [60,70,56].map(_base_card)
		if key == 75:
			g.town = [60,56,81,93].map(_base_card)
		if key in [99,100,101]:
			g.phase = "bait"
			_me().entrance = [_base_card(62)]
			_me().dungeon[0].push_front(_base_card(34))
			if key == 99:
				g.town.push_front(_base_card(56))
		if key == 77:
			g.town = [57,68,56].map(_base_card)
		if key == 91:
			g.town = [57,56].map(_base_card)
		if key in [42,45]:
			g.effects = {"deactivatedRooms":[{"playerId":1,"roomIndex":_foe().dungeon.size()-1}]}
			g.town = [78,72].map(_base_card)
			if key == 45:
				_foe().dungeon[0].back().faceDown = true
		if key in [103,104]:
			g.town = [78,72].map(_base_card)
		if key in [74,76]:
			_me().dungeon[0].push_front(_base_card(11))
		if key == 51:
			_me().dungeon[0].push_front(_base_card(9))
		if key in [45,51,61]:
			_me().dungeon[0].back().faceDown = true
			_me().buildsThisTurn = 1
		if key in [62,64,65]:
			_me().wounds = [{"name":"Fighter","wounds":2 if key == 65 else 1}]
		if key in [10,66]:
			_me().souls = [CardDB.soul_entry(_base_card(56))]
		if (key < 34 and key != 3) or key in [88,110]:
			g.phase = "adventure"
			var lane := 1 if key in [6,7,11,12,18,19,20,22,24,28,32] else 0
			var index := int({7:1,14:2,15:1,17:2,19:4,22:2,25:2,28:1}.get(key,0))
			var hero := _base_card(74 if key in [27,28] else (56 if key in [11,25,32] else 68))
			var hp := int({14:2,19:2,24:7,25:1}.get(key,5))
			g.activePlayer = lane
			if key not in [5,9,10,12,110]:
				g.adventure = {"playerId":lane,"hero":hero,"roomIndex":index,"hp":hp,"pause":"post-damage"}
				g.adventurePausePassed = {1:true,"1":true}
			_foe().entrance = [_base_card(56)]
			if key == 11:
				for i in 4:
					_foe().entrance.append(_base_card(60+i))
			if lane == 0:
				_me().entrance = [hero]
		if key in [34,35,36,37]:
			g.phase = "bait"
			g.town = {34:[56],35:[56],36:[64],37:[57,56]}[key].map(_base_card)
			_me().entrance = [] if key == 34 else [_base_card(62 if key == 35 else 68)]
			_foe().entrance = [_base_card(80 if key == 34 else 62)] if key != 37 else []
			if key == 34:
				_foe().entrance.append(_base_card(56))
			if key >= 35:
				_me().dungeon.back().push_front(_base_card(34))
				_foe().dungeon[1].push_front(_base_card(36))
		if key in [1,2]:
			for i in 3:
				_foe().dungeon[i+2].push_front(_base_card([36,24,12][i]))
			_me().dungeon[0].push_front(_base_card(24))
			_me().dungeon[2].push_front(_base_card(11))
			_me().wounds = [56,62,68,74].slice(0,4 if key == 1 else 2).map(_base_card)
			_me().souls = [CardDB.soul_entry(_base_card(56)),CardDB.soul_entry(_base_card(62))]
			_foe().wounds = [56,62,68].map(_base_card)
			g.town = [60,56,81,83].map(_base_card) if key == 1 else [60,56,66,81].map(_base_card)
			g.decks.heroes.clear()
			_me().entrance.clear()
			_foe().entrance.clear()
			if key == 1:
				var invader := _base_card(85)
				_foe().entrance = [invader]
				g.activePlayer = 1
				g.adventure = {"playerId":1,"hero":invader,"roomIndex":1,"hp":9,"pause":"post-damage"}
				g.stack = [{"id":"room-27","type":"ability","playerId":1,"card":_base_card(27),"target":{},"resolved":false}]
				g.stackReturnPlayer = 1
				g.stackActivePlayer = 0
				g.stackPassed = {"1":true,1:true}
			else:
				g.phase = "build"
				g.erase("adventure")
				g.activePlayer = 1
		if key == 3:
			g.phase = "build"
			g.activePlayer = 0
			g.town = [58,56,81,82].map(_base_card)
			g.decks.heroes.clear()
			_foe().hand = [9,15,16,24,44,49].map(_base_card)
			_foe().entrance.clear()
			_me().entrance.clear()
			_me().wounds = [56,62,68,74].map(_base_card)
			_me().souls = [CardDB.soul_entry(_base_card(56)),CardDB.soul_entry(_base_card(62))]
			for i in 3:
				_foe().dungeon[i].push_front(_base_card([36,24,12][i]))
			_me().dungeon[0].push_front(_base_card(24))
			_me().dungeon[2].push_front(_base_card(11))
			g.stack = []
			for id in [30,31]:
				g.stack.append({"id":"room-%d" % id,"type":"ability","playerId":1,"card":_base_card(id),"target":{},"resolved":false})
			g.stackPassed = {"1":true,1:true}
			g.stackReturnPlayer = 1
			g.stackActivePlayer = 0
		if key == 110:
			g.stack = [{"id":"spell-1","type":"spell","playerId":1,"card":_base_card(44),"target":{},"resolved":false}]
			g.stackPassed = {"1":true,1:true}
			g.stackReturnPlayer = 1
			g.stackActivePlayer = 0
		await _settle()
		if g.get("adventure",{}).has("hero"):
			var adv: Dictionary = g.adventure
			board._set_focus(adv.playerId, adv.roomIndex)
			board._hero_pawn = board._create_hero_pawn(adv.hero, adv.hp)
			board.hero_crossing_layer.add_child(board._hero_pawn)
			board._hero_pawn.global_position = board._step_target(adv.playerId,adv.roomIndex)
			board._process(0.15)
			if key in [17,20,22,25,28]:
				board._show_floating_dmg(board._hero_pawn,1)
		var hover := {47:2,73:2,75:3,78:3,84:1,85:4,86:3,89:2,91:4,105:3}
		if hover.has(key):
			(_hand_cards()[hover[key]] as CardUI).set_hovered(true)
			await _wait(0.8)
		var drag := {41:[0,717,728],42:[2,1205,792],43:[0,1170,780],74:[3,1034,780],76:[1,1066,784],103:[4,1210,627],104:[4,1210,334]}
		if drag.has(key):
			var move: Array = drag[key]
			(_hand_cards()[move[0]] as CardUI).set_hovered(true)
			await _wait(0.7)
			await _hold_card(move[0],Vector2(move[1],move[2]),32 if key == 43 else 11)
			await _wait(0.6) # laisser la main se refermer apres extraction
		match key:
			1:
				board._town_scroll.scroll_vertical = 0
				board._notice_ai(1, {"type":"activateRoom","args":[1]},_base_card(27))
			0,2:
				if key == 2:
					board._town_scroll.scroll_vertical = 0
				board._notice_reset()
				board._notice_ai(1, {"type":"activateRoom","args":[3 if key == 0 else 0]})
				if key == 0:
					board._notice_zoom(_base_card(13))
					await _wait(0.35)
			3:
				board._notice_reset()
				board._notice_ai(1, {"type":"activateRoom","args":[1]},_base_card(31))
			91:
				board._notice_zoom(_base_card(18), {"self":true})
			112:
				board._slot_zoom(0,1)
				await _wait(0.4)
			5,9,79,83,87,88,114:
				board._show_draw([_base_card({5:53,9:53,79:11,83:27,87:18,88:49,114:13}[key])])
				await _wait(0.51 if key == 9 else 1.08)
			74:
				board._boss_zoom(1)
				await _wait(0.45)
			77:
				(_hand_cards()[2] as CardUI).set_hovered(true)
				board._slot_zoom(0,1)
				await _wait(0.4)
			48,69:
				board._warn_show()
			99,100,101:
				if key == 99:
					board._show_draw([_base_card(54),_base_card(49)])
					await _wait(1.05)
				board._popup_cards("choice",board._source_title("BMA022","Dark Laboratory"),[{"card":_base_card(54)},{"card":_base_card(49)}])
				if key == 101:
					var pick: Array = board._popup.get_children().filter(func(node): return node is CardUI)
					pick[0].card_clicked.emit(null)
				if key == 99:
					board._boss_zoom(1)
				await _wait(0.4)
			110:
				board._notice_ai(1, {"type":"playSpell","args":[]})
		await _shot("take_040" if key == 40 else "extra_%03d" % key)
	await _teardown()
