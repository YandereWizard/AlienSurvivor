extends Node
## Walks a real seeded wave and the boss wave, then saves three frames.
## Enemies are only where the host sim put them on the lane.


func _ready() -> void:
	print("SHOT_READY")
	var cap := Timer.new()
	cap.one_shot = true
	cap.wait_time = 55.0
	cap.timeout.connect(func() -> void:
		print("SHOT_TIMEOUT")
		get_tree().quit(1)
	)
	add_child(cap)
	cap.start()
	call_deferred("_go")


func _go() -> void:
	print("SHOT_GO")
	TdNet.apply_map("farm_test")
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(24771, 2) != OK:
		push_error("shot server failed")
		get_tree().quit(1)
		return
	var api := SceneMultiplayer.new()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, get_path())
	var match := (load("res://td/scenes/match.tscn") as PackedScene).instantiate()
	add_child(match)
	var session := match.get_node("Session") as TdSession
	if not await _until(func() -> bool:
		return session.spawned
	, 4.0):
		push_error("shot match did not spawn")
		get_tree().quit(1)
		return
	session.gold = 9000
	session._accept_build(TdCatalog.tower_index(&"cannon"), Vector2(170, 500))
	session._accept_build(TdCatalog.tower_index(&"frost"), Vector2(600, 560))
	session._accept_build(TdCatalog.tower_index(&"tesla"), Vector2(1000, 160))
	var book := TdCatalog.wave_for(session.layout)
	session.clear_field()
	session.wave_index = 9
	_spawn_showcase(session)
	print("SHOT elite showcase")
	if not await _until(func() -> bool:
		_hold_fire(session)
		return _elites_ready(session)
	, 18.0):
		push_error("elites did not reach the lane")
		_report_lane(session, "elites-fail")
		get_tree().quit(1)
		return
	for id in session.enemies.keys():
		var st: Dictionary = session.enemies[id]
		if st["def_id"] == &"elite_burst":
			st["burst_until"] = session.match_time + 8.0
	_freeze(session)
	_report_lane(session, "elites")
	_report_crowns(session, "elites")
	await _frames(10)
	await _shot("/opt/cursor/artifacts/td_elites_wave.png")
	session.clear_field()
	session.wave_index = book.boss_wave
	session._arm_wave()
	print("SHOT boss wave %d" % (session.wave_index + 1))
	if not await _until(func() -> bool:
		_hold_fire(session)
		session.core_hp = session.core_max_hp
		return _boss_ready(session)
	, 22.0):
		push_error("boss did not clear the HUD")
		_report_crowns(session, "boss-fail")
		get_tree().quit(1)
		return
	_freeze(session)
	_report_lane(session, "boss")
	_report_crowns(session, "boss")
	await _frames(6)
	await _shot("/opt/cursor/artifacts/td_boss_fight.png")
	if not await _until(func() -> bool:
		_hold_fire(session)
		_freeze(session)
		session.core_hp = session.core_max_hp
		return session.lock_left > 1.0
	, 4.0):
		push_error("tower lock did not start")
		get_tree().quit(1)
		return
	await _frames(4)
	await _shot("/opt/cursor/artifacts/td_towers_locked.png")
	print("TD_ELITE_SHOTS DONE wave=%d lock=%.2f" % [session.wave_index + 1, session.lock_left])
	get_tree().quit(0)


func _spawn_showcase(session: TdSession) -> void:
	# One of each type on the real curves. Same-lane pairs stay far enough
	# apart that a faster one does not catch a slower one.
	session.spawn_enemy(&"elite_shield", 0, 0.34, -1.0)
	session.spawn_enemy(&"elite_burst", 1, 0.06, -1.0)
	session.spawn_enemy(&"elite_aura", 2, 0.10, -1.0)
	session.spawn_enemy(&"elite_split", 2, 0.42, -1.0)


func _elites_ready(session: TdSession) -> bool:
	var need := {"elite_shield": false, "elite_burst": false, "elite_aura": false, "elite_split": false}
	var floor_y := session.hud_floor_y()
	for id in session.enemies.keys():
		var st: Dictionary = session.enemies[id]
		var key := String(st["def_id"])
		if not need.has(key):
			continue
		var data := TdCatalog.enemy(st["def_id"])
		var at := session.enemy_world_pos(int(id))
		var top := TdEnemyView.crown_world_y(data, at.y)
		var p := float(st["progress"])
		if top < floor_y + 10.0 or p < 0.16 or p > 0.74:
			return false
		need[key] = true
	for key in need.keys():
		if not bool(need[key]):
			return false
	return true


func _boss_ready(session: TdSession) -> bool:
	var id := _boss_id(session)
	if id < 0 or session.telegraph_left < 0.45:
		return false
	var st: Dictionary = session.enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	var top := TdEnemyView.crown_world_y(data, session.enemy_world_pos(id).y)
	return top >= session.hud_floor_y() + 20.0


func _boss_id(session: TdSession) -> int:
	for id in session.enemies.keys():
		var data := TdCatalog.enemy(session.enemies[id]["def_id"])
		if data and data.ability == &"boss":
			return int(id)
	return -1


func _hold_fire(session: TdSession) -> void:
	for tid in session.towers.keys():
		session.towers[tid]["cd"] = 40.0
	for pid in session.players.keys():
		session.players[pid]["shot_cd"] = 40.0


func _freeze(session: TdSession) -> void:
	for id in session.enemies.keys():
		session.enemies[id]["speed"] = 0.0


func _report_crowns(session: TdSession, tag: String) -> void:
	var floor_y := session.hud_floor_y()
	for id in session.enemies.keys():
		var st: Dictionary = session.enemies[id]
		var data := TdCatalog.enemy(st["def_id"])
		if data == null or not data.elite:
			continue
		var at := session.enemy_world_pos(int(id))
		var top := TdEnemyView.crown_world_y(data, at.y)
		print("SHOT crown %s %s rise=%.1f top=%.1f floor=%.1f gap=%.1f p=%.2f" % [
			tag, String(st["def_id"]), TdEnemyView.sprite_rise(data), top, floor_y, top - floor_y, float(st["progress"]),
		])


func _report_lane(session: TdSession, tag: String) -> void:
	var worst := 0.0
	var worst_id := ""
	for id in session.enemies.keys():
		var st: Dictionary = session.enemies[id]
		var at := session.enemy_world_pos(int(id))
		var on := session.sample(int(st["path"]), float(st["progress"]))
		var dist := at.distance_to(on)
		if dist > worst:
			worst = dist
			worst_id = "%s p=%.2f" % [String(st["def_id"]), float(st["progress"])]
	print("SHOT lane %s worst %.1f (%s) foes=%d" % [tag, worst, worst_id, session.enemies.size()])


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for %s" % path)
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png(path)
	print("TD_SHOT %s" % path)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _until(pred: Callable, seconds: float) -> bool:
	var left := seconds
	while left > 0.0:
		if pred.call():
			return true
		await get_tree().process_frame
		left -= get_process_delta_time()
	return false
