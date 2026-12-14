class_name TdShowcase
extends Node
## Saves the upgrade panel, each tower at T3 and one evolution, each weapon
## firing, and each ability with the cooldown ring.


var _saved_ranges: Dictionary = {}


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
	_boost_ranges()
	await _frames(3)
	var mg := _tower_named(session, "machine_gun")
	for _i in 2:
		session.ask_upgrade(mg, 0)
	session.ask_upgrade(mg, 1)
	shop.selected = mg
	_park(session, me, Vector2(980, 300))
	_wave(session, 0, [0.22, 0.34, 0.46])
	_silence(session)
	await _frames(6)
	await _shot(dir, "td_upgrade_panel.png")
	var tiers := {
		"machine_gun": [3, 0, 0],
		"cannon": [3, 0, 0],
		"frost": [3, 0, 0],
		"tesla": [3, 0, 0],
		"flamethrower": [0, 3, 0],
	}
	var lanes := {
		"machine_gun": [0, [0.16, 0.28, 0.4]],
		"cannon": [2, [0.32, 0.46, 0.58]],
		"frost": [2, [0.42, 0.55, 0.68]],
		"tesla": [2, [0.38, 0.5, 0.62]],
		"flamethrower": [1, [0.1, 0.22, 0.34]],
	}
	var fx_of := {
		"machine_gun": TdCombat.FX_BOLT,
		"cannon": TdCombat.FX_BLAST,
		"frost": TdCombat.FX_FROST,
		"tesla": TdCombat.FX_ARC,
		"flamethrower": TdCombat.FX_FLAME,
	}
	for id in tiers.keys():
		var tid := _tower_named(session, id)
		_set_tiers(session, tid, tiers[id])
		session.towers[tid]["evo"] = -1
		session.towers[tid]["level"] = 1
		shop.selected = -1
		_park(session, me, Vector2(80, 640))
		var lane: Array = lanes[id]
		_wave(session, int(lane[0]), lane[1])
		_arm(session, tid)
		await _frames(4)
		await _wait_fx(session, int(fx_of[id]), 2.2)
		_hold_bolts(session)
		await _shot(dir, "td_t3_%s.png" % id)
		session.towers[tid]["level"] = 8
		session.towers[tid]["evo"] = 0
		session.towers[tid]["special"] = 0.0
		_arm(session, tid)
		await _frames(4)
		await _wait_fx(session, int(fx_of[id]), 2.4)
		_hold_bolts(session)
		await _shot(dir, "td_evo_%s.png" % id)
		session.towers[tid]["evo"] = -1
	await _weapon_shots(session, me, dir)
	await _ability_shots(session, me, dir)
	_restore_ranges()
	print("TD_SHOWCASE DONE")
	get_tree().quit(0)


func _weapon_shots(session: TdSession, me: int, dir: String) -> void:
	var jobs := [
		["zapper", TdCombat.FX_ZAP],
		["disintegrator", TdCombat.FX_BEAM],
		["probe", TdCombat.FX_ZAP],
	]
	for job in jobs:
		_silence(session)
		var st: Dictionary = session.players[me]
		st["weapon"] = String(job[0])
		st["paths"] = [2, 0, 0]
		st["wpath"] = [2, 0, 0]
		st["pos"] = Vector2(470, 470)
		st["hp"] = 40.0
		st["shot_cd"] = 0.0
		st["ability_t"] = 0.0
		st["ability_cd"] = 0.0
		st["aim"] = Vector2.RIGHT
		st["face"] = 1.0
		# A line of bubbles on the west lane, in front of the muzzle.
		_wave(session, 0, [0.55, 0.68, 0.8, 0.9])
		var popped := -1
		for eid in session.enemies.keys():
			session.enemies[eid]["hp"] = 900.0
			if popped < 0 and String(session.enemies[eid]["def_id"]) == "juice_grape":
				session.enemies[eid]["hp"] = 4.0
				popped = int(eid)
		st["shot_cd"] = 0.0
		await _frames(3)
		await _wait_fx(session, int(job[1]), 2.0)
		_hold_bolts(session)
		await _shot(dir, "td_weapon_%s.png" % String(job[0]))


