extends Node
## Headless: pink disc flies straight out, then widening loops. Area2D unrotated.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	_ok(errors, is_equal_approx(PinkDisc.ORBIT_RX, 180.0), "base rx 180")
	_ok(errors, is_equal_approx(PinkDisc.ORBIT_RATIO, 0.94), "orbit ratio 0.94")
	_ok(errors, PinkDisc.ASPECT >= 2.2 and PinkDisc.ASPECT <= 2.6, "sprite aspect 2.2–2.6")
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
	var launch_ang := 0.0
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	_ok(errors, ars != null, "arsenal")
	PinkDisc.hide_live()
	if ars:
		ars._cd[&"disc"] = 999.0
		PinkDisc.launch(get_tree(), origin, launch_ang, 12.0, {
			"life": 4.0,
			"radius": 180.0,
			"spin": 4.4,
			"loops": 2.2,
			"straight": 52.0,
			"speed": 240.0,
		})
		PinkDisc.launch(get_tree(), origin, 0.22, 12.0, {
			"life": 4.0,
			"radius": 180.0,
			"spin": 4.4,
			"loops": 2.2,
			"straight": 52.0,
			"speed": 240.0,
		})
	await _frames(12)
	var discs: Array = []
	for n in get_tree().get_nodes_in_group("pink_disc"):
		if n is PinkDisc and (n as PinkDisc).visible:
			discs.append(n)
	_ok(errors, discs.size() >= 2, "2+ live discs (got %d)" % discs.size())
	for d in discs:
		var disc := d as PinkDisc
		_ok(errors, is_equal_approx(disc.rotation, 0.0), "Area2D rotation stays 0")
		_ok(errors, disc._trail != null and disc._trail.width >= 8.0, "ribbon trail width")
		var traveled := disc.global_position.distance_to(origin)
		_ok(errors, traveled >= 24.0, "straight-out travel (%.1f)" % traveled)
		_ok(errors, disc._phase == 0 or traveled >= 40.0, "still throwing or already looping")
		if disc._body and disc._body.texture:
			var sz := disc._body.texture.get_size()
			var asp := sz.x / maxf(sz.y, 1.0)
			_ok(errors, asp >= 2.0 and asp <= 2.8, "disc texture aspect %.2f" % asp)
	await _frames(40)
	discs.clear()
	for n in get_tree().get_nodes_in_group("pink_disc"):
		if n is PinkDisc and (n as PinkDisc).visible:
			discs.append(n)
	_ok(errors, discs.size() >= 1, "discs still live into the loop")
	for d in discs:
		var disc := d as PinkDisc
		_ok(errors, disc._phase == 1, "entered widening-loop phase")
		_ok(errors, disc._radius >= 28.0, "loop radius grew (r=%.1f)" % disc._radius)
		_ok(errors, disc._turns >= 0.15, "completed part of a turn (%.2f)" % disc._turns)
		var home := Game.player.global_position if Game.player else Vector2.ZERO
		var around_player := disc.global_position.distance_to(home)
		_ok(errors, around_player > 28.0, "not glued to Pebble (d=%.1f)" % around_player)
		_ok(errors, absf(around_player - disc._radius) < 48.0, "loop is centered on Pebble (d=%.1f r=%.1f)" % [around_player, disc._radius])
	PinkDisc.hide_live()
	var dummy := _Dummy.new()
	var elayer := get_tree().get_first_node_in_group("entity_layer")
	(elayer if elayer else game).add_child(dummy)
	dummy.global_position = Vector2(70, 0)
	var probe := PinkDisc.launch(get_tree(), Vector2.ZERO, 0.0, 12.0, {
		"life": 2.4,
		"radius": 140.0,
		"spin": 4.4,
		"loops": 2.2,
		"straight": 52.0,
		"speed": 240.0,
		"hit_cd": 0.14,
	})
	await _frames(90)
	_ok(errors, dummy.hits >= 2, "loop re-hits the same enemy (hits=%d)" % dummy.hits)
	_ok(errors, dummy.taken >= 18.0, "noticeable contact damage (%.1f)" % dummy.taken)
	_ok(errors, probe != null and probe._hits >= 2, "disc recorded multiple strikes")
	dummy.queue_free()
	var src := FileAccess.get_file_as_string("res://scripts/combat/pink_disc.gd")
	_ok(errors, src.find("rotation += delta") < 0, "no whole-node spin")
	_ok(errors, src.find("_phase") >= 0 and src.find("_hit_cd") >= 0, "straight-then-loop + hit cooldown")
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
