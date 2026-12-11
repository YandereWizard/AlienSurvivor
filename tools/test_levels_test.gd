extends Node
## Headless: each TEST level loads, spawns only its mix, and reaches its boss.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	await _check_level(errors, &"test_farmers", &"farmer", &"betsy")
	await _check_level(errors, &"test_chickens", &"chick", &"chicken")
	await _check_level(errors, &"test_orbs", &"bubble", &"betsy")
	if errors.is_empty():
		print("TEST_LEVELS PASS")
		get_tree().quit(0)
	else:
		print("TEST_LEVELS FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _check_level(errors: PackedStringArray, id: StringName, kind: StringName, boss_id: StringName) -> void:
	var lv := LevelCatalog.get_data(id)
	_ok(errors, lv != null and lv.test_level, "%s loads as test_level" % id)
	if lv == null:
		return
	if id == &"test_orbs":
		for juice_id in [&"juice_strawberry", &"juice_blueberry", &"juice_lime", &"juice_lemon", &"juice_grape"]:
			_ok(errors, lv.mix_ids.has(juice_id), "test_orbs mix has %s" % juice_id)
		_ok(errors, lv.mix_ids.size() == 5, "test_orbs is the five juice tiers")
		_ok(errors, lv.display_name == "Test Fruit", "test_orbs display name is Test Fruit")
	_ok(errors, lv.arena_size >= 11000.0, "%s huge farm map" % id)
	_ok(errors, lv.duration >= 240.0 and lv.duration <= 330.0, "%s 4–5 min" % id)
	_ok(errors, Meta.is_level_open(id), "%s always unlocked" % id)
	Meta.unlock_all()
	Game.selected_level_id = id
	Game.current_level = lv
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.god_mode = true
	Game.damage_numbers = false
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Tuning.data.arena_size = lv.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(6)
	var sp := _spawner()
	_ok(errors, sp != null, "%s has WaveSpawner" % id)
	if sp:
		sp._alive = 0
		sp._farmer_alive = 0
		sp._chick_alive = 0
		var bad := 0
		var got := 0
		var samples := [8.0, 70.0, 140.0, lv.duration * 0.6]
		for t in samples:
			sp._elapsed = t
			for i in 8:
				var n := sp.spawn_one()
				if n == null:
					continue
				got += 1
				var k := _kind(n)
				if k != kind:
					bad += 1
		_ok(errors, got >= 12, "%s spawned %d regulars" % [id, got])
		_ok(errors, bad == 0, "%s mix only %s (%d mismatches)" % [id, kind, bad])
		sp._elapsed = lv.duration
		sp._final_spawned = false
		sp._mid_live = false
		sp._boss_out = false
		var boss := sp.spawn_boss()
		_ok(errors, boss != null, "%s forced boss spawned" % id)
		if boss_id == &"betsy":
			_ok(errors, boss is TractorBoss, "%s boss is Ol' Betsy" % id)
		else:
			_ok(errors, boss is ChickenBoss, "%s boss is Big Cluck" % id)
	game.queue_free()
	await _frames(2)
	print("  ok  %s mix=%s boss=%s" % [id, kind, boss_id])


func _kind(n: Node) -> StringName:
	if n is Farmer:
		return &"farmer"
	if n is Chick:
		return &"chick"
	if n is JuiceBubble:
		return &"bubble"
	if n is TractorBoss:
		return &"betsy"
	if n is ChickenBoss:
		return &"chicken"
	return &"other"


func _spawner() -> WaveSpawner:
	var nodes := get_tree().get_nodes_in_group("wave_spawner")
	if nodes.is_empty():
		return null
	return nodes[0] as WaveSpawner


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if not cond:
		errors.append(msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
