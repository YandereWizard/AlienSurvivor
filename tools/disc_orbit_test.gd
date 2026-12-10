extends Node
## Headless: pink disc is a flat ellipse on a 180×0.82 orbit, Area2D unrotated.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	_ok(errors, is_equal_approx(PinkDisc.ORBIT_RX, 180.0), "base rx 180")
	_ok(errors, is_equal_approx(PinkDisc.ORBIT_RATIO, 0.82), "orbit ratio 0.82")
	_ok(errors, PinkDisc.ASPECT >= 2.2 and PinkDisc.ASPECT <= 2.6, "sprite aspect 2.2–2.6")
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.god_mode = true
	Game.damage_numbers = false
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
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	_ok(errors, ars != null, "arsenal")
	if ars:
		ars._fire_discs(WeaponCatalog.resolve(&"disc"), Game.player.global_position, ars._emitters.get(&"disc"))
	await _frames(50)
	var discs: Array = []
	for n in get_tree().get_nodes_in_group("pink_disc"):
		if n is PinkDisc and (n as PinkDisc).visible:
			discs.append(n)
	_ok(errors, discs.size() >= 2, "2+ live discs (got %d)" % discs.size())
	var origin := Game.player.global_position if Game.player else Vector2.ZERO
	for d in discs:
		var disc := d as PinkDisc
		_ok(errors, is_equal_approx(disc.rotation, 0.0), "Area2D rotation stays 0")
		_ok(errors, disc._trail != null and disc._trail.width >= 8.0, "ribbon trail width")
		var off: Vector2 = disc.global_position - origin
		var rx := disc._radius
		var ry := rx * PinkDisc.ORBIT_RATIO
		_ok(errors, rx >= 150.0, "grown toward 180 (rx=%.1f)" % rx)
		var u := off.x / maxf(rx, 1.0)
		var v := off.y / maxf(ry, 1.0)
		var e := absf(u * u + v * v - 1.0)
		_ok(errors, e < 0.25, "on ellipse (err=%.3f)" % e)
		if disc._body and disc._body.texture:
			var sz := disc._body.texture.get_size()
			var asp := sz.x / maxf(sz.y, 1.0)
			_ok(errors, asp >= 2.0 and asp <= 2.8, "disc texture aspect %.2f" % asp)
	var src := FileAccess.get_file_as_string("res://scripts/combat/pink_disc.gd")
	_ok(errors, src.find("rotation += delta") < 0, "no whole-node spin")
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


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
