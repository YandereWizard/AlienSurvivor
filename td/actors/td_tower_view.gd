class_name TdTowerView
extends Node2D
## Stand-in tower body. About half Pebble's height so the alien still reads
## as the character and the tower reads as a placed gun.

const BODY_PX := 54.0

var tower_id: int = 0
var _session: TdSession
var _sprite: Sprite2D
var _tint: Color = Color.WHITE
var _role_color: Color = Color("F3C75E")
var _tag: String = ""


func setup(id: int, session: TdSession) -> void:
	tower_id = id
	_session = session
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var st: Dictionary = session.towers[id]
	var data := TdCatalog.tower(st["def_id"])
	if data == null:
		return
	_tag = _short_name(String(data.id))
	_role_color = _role_color_of(String(data.id))
	_tint = _tint_of(String(data.id))
	if data.visual_path != "" and ResourceLoader.exists(data.visual_path):
		_sprite = Sprite2D.new()
		_sprite.texture = load(data.visual_path)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.modulate = _tint
		var height := float(_sprite.texture.get_height())
		var fit := BODY_PX / maxf(height, 1.0)
		_sprite.scale = Vector2(fit, fit)
		_sprite.position = Vector2(0, -BODY_PX * 0.35)
		add_child(_sprite)


func _process(_delta: float) -> void:
	if _session == null or not _session.towers.has(tower_id):
		return
	var st: Dictionary = _session.towers[tower_id]
	position = st["pos"]
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(0, 4), 16.0, Color(_role_color.r, _role_color.g, _role_color.b, 0.85))
	draw_arc(Vector2(0, 4), 16.0, 0, TAU, 20, Color("25354C"), 2.0)
	var tag_w := 11.0 * float(_tag.length()) + 8.0
	var tag_at := Vector2(-tag_w * 0.5, 22)
	draw_rect(Rect2(tag_at, Vector2(tag_w, 14)), Color(0.145, 0.208, 0.298, 0.9))
	draw_string(ThemeDB.fallback_font, tag_at + Vector2(4, 11), _tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("F4E8D1"))


func _short_name(id: String) -> String:
	match id:
		"machine_gun":
			return "GUN"
		"cannon":
			return "CANNON"
		"frost":
			return "FROST"
		"tesla":
			return "TESLA"
		"flamethrower":
			return "FLAME"
		_:
			return id.to_upper()


func _role_color_of(id: String) -> Color:
	match id:
		"cannon":
			return Color("EF765E")
		"frost":
			return Color("51BFB4")
		"tesla":
			return Color("8879C4")
		"flamethrower":
			return Color("E0703A")
		_:
			return Color("F3C75E")


func _tint_of(id: String) -> Color:
	if id == "tesla":
		return Color("C9B7FF")
	if id == "flamethrower":
		return Color("FFB089")
	if id == "frost":
		return Color("D5FFFB")
	return Color.WHITE
