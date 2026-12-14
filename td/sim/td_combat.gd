class_name TdCombat
extends RefCounted
## Host-only attacks. Visuals are copied into session.fx so clients draw
## the same bolts, blasts, chains, frost, and flame without simulating damage.

const FX_BOLT := 1
const FX_SHELL := 2
const FX_BLAST := 3
const FX_FROST := 4
const FX_ARC := 5
const FX_FLAME := 6
const FX_ZAP := 7
const FX_BEAM := 8
const FX_NOVA := 9
const FX_SURGE := 10
const FX_LANCE := 11
const FX_HEAL := 12
const FX_GOLD := 13
const FX_POP := 14
const FX_HIT_ZAP := 15
const FX_HIT_BOLT := 16
const FX_HIT_LANCE := 17
const FX_HIT_GOLD := 18
const FX_CAP := 32


static func tick(session: TdSession, delta: float) -> void:
	TdFight.tick(session, delta)
	_projectiles(session, delta)
	_rebuild_fx(session, delta)


static func hurt(session: TdSession, id: int, amount: float, killer: int = 0, tower_id: int = 0, flags: Dictionary = {}) -> void:
	_hurt(session, id, amount, killer, tower_id, flags)


static func _burns(session: TdSession, delta: float) -> void:
	var doomed: Array[int] = []
	for id in session.enemies.keys():
		var st: Dictionary = session.enemies[id]
		if float(st.get("burn_until", 0.0)) <= session.match_time:
			continue
		st["hp"] = float(st["hp"]) - float(st.get("burn_dps", 0.0)) * delta
		if float(st["hp"]) <= 0.0:
			doomed.append(int(id))
	for id in doomed:
		session.kill_enemy(id)


static func _player_shots(session: TdSession, delta: float) -> void:
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		if float(st.get("hp", 1.0)) <= 0.0:
			continue
		st["shot_cd"] = float(st.get("shot_cd", 0.0)) - delta
		if float(st["shot_cd"]) > 0.0:
			continue
		var who := TdCatalog.character(st["char_id"])
		if who == null:
			continue
		var origin: Vector2 = st["pos"]
		var target := _nearest(session, origin, who.shot_range)
		if target < 0:
			continue
		st["shot_cd"] = who.shot_interval
		var aim := session.enemy_world_pos(target)
		var side := 1.0 if aim.x >= origin.x else -1.0
		var muzzle := origin + Vector2(18.0 * side, -28.0)
		_launch(session, FX_ZAP, muzzle, aim, who.shot_speed, {
			"op": "hit",
			"eid": target,
			"dmg": who.shot_damage,
			"owner": id,
		})


static func _tower_shots(session: TdSession, delta: float) -> void:
	for id in session.towers.keys():
		var tower: Dictionary = session.towers[id]
		tower["cd"] = float(tower.get("cd", 0.0)) - delta
		if float(tower["cd"]) > 0.0:
			continue
		var data := TdCatalog.tower(tower["def_id"])
		if data == null:
			continue
		var origin: Vector2 = tower["pos"]
		var target := _pick(session, origin, data.range_px, int(tower["priority"]))
		if target < 0:
			continue
		var interval := 1.0 / maxf(data.fire_rate, 0.05)
		tower["cd"] = interval
		var aim := session.enemy_world_pos(target)
		var dmg := TdRules.damage_of(data, int(tower["rank"]))
		_fire_tower(session, data, _muzzle(origin, String(data.id)), target, aim, dmg)


static func _muzzle(origin: Vector2, id: String) -> Vector2:
	var lift := 110.0
	match id:
		"cannon":
			lift = 118.0
		"flamethrower":
			lift = 122.0
		"tesla":
			lift = 118.0
		"frost":
			lift = 88.0
		_:
			lift = 110.0
	return origin + Vector2(0, -lift)


