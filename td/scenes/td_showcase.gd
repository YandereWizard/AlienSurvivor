class_name TdShowcase
extends Node
## Saves the upgrade panel, each tower at T3 and one evolution, each weapon
## firing, and each ability with the cooldown ring.


func start(match: TdMatch) -> void:
	_run(match)


func _run(match: TdMatch) -> void:
	var session := match.session
	while session == null or not session.spawned:
		await get_tree().process_frame
	session.clear_field()
	session.gold = 20000
	var me := int(session.players.keys()[0])
	session.players[me]["scrap"] = 400
	session.players[me]["hp"] = 40.0
	var shop := match.shop
	var dir := TdNet.showcase_dir
	var spots := {
		&"machine_gun": Vector2(170, 510),
		&"cannon": Vector2(502, 575),
		&"frost": Vector2(645, 575),
		&"tesla": Vector2(788, 575),
		&"flamethrower": Vector2(1025, 165),
	}
	for id in spots.keys():
		session.ask_build(id, spots[id])
	await _frames(3)
	var mg := _tower_named(session, "machine_gun")
	for _i in 2:
		session.ask_upgrade(mg, 0)
	session.ask_upgrade(mg, 1)
	shop.selected = mg
	_silence(session)
	await _frames(4)
	await _shot(dir, "td_upgrade_panel.png")
	var tiers := {
		"machine_gun": [3, 0, 0],
		"cannon": [3, 0, 0],
		"frost": [3, 0, 0],
		"tesla": [3, 0, 0],
		"flamethrower": [0, 3, 0],
	}
	for id in tiers.keys():
		var tid := _tower_named(session, id)
		_set_tiers(session, tid, tiers[id])
		session.towers[tid]["evo"] = -1
		shop.selected = -1
		_silence(session)
		await _frames(2)
		await _shot(dir, "td_t3_%s.png" % id)
		session.towers[tid]["level"] = 8
		session.towers[tid]["evo"] = 0
		await _frames(2)
		await _shot(dir, "td_evo_%s.png" % id)
		session.towers[tid]["evo"] = -1
	await _weapon_shots(session, me, dir)
	await _ability_shots(session, me, dir)
	print("TD_SHOWCASE DONE")
	get_tree().quit(0)


func _weapon_shots(session: TdSession, me: int, dir: String) -> void:
	var jobs := [
		["zapper", TdCombat.FX_ZAP],
		["disintegrator", TdCombat.FX_BEAM],
		["probe", TdCombat.FX_ZAP],
	]
	for job in jobs:
		session.clear_field()
		_silence(session)
		var st: Dictionary = session.players[me]
		st["weapon"] = String(job[0])
		st["paths"] = [2, 0, 0]
		st["wpath"] = [2, 0, 0]
		st["pos"] = Vector2(430, 430)
		st["hp"] = 40.0
		st["shot_cd"] = 0.0
		st["ability_t"] = 0.0
		st["ability_cd"] = 0.0
		st["aim"] = Vector2.RIGHT
		var eid := session.spawn_enemy(&"juice_lemon", 2, 0.55, 0.0)
		if session.enemies.has(eid):
			session.enemies[eid]["hp"] = 800.0
			session.enemies[eid]["progress"] = 0.55
		# Put the target just ahead of the muzzle so the beam and the bolts read.
		var at: Vector2 = st["pos"] + Vector2(150, -10)
		_pin_enemy(session, eid, at)
		st["shot_cd"] = 0.0
		await _wait_fx(session, int(job[1]), 1.8)
		_hold_bolts(session)
		await _shot(dir, "td_weapon_%s.png" % String(job[0]))


