class_name TdGallery
extends Node
## One solo match that saves the shop, each tower firing, a split, and a blocked shot.


func start(match: TdMatch) -> void:
	_run(match)


func _run(match: TdMatch) -> void:
	var session := match.session
	while session == null or not session.spawned:
		await get_tree().process_frame
	session.clear_field()
	session.gold = 4000
	var shop := match.shop
	var dir := TdNet.gallery_dir
	shop.placing = &"machine_gun"
	shop.freeze_preview = true
	shop.preview = Vector2(170, 510)
	await _frames(3)
	await _shot(dir, "td_place_valid.png")
	shop.preview = Vector2(290, 350)
	await _frames(2)
	await _shot(dir, "td_place_invalid.png")
	shop.placing = &""
	shop.freeze_preview = false
	var spots := {
		&"machine_gun": Vector2(170, 510),
		&"cannon": Vector2(502, 575),
		&"frost": Vector2(645, 575),
		&"tesla": Vector2(788, 575),
		&"flamethrower": Vector2(1025, 165),
	}
	for id in spots.keys():
		session.ask_build(id, spots[id])
	await _frames(2)
	shop.selected = -1
	_silence(session)
	await _shot(dir, "td_towers_overview.png")
	var mg := _tower_named(session, &"machine_gun")
	shop.selected = mg
	_silence(session)
	session.towers[mg]["cd"] = 0.0
	var clear_id := session.spawn_enemy(&"juice_lemon", 0, 0.25, 0.0)
	var blocked_id := session.spawn_enemy(&"juice_lemon", 0, 0.42, 0.0)
	_boost(session, clear_id)
	_boost(session, blocked_id)
	await _wait_fx(session, TdCombat.FX_BOLT, 1.2)
	await _shot(dir, "td_los.png")
	var jobs := [
		[&"machine_gun", TdCombat.FX_BOLT, 0, 0.25],
		[&"cannon", TdCombat.FX_BLAST, 0, 0.86],
		[&"frost", TdCombat.FX_FROST, 2, 0.90],
		[&"tesla", TdCombat.FX_ARC, 2, 0.45],
		[&"flamethrower", TdCombat.FX_FLAME, 1, 0.2],
	]
	for job in jobs:
		session.clear_field()
		_silence(session)
		var tid := _tower_named(session, job[0])
		if tid < 0:
			continue
		session.towers[tid]["cd"] = 0.0
		# The west pad's center is just outside machine-gun range. Stretch
		# that one shot so the centered tower can still be pictured firing.
		var reach_saved := -1.0
		var reach_data: TdTowerDef = null
		if job[0] == &"machine_gun":
			reach_data = TdCatalog.tower(&"machine_gun")
			if reach_data:
				reach_saved = reach_data.range_px
				reach_data.range_px = 340.0
		var eid := session.spawn_enemy(&"juice_lemon", int(job[2]), float(job[3]), 0.0)
		_boost(session, eid)
		if job[0] == &"tesla":
			var extra := session.spawn_enemy(&"juice_blueberry", int(job[2]), float(job[3]) + 0.06, 0.0)
			_boost(session, extra)
		await _wait_fx(session, int(job[1]), 1.6)
		await _shot(dir, "td_fire_%s.png" % String(job[0]))
		if reach_data and reach_saved > 0.0:
			reach_data.range_px = reach_saved
	session.clear_field()
	_silence(session)
	var grape := session.spawn_enemy(&"juice_grape", 2, 0.48, 0.0)
	session.kill_enemy(grape)
	await _frames(3)
	await _shot(dir, "td_split.png")
	session.clear_field()
	_silence(session)
	shop.selected = -1
	var lemon := session.spawn_enemy(&"juice_lemon", 2, 0.55, 0.0)
	if session.enemies.has(lemon):
		session.enemies[lemon]["hp"] = 400.0
	var shooter: int = session.players.keys()[0]
	var aim := session.enemy_world_pos(lemon)
	# Far enough that the suit, the gun, and the bolt each have their own space.
	session.players[shooter]["pos"] = aim + Vector2(0, 130)
	session.players[shooter]["hp"] = 40.0
	session.players[shooter]["shot_cd"] = 0.0
	await _wait_fx(session, TdCombat.FX_ZAP, 1.5)
	session.players[shooter]["shot_cd"] = 999.0
	_hold_zap(session)
	await _shot(dir, "td_player_zap.png")
	print("TD_GALLERY DONE")
	get_tree().quit(0)


func _hold_zap(session: TdSession) -> void:
	for bolt in session.bolts:
		if int(bolt.get("kind", 0)) != TdCombat.FX_ZAP:
			continue
		var a := Vector2(float(bolt["x"]), float(bolt["y"]))
		var b := Vector2(float(bolt["tx"]), float(bolt["ty"]))
		var mid := a.lerp(b, 0.55)
		bolt["x"] = mid.x
		bolt["y"] = mid.y
		bolt["speed"] = 0.0
		bolt["life"] = 4.0
	TdCombat.tick(session, 0.0)


func _tower_named(session: TdSession, id: StringName) -> int:
	for tid in session.towers.keys():
		if session.towers[tid]["def_id"] == id:
			return int(tid)
	return -1


func _silence(session: TdSession) -> void:
	for id in session.towers.keys():
		session.towers[id]["cd"] = 999.0
	for id in session.players.keys():
		session.players[id]["shot_cd"] = 999.0


func _boost(session: TdSession, id: int) -> void:
	if session.enemies.has(id):
		session.enemies[id]["hp"] = 800.0


func _wait_fx(session: TdSession, kind: int, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		for item in session.fx:
			if int(item.get("kind", 0)) == kind:
				return
		await get_tree().process_frame
		left -= get_process_delta_time()


func _shot(dir: String, file_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var path := dir.trim_suffix("/") + "/" + file_name
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(path)
	print("TD_SHOT %s" % path)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _seconds(amount: float) -> void:
	var left := amount
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
