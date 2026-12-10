class_name CornField
extends Node2D
## Tall corn rows. Walk-through, y-sorted, fades near Pebble. Smooth sway.

const STALK := [
	"res://art/world/corn_stalk_0.png",
	"res://art/world/corn_stalk_1.png",
	"res://art/world/corn_stalk_2.png",
]

var rect: Rect2
var _stalks: Array[Sprite2D] = []
var _phases: PackedFloat32Array = PackedFloat32Array()
var _rustle_cd: float = 0.0
var _t: float = 0.0


func setup(p_rect: Rect2, rng: RandomNumberGenerator) -> void:
	rect = p_rect
	position = Vector2.ZERO
	z_index = 0
	y_sort_enabled = true
	add_to_group("corn")
	var cols := mini(int(rect.size.x / 32.0), 28)
	var rows := mini(int(rect.size.y / 26.0), 22)
	for r in rows:
		for c in cols:
			if rng.randf() < 0.18:
				continue
			var s := Sprite2D.new()
			var path: String = STALK[rng.randi_range(0, STALK.size() - 1)]
			if ResourceLoader.exists(path):
				s.texture = load(path) as Texture2D
			s.centered = true
			s.position = rect.position + Vector2(c * 32.0 + rng.randf_range(-4, 4), r * 26.0 + rng.randf_range(-3, 3))
			s.offset = Vector2(0, -18)
			add_child(s)
			_stalks.append(s)
			_phases.append(rng.randf() * TAU)


func contains_point(p: Vector2) -> bool:
	return rect.has_point(p)


func random_point(rng: RandomNumberGenerator) -> Vector2:
	return Vector2(
		rng.randf_range(rect.position.x + 16.0, rect.end.x - 16.0),
		rng.randf_range(rect.position.y + 16.0, rect.end.y - 16.0),
	)


func _process(delta: float) -> void:
	var player := Game.player
	if player == null:
		return
	var cam := get_viewport().get_camera_2d()
	var cpos := cam.global_position if cam else player.global_position
	var zoom := cam.zoom.x if cam else 1.35
	var cull := 1500.0 / maxf(zoom, 0.12)
	if rect.get_center().distance_squared_to(cpos) > cull * cull:
		if visible:
			visible = false
		return
	if not visible:
		visible = true
	_t += delta
	var ppos := player.global_position
	var near := rect.grow(120.0).has_point(ppos)
	_rustle_cd = maxf(_rustle_cd - delta, 0.0)
	var in_corn := rect.has_point(ppos)
	var rustled := false
	for i in _stalks.size():
		var s := _stalks[i]
		if s == null:
			continue
		var phase := _phases[i]
		var idle := sin(_t * 1.6 + phase) * 0.035
		if not near:
			s.rotation = idle
			continue
		var d: float = s.position.distance_squared_to(ppos)
		var target_a := 0.38 if (in_corn and d < 52.0 * 52.0) else 1.0
		s.modulate.a = lerpf(s.modulate.a, target_a, clampf(delta * 5.0, 0.0, 1.0))
		var extra := 0.0
		if d < 36.0 * 36.0:
			extra = sin(_t * 9.0 + phase) * 0.16
			rustled = true
		s.rotation = idle + extra
	if rustled and _rustle_cd <= 0.0 and in_corn:
		_rustle_cd = 0.4
		AudioMgr.play(&"corn_rustle", 0.12, -14.0)
