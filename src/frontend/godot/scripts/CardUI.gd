class_name CardUI
extends Control

const FROZEN_FADE_S := 0.5
## Composant visuel d'une carte Boss Monster (Card.tscn).

const CardData = preload("res://godot/scripts/CardData.gd")
## Gère l'affichage (TextureRect + Labels), le zoom au survol et le drag-and-drop.

signal card_clicked(card_data: CardData)
signal card_hovered(card_data: CardData, is_hovered: bool)
signal press_started(card: Control, at: Vector2) ## bouton gauche enfonce sur la carte (BoardUI arme le glisser-deposer)
signal long_pressed(card: Control)        ## appui long de 1,0 s sans aucun mouvement (LongTouchBehavior) ; seulement si `long_touch` (carrousel du choix du boss)

@export var default_size := Vector2(140, 200)
@export var hover_scale := 1.2 # CardPositionComponent.cs:35 (SelectedScale 1,2)

var card_data: CardData
var card_dict: Dictionary = {}
var hand_index: int = -1
var is_in_hand: bool = true

@onready var texture_rect: TextureRect = $TextureRect
@onready var title_label: Label = $TitleLabel
@onready var stat_label: Label = $StatLabel
@onready var border: ReferenceRect = $Border
@onready var glow_rect: TextureRect = get_node_or_null("GlowRect")

const LONG_PRESS_TIME := 1.0             # APK : LongTouchBehavior 1,0 s (CardCarrouselEntity.cs:124), annule par TOUT TouchMoved ; CLICK_SLOP : seulement la tolerance du clic (TouchTap) au relachement
const CLICK_SLOP := 12.0

## Appui long : l'APK n'en a qu'un, sur le carrousel du choix du boss (le seul CardCarrouselEntity, RandomBossSelectionScene.cs:70) ; BoardUI l'active sur ces cartes seulement.
var long_touch := false
var _lt_moved := false

var suppress_click := false               # BoardUI l'active quand un glisser a commence : le relachement n'est pas un clic
var _pressed := false
var _long := false
var _press_pos := Vector2.ZERO
var _press_id := 0
var _rest_scale := Vector2.ONE             # echelle au repos (dos de carte pose en salle : voir set_face_down_scale)
var _border: CardBorder
var _frozen: TextureRect
var greyed := false                        # etat cible du grisage (le fondu peut etre en cours)
var _grey_tw: Tween
const CARD_EFFECT := preload("res://godot/scripts/CardEffect.gdshader")

## Carte injouable : desaturee + opacite 0,8 (l'APK grise les cartes que l'on ne peut pas jouer maintenant, CardAttributesComponent.cs:73-96).
## animate : fondu depuis l'etat oppose ; elapsed : secondes deja ecoulees (la main est reconstruite a chaque refresh, le fondu reprend a mi-course).
func set_greyed(on: bool, animate := false, elapsed := 0.0) -> void:
	if texture_rect == null:
		texture_rect = get_node_or_null("TextureRect")
	if texture_rect == null:
		return
	if _grey_tw != null:
		_grey_tw.kill()
		_grey_tw = null
	var was := greyed
	greyed = on
	var mat := texture_rect.material as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = CARD_EFFECT
		texture_rect.material = mat
	if not animate or was == on:
		mat.set_shader_parameter("amt", 0.0 if on else 1.0)
		modulate.a = 0.8 if on else 1.0
		if not on:
			texture_rect.material = null
		return
	_grey_tw = create_tween()
	# tween_method sur le temps t (0 -> 0,5 s, repris a `elapsed`) : la courbe est exacte meme si la main est reconstruite en cours de fondu.
	# Amount : ColorFadeBehavior 0,5 s, CubicEase EaseOut appliquee a la progression (ColorFadeBehavior.cs:35,56) -> vers le gris 1 - f^3 (EASE_IN), vers la couleur 1 - (1-f)^3 (EASE_OUT).
	# Opacite : FadeBehavior 0,3 s lineaire (CardEntity.cs:69 ; FadeBehavior.cs:87), MinOpacity 0,8 (CardAttributesComponent.cs:83).
	_grey_tw.tween_method(func(t: float):
		var f := minf(t / 0.5, 1.0)
		mat.set_shader_parameter("amt", 1.0 - pow(f, 3.0) if on else 1.0 - pow(1.0 - f, 3.0))
		modulate.a = lerpf(1.0 if on else 0.8, 0.8 if on else 1.0, minf(t / 0.3, 1.0)), elapsed, 0.5, maxf(0.5 - elapsed, 0.001))
	if not on:
		_grey_tw.tween_callback(func(): texture_rect.material = null)

