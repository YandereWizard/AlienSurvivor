extends Node
## Headless march. Places a mixed tower line for 1, 2, and 4 players on
## Farm and One-Lane, then steps the real host sim. Prints core HP left,
## gold, and each tower's share of the damage.

const DT := 1.0 / 30.0
const STEP_CAP := 140000
const MAPS: PackedStringArray = ["farm_test", "one_lane"]
const COUNTS: Array[int] = [1, 2, 4]
const SEEDS: Array[int] = [11, 42, 77, 128]

var _band: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if bool(get_meta("shot_only", false)):
		return
	TdNet.suppress_scene_changes = true
	var lines: PackedStringArray = []
	for map_id in MAPS:
		for count in COUNTS:
			for seed in SEEDS:
				lines.append(_run_one(map_id, count, seed))
	print("BALANCE_HARNESS")
	for line in lines:
		print(line)
	_print_band()
	print("BALANCE_HARNESS DONE")
	get_tree().quit(0)


func _print_band() -> void:
	var keys: PackedStringArray = []
	for row in _band:
		var key := "%s p%d" % [row["map"], int(row["p"])]
		if keys.find(key) < 0:
			keys.append(key)
	for key in keys:
		var lows := 101.0
		var highs := -1.0
		var bits: PackedStringArray = []
		var down := 0
		for row in _band:
			var name := "%s p%d" % [row["map"], int(row["p"])]
			if name != key:
				continue
			var pct := float(row["pct"])
			lows = minf(lows, pct)
			highs = maxf(highs, pct)
			bits.append("%.0f" % pct)
			if String(row["outcome"]) != "clear":
				down += 1
		print("RANGE %s  core %.0f%%..%.0f%%  seeds %s  losses %d" % [key, lows, highs, " ".join(bits), down])


func _run_one(map_id: String, count: int, seed: int) -> String:
	TdNet.apply_map(map_id)
	var layout := TdCatalog.map()
	var field := TdBattlefield.new()
	field.name = "Field"
	add_child(field)
	field.build(layout)
	var session := TdSession.new()
	session.name = "Session"
	add_child(session)
	session.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session.setup(field)
	session.set_physics_process(false)
	session.set_process(false)
	var ids: Array = []
	for i in count:
		ids.append(i + 1)
	session.spawn_players(ids)
	# The one-lane map tops up a test purse. Measure the real income instead.
	var purse := int(session.balance.starting_gold) if session.balance else 450
	session.gold = purse
	session.run_seed = seed
	session.damage_by.clear()
	_perch_players(session)
	for _buy in 5:
		var before := session.towers.size()
		_spend(session, count)
		if session.towers.size() == before:
			break
	var rows: PackedStringArray = []
	var wave := session.wave_index
	var gold_at := session.gold
	var dmg_at := _dmg_total(session)
	var shares_at := session.damage_by.duplicate()
	var steps := 0
	var outcome := "clear"
	while steps < STEP_CAP:
		steps += 1
		if session.defeated or session.core_hp <= 0.0:
			outcome = "core down"
			_close_wave(session, rows, wave, gold_at, dmg_at, shares_at)
			break
		session.match_time += DT
		session._drain_spawns()
		session._sim_enemies(DT)
		TdCombat.tick(session, DT)
		session._update_phase(DT)
		if session.phase == TdSession.PHASE_PREP and session.prep_left > 0.15:
			session.prep_left = 0.05
			_spend(session, count)
		if session.wave_index != wave or _march_done(session):
			_close_wave(session, rows, wave, gold_at, dmg_at, shares_at)
			wave = session.wave_index
			gold_at = session.gold
			dmg_at = _dmg_total(session)
			shares_at = session.damage_by.duplicate()
			_spend(session, count)
			if _march_done(session):
				break
		elif steps % 45 == 0:
			_spend(session, count)
	if steps >= STEP_CAP and outcome == "clear":
		outcome = "timeout"
		_close_wave(session, rows, wave, gold_at, dmg_at, shares_at)
	if outcome == "clear" and session.core_hp < 1.0:
		outcome = "core down"
	var share := _share_line(session)
	var towers := _tower_line(session)
	var pct := 0.0 if session.core_max_hp <= 0.0 else 100.0 * session.core_hp / session.core_max_hp
	_band.append({"map": map_id, "p": count, "pct": pct, "outcome": outcome})
	var summary := "%s  p%d  seed %d  %s  steps=%d  core=%.0f/%.0f (%.0f%%)  gold=%d  %s  | %s" % [
		map_id, count, seed, outcome, steps, session.core_hp, session.core_max_hp, pct, session.gold, towers, share,
	]
	var body := summary + "\n" + "\n".join(rows)
	field.queue_free()
	session.queue_free()
	return body