static func _fire_tower(session: TdSession, data: TdTowerDef, origin: Vector2, target: int, aim: Vector2, dmg: float) -> void:
	match data.role:
		&"splash":
			_launch(session, FX_SHELL, origin, aim, data.projectile_speed, {
				"op": "splash",
				"x": aim.x,
				"y": aim.y,
				"radius": data.splash_radius,
				"dmg": dmg,
			})
		&"slow":
			_apply_slow(session, target, data.slow_factor, data.slow_seconds)
			_hurt(session, target, dmg)
			_puff(session, FX_FROST, aim, 1.0)
		&"chain":
			_chain(session, origin, target, dmg, data.chain_jumps, data.chain_range)
		&"dot":
			_apply_burn(session, target, data.dot_dps, data.dot_seconds)
			_hurt(session, target, dmg)
			_puff_span(session, FX_FLAME, origin, aim, 1.0)
		_:
			var speed := data.projectile_speed if data.projectile_speed > 1.0 else 900.0
			_launch(session, FX_BOLT, origin, aim, speed, {
				"op": "hit",
				"eid": target,
				"dmg": dmg,
			})


static func _chain(session: TdSession, origin: Vector2, first: int, dmg: float, jumps: int, hop: float) -> void:
	var hit: Array[int] = []
	var from := origin
	var current := first
	var guard := maxi(jumps, 0) + 1
	while current >= 0 and guard > 0:
		guard -= 1
		var at := session.enemy_world_pos(current)
		_arc(session, from, at)
		_hurt(session, current, dmg)
		hit.append(current)
		from = at
		current = _chain_next(session, from, hop, hit)
		if jumps <= 0:
			break
		jumps -= 1


static func _chain_next(session: TdSession, from: Vector2, hop: float, hit: Array[int]) -> int:
	var best := -1
	var best_d := hop
	for id in session.enemies.keys():
		var eid := int(id)
		if eid in hit:
			continue
		var pos := session.enemy_world_pos(eid)
		var dist := from.distance_to(pos)
		if dist > best_d:
			continue
		if not TdRules.los_clear(session.layout, from, pos):
			continue
		best_d = dist
		best = eid
	return best


static func _projectiles(session: TdSession, delta: float) -> void:
	var keep: Array[Dictionary] = []
	for bolt in session.bolts:
		var shot: Dictionary = bolt
		var payload: Dictionary = shot["payload"]
		if bool(payload.get("home", false)) and session.enemies.has(int(payload.get("eid", -1))):
			var chase := session.enemy_world_pos(int(payload["eid"]))
			shot["tx"] = chase.x
			shot["ty"] = chase.y
		var pos := Vector2(float(shot["x"]), float(shot["y"]))
		var dest := Vector2(float(shot["tx"]), float(shot["ty"]))
		var speed := float(shot["speed"])
		pos = pos.move_toward(dest, speed * delta)
		shot["x"] = pos.x
		shot["y"] = pos.y
		shot["age"] = float(shot["age"]) + delta
		if int(payload.get("pierce", 0)) > 0 and _graze(session, shot, pos):
			continue
		if pos.distance_to(dest) <= maxf(8.0, speed * delta) or float(shot["age"]) >= float(shot["life"]):
			_impact(session, shot, dest)
		else:
			keep.append(shot)
	session.bolts = keep


static func _impact(session: TdSession, shot: Dictionary, dest: Vector2) -> void:
	var payload: Dictionary = shot["payload"]
	var op := String(payload.get("op", ""))
	var flags := {
		"from_tower": bool(payload.get("from_tower", false)),
		"crack": bool(payload.get("crack", false)),
	}
	var tower_id := int(payload.get("tower", 0))
	var owner := int(payload.get("owner", 0))
	if op == "hit" or op == "bolt":
		var eid := int(payload.get("eid", -1))
		var already: Array = payload.get("hit", [])
		if eid >= 0 and not (eid in already):
			_hurt(session, eid, float(payload["dmg"]), owner, tower_id, flags)
		_puff(session, hit_kind(int(shot.get("kind", FX_BOLT))), dest, 1.0)
	elif op == "splash":
		var radius := float(payload["radius"])
		var dmg := float(payload["dmg"])
		_splash(session, dest, radius, dmg, owner, tower_id, flags)
		if int(payload.get("cluster", 0)) >= 4:
			for i in 4:
				var spot := dest + Vector2.from_angle(float(i) * TAU / 4.0 + 0.4) * radius * 0.55
				_splash(session, spot, radius * 0.45, dmg * 0.4, owner, tower_id, flags)
		if bool(payload.get("seismic", false)):
			_splash(session, dest, radius * 1.45, dmg * 0.55, owner, tower_id, flags)
		if bool(payload.get("meteor", false)):
			session.zones.append({
				"kind": 1,
				"path": -1,
				"p": 0.0,
				"half": 0.0,
				"until": session.match_time + 3.5,
				"dps": dmg * 0.35,
				"slow": 1.0,
				"tower": tower_id,
				"x": dest.x,
				"y": dest.y,
				"r": radius * 0.7,
			})
		if bool(payload.get("fissure", false)):
			TdFight.lay_fissure(session, int(payload.get("path", 0)), float(payload.get("progress", 0.0)), dmg * 0.4, tower_id)
		_puff(session, FX_BLAST, dest, 1.8 if bool(payload.get("meteor", false)) else 1.5)