## Cadre de style de la carte (BorderStyles, CardAttributesComponent.BorderStyle) : un CardBorder partage, fondu de 0,3 s a chaque changement. `from` = style visible juste avant :
## la main est reconstruite a chaque rafraichissement, le cadre repart de l'etat precedent pour que le fondu ne reparte pas de zero.
func set_border(style: int, animate := false, from: int = CardBorder.Style.NONE) -> void:
	if _border == null:
		if style == CardBorder.Style.NONE and from == CardBorder.Style.NONE:
			return
		var w := size.x if size.x > 0.0 else default_size.x
		_border = CardBorder.attach(self, Vector2.ZERO, Vector2(w, w * 488.0 / 350.0 if size.y <= 0.0 else size.y), w, from, "StyleBorder")
	_border.set_style(style, animate)

## Cadre dore de l'APK (sort jouable pendant l'aventure) = BorderStyles.Yellow.
func set_gold(on: bool, animate := false, from_on := false) -> void:
	set_border(CardBorder.Style.YELLOW if on else CardBorder.Style.NONE, animate, CardBorder.Style.YELLOW if from_on else CardBorder.Style.NONE)

## APK : une salle posee face cachee est le dos de carte a l'echelle 0,5 (350 x 488 -> 175 x 244, CardStackSlotComponent.cs:139-140), plus grand que la salle
## visible (0,37) ; elle est centree sur l'emplacement et retrouve la taille de la salle une fois retournee.
func set_face_down_scale() -> void:
	var down: bool = card_data != null and card_data.face_down
	_rest_scale = Vector2(175.0 / default_size.x, 244.0 / default_size.y) if down else Vector2.ONE
	scale = _rest_scale

# DBMBaseScene.IsFieldOfViewActive : 45 degres verticaux. Le plan de la
# carte traverse la tranche a mi-course, puis la face opposee se deploie.
static func projected_scale(draw_order: float) -> float:
	return 1.0 / (1.0 + draw_order * tan(deg_to_rad(22.5)) / 540.0)

static func flip_half(tw: Tween, holder: Control, surface: TextureRect, width: float, seconds: float, opening: bool, rest_scale := -1.0) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = CARD_EFFECT
	var previous := surface.material
	var rest := holder.scale.x if rest_scale < 0.0 else rest_scale
	var depth := width * tan(deg_to_rad(22.5)) / 1080.0
	tw.tween_callback(func():
		surface.material = mat)
	tw.tween_method(func(t: float):
		var angle := t * PI * 0.5
		holder.scale.x = rest * (sin(angle) if opening else cos(angle))
		# La camera est commune a toutes les salles, meme loin du centre.
		# Sur la tranche la transformation n'est pas inversible.
		var transform := surface.get_global_transform()
		if absf(transform.determinant()) > 0.0001:
			mat.set_shader_parameter("projection_center", transform.affine_inverse() * Vector2(960, 540))
		if previous is ShaderMaterial and previous.shader == CARD_EFFECT:
			mat.set_shader_parameter("amt", previous.get_shader_parameter("amt"))
		mat.set_shader_parameter("half_depth", depth * (-cos(angle) if opening else sin(angle)))
	, 0.0, 1.0, seconds)
	tw.tween_callback(func():
		if surface.material == mat:
			surface.material = previous)


