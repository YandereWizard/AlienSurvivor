class_name CornField
extends Node2D
## Tall corn rows. Walk-through, y-sorted, fades near Pebble, rustles on pass.

const STALK := [
	"res://art/world/corn_stalk_0.png",
	"res://art/world/corn_stalk_1.png",
	"res://art/world/corn_stalk_2.png",
]

var rect: Rect2
var _stalks: Array[Sprite2D] = []
var _rustle_cd: float = 0.0


func setup(p_rect: Rect2, rng: RandomNumberGenerator) -> void:
	rect = p_rect
	position = Vector2.ZERO
	z_index = 0
	y_sort_enabled = true
	add_to_group("corn")
	var cols := int(rect.size.x / 22.0)
	var rows := int(rect.size.y / 18.0)
	for r in rows:
		for c in cols:
			if rng.randf() < 0.12:
				continue
			var s := Sprite2D.new()
			var path: String = STALK[rng.randi_range(0, STALK.size() - 1)]
			if ResourceLoader.exists(path):
				s.texture = load(path) as Texture2D
			s.centered = true
			s.position = rect.position + Vector2(c * 22.0 + rng.randf_range(-3, 3), r * 18.0 + rng.randf_range(-2, 2))
			s.offset = Vector2(0, -18)
			s.z_index = 0
			add_child(s)
			_stalks.append(s)


func contains_point(p: Vector2) -> bool:
	return rect.has_point(p)


func random_point(rng: RandomNumberGenerator) -> Vector2:
	return Vector2(
		rng.randf_range(rect.position.x + 16.0, rect.end.x - 16.0),
		rng.randf_range(rect.position.y + 16.0, rect.end.y - 16.0),
	)


func _process(delta: float) -> void:
	_rustle_cd = maxf(_rustle_cd - delta, 0.0)
	var player := Game.player
	var ppos := player.global_position if player else Vector2.INF
	var in_corn := rect.has_point(ppos)
	if player and player.has_method("set_in_corn"):
		# Corn fields vote; farm map ORs them each frame via group.
		pass
	var movers: Array = []
	if player:
		movers.append(ppos)
	for n in get_tree().get_nodes_in_group("enemies"):
		if n and is_instance_valid(n):
			movers.append(n.global_position)
	var rustled := false
	for s in _stalks:
		if s == null or not is_instance_valid(s):
			continue
		var d: float = s.position.distance_squared_to(ppos)
		if in_corn and d < 48.0 * 48.0:
			s.modulate.a = 0.32
		else:
			s.modulate.a = move_toward(s.modulate.a, 1.0, delta * 2.5)
		for m in movers:
			if s.position.distance_squared_to(m) < 26.0 * 26.0:
				s.rotation = sin(Time.get_ticks_msec() * 0.012 + s.position.x) * 0.18
				rustled = true
			else:
				s.rotation = move_toward(s.rotation, 0.0, delta * 3.0)
	if rustled and _rustle_cd <= 0.0 and in_corn:
		_rustle_cd = 0.35
		AudioMgr.play(&"corn_rustle", 0.12, -14.0)
