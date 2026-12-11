extends Node
## Bench Pink Disc / Zapper / Probe Drone DPS at 1/3/6 picks vs a dummy.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	Meta.reset_all()
	Game.god_mode = true
	Game.damage_numbers = false
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	var world := Node2D.new()
	add_child(world)
	Vfx.bind_world(world)
	var entities := Node2D.new()
	entities.add_to_group("entity_layer")
	world.add_child(entities)
	var projectiles := Node2D.new()
	projectiles.add_to_group("projectile_layer")
	world.add_child(projectiles)
	var pebble := (load("res://scenes/entities/pebble9.tscn") as PackedScene).instantiate() as Pebble9
	entities.add_child(pebble)
	pebble.global_position = Vector2.ZERO
	Game.player = pebble
	print("DISC_DPS START")
	for picks in [1, 3, 6]:
		for id in [&"disc", &"zapper", &"probe"]:
			var dps := await _bench(entities, pebble, id, picks, 4.0)
			print("DPS %s picks=%d  %.2f" % [String(id), picks, dps])
	print("DISC_DPS DONE")
	get_tree().quit(0)


func _bench(entities: Node2D, pebble: Pebble9, id: StringName, picks: int, seconds: float) -> float:
	PinkDisc.hide_live()
	# Bench as an extra (companion slot): fake a different main so extra_mult applies, not the main curve.
	Game.run_main = &"zapper" if id != &"zapper" else &"disc"
	var entry := WeaponCatalog.blank_entry(id)
	var paths := {"a": 0, "b": 0, "c": 0}
	# Spend picks on the damage-leaning path first (C for disc, B for zapper/probe), overflow into A.
	var dmg_path := "c" if id == &"disc" else "b"
	var left := picks
	var put := mini(left, 5)
	paths[dmg_path] = put
	left -= put
	if left > 0:
		paths["a"] = mini(left, 5)
	entry["paths"] = paths
	entry["picks"] = picks
	Game.run_loadout = {id: entry}
	WeaponCatalog.clear_cache()
	pebble.rebuild_arsenal()
	if pebble.zapper and not Game.owns_weapon(&"zapper"):
		pebble.zapper.set_process(false)
		pebble.zapper.visible = false
	var dummy := _Dummy.new()
	entities.add_child(dummy)
	dummy.global_position = Vector2(72, 8)
	await get_tree().physics_frame
	var t := 0.0
	while t < seconds:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	var dps := dummy.taken / maxf(seconds, 0.001)
	dummy.queue_free()
	await get_tree().physics_frame
	return dps


class _Dummy extends CharacterBody2D:
	var hp: float = 100000.0
	var max_hp: float = 100000.0
	var taken: float = 0.0

	func _ready() -> void:
		add_to_group("enemies")
		collision_layer = 2
		collision_mask = 0
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		var sh := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 22.0
		sh.shape = circ
		add_child(sh)

	func is_targetable() -> bool:
		return true

	func is_elite() -> bool:
		return false

	func take_hit(amount: float, _from: Vector2, _chained: bool = false, _effect: StringName = &"", _status: Dictionary = {}) -> void:
		taken += amount
		hp -= amount
