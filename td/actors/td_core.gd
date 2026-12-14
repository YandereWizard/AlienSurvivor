class_name TdCore
extends Node2D
## Shared core. The saucer is a stand-in until a dedicated core sprite exists.
## Health is the host value replicated through TdSession.

var _session: TdSession
var _fill: Polygon2D
var _label_hp: float = -1.0


func setup(session: TdSession) -> void:
	_session = session
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://art/vfx/ufo_glow.png"):
		var glow := Sprite2D.new()
		glow.texture = load("res://art/vfx/ufo_glow.png")
		glow.scale = Vector2(0.7, 0.55)
		glow.modulate = Color(0.45, 0.9, 0.85, 0.55)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		glow.z_index = -2
		add_child(glow)
	if ResourceLoader.exists("res://art/vfx/ufo_ring.png"):
		var ring := Sprite2D.new()
		ring.texture = load("res://art/vfx/ufo_ring.png")
		ring.position = Vector2(0, 16)
		ring.scale = Vector2(0.85, 0.85)
		ring.modulate = Color("51BFB4")
		ring.z_index = -1
		add_child(ring)
	if ResourceLoader.exists("res://art/vfx/ufo_saucer.png"):
		var saucer := Sprite2D.new()
		saucer.texture = load("res://art/vfx/ufo_saucer.png")
		saucer.scale = Vector2(0.46, 0.46)
		saucer.position = Vector2(0, -6)
		add_child(saucer)
	var back := Polygon2D.new()
	back.polygon = PackedVector2Array([
		Vector2(-48, 36), Vector2(48, 36), Vector2(48, 48), Vector2(-48, 48),
	])
	back.color = Color("25354C")
	add_child(back)
	_fill = Polygon2D.new()
	_fill.color = Color("51BFB4")
	add_child(_fill)
	_paint_fill(1.0)
	queue_redraw()


func _process(_delta: float) -> void:
	if _session == null:
		return
	var ratio := 0.0 if _session.core_max_hp <= 0.0 else clampf(_session.core_hp / _session.core_max_hp, 0.0, 1.0)
	if not is_equal_approx(_label_hp, _session.core_hp):
		_label_hp = _session.core_hp
		_paint_fill(ratio)
		queue_redraw()


func _paint_fill(ratio: float) -> void:
	var right := lerpf(-46.0, 46.0, ratio)
	_fill.polygon = PackedVector2Array([
		Vector2(-46, 38), Vector2(right, 38), Vector2(right, 46), Vector2(-46, 46),
	])
	_fill.color = Color("51BFB4").lerp(Color("EF765E"), 1.0 - ratio)


func _draw() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(-22, -40), "CORE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("F3C75E"))
	if _session == null:
		return
	var text := "%d" % int(round(_session.core_hp))
	draw_string(ThemeDB.fallback_font, Vector2(-14, 64), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("F4E8D1"))
