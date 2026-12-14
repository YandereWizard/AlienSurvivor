extends Node
## Poses a farm match and saves the elite wave and the boss telegraph.


func _ready() -> void:
	print("SHOT_READY")
	var cap := Timer.new()
	cap.one_shot = true
	cap.wait_time = 20.0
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
	session.clear_field()
	for tid in session.towers.keys():
		session.towers[tid]["cd"] = 30.0
	for pid in session.players.keys():
		session.players[pid]["shot_cd"] = 30.0
	_pose(session, &"runner", 0, 0.30)
	_pose(session, &"elite_shield", 0, 0.48)
	_pose(session, &"farmer", 0, 0.64)
	_pose(session, &"elite_burst", 1, 0.42)
	_pose(session, &"elite_split", 1, 0.62)
	_pose(session, &"elite_aura", 2, 0.34)
	_pose(session, &"bruiser", 2, 0.55)
	_pose(session, &"farmer", 2, 0.72)
	await _frames(10)
	await _shot("/opt/cursor/artifacts/td_elites_wave.png")
	session.clear_field()
	for tid in session.towers.keys():
		session.towers[tid]["cd"] = 30.0
	var boss := TdCatalog.enemy(&"king_cluster")
	var kid := session.spawn_enemy(&"king_cluster", 1, 0.58, 0.0)
	session.enemies[kid]["hp"] = boss.max_hp * 0.62
	session.enemies[kid]["phase"] = 1
	session.enemies[kid]["pulse_cd"] = 100.0
	session.telegraph_left = 1.35
	session.lock_left = 0.0
	session.announce_left = 0.0
	session.announce_kind = 3
	_pose(session, &"juice_grape", 0, 0.58)
	_pose(session, &"juice_grape", 0, 0.74)
	await _frames(6)
	await _shot("/opt/cursor/artifacts/td_boss_fight.png")
	print("TD_ELITE_SHOTS DONE towers=%d" % session.towers.size())
	get_tree().quit(0)


func _pose(session: TdSession, id: StringName, path: int, progress: float) -> void:
	var eid := session.spawn_enemy(id, path, progress, 0.0)
	if eid >= 0 and id != &"king_cluster":
		session.enemies[eid]["speed"] = 0.0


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
		left -= get_physics_process_delta_time()
	return false
