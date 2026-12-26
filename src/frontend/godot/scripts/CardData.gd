class_name CardData
extends Resource
## Modèle de données pour une carte Boss Monster (Resource Godot 4).
## Permet l'instanciation, l'enregistrement en .tres et l'inspection dans l'éditeur.

@export var id: String = ""
@export var title: String = ""
@export var subtitle: String = ""
@export var card_type: String = "" # "boss", "room", "hero", "epic-hero", "spell", "item"
@export var is_advanced: bool = false
@export var treasure_type: Array = [] # [1=Cleric, 2=Fighter, 3=Mage, 4=Thief]
@export var damage: int = 0
@export var health: int = 0
@export var souls: int = 1
@export var wounds: int = 1
@export var xp: int = 0
@export var description_text: String = ""
@export var texture_path: String = ""
@export var texture: Texture2D = null
@export var effect_script: String = ""
@export var face_down: bool = false

## kind_hint : type reel de la collection source ("boss","room","spell","hero","epic-hero","item","miniboss").
## Les cles de cards.json ne suffisent pas : les salles portent type "trap"/"monster" (jamais "room"),
## les heros exposent "hp" (pas "health"), et sorts/objets/miniboss n'ont aucun marqueur.
static var _script: Script
static var _tex_memo := {} # chemin -> texture : ResourceLoader.exists + load() coutent ~1 ms en wasm et tournent pour chaque carte construite

## Rectangles dans les planches du livret RMB fourni, en pixels avant import.
## Le JPEG de Loot Box contient aussi une partie de Magipede derriere la carte.
const BOOK_FACES := {
	"RMB013": Rect2(18, 20, 371, 516), "RMB019": Rect2(18, 20, 371, 516),
	"RMB026": Rect2(18, 20, 371, 516), "RMB052": Rect2(18, 20, 371, 516),
	"RMB015": Rect2(37, 39, 740, 1033), "RMB042": Rect2(37, 39, 740, 1033),
	"RMB036": Rect2(16, 231, 740, 1033), "RMB057": Rect2(29, 30, 740, 1033),
	"RMB073": Rect2(27, 23, 753, 1054), "RMB097": Rect2(70, 70, 675, 970),
	"RMB110": Rect2(70, 71, 676, 970),
}

static func face_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _tex_memo.has(path):
		var tex := load(path) as Texture2D if ResourceLoader.exists(path) else null
		var key := path.get_file().left(6)
		if tex != null and BOOK_FACES.has(key):
			var original_width := 815
			match key:
				"RMB013", "RMB019", "RMB026", "RMB052": original_width = 408
				"RMB036": original_width = 978
				"RMB057", "RMB073": original_width = 807
			var scale := float(tex.get_width()) / original_width
			var src: Rect2 = BOOK_FACES[key]
			var face := AtlasTexture.new()
			face.atlas = tex
			face.region = Rect2((src.position * scale).round(), (src.size * scale).round())
			face.filter_clip = true
			tex = face
		_tex_memo[path] = tex
	return _tex_memo[path]

static func from_dict(d: Dictionary, kind_hint: String = "") -> Resource:
	if _script == null:
		_script = load("res://godot/scripts/CardData.gd")
	var c = _script.new()
	c.id = str(d.get("id", d.get("cardNumber", d.get("CardNumber", ""))))
	c.title = str(d.get("name", d.get("Name", "")))
	c.subtitle = str(d.get("subtitle", d.get("Subtitle", "")))
	c.card_type = kind_hint if kind_hint != "" else str(d.get("type", d.get("card_type", "")))
	if c.card_type == "":
		if d.get("isRoom", false) or d.has("Damage") or d.has("damage"):
			c.card_type = "room"
		elif d.has("XP") or d.has("xp"):
			c.card_type = "boss"
		elif d.has("hp") or d.has("health") or d.has("Health"):
			c.card_type = "hero"
		elif d.get("isSpell", false):
			c.card_type = "spell"
		elif d.get("isItem", false):
			c.card_type = "item"
		else:
			c.card_type = "room"
	c.is_advanced = bool(d.get("isAdvanced", d.get("IsAdvanced", d.get("advanced", false))))
	c.treasure_type = d.get("treasures", d.get("Treasures", []))
	c.damage = int(d.get("damage", d.get("Damage", 0)))
	c.health = int(d.get("hp", d.get("health", d.get("Health", 0))))
	c.souls = int(d.get("souls", d.get("Souls", 1)))
	c.wounds = int(d.get("wounds", d.get("Wounds", 1)))
	c.xp = int(d.get("xp", d.get("XP", 0)))
	c.description_text = str(d.get("description", d.get("Description", "")))
	c.effect_script = str(d.get("effectScript", d.get("effect_script", "")))

	c.face_down = bool(d.get("faceDown", false))

	# Résolution texture : CardDB est un autoload (Node de l'arbre), pas un singleton Engine.
	var tree := Engine.get_main_loop() as SceneTree
	var db := tree.root.get_node_or_null("CardDB") if tree != null else null
	if db != null:
		if c.face_down:
			c.texture_path = db.card_image("", "back-room")
		else:
			c.texture_path = db.card_image(c.id, c.card_type, int(d.get("art", 1)))
		c.texture = face_texture(c.texture_path)
	return c
