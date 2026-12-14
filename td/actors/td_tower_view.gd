class_name TdTowerView
extends Node2D
## Built tower. Pebble, glass dome included, is about 94px tall (the helmet
## reaches the top of the 192px canvas and the feet sit at y=189, drawn at
## half scale). The plinth, shaft, and weapon run about 1.4–1.5 times that.
## Names are not drawn here. The shop and the selected-tower panel show them.

var tower_id: int = 0
var _session: TdSession
var _sprite: Sprite2D
var _kind: String = ""
var _role: Color = Color("F3C75E")

const FOOT := 8.0


func setup(id: int, session: TdSession) -> void:
	tower_id = id
	_session = session
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var st: Dictionary = session.towers[id]
	var data := TdCatalog.tower(st["def_id"])
	if data == null:
		return
	_kind = String(data.id)
	_role = _role_color(_kind)
	if data.visual_path != "" and ResourceLoader.exists(data.visual_path):
		_sprite = Sprite2D.new()
		_sprite.texture = load(data.visual_path)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.modulate = _weapon_tint(_kind)
		var mount := _mount(_kind)
		_sprite.scale = Vector2(mount.x, mount.x)
		_sprite.position = Vector2(mount.y, mount.z)
		_sprite.z_index = 1
		add_child(_sprite)


func _process(_delta: float) -> void:
	if _session == null or not _session.towers.has(tower_id):
		return
	position = _session.towers[tower_id]["pos"]
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(_ellipse(Vector2(0, FOOT + 3), 26, 8), Color(0.08, 0.1, 0.14, 0.4))
	match _kind:
		"cannon":
			_cannon()
		"frost":
			_frost()
		"tesla":
			_tesla()
		"flamethrower":
			_flame()
		_:
			_gun()


func _gun() -> void:
	_plinth(28, Color("25354C"), Color("F3C75E"))
	draw_rect(Rect2(-16, -86, 32, 70), Color("25354C"))
	draw_rect(Rect2(-12, -80, 24, 58), Color("3E5674"))
	draw_rect(Rect2(-12, -80, 24, 12), _role)
	draw_rect(Rect2(-22, -48, 10, 16), Color("25354C"))
	draw_rect(Rect2(12, -52, 8, 12), Color("1A2636"))


func _cannon() -> void:
	_plinth(32, Color("25354C"), Color("EF765E"))
	draw_rect(Rect2(-22, -58, 44, 42), Color("25354C"))
	draw_rect(Rect2(-18, -52, 36, 30), Color("6A3A36"))
	draw_rect(Rect2(8, -48, 36, 14), _role)
	draw_circle(Vector2(42, -41), 7.0, Color("F4E8D1"))
	draw_rect(Rect2(-9, -100, 18, 44), Color("25354C"))


func _frost() -> void:
	_plinth(24, Color("25354C"), Color("51BFB4"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -108), Vector2(-18, -8), Vector2(18, -8),
	]), Color("25354C"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -100), Vector2(-12, -12), Vector2(12, -12),
	]), Color("7ED4CE"))
	draw_line(Vector2(0, -96), Vector2(0, -16), Color("F4E8D1"), 3.0)


func _tesla() -> void:
	_plinth(22, Color("25354C"), Color("8879C4"))
	draw_rect(Rect2(-7, -96, 14, 82), Color("25354C"))
	draw_rect(Rect2(-5, -92, 7, 74), Color("5C4E86"))
	draw_line(Vector2(-26, -52), Vector2(26, -52), _role, 5.0)
	draw_line(Vector2(-20, -74), Vector2(20, -74), Color("C9B7FF"), 5.0)
	draw_circle(Vector2(-26, -52), 5.0, Color("F4E8D1"))
	draw_circle(Vector2(26, -52), 5.0, Color("F4E8D1"))


func _flame() -> void:
	_plinth(30, Color("25354C"), Color("E0703A"))
	draw_circle(Vector2(-8, -22), 18.0, Color("25354C"))
	draw_circle(Vector2(8, -40), 20.0, Color("8A4030"))
	draw_circle(Vector2(8, -40), 13.0, _role)
	draw_circle(Vector2(0, -78), 16.0, Color("25354C"))
	draw_circle(Vector2(0, -78), 10.0, Color("C45A32"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(12, -86), Vector2(44, -74), Vector2(12, -62),
	]), Color("F3C75E"))


func _plinth(half: float, body: Color, trim: Color) -> void:
	draw_rect(Rect2(-half, FOOT - 18, half * 2.0, 18), body)
	draw_rect(Rect2(-half + 4, FOOT - 14, half * 2.0 - 8, 6), trim)
	draw_rect(Rect2(-half + 4, FOOT - 6, half * 2.0 - 8, 4), Color("1A2636"))


func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _mount(kind: String) -> Vector3:
	# x = scale, y = sprite x, z = sprite y. The weapon sits on the shaft.
	match kind:
		"cannon":
			return Vector3(1.45, 8, -112)
		"frost":
			return Vector3(0.95, 0, -108)
		"tesla":
			return Vector3(0.85, 0, -112)
		"flamethrower":
			return Vector3(1.4, 6, -102)
		_:
			return Vector3(0.78, 10, -96)


func _role_color(kind: String) -> Color:
	match kind:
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


func _weapon_tint(kind: String) -> Color:
	if kind == "flamethrower":
		return Color("FFD0B0")
	if kind == "tesla":
		return Color("E4D8FF")
	return Color.WHITE
