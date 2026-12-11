class_name UfoSpawner
extends Node2D
## Rare landed UFO. One at a time, never during the boss.

var _cd: float = 48.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("ufo_spawner")
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_cd = _rng.randf_range(40.0, 70.0)


func _process(delta: float) -> void:
	if not Game.is_run_active or Game.is_dead or Game.run_cleared:
		return
	if get_tree().paused or Game.ufo_active:
		return
	if _boss_up():
		return
	_cd -= delta
	if _cd > 0.0:
		return
	_cd = _rng.randf_range(Tuning.data.ufo_interval_min, Tuning.data.ufo_interval_max)
	_try_spawn()


func _boss_up() -> bool:
	if Game.boss_arena and is_instance_valid(Game.boss_arena):
		if Game.boss_arena.has_method("is_up") and Game.boss_arena.is_up():
			return true
	for n in get_tree().get_nodes_in_group("boss"):
		if n and is_instance_valid(n):
			return true
	return false


func _try_spawn() -> void:
	if not get_tree().get_nodes_in_group("ufo_pad").is_empty():
		return
	if _boss_up() or Game.ufo_active:
		return
	var player := Game.player
	if player == null:
		return
	var half := Tuning.data.arena_size * 0.42
	var dir := Vector2.RIGHT.rotated(_rng.randf() * TAU)
	var dist := _rng.randf_range(380.0, 980.0)
	var p: Vector2 = player.global_position + dir * dist
	p.x = clampf(p.x, -half, half)
	p.y = clampf(p.y, -half, half)
	UfoPad.spawn(get_tree(), p)


func spawn_near_player() -> UfoPad:
	var player := Game.player
	var at := Vector2(80, 40)
	if player:
		at = player.global_position + Vector2(70, 20)
	return UfoPad.spawn(get_tree(), at)
