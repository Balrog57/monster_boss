extends Control
## Ecran de fin de l'APK (WinnerScene / LoseScene) : voile sombre, bandeau winner_bg translucide a filets dores avec le nom du vainqueur puis
## « IS THE WINNER! » (winner_txt), le boss gagnant agrandi (x2) entoure de 10 cristaux dores qui tournent (CircleOfRotatingRupisBehavior :
## rayon 160 x 2, un cran du decagone par seconde, interpolation en corde), bouton OK en bas a droite. Pas de tableau des scores. Perdu : « ...YOU LOSE! » + pierre tombale.
## OK emet `ok_pressed` (le plateau ramene au TITRE).

signal ok_pressed

const UiKit = preload("res://godot/scripts/UiKit.gd")
const UI := "res://assets/ui/"
const BOSS_CENTER := Vector2(960, 648) # WinnerScene.cs:79-82, (0,5 L ; 0,6 H)
const CRYSTALS := 10
const RADIUS := 320.0

var ok_btn: TextureButton
var title_label: Label
var _crystals: Array = []
var _t := 0.0

## winner_name : nom du boss gagnant ; boss_id : son sprite ; lose : l'ecran « YOU LOSE » (le joueur local a perdu).
func build(winner_name: String, boss_id: String, lose: bool) -> void:
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_STOP # plus rien n'est jouable derriere
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7) # ControlsFactory.cs:117-122 (CreateBlackBack opacity 0.7) ; la main reste dessinee dessous
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	if not lose: # APK : winner_bg translucide (alpha 127, filets dores 1 px dans la texture) x1,82, centre (960, 216), sans opacite : ControlsFactory.cs:129-139 ; « ...YOU LOSE! » n'a pas de bandeau (LoseScene.cs)
		var bg := UiKit.image(self, UI + "gradients/winner_bg.webp", Vector2(3.6, 122), Vector2(1912.8, 188))
		bg.name = "WinnerBg"
	if lose:
		title_label = UiKit.label(self, "...YOU LOSE!", 38, Color.WHITE, Vector2(-31, 449), 1920.0, UiKit.FONT_A, HORIZONTAL_ALIGNMENT_CENTER) # 38 = arcadepix 21 x 1,8 (LoseScene.cs:22) ; APK : texte 279 x 26 px centre en (929, 478)
		var rip := UiKit.image(self, UI + "ingame/bosses_tombstone.webp", Vector2(1217, 464) - Vector2(125, 134), Vector2(250, 268)) # APK : pierre tombale x1,5 centree en (1217, 464)
		rip.name = "Tombstone"
	else:
		title_label = UiKit.label(self, winner_name, 52, Color.WHITE, Vector2(0, 153), 1920.0, UiKit.FONT_A, HORIZONTAL_ALIGNMENT_CENTER) # 52 = arcadepix 21 x 2,5 (WinnerScene.cs:50)
		# Particules derriere « IS THE WINNER! » : enfant du sprite winner_txt (467 x 41), emetteur 0,9 x ce rectangle, Emit = true des la creation et jamais coupee
		# (WinnerScene.cs:63-74) ; ecran du vainqueur seulement (le perdant n'en a pas, LoseScene.cs).
		var fx := ApkParticles.creer(self, Vector2(467, 41) * ApkParticles.ECHELLE)
		fx.name = "WinnerFx"
		fx.position = Vector2(960 - 233 + 467.0 / 2.0, 228 + 41.0 / 2.0)
		fx.set_emit(true)
		var w := UiKit.image(self, UI + "ingame/winner_txt.webp", Vector2(960 - 233, 228))
		w.name = "WinnerText"
		_boss(boss_id)
	ok_btn = UiKit.texture_button(self, UI + "buttons/ok_bt.webp", UI + "buttons/ok_bt_pressed.webp", Vector2(1458, 960), Vector2.ZERO, "ui_button_select") # a l'appui (ControlsFactory.cs:263)
	ok_btn.name = "Ok"
	Vp.edge(ok_btn, Vp.RIGHT) # WinnerScene / LoseScene : CreateOkButton, bord droit
	ok_btn.pressed.connect(func(): ok_pressed.emit())

func _boss(boss_id: String) -> void:
	# Le halo est enfant du boss et herite de son echelle 2.
	var shine_size := UiKit.tex(UI + "gradients/winner_boss_shine.webp").get_size() * 2.0
	UiKit.image(self, UI + "gradients/winner_boss_shine.webp", BOSS_CENTER - shine_size * 0.5, shine_size)
	var tex: Texture2D = UiKit.tex(UI + "characters/%s_character.webp" % boss_id.to_lower())
	if tex != null:
		var s := UiKit.image(self, UI + "characters/%s_character.webp" % boss_id.to_lower(), BOSS_CENTER - tex.get_size(), tex.get_size() * 2.0)
		s.name = "BossSprite"
	# CircleOfRotatingRupisBehavior.CreateRupy : 1,1 pour le cristal,
	# puis 0,35 pour le halo enfant, origines centrees.
	var crystal_size := UiKit.tex(UI + "ingame/souls_icon.webp").get_size() * 2.2
	var glow_size := UiKit.tex(UI + "gradients/winner_soul_shine.webp").get_size() * 2.2 * 0.35
	for i in CRYSTALS:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		UiKit.image(c, UI + "gradients/winner_soul_shine.webp", -glow_size * 0.5, glow_size)
		UiKit.image(c, UI + "ingame/souls_icon.webp", -crystal_size * 0.5, crystal_size)
		_crystals.append(c)
	_place()

## CircleOfRotatingRupisBehavior.Update : chaque cristal glisse en LIGNE DROITE (Vector2.Lerp, pas un arc) d'un sommet du decagone au suivant en 1 s, puis recommence ;
## les sommets sont (sin, +cos) x rayon (ecran, y vers le bas), donc le sens est l'inverse de l'horloge et le rayon passe a cos(pi/10) = 95 % a mi-cran.
func _place() -> void:
	var amount := fposmod(_t, 1.0)
	for i in _crystals.size():
		var a0 := TAU / float(CRYSTALS) * float(i)
		var a1 := TAU / float(CRYSTALS) * float(i + 1)
		var p0 := Vector2(sin(a0), cos(a0)) * RADIUS
		var p1 := Vector2(sin(a1), cos(a1)) * RADIUS
		(_crystals[i] as Control).position = BOSS_CENTER + p0.lerp(p1, amount)

func _process(delta: float) -> void:
	_t += delta
	_place()
