extends Node
## Headless: short throw eases into a frozen Archimedean spiral. No snaps.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	_ok(errors, is_equal_approx(PinkDisc.ORBIT_RX, 180.0), "base rx 180")
	_ok(errors, is_equal_approx(PinkDisc.ORBIT_RATIO, 1.0), "circular spiral")
	_ok(errors, is_equal_approx(PinkDisc.ASPECT, 1.0), "circular sprite aspect")
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.god_mode = true
	Game.damage_numbers = false
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"disc": WeaponCatalog.blank_entry(&"disc"),
	}
	for i in 2:
		Game.apply_offer({"id": &"disc", "is_new": false, "path_id": &"a", "next": i + 1})
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(8)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.rebuild_arsenal()
	var origin := Vector2(40, 8)
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	_ok(errors, ars != null, "arsenal")
	PinkDisc.hide_live()
	if ars:
		ars._cd[&"disc"] = 999.0
		PinkDisc.launch(get_tree(), origin, 0.0, 9.0, {
			"life": 4.0,
			"radius": 180.0,
			"spin": 4.0,
			"loops": 2.2,
			"straight": 56.0,
			"speed": 240.0,
			"count": 2,
			"index": 0,
		})
		PinkDisc.launch(get_tree(), origin, 0.0, 9.0, {
			"life": 4.0,
			"radius": 180.0,
			"spin": 4.0,
			"loops": 2.2,
			"straight": 56.0,
			"speed": 240.0,
			"count": 2,
			"index": 1,
		})
	await _frames(12)
	var discs: Array = []
	for n in get_tree().get_nodes_in_group("pink_disc"):
		if n is PinkDisc and (n as PinkDisc).visible:
			discs.append(n)
	_ok(errors, discs.size() >= 2, "2+ live discs (got %d)" % discs.size())
	var max_step := 0.0
	for d in discs:
		var disc := d as PinkDisc
		_ok(errors, is_equal_approx(disc.rotation, 0.0), "Area2D rotation stays 0")
		_ok(errors, disc._trail != null and disc._trail.width >= 6.0, "tapered trail width")
		_ok(errors, disc._body != null and is_equal_approx(disc._body.scale.x, disc._body.scale.y), "no stretched scale")
		var traveled := disc.global_position.distance_to(origin)
		_ok(errors, traveled >= 18.0, "straight-out travel (%.1f)" % traveled)
		if disc._body and disc._body.texture:
			var sz := disc._body.texture.get_size()
			var asp := sz.x / maxf(sz.y, 1.0)
			_ok(errors, asp >= 0.85 and asp <= 1.2, "disc texture aspect %.2f" % asp)
	var prev_pos := (discs[0] as PinkDisc).global_position if discs.size() > 0 else origin
	for i in 40:
		await _frames(1)
		if discs.size() > 0 and is_instance_valid(discs[0]):
			var now := (discs[0] as PinkDisc).global_position
			max_step = maxf(max_step, now.distance_to(prev_pos))
			prev_pos = now
	discs.clear()
	for n in get_tree().get_nodes_in_group("pink_disc"):
		if n is PinkDisc and (n as PinkDisc).visible:
			discs.append(n)
	_ok(errors, discs.size() >= 1, "discs still live into the loop")
	_ok(errors, max_step < 10.0, "no teleport/snap (step/frame %.2f)" % max_step)
	var phases: Array[float] = []
	for d in discs:
		var disc := d as PinkDisc
		_ok(errors, disc._phase == 1, "entered widening-loop phase")
		_ok(errors, disc._radius >= 40.0, "loop radius grew (r=%.1f)" % disc._radius)
		_ok(errors, disc._turns >= 0.12, "completed part of a turn (%.2f)" % disc._turns)
		var around := disc.global_position.distance_to(disc._center)
		_ok(errors, around > 28.0, "not glued to center (d=%.1f)" % around)
		_ok(errors, absf(around - disc._radius) < 12.0, "Archimedean r matches (d=%.1f r=%.1f)" % [around, disc._radius])
		if Game.player:
			var pebble_d := disc.global_position.distance_to(Game.player.global_position)
			_ok(errors, pebble_d > 20.0, "not glued to Pebble (d=%.1f)" % pebble_d)
		phases.append(disc._loop_ang)
	if phases.size() >= 2:
		var sep := absf(angle_difference(phases[0], phases[1]))
		_ok(errors, sep > 0.8, "volley phase offset (%.2f rad)" % sep)
	PinkDisc.hide_live()
	var dummy := _Dummy.new()
	var elayer := get_tree().get_first_node_in_group("entity_layer")
	(elayer if elayer else game).add_child(dummy)
	dummy.global_position = Vector2(70, 0)
	var probe := PinkDisc.launch(get_tree(), Vector2.ZERO, 0.0, 9.0, {
		"life": 2.6,
		"radius": 140.0,
		"spin": 4.0,
		"loops": 2.2,
		"straight": 56.0,
		"speed": 240.0,
		"hit_cd": 0.14,
	})
	await _frames(100)
	_ok(errors, dummy.hits >= 2, "loop re-hits the same enemy (hits=%d)" % dummy.hits)
	_ok(errors, dummy.taken >= 18.0, "noticeable contact damage (%.1f)" % dummy.taken)
	_ok(errors, probe != null and probe._hits >= 2, "disc recorded multiple strikes")
	dummy.queue_free()
	var src := FileAccess.get_file_as_string("res://scripts/combat/pink_disc.gd")
	_ok(errors, src.find("rotation += delta") < 0, "no whole-node spin")
	_ok(errors, src.find("_eval") >= 0 and src.find("_bezier") >= 0, "smooth throw-to-spiral eval")
	if errors.is_empty():
		print("DISC_ORBIT PASS")
		get_tree().quit(0)
	else:
		print("DISC_ORBIT FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if not cond:
		errors.append(msg)
	else:
		print("  ok  ", msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame


class _Dummy extends CharacterBody2D:
	var hp: float = 10000.0
	var taken: float = 0.0
	var hits: int = 0

	func _ready() -> void:
		add_to_group("enemies")
		collision_layer = 2
		collision_mask = 0
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		var sh := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 20.0
		sh.shape = circ
		add_child(sh)

	func is_targetable() -> bool:
		return true

	func take_hit(amount: float, _from: Vector2, _chained: bool = false, _effect: StringName = &"", _status: Dictionary = {}) -> void:
		hits += 1
		taken += amount
		hp -= amount