func _ability_shots(session: TdSession, me: int, dir: String) -> void:
	var mg := _tower_named(session, "machine_gun")
	_wave(session, 0, [0.18, 0.3, 0.42])
	for eid in session.enemies.keys():
		session.enemies[eid]["hp"] = 900.0
	_silence(session)
	if mg >= 0:
		session.towers[mg]["cd"] = 0.0
		session.towers[mg]["surge_until"] = 0.0
	var st: Dictionary = session.players[me]
	# Beside the gun, inside the surge ring, not standing on the plinth.
	st["pos"] = Vector2(360, 600)
	st["weapon"] = "zapper"
	st["paths"] = [0, 0, 0]
	st["wpath"] = [0, 0, 0]
	st["hp"] = 40.0
	st["ability_cd"] = 0.0
	st["ability_t"] = 0.0
	st["face"] = 1.0
	await _frames(2)
	session.ask_ability()
	await _wait_fx(session, TdCombat.FX_GOLD, 2.0)
	_pose_ability(session, me, 0.6)
	_hold_bolts(session)
	await _shot(dir, "td_ability_surge.png")
	_wave(session, 0, [0.5, 0.64, 0.78])
	for eid in session.enemies.keys():
		session.enemies[eid]["hp"] = 800.0
		if String(session.enemies[eid]["def_id"]) == "juice_grape":
			session.enemies[eid]["hp"] = 6.0
			break
	_silence(session)
	st = session.players[me]
	st["weapon"] = "disintegrator"
	st["paths"] = [0, 0, 0]
	st["wpath"] = [0, 0, 0]
	st["pos"] = Vector2(420, 470)
	st["ability_cd"] = 0.0
	st["ability_t"] = 0.0
	st["aim"] = Vector2(0.6, -0.45)
	st["face"] = 1.0
	await _frames(2)
	session.ask_ability()
	await _wait_fx(session, TdCombat.FX_BEAM, 1.6)
	_pose_ability(session, me, 0.55)
	await _shot(dir, "td_ability_beam.png")
	_wave(session, 1, [0.15, 0.28, 0.4])
	for eid in session.enemies.keys():
		session.enemies[eid]["hp"] = 700.0
	_silence(session)
	st = session.players[me]
	st["weapon"] = "probe"
	st["paths"] = [0, 0, 0]
	st["wpath"] = [0, 0, 0]
	st["pos"] = Vector2(300, 630)
	st["hp"] = 40.0
	st["ability_cd"] = 0.0
	st["ability_t"] = 0.0
	st["face"] = 1.0
	var ghost: Dictionary = st.duplicate(true)
	ghost["hp"] = 0.0
	ghost["pos"] = Vector2(460, 660)
	ghost["slot"] = 1
	ghost["weapon"] = "zapper"
	ghost["paths"] = [0, 0, 0]
	ghost["wpath"] = [0, 0, 0]
	ghost["face"] = -1.0
	ghost["revive_at"] = 0.0
	ghost["revive_need"] = 0.0
	ghost["rev_acc"] = 0.0
	session.players[99] = ghost
	await _frames(4)
	session.ask_ability()
	await _wait_fx(session, TdCombat.FX_HEAL, 1.4)
	# Hold the channel so the downed pose and the revive ring stay in frame.
	var channel := 6.0
	session.players[99]["revive_need"] = channel
	session.players[99]["revive_at"] = session.match_time + channel * 0.62
	_pose_ability(session, me, 0.7)
	await _frames(3)
	await _shot(dir, "td_ability_lifeline.png")
	var who := TdCatalog.character(&"pebble")
	var cap := who.max_hp if who else 40.0
	session.players[99]["hp"] = cap * 0.4
	session.players[99]["revive_at"] = 0.0
	session.players[99]["rev_acc"] = 0.0
	await _frames(4)
	await _shot(dir, "td_ability_lifeline_up.png")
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


func _boost_ranges() -> void:
	for id in ["machine_gun", "cannon", "frost", "tesla", "flamethrower"]:
		var data := TdCatalog.tower(StringName(id))
		if data == null:
			continue
		_saved_ranges[id] = data.range_px
		data.range_px = maxf(data.range_px, 720.0)


func _restore_ranges() -> void:
	for id in _saved_ranges.keys():
		var data := TdCatalog.tower(StringName(id))
		if data:
			data.range_px = float(_saved_ranges[id])


func _park(session: TdSession, peer: int, at: Vector2) -> void:
	if session.players.has(peer):
		session.players[peer]["pos"] = at
		session.players[peer]["input"] = Vector2.ZERO


func _wave(session: TdSession, path: int, progresses: Array) -> void:
	session.clear_field()
	var n := 0
	for progress in progresses:
		var kind := &"juice_grape" if n % 2 == 0 else &"juice_lemon"
		var eid := session.spawn_enemy(kind, path, float(progress), 0.0)
		if session.enemies.has(eid):
			session.enemies[eid]["hp"] = 1200.0
		n += 1


func _arm(session: TdSession, tid: int) -> void:
	_silence(session)
	if tid < 0 or not session.towers.has(tid):
		return
	session.towers[tid]["cd"] = 0.0
	session.towers[tid]["special"] = 0.0
	session.towers[tid]["shots"] = 0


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