## Retournement d'une salle qui vient d'etre revelee (APK CreateFlipUpTopRoomTask, CardStackSlotComponent.cs:274-296, tous les joueurs en meme temps) : la salle en attente est a l'echelle 0,5
## (:139-140), elle se retourne en 0,5 s (FlipCardBehavior, CardEntity.cs:72, sans EasingFunction : pitch lineaire donc largeur en cosinus) puis reprend sa taille en 0,3 s (ScaleOut, CardEntity.cs:71, lineaire).
func flip_in(duration := 0.5, delay := 0.0) -> void:
	if delay <= 0.0:
		AudioManager.play_sfx("ui_card_slide_up") # FlipCardBehavior.cs:113 (CardStackSlotComponent.cs:283 : CreateFaceUpTask de la salle revelee)
	var target := _rest_scale
	var big := Vector2(175.0 / default_size.x, 244.0 / default_size.y)
	var back := TextureRect.new() # la face cachee, qui se referme avant que la face visible s'ouvre
	back.texture = load(CardDB.card_image("", "back-room"))
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.size = default_size
	add_child(back)
	scale = big
	var tw := create_tween()
	if delay > 0.0: # la salle adverse glisse d'abord a sa place (MovePendingRoomToRightPlace), puis se retourne
		tw.tween_interval(delay)
		tw.tween_callback(func(): AudioManager.play_sfx("ui_card_slide_up"))
	# La salle peut encore attendre son insertion dans le donjon.
	var front := get_node("TextureRect") as TextureRect
	front.hide()
	flip_half(tw, self, back, 175.0, duration / 2.0, false)
	tw.tween_callback(back.queue_free)
	tw.tween_callback(front.show)
	flip_half(tw, self, front, 175.0, duration / 2.0, true)
	tw.tween_property(self, "scale", target, 0.3)

## Gel de l'APK (Freeze) : voile de glace (frozzen_card) par-dessus la salle ; animate : il apparait en fondu lineaire de 0,5 s (CardStackSlotComponent.cs:102 ; DungeonFrameEntity.cs:341),
## et s'efface de la meme facon au degel (CardStackSlotComponent.cs:98 CreateFadeOutTask, meme FadeBehavior de 0,5 s). L'appelant passe animate = (le gel vient de changer).
## Il grossit avec la salle ou se trouve le heros (1 -> 1,35, CubicEase, DungeonFrameEntity.cs:336-340) : ici il est enfant de la salle, qui grossit deja (BoardUI._apply_focus).
func set_frozen(on: bool, animate := false, onset_ms := -1) -> void:
	if (on or animate) and _frozen == null:
		_frozen = TextureRect.new()
		_frozen.texture = load("res://assets/ui/ingame/frozzen_card.webp")
		_frozen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_frozen.stretch_mode = TextureRect.STRETCH_SCALE
		_frozen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frozen.name = "Frozen"
		var k := default_size.x / 127.0
		_frozen.position = Vector2(-6, -6) * k
		_frozen.size = default_size + Vector2(12, 12) * k
		add_child(_frozen)
		if on and (animate or onset_ms >= 0):
			var elapsed := float(Time.get_ticks_msec() - onset_ms) / 1000.0 if onset_ms >= 0 else 0.0
			_frozen.modulate.a = clampf(elapsed / FROZEN_FADE_S, 0.0, 1.0)
			if elapsed < FROZEN_FADE_S:
				_frozen.create_tween().tween_property(_frozen, "modulate:a", 1.0, FROZEN_FADE_S - maxf(elapsed, 0.0)).set_delay(maxf(-elapsed, 0.0))
	if _frozen == null:
		return
	if on or not animate:
		_frozen.visible = on
	else: # degel : la carte est reconstruite a chaque affichage, le voile est donc recree pour s'effacer
		var ghost := _frozen
		_frozen = null
		var tw := ghost.create_tween()
		tw.tween_property(ghost, "modulate:a", 0.0, FROZEN_FADE_S)
		tw.tween_callback(ghost.queue_free)

func _ready() -> void:
	custom_minimum_size = default_size
	pivot_offset = default_size / 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process_input(false) # active seulement pendant un appui (voir _on_gui_input)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	gui_input.connect(_on_gui_input)

func setup(data, p_hand_index: int = -1) -> void:
	hand_index = p_hand_index
	if data is CardData:
		card_data = data
	elif data is Dictionary:
		card_dict = data
		card_data = CardData.from_dict(data)

	if not is_inside_tree():
		await ready

	_update_view()

## Conserve les dimensions du sprite de l'APK sans arrondir la hauteur
## dans KEEP_ASPECT_CENTERED. Le cadre et la zone de saisie restent fixes.
func fit_face(factor: float, center: Vector2) -> void:
	if texture_rect.texture == null or texture_rect.texture.get_width() != 350:
		return
	var half := texture_rect.texture.get_size() * (factor * 0.5)
	texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
	texture_rect.offset_left = center.x - half.x
	texture_rect.offset_top = center.y - half.y
	texture_rect.offset_right = center.x + half.x - default_size.x
	texture_rect.offset_bottom = center.y + half.y - default_size.y