func _march_done(session: TdSession) -> bool:
	if session.defeated:
		return true
	if session.wave_index + 1 < session.wave_count():
		return false
	return session.enemies.is_empty() and session._spawn_queue.is_empty() and session.phase == TdSession.PHASE_PREP


func _close_wave(session: TdSession, rows: PackedStringArray, wave: int, gold_at: int, dmg_at: float, shares_at: Dictionary) -> void:
	var pct := 0.0 if session.core_max_hp <= 0.0 else 100.0 * session.core_hp / session.core_max_hp
	var dealt := _dmg_total(session) - dmg_at
	var piece := _delta_share(session.damage_by, shares_at)
	rows.append("  w%02d  core %5.1f%%  gold %4d -> %4d  dmg %6.0f  %s" % [
		wave + 1, pct, gold_at, session.gold, dealt, piece,
	])


func _dmg_total(session: TdSession) -> float:
	var sum := 0.0
	for key in session.damage_by.keys():
		sum += float(session.damage_by[key])
	return sum


func _delta_share(now: Dictionary, then: Dictionary) -> String:
	var parts: PackedStringArray = []
	var total := 0.0
	var keys: Array = []
	for key in now.keys():
		var delta := float(now[key]) - float(then.get(key, 0.0))
		if delta > 1.0:
			keys.append(String(key))
			total += delta
	keys.sort()
	if total <= 1.0:
		return "no damage"
	for key in keys:
		var delta := float(now[key]) - float(then.get(key, 0.0))
		parts.append("%s %d%%" % [key, int(round(100.0 * delta / total))])
	return " ".join(parts)


func _share_line(session: TdSession) -> String:
	return _delta_share(session.damage_by, {})


func _tower_line(session: TdSession) -> String:
	var bits: PackedStringArray = []
	for id in session.towers.keys():
		var tower: Dictionary = session.towers[id]
		var tiers: Array = tower.get("paths", [0, 0, 0])
		bits.append("%s %d/%d/%d" % [String(tower["def_id"]), int(tiers[0]), int(tiers[1]), int(tiers[2])])
	if bits.is_empty():
		return "no towers"
	return " ".join(bits)


func _perch_players(session: TdSession) -> void:
	var curves := session.lane_curves()
	if curves.is_empty():
		return
	var i := 0
	for id in session.players.keys():
		var curve: Curve2D = curves[i % curves.size()]
		var along := 0.42 + 0.12 * float(i % 3)
		var side := -1.0 if i % 2 == 0 else 1.0
		session.players[id]["pos"] = _beside(curve, along, side)
		session.players[id]["shot_cd"] = 0.2
		i += 1


func _beside(curve: Curve2D, along: float, side: float) -> Vector2:
	var length := curve.get_baked_length()
	var dist := clampf(along, 0.05, 0.9) * length
	var at := curve.sample_baked(dist)
	var ahead := curve.sample_baked(minf(dist + 16.0, length))
	var dir := ahead - at
	if dir.length_squared() < 1.0:
		dir = Vector2.RIGHT
	dir = dir.normalized()
	return at + Vector2(-dir.y, dir.x) * side * 100.0