static func _graze(session: TdSession, shot: Dictionary, pos: Vector2) -> bool:
	var payload: Dictionary = shot["payload"]
	var hit: Array = payload.get("hit", [])
	for id in session.enemies.keys():
		var eid := int(id)
		if eid in hit:
			continue
		if pos.distance_to(session.enemy_world_pos(eid)) > 20.0:
			continue
		hit.append(eid)
		payload["hit"] = hit
		_puff(session, hit_kind(int(shot.get("kind", FX_BOLT))), pos, 0.75)
		var flags := {
			"from_tower": bool(payload.get("from_tower", false)),
			"crack": bool(payload.get("crack", false)),
		}
		_hurt(session, eid, float(payload.get("dmg", 0.0)), int(payload.get("owner", 0)), int(payload.get("tower", 0)), flags)
		var left := int(payload.get("pierce", 0))
		if left <= 0:
			return true
		payload["pierce"] = left - 1
		return false
	return false


static func _splash(session: TdSession, dest: Vector2, radius: float, dmg: float, owner: int, tower_id: int, flags: Dictionary) -> void:
	var caught: Array[int] = []
	for id in session.enemies.keys():
		if session.enemy_world_pos(int(id)).distance_to(dest) <= radius:
			caught.append(int(id))
	for eid in caught:
		_hurt(session, eid, dmg, owner, tower_id, flags)
	_puff(session, FX_BLAST, dest, 1.15)


static func _hurt(session: TdSession, id: int, amount: float, killer: int = 0, tower_id: int = 0, flags: Dictionary = {}) -> void:
	if amount <= 0.0 or not session.enemies.has(id):
		return
	var hop := -1
	var hop_dmg := 0.0
	if killer > 0 and tower_id <= 0 and not bool(flags.get("from_tower", false)) and not bool(flags.get("reward_arc", false)):
		var raw := amount
		var weapon := "zapper"
		if session.players.has(killer):
			weapon = String(session.players[killer].get("weapon", "zapper"))
		var guns := session.run.self_mul(killer, &"weapon_damage")
		var lightning := session.run.self_mul(killer, &"lightning")
		amount *= guns
		if weapon == "zapper":
			amount *= lightning
		elif lightning > 1.001:
			hop_dmg = raw * guns * (lightning - 1.0)
			hop = _nearest_other(session, id, 110.0)
			if hop < 0:
				amount += hop_dmg
				hop_dmg = 0.0
	var st: Dictionary = session.enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	var incoming := amount
	if bool(flags.get("from_tower", false)) or tower_id > 0:
		var bonus := 1.0
		if float(st.get("brittle_until", 0.0)) > session.match_time:
			bonus *= 1.15
		if float(st.get("mark_until", 0.0)) > session.match_time:
			bonus *= 1.25
		if float(st.get("exposed_until", 0.0)) > session.match_time:
			bonus *= 1.25
		incoming *= bonus
	var dealt := TdElites.mitigate(session, id, incoming, flags, tower_id)
	if bool(flags.get("cap_pct", 0.0)) and data and (data.elite or data.max_hp >= 500.0):
		dealt = minf(dealt, session.enemy_hp_cap(st) * float(flags["cap_pct"]))
	if bool(flags.get("crack", false)):
		st["crack_until"] = session.match_time + 4.0
	if bool(flags.get("no_split", false)):
		st["no_split"] = true
	if bool(flags.get("cinder", false)):
		st["cinder"] = true
	if bool(flags.get("furnace", false)):
		st["furnace"] = true
	if bool(flags.get("mark", false)):
		st["mark_until"] = session.match_time + 4.0
	if bool(flags.get("expose", false)):
		st["exposed_until"] = session.match_time + 5.0
	st["hp"] = float(st["hp"]) - dealt
	if dealt > 0.0:
		if tower_id > 0 and session.towers.has(tower_id):
			session.note_damage(String(session.towers[tower_id]["def_id"]), dealt)
		elif killer > 0:
			session.note_damage("players", dealt)
	TdElites.note(session, id)
	if hop >= 0 and hop_dmg > 0.0 and session.enemies.has(hop):
		_arc(session, session.enemy_world_pos(id), session.enemy_world_pos(hop))
		_hurt(session, hop, hop_dmg, killer, 0, {"reward_arc": true})
	if tower_id > 0 and dealt > 0.0 and session.towers.has(tower_id):
		var per := 1.0
		if session.balance:
			per = session.balance.tower_xp_per_damage
		var at: Vector2 = session.towers[tower_id]["pos"]
		session.grant_tower_xp(tower_id, dealt * per * TdFight.xp_mul_at(session, at))
		session.note_owner_xp(tower_id, "damage", dealt)
	if bool(flags.get("execute", false)) and data and data.ability != &"boss" and float(st["hp"]) > 0.0 and float(st["hp"]) <= session.enemy_hp_cap(st) * 0.2:
		st["hp"] = 0.0
		st["no_split"] = true
		st["scrap_mul"] = float(flags.get("scrap_mul", 1.0))
	if float(st["hp"]) <= 0.0:
		if bool(st.get("glass", false)) and not bool(flags.get("no_chain", false)):
			st["glass"] = false
			var at := session.enemy_world_pos(id)
			for other in session.enemies.keys():
				var oid := int(other)
				if oid == id:
					continue
				if session.enemy_world_pos(oid).distance_to(at) <= 70.0:
					hurt(session, oid, maxf(dealt, 8.0) * 0.55, killer, tower_id, {"from_tower": true, "no_chain": true})
					session.enemies[oid]["freeze_until"] = session.match_time + 0.45
		if bool(st.get("cinder", false)):
			TdFight.cinder_pop(session, id)
		if tower_id > 0 and session.towers.has(tower_id):
			var kill_xp := 12.0
			if session.balance:
				kill_xp = session.balance.tower_xp_per_kill
			session.grant_tower_xp(tower_id, kill_xp * TdFight.xp_mul_at(session, session.towers[tower_id]["pos"]))
			session.note_owner_xp(tower_id, "kill", 1.0)
		session.kill_enemy(id, killer)


static func _touch(session: TdSession, delta: float) -> void:
	var reach := 30.0
	if session.balance:
		reach = session.balance.player_radius + 16.0
	for pid in session.players.keys():
		var pst: Dictionary = session.players[pid]
		if float(pst.get("hp", 1.0)) <= 0.0:
			continue
		var pos: Vector2 = pst["pos"]
		var dps := 0.0
		for eid in session.enemies.keys():
			if pos.distance_to(session.enemy_world_pos(int(eid))) > reach:
				continue
			var data := TdCatalog.enemy(session.enemies[eid]["def_id"])
			if data:
				dps = maxf(dps, data.touch_dps)
		if dps > 0.0:
			pst["hp"] = maxf(float(pst["hp"]) - dps * delta, 0.0)


static func _apply_slow(session: TdSession, id: int, factor: float, seconds: float) -> void:
	if not session.enemies.has(id):
		return
	var st: Dictionary = session.enemies[id]
	var mul := clampf(factor, 0.15, 1.0)
	if float(st.get("slow_until", 0.0)) <= session.match_time or mul < float(st.get("slow_mul", 1.0)):
		st["slow_mul"] = mul
	st["slow_until"] = session.match_time + seconds


static func _apply_burn(session: TdSession, id: int, dps: float, seconds: float) -> void:
	if not session.enemies.has(id) or dps <= 0.0:
		return
	var st: Dictionary = session.enemies[id]
	st["burn_dps"] = maxf(float(st.get("burn_dps", 0.0)), dps)
	st["burn_until"] = maxf(float(st.get("burn_until", 0.0)), session.match_time + seconds)


static func _nearest_other(session: TdSession, skip: int, reach: float) -> int:
	if not session.enemies.has(skip):
		return -1
	var origin := session.enemy_world_pos(skip)
	var best := -1
	var best_d := reach
	for id in session.enemies.keys():
		var eid := int(id)
		if eid == skip:
			continue
		var dist := origin.distance_to(session.enemy_world_pos(eid))
		if dist <= best_d:
			best_d = dist
			best = eid
	return best