func _ability_shots(session: TdSession, me: int, dir: String) -> void:
	var mg := _tower_named(session, "machine_gun")
	session.clear_field()
	_silence(session)
	if mg >= 0:
		session.towers[mg]["cd"] = 0.0
	var st: Dictionary = session.players[me]
	st["pos"] = Vector2(250, 470)
	st["weapon"] = "zapper"
	st["paths"] = [0, 0, 0]
	st["wpath"] = [0, 0, 0]
	st["hp"] = 40.0
	st["ability_cd"] = 0.0
	st["ability_t"] = 0.0
	var lemon := session.spawn_enemy(&"juice_lemon", 0, 0.3, 0.0)
	_pin_enemy(session, lemon, Vector2(280, 400))
	if session.enemies.has(lemon):
		session.enemies[lemon]["hp"] = 800.0
	session.ask_ability()
	await _wait_fx(session, TdCombat.FX_SURGE, 1.2)
	_pose_ability(session, me, 0.45)
	await _shot(dir, "td_ability_surge.png")
	session.clear_field()
	_silence(session)
	st = session.players[me]
	st["weapon"] = "disintegrator"
	st["paths"] = [0, 0, 0]
	st["wpath"] = [0, 0, 0]
	st["pos"] = Vector2(430, 430)
	st["ability_cd"] = 0.0
	st["ability_t"] = 0.0
	st["aim"] = Vector2.RIGHT
	var beam_target := session.spawn_enemy(&"juice_grape", 2, 0.5, 0.0)
	_pin_enemy(session, beam_target, Vector2(680, 420))
	if session.enemies.has(beam_target):
		session.enemies[beam_target]["hp"] = 800.0
	session.ask_ability()
	await _wait_fx(session, TdCombat.FX_BEAM, 1.2)
	_pose_ability(session, me, 0.4)
	await _shot(dir, "td_ability_beam.png")
	session.clear_field()
	_silence(session)
	st = session.players[me]
	st["weapon"] = "probe"
	st["paths"] = [0, 0, 0]
	st["wpath"] = [0, 0, 0]
	st["pos"] = Vector2(480, 400)
	st["hp"] = 40.0
	st["ability_cd"] = 0.0
	st["ability_t"] = 0.0
	var ghost: Dictionary = st.duplicate(true)
	ghost["hp"] = 0.0
	ghost["pos"] = Vector2(600, 450)
	ghost["slot"] = 1
	ghost["weapon"] = "zapper"
	ghost["paths"] = [0, 0, 0]
	ghost["wpath"] = [0, 0, 0]
	session.players[99] = ghost
	await _frames(3)
	session.ask_ability()
	await _wait_fx(session, TdCombat.FX_HEAL, 1.2)
	_pose_ability(session, me, 0.55)
	await _shot(dir, "td_ability_lifeline.png")
	session.players.erase(99)


func _pose_ability(session: TdSession, me: int, frac: float) -> void:
	var st: Dictionary = session.players[me]
	var ab := TdProgress.ability(String(st.get("weapon", "zapper")))
	st["ability_t"] = float(ab["dur"]) * frac
	st["ability_cd"] = float(ab["cd"]) * 0.72
	for item in session.fx:
		item["age"] = 0.08
		item["life"] = 1.6
	for bolt in session.bolts:
		bolt["life"] = 2.0
		bolt["speed"] = 40.0


func _set_tiers(session: TdSession, tid: int, tiers: Array) -> void:
	if tid < 0 or not session.towers.has(tid):
		return
	var tower: Dictionary = session.towers[tid]
	tower["paths"] = tiers.duplicate()
	var sum := 0
	var focus := 0
	var best := -1
	for i in 3:
		sum += int(tiers[i])
		if int(tiers[i]) > best:
			best = int(tiers[i])
			focus = i
	tower["rank"] = sum
	tower["focus"] = focus


func _pin_enemy(session: TdSession, eid: int, at: Vector2) -> void:
	if not session.enemies.has(eid):
		return
	# Progress stays put. The view draws the path position, so shift the path
	# sample by writing a world override the view already understands.
	session.enemies[eid]["pin"] = at


func _tower_named(session: TdSession, id: String) -> int:
	for tid in session.towers.keys():
		if String(session.towers[tid]["def_id"]) == id:
			return int(tid)
	return -1


func _silence(session: TdSession) -> void:
	for id in session.towers.keys():
		session.towers[id]["cd"] = 999.0
	for id in session.players.keys():
		session.players[id]["shot_cd"] = 999.0


func _hold_bolts(session: TdSession) -> void:
	for bolt in session.bolts:
		var a := Vector2(float(bolt["x"]), float(bolt["y"]))
		var b := Vector2(float(bolt["tx"]), float(bolt["ty"]))
		var mid := a.lerp(b, 0.45)
		bolt["x"] = mid.x
		bolt["y"] = mid.y
		bolt["speed"] = 0.0
		bolt["life"] = 4.0
	TdCombat.tick(session, 0.0)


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
		push_error("no image for %s" % file_name)
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.trim_suffix("/") + "/" + file_name
	img.save_png(path)
	print("TD_SHOT %s" % path)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame
