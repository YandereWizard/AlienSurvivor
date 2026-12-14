extends Node
## Walks a real seeded wave and the boss wave, then saves three frames.
## Enemies are only where the host sim put them on the lane.


func _ready() -> void:
	print("SHOT_READY")
	var cap := Timer.new()
	cap.one_shot = true
	cap.wait_time = 40.0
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
	var picked := _pick_elite_wave(book)
	session.clear_field()
	session.run_seed = int(picked["seed"])
	session.wave_index = int(picked["wave"])
	session._arm_wave()
	print("SHOT elite wave %d seed %d %s" % [session.wave_index + 1, session.run_seed, picked["sig"]])
	if not await _until(func() -> bool:
		_hold_fire(session)
		return _elite_mid(session)
	, 16.0):
		push_error("elite wave did not reach the lane")
		get_tree().quit(1)
		return
	_freeze(session)
	_report_lane(session, "elites")
	await _frames(8)
	await _shot("/opt/cursor/artifacts/td_elites_wave.png")
	session.clear_field()
	session.wave_index = book.boss_wave
	session._arm_wave()
	print("SHOT boss wave %d" % (session.wave_index + 1))
	if not await _until(func() -> bool:
		_hold_fire(session)
		return _boss_mid(session)
	, 16.0):
		push_error("boss did not reach the lane")
		get_tree().quit(1)
		return
	_freeze(session)
	var boss_id := _boss_id(session)
	session.enemies[boss_id]["pulse_cd"] = 0.02
	if not await _until(func() -> bool:
		_hold_fire(session)
		_freeze(session)
		return session.telegraph_left > 0.7
	, 4.0):
		push_error("telegraph did not start")
		get_tree().quit(1)
		return
	_report_lane(session, "boss")
	await _frames(4)
	await _shot("/opt/cursor/artifacts/td_boss_fight.png")
	if not await _until(func() -> bool:
		_hold_fire(session)
		_freeze(session)
		return session.lock_left > 1.0
	, 4.0):
		push_error("tower lock did not start")
		get_tree().quit(1)
		return
	await _frames(4)
	await _shot("/opt/cursor/artifacts/td_towers_locked.png")
	print("TD_ELITE_SHOTS DONE wave=%d lock=%.2f" % [session.wave_index + 1, session.lock_left])
	get_tree().quit(0)


func _pick_elite_wave(book: TdWaveDef) -> Dictionary:
	var best := {"seed": 1, "wave": 6, "sig": "", "score": -1}
	for seed in range(1, 48):
		for wave in range(6, book.boss_wave):
			var jobs := TdWaveRoll.compose(book, seed, wave, 3)
			var sig := TdWaveRoll.signature(jobs)
			if sig.find("elite_") < 0:
				continue
			var score := sig.length()
			if sig.find("elite_shield") >= 0:
				score += 20
			if sig.find("elite_aura") >= 0 or sig.find("elite_burst") >= 0 or sig.find("elite_split") >= 0:
				score += 10
			if score > int(best["score"]):
				best = {"seed": seed, "wave": wave, "sig": sig, "score": score}
	return best


func _elite_mid(session: TdSession) -> bool:
	for id in session.enemies.keys():
		var data := TdCatalog.enemy(session.enemies[id]["def_id"])
		if data and data.elite and data.ability != &"boss":
			var p := float(session.enemies[id]["progress"])
			if p >= 0.32 and p <= 0.7:
				return true
	return false


func _boss_mid(session: TdSession) -> bool:
	var id := _boss_id(session)
	if id < 0:
		return false
	return float(session.enemies[id]["progress"]) >= 0.36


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