static func _nearest(session: TdSession, origin: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach
	for id in session.enemies.keys():
		var dist := origin.distance_to(session.enemy_world_pos(int(id)))
		if dist <= best_d:
			best_d = dist
			best = int(id)
	return best


static func _pick(session: TdSession, origin: Vector2, reach: float, priority: int) -> int:
	var best := -1
	var best_score := 0.0
	var have := false
	for id in session.enemies.keys():
		var eid := int(id)
		var pos := session.enemy_world_pos(eid)
		var dist := origin.distance_to(pos)
		if dist > reach:
			continue
		if not TdRules.los_clear(session.layout, origin, pos):
			continue
		var st: Dictionary = session.enemies[eid]
		var score := _score(priority, st, dist)
		if not have or _better(priority, score, best_score):
			have = true
			best = eid
			best_score = score
	return best


static func _score(priority: int, st: Dictionary, dist: float) -> float:
	if priority == TdRules.PRIORITY_CLOSEST or priority == TdRules.PRIORITY_LAST:
		if priority == TdRules.PRIORITY_CLOSEST:
			return dist
		return float(st["progress"])
	if priority == TdRules.PRIORITY_STRONGEST:
		return float(st["hp"])
	return float(st["progress"])


static func hit_kind(shot_kind: int) -> int:
	match shot_kind:
		FX_ZAP:
			return FX_HIT_ZAP
		FX_LANCE:
			return FX_HIT_LANCE
		FX_GOLD:
			return FX_HIT_GOLD
		FX_SHELL:
			return FX_BLAST
		_:
			return FX_HIT_BOLT


static func _better(priority: int, score: float, best: float) -> bool:
	if priority == TdRules.PRIORITY_CLOSEST or priority == TdRules.PRIORITY_LAST:
		return score < best
	return score > best


static func _launch(session: TdSession, kind: int, origin: Vector2, dest: Vector2, speed: float, payload: Dictionary) -> void:
	var travel := origin.distance_to(dest) / maxf(speed, 1.0)
	session.bolts.append({
		"kind": kind,
		"x": origin.x,
		"y": origin.y,
		"tx": dest.x,
		"ty": dest.y,
		"speed": speed,
		"age": 0.0,
		"life": travel + 0.35,
		"payload": payload,
	})


static func _arc(session: TdSession, a: Vector2, b: Vector2) -> void:
	session.impacts.append({
		"kind": FX_ARC,
		"x": a.x,
		"y": a.y,
		"tx": b.x,
		"ty": b.y,
		"age": 0.0,
		"life": 0.5,
		"speed": 0.0,
		"scale": 1.0,
	})


static func _puff(session: TdSession, kind: int, at: Vector2, scale: float) -> void:
	_puff_span(session, kind, at, at, scale)


static func _puff_span(session: TdSession, kind: int, a: Vector2, b: Vector2, scale: float) -> void:
	session.impacts.append({
		"kind": kind,
		"x": a.x,
		"y": a.y,
		"tx": b.x,
		"ty": b.y,
		"age": 0.0,
		"life": 0.5,
		"speed": 0.0,
		"scale": scale,
	})


static func _rebuild_fx(session: TdSession, delta: float) -> void:
	var live: Array[Dictionary] = []
	for bolt in session.bolts:
		live.append({
			"kind": int(bolt["kind"]),
			"x": float(bolt["x"]),
			"y": float(bolt["y"]),
			"tx": float(bolt["tx"]),
			"ty": float(bolt["ty"]),
			"age": float(bolt["age"]),
			"life": float(bolt["life"]),
			"speed": float(bolt["speed"]),
			"scale": 1.0,
		})
	var kept: Array[Dictionary] = []
	for puff in session.impacts:
		puff["age"] = float(puff["age"]) + delta
		if float(puff["age"]) < float(puff["life"]):
			kept.append(puff)
			live.append(puff)
	session.impacts = kept
	while live.size() > FX_CAP:
		var drop := 0
		for i in live.size():
			if int(live[i].get("kind", 0)) != FX_POP:
				drop = i
				break
		live.remove_at(drop)
	session.fx = live