func _update_view() -> void:
	if card_data == null:
		return
	
	var has_tex: bool = false
	if texture_rect:
		if card_data.texture:
			texture_rect.texture = card_data.texture
			has_tex = true
		elif card_data.texture_path != "" and ResourceLoader.exists(card_data.texture_path):
			texture_rect.texture = load(card_data.texture_path)
			has_tex = true

	var bg := get_node_or_null("Background") # fond de secours : visible seulement sans image (sinon il remplit les coins arrondis, transparents sur l'APK)
	if bg != null:
		bg.visible = not has_tex
	if card_data.face_down:
		if title_label:
			title_label.visible = false
		if stat_label:
			stat_label.visible = false
		tooltip_text = "Face-down Room"
		return

	if title_label:
		title_label.visible = not has_tex
		title_label.text = card_data.title
	
	if stat_label:
		stat_label.visible = not has_tex
		if card_data.card_type == "room":
			stat_label.text = "%d DMG" % card_data.damage
			if card_data.is_advanced:
				stat_label.text += " (ADV)"
		elif card_data.card_type == "hero":
			stat_label.text = "%d HP" % card_data.health
		elif card_data.card_type == "boss":
			stat_label.text = "%d XP" % card_data.xp
		elif card_data.card_type == "spell":
			stat_label.text = "SPELL"
		else:
			stat_label.text = ""

## Coeur de valeur modifiee (SlotRoomCardEntity.cs:24-30, HeroCardEntity.cs:79-86) : HeartEntity en (-115, 195) de la carte 350 x 488, echelle 1,3, chiffre or ;
## degats courants d'une salle, PV d'un heros dope (`buff`). L'appelant ne l'ajoute que si la valeur differe de l'imprimee.
func add_heart(value: int, buff := false) -> void:
	var old := get_node_or_null("ValueHeart")
	if old != null:
		remove_child(old)
		old.queue_free()
	var k := default_size / Vector2(350.0, 488.0)
	var s := 1.3 * k.x
	var h := Control.new()
	h.name = "ValueHeart"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.position = default_size / 2.0 + Vector2(-115.0, 195.0) * k
	add_child(h)
	for it in [["res://assets/ui/gradients/health_room_icon_glow.webp", Vector2(90, 82)], ["res://assets/ui/ingame/%s.webp" % ("health_hero_buff_icon" if buff else "health_room_icon"), Vector2(70, 62)]]:
		var t := TextureRect.new()
		t.texture = load(it[0])
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.size = (it[1] as Vector2) * s
		t.position = -t.size / 2.0
		h.add_child(t)
	var lb := Label.new()
	lb.text = str(value)
	lb.add_theme_font_override("font", load("res://assets/fonts/arcadepix.fnt"))
	lb.add_theme_font_size_override("font_size", maxi(8, roundi(22.0 * s)))
	lb.add_theme_color_override("font_color", Color(0.804, 0.694, 0.373))
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.position = Vector2(-22.0, -15.0) * s
	lb.size = Vector2(40.0 * s, 24.0 * s)
	h.add_child(lb)

## Pastille ronde de type de salle posee sur le coin haut-gauche des salles des couloirs (APK : monstre / pieges, doree = avancee).
func add_lane_badge() -> void:
	if card_data == null or card_data.face_down or not (card_data.card_type in ["monster", "trap"]):
		return
	var tex_path := "res://assets/ui/ingame/room_icon_%s%s.webp" % ["advanced_" if card_data.is_advanced else "", card_data.card_type]
	if not ResourceLoader.exists(tex_path):
		return
	var k := default_size.x / 127.0
	var t := TextureRect.new()
	t.name = "TypeBadge"
	t.texture = load(tex_path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = Vector2(-9, -12) * k
	t.size = Vector2(39, 39) * k
	add_child(t)

## CardMoveBehavior.cs:13,129-133 : a chaque image valeur += (cible - valeur) x min(ms x 0,009 ; 1), donc 14,4 % par image de 16 ms (pas de duree : ~0,3 s pour 95 %).
## `prop` = chemin de propriete de `n` ; un lerp encore en cours sur la meme propriete est remplace (le Refresh de CardPositionComponent change la cible).
static func lerp_vers(n: Node, prop: String, cible) -> void:
	var cle := "lerp_" + prop.replace(":", "_")
	if n.has_meta(cle) and is_instance_valid(n.get_meta(cle)):
		(n.get_meta(cle) as Tween).kill()
	var tolerance := 0.1
	if prop == "scale":
		tolerance = 0.01
	elif prop == "rotation_degrees":
		tolerance = rad_to_deg(0.001)
	var tw := n.create_tween()
	n.set_meta(cle, tw)
	# Le temps du Tween tient compte des pauses. Une nouvelle cible repart
	# de la valeur courante, comme UpdateAbsolute dans CardMoveBehavior.
	var clock := [0.0]
	tw.tween_method(func(t: float):
		var current = n.get_indexed(prop)
		var distance: float = current.distance_to(cible) if current is Vector2 else absf(current - cible)
		if distance <= tolerance:
			(n.get_meta(cle) as Tween).kill()
			n.remove_meta(cle)
			return
		var amount := move_amount(t - clock[0])
		clock[0] = t
		n.set_indexed(prop, lerp(current, cible, amount))
	, 0.0, 2.0, 2.0)

static func move_amount(delta: float) -> float:
	return clampf(floorf(delta * 1000.0 + 0.0001) * 0.009, 0.0, 1.0)

## Carte de la main : BoardUI choisit la carte survolee (CardHoverBehavior.ResolveCollision : centre le plus proche du pointeur parmi celles qui se chevauchent)
## et appelle set_hovered ; l'entree / sortie native du controle (la carte du dessus) est alors ignoree.
var hover_managed := false

func _on_mouse_entered() -> void:
	if not hover_managed:
		set_hovered(true)

func _on_mouse_exited() -> void:
	if not hover_managed:
		set_hovered(false)

func set_hovered(on: bool) -> void:
	if on:
		_hover_in()
	else:
		_hover_out()

func _hover_in() -> void:
	z_index = 20
	if glow_rect and not is_in_hand: # la carte tenue de la main n'a pas de liseré or dans l'APK (cadre noir de la carte seul : frames longpress_*, drag_*_hovered)
		glow_rect.visible = true
	if border and not is_in_hand:
		border.border_color = Color(1.0, 0.85, 0.2, 1.0)
	lerp_vers(self, "scale", _rest_scale * hover_scale)
	card_hovered.emit(card_data, true)

func _hover_out() -> void:
	z_index = 0
	if glow_rect:
		glow_rect.visible = false
	if border:
		border.border_color = Color(0.4, 0.4, 0.5, 0.0) # l'APK n'a aucun liseré autour des cartes (la carte porte son propre cadre noir arrondi)
	lerp_vers(self, "scale", _rest_scale)
	card_hovered.emit(card_data, false)

func _on_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		_pressed = true
		_long = false
		_lt_moved = false
		suppress_click = false
		_press_pos = Vp.to_canvas(mb.global_position) # _gui_input : global_position reste en pixels fenetre (pas de repere F), comme dans _input
		_press_id += 1
		set_process_input(true)
		press_started.emit(self, _press_pos)
		if long_touch:
			var id := _press_id
			get_tree().create_timer(LONG_PRESS_TIME).timeout.connect(func():
				if _pressed and id == _press_id and not _lt_moved and not suppress_click and not _long:
					_long = true
					long_pressed.emit(self))

## Relachement ou deplacement vus meme hors de la carte (le glisser la quitte) : un clic = relachement sans glisser ni appui long.
func _input(event: InputEvent) -> void:
	if not _pressed:
		set_process_input(false)
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.relative != Vector2.ZERO:
			_lt_moved = true # LongTouchBehavior.TouchGestures_TouchMoved : n'importe quel mouvement remet le compte a zero, sans tolerance
		if Vp.to_canvas(mm.global_position).distance_to(_press_pos) >= CLICK_SLOP: # _press_pos en repere F
			suppress_click = true
	elif event is InputEventMouseButton and not (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		var was_long := _long
		var moved := Vp.to_canvas(mb.global_position).distance_to(_press_pos) >= CLICK_SLOP
		_pressed = false
		_long = false
		set_process_input(false)
		if not was_long and not suppress_click and not moved: # le tap qui suit un appui long est ignore (CardCarrouselEntity.cs:131)
			card_clicked.emit(card_data)
