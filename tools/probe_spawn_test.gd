extends Node
## Headless: Probe drones orbit upright, and regular spawns stay off-camera.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.god_mode = true
	Game.damage_numbers = false
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"probe": WeaponCatalog.blank_entry(&"probe"),
	}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(8)
	if Game.player and Game.player.has_method("rebuild_arsenal"):
		Game.player.rebuild_arsenal()
	_orbit_check(errors)
	await _orbit_sim(errors)
	await _spawn_check(errors, game)
	if errors.is_empty():
		print("PROBE_SPAWN PASS")
		get_tree().quit(0)
	else:
		print("PROBE_SPAWN FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _orbit_check(errors: PackedStringArray) -> void:
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	_ok(errors, ars != null and not ars._probe_drones.is_empty(), "probe drone exists")
	if ars == null or ars._probe_drones.is_empty():
		return
	_ok(errors, is_equal_approx(ars.ORBIT_R, 120.0), "base orbit radius 120")
	_ok(errors, is_equal_approx(WeaponCatalog.resolve(&"probe").orbit_speed, 1.4), "orbit spin 1.4 rad/s")
	_ok(errors, ars._probe_drones[0].top_level, "drone is top_level (not player-facing child)")


func _orbit_sim(errors: PackedStringArray) -> void:
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	if ars == null or ars._probe_drones.is_empty():
		_ok(errors, false, "no drone to sample")
		return
	var drone: Sprite2D = ars._probe_drones[0]
	var origin: Vector2 = Game.weapon_origin(&"probe")
	var rad := ars.orbit_radius()
	var first := drone.global_position - origin
	var ang0 := first.angle()
	var unwrapped := 0.0
	var prev := ang0
	var max_rot := 0.0
	var dist_err := 0.0
	var n := 0
	var flipped_v := false
	for i in 120:
		await get_tree().physics_frame
		if not is_instance_valid(drone):
			break
		var off: Vector2 = drone.global_position - Game.weapon_origin(&"probe")
		var ang := off.angle()
		var step := wrapf(ang - prev, -PI, PI)
		unwrapped += step
		prev = ang
		max_rot = maxf(max_rot, absf(drone.global_rotation))
		dist_err = maxf(dist_err, absf(off.length() - rad))
		n += 1
		if drone.flip_v:
			flipped_v = true
	var deg := absf(unwrapped) * 180.0 / PI
	_ok(errors, not flipped_v, "drone never flip_v")
	_ok(errors, deg > 150.0, "orbit angle over 2s >150° (got %.1f)" % deg)
	_ok(errors, dist_err <= 8.0, "distance ≈ radius %s ±8 (max err %.1f)" % [str(rad), dist_err])
	_ok(errors, max_rot <= 0.3, "global_rotation within ±0.3 rad (got %.3f)" % max_rot)
	print("  ok  orbit 2s deg=%.1f r=%.1f dist_err=%.2f rot=%.3f samples=%d" % [deg, rad, dist_err, max_rot, n])


func _spawn_check(errors: PackedStringArray, game: Node) -> void:
	var spawner := game.get_node_or_null("WaveSpawner") as WaveSpawner
	_ok(errors, spawner != null, "wave spawner present")
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam == null:
		cam = get_viewport().get_camera_2d()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var zooms: Array[float] = [0.85, 1.35, 2.2]
	var hits := 0
	var samples := 0
	for z in zooms:
		if cam:
			cam.zoom = Vector2(z, z)
		await get_tree().process_frame
		await get_tree().physics_frame
		var view := WaveSpawner.camera_view_rect(get_tree(), 0.0)
		var padded := view.grow(WaveSpawner.VIEW_MARGIN)
		for i in 80:
			var p := WaveSpawner.pick_offscreen(get_tree(), rng)
			samples += 1
			if padded.has_point(p):
				hits += 1
		if spawner:
			for i in 8:
				var n := spawner.spawn_one()
				if n and is_instance_valid(n):
					samples += 1
					if padded.has_point(n.global_position):
						hits += 1
					n.queue_free()
	_ok(errors, hits == 0, "0/%d regular spawns inside camera view (+margin)" % samples)
	print("  ok  offscreen samples=%d on_screen=%d margin=%s band=%s" % [
		samples, hits, str(WaveSpawner.VIEW_MARGIN), str(WaveSpawner.SPAWN_BAND)
	])


func _ok(errors: PackedStringArray, cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		print("  FAIL  ", label)
		errors.append(label)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
