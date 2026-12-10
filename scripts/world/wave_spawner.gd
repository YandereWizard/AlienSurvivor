class_name WaveSpawner
extends Node
## Spawns pitchfork farmers from just off-screen, ramping over a few minutes.

var farmer_scene: PackedScene
var farmer_data: EnemyData
var entity_layer: Node2D
var _pool: Array[Farmer] = []
var _alive: int = 0
var _timer: float = 0.2
var _elapsed: float = 0.0
var _started: bool = false


func _ready() -> void:
	add_to_group("wave_spawner")


func begin(p_layer: Node2D) -> void:
	add_to_group("wave_spawner")
	entity_layer = p_layer
	farmer_scene = load("res://scenes/entities/farmer.tscn") as PackedScene
	farmer_data = load("res://data/enemies/farmer.tres") as EnemyData
	_started = true
	_elapsed = 0.0
	_timer = 0.15
	# Opening wave so the first kill isn't a wait.
	call_deferred("spawn_wave", Tuning.data.wave_start_count)


func _process(delta: float) -> void:
	if not _started or Game.is_dead:
		return
	if get_tree().paused:
		return
	_elapsed += delta
	_timer -= delta
	if _timer <= 0.0:
		_timer = _interval()
		var room := Tuning.data.max_alive - _alive
		if room > 0:
			var n := mini(room, _wave_size())
			spawn_wave(n)


func _interval() -> float:
	var t := Tuning.data
	var u := clampf(_elapsed / maxf(t.wave_ramp_seconds, 1.0), 0.0, 1.0)
	u = u * u
	return lerpf(t.wave_interval_start, t.wave_interval_min, u)


func _wave_size() -> int:
	var u := clampf(_elapsed / maxf(Tuning.data.wave_ramp_seconds, 1.0), 0.0, 1.0)
	return int(round(lerp(2.0, 10.0, u * u)))


func spawn_wave(count: int) -> void:
	for i in count:
		spawn_one()


func spawn_one() -> Farmer:
	if _alive >= Tuning.data.max_alive:
		return null
	var f: Farmer
	if _pool.is_empty():
		f = farmer_scene.instantiate() as Farmer
		f.configure(farmer_data, _on_farmer_rest)
		entity_layer.add_child(f)
	else:
		f = _pool.pop_back()
		if f.get_parent() != entity_layer:
			entity_layer.add_child(f)
		f.reset_farmer()
	f.global_position = _offscreen_point()
	f.visible = true
	f.set_physics_process(true)
	_alive += 1
	return f


func _offscreen_point() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	var center := Game.player.global_position if Game.player else Vector2.ZERO
	if cam:
		center = cam.global_position
	var vis := get_viewport().get_visible_rect().size / (cam.zoom if cam else Vector2.ONE)
	var margin := Tuning.data.spawn_margin
	var half := vis * 0.5 + Vector2(margin, margin)
	var side := randi() % 4
	var p := center
	match side:
		0:
			p = Vector2(center.x - half.x, center.y + randf_range(-half.y, half.y))
		1:
			p = Vector2(center.x + half.x, center.y + randf_range(-half.y, half.y))
		2:
			p = Vector2(center.x + randf_range(-half.x, half.x), center.y - half.y)
		_:
			p = Vector2(center.x + randf_range(-half.x, half.x), center.y + half.y)
	var arena_half := Tuning.data.arena_size * 0.5 - 8.0
	p.x = clampf(p.x, -arena_half, arena_half)
	p.y = clampf(p.y, -arena_half, arena_half)
	return p


func _on_farmer_rest(f: Farmer) -> void:
	_alive = maxi(_alive - 1, 0)
	if f.get_parent():
		f.get_parent().remove_child(f)
	_pool.append(f)


func alive_count() -> int:
	return _alive