func _spend(session: TdSession, count: int) -> void:
	var cap := 5
	if count >= 4:
		cap = 8
	elif count >= 2:
		cap = 6
	var opening: PackedStringArray = ["machine_gun", "cannon", "flamethrower", "frost", "tesla"]
	var extras: PackedStringArray = ["cannon", "tesla", "frost", "flamethrower"]
	var have := _counts(session)
	var missing := false
	for id in opening:
		if int(have.get(id, 0)) >= 1:
			continue
		missing = true
		if _try_place(session, StringName(id)):
			return
	# Each player can only field the cap. Upgrade once nobody has a free pad.
	if missing and session.towers.size() < _team_cap(session):
		return
	if session.towers.size() < cap and session.towers.size() < _team_cap(session):
		var limit := 2 if count >= 2 else 1
		for id in extras:
			if int(have.get(id, 0)) >= limit:
				continue
			if _try_place(session, StringName(id)):
				return
	_try_upgrade(session)


func _counts(session: TdSession) -> Dictionary:
	var have := {}
	for id in session.towers.keys():
		var key := String(session.towers[id]["def_id"])
		have[key] = int(have.get(key, 0)) + 1
	return have


func _team_cap(session: TdSession) -> int:
	var n := 0
	for id in session.players.keys():
		n += session.tower_cap(int(id))
	return n


func _owner_with_room(session: TdSession) -> int:
	var best := -1
	var best_n := 999
	for id in session.players.keys():
		var owned := session.towers_owned(int(id))
		if owned >= session.tower_cap(int(id)):
			continue
		if owned < best_n:
			best_n = owned
			best = int(id)
	return best


func _try_place(session: TdSession, id: StringName) -> bool:
	var data := TdCatalog.tower(id)
	if data == null or session.gold < data.cost:
		return false
	var index := TdCatalog.tower_index(id)
	if index < 0:
		return false
	var owner := _owner_with_room(session)
	if owner < 0:
		return false
	var support := id == &"frost" or id == &"tesla"
	var spot := _best_spot(session, data.footprint, data.range_px, support)
	if spot == Vector2.INF:
		return false
	var before := session.gold
	session._accept_build(index, spot, owner)
	return session.gold < before


func _best_spot(session: TdSession, radius: float, reach: float, prefer_covered: bool = false) -> Vector2:
	var layout := session.layout
	var curves := session.lane_curves()
	var loads := _lane_loads(session)
	var best := Vector2.INF
	var best_score := 100000.0
	for area in layout.build_areas:
		if area == null or area.points.size() < 3:
			continue
		var min_x := area.points[0].x
		var max_x := min_x
		var min_y := area.points[0].y
		var max_y := min_y
		for point in area.points:
			min_x = minf(min_x, point.x)
			max_x = maxf(max_x, point.x)
			min_y = minf(min_y, point.y)
			max_y = maxf(max_y, point.y)
		var y := min_y + radius + 2.0
		while y <= max_y - radius:
			var x := min_x + radius + 2.0
			while x <= max_x - radius:
				var spot := Vector2(x, y)
				if TdRules.placement_error(layout, curves, session.towers, spot, radius) == "":
					var gap := TdRules.distance_to_lanes(curves, spot)
					var lane := _closest_lane(session, spot)
					var seen := _lanes_in_range(session, spot, reach)
					# Cover an empty lane first. A second lane in range is a small
					# plus, not a reason to stack every tower on the core.
					var score := float(loads[lane]) * 800.0 - float(maxi(seen - 1, 0)) * 70.0
					if seen <= 0:
						score += 5000.0
					if prefer_covered:
						score += 1400.0 if int(loads[lane]) == 0 else 0.0
					if gap > reach * 0.9:
						score += 700.0
					elif gap < 56.0:
						score += (56.0 - gap) * 1.5
					# The footprint rule already keeps the body off the core.
					# This only breaks ties toward the middle of the pad.
					var core_d := spot.distance_to(layout.core_position)
					if core_d < 210.0:
						score += (210.0 - core_d) * 0.8
					if spot.y < 200.0:
						score += (200.0 - spot.y) * 2.5
					var neighbor := _nearest_tower(session, spot)
					if neighbor < 90000.0:
						score += maxf(0.0, 120.0 - neighbor) * 2.0
					if score < best_score:
						best_score = score
						best = spot
				x += 36.0
			y += 36.0
	return best


func _nearest_tower(session: TdSession, spot: Vector2) -> float:
	var best := 100000.0
	for id in session.towers.keys():
		var pos: Vector2 = session.towers[id]["pos"]
		best = minf(best, spot.distance_to(pos))
	return best


func _closest_lane(session: TdSession, spot: Vector2) -> int:
	var curves := session.lane_curves()
	var best_i := 0
	var best_d := 100000.0
	for i in curves.size():
		var curve := curves[i]
		var length := curve.get_baked_length()
		var dist := 0.0
		var near := 100000.0
		while dist <= length:
			near = minf(near, curve.sample_baked(dist).distance_to(spot))
			dist += 12.0
		near = minf(near, curve.sample_baked(length).distance_to(spot))
		if near < best_d:
			best_d = near
			best_i = i
	return best_i


func _lane_loads(session: TdSession) -> Array:
	var curves := session.lane_curves()
	var loads: Array = []
	loads.resize(maxi(curves.size(), 1))
	loads.fill(0)
	for id in session.towers.keys():
		loads[_closest_lane(session, session.towers[id]["pos"])] += 1
	return loads


func _lanes_in_range(session: TdSession, spot: Vector2, reach: float) -> int:
	var seen := 0
	for curve in session.lane_curves():
		var length := curve.get_baked_length()
		var dist := 0.0
		while dist <= length:
			var at := curve.sample_baked(dist)
			if spot.distance_to(at) <= reach and TdRules.los_clear(session.layout, spot, at):
				seen += 1
				break
			dist += 36.0
	return seen


func _sees_lane(session: TdSession, spot: Vector2, reach: float) -> bool:
	for curve in session.lane_curves():
		var length := curve.get_baked_length()
		var dist := 0.0
		while dist <= length:
			var at := curve.sample_baked(dist)
			if spot.distance_to(at) <= reach and TdRules.los_clear(session.layout, spot, at):
				return true
			dist += 28.0
	return false


func _try_upgrade(session: TdSession) -> void:
	var best_id := -1
	var best_path := 0
	var best_cost := 1000000
	var best_rank := 99
	for id in session.towers.keys():
		var tower: Dictionary = session.towers[id]
		var data := TdCatalog.tower(tower["def_id"])
		if data == null:
			continue
		var tiers := TdProgress.paths_of(tower)
		var rank := int(tiers[0]) + int(tiers[1]) + int(tiers[2])
		var prefer := _prefer_path(String(tower["def_id"]), tiers)
		for path in prefer:
			if TdProgress.can_buy(tiers, path) != "":
				continue
			var cost := TdRules.upgrade_cost(data, int(tiers[path]))
			if cost > session.gold:
				continue
			if rank < best_rank or (rank == best_rank and cost < best_cost):
				best_rank = rank
				best_cost = cost
				best_id = int(id)
				best_path = path
			break
	if best_id >= 0:
		session._accept_upgrade(best_id, best_path)


func _prefer_path(id: String, tiers: Array) -> Array[int]:
	# Cannons and Tesla put the armor-cracking tier first. Everyone else
	# opens the damage or rate path, then a second path so the mix rules hold.
	if id == "cannon" or id == "tesla":
		return [1, 0, 2]
	if int(tiers[0]) == 0:
		return [0, 1, 2]
	return [1, 0, 2]
