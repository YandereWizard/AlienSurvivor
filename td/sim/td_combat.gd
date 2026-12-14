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


static func tick(session: TdSession, delta: float) -> void:
	_burns(session, delta)
	_touch(session, delta)
	_player_shots(session, delta)
	_tower_shots(session, delta)
	_projectiles(session, delta)
	_rebuild_fx(session, delta)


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
		var pos := Vector2(float(shot["x"]), float(shot["y"]))
		var dest := Vector2(float(shot["tx"]), float(shot["ty"]))
		var speed := float(shot["speed"])
		pos = pos.move_toward(dest, speed * delta)
		shot["x"] = pos.x
		shot["y"] = pos.y
		shot["age"] = float(shot["age"]) + delta
		if pos.distance_to(dest) <= maxf(8.0, speed * delta) or float(shot["age"]) >= float(shot["life"]):
			_impact(session, shot, dest)
		else:
			keep.append(shot)
	session.bolts = keep


static func _impact(session: TdSession, shot: Dictionary, dest: Vector2) -> void:
	var payload: Dictionary = shot["payload"]
	var op := String(payload.get("op", ""))
	if op == "hit":
		_hurt(session, int(payload["eid"]), float(payload["dmg"]), int(payload.get("owner", 0)))
		_puff(session, FX_BLAST, dest, 1.1)
	elif op == "splash":
		var radius := float(payload["radius"])
		var caught: Array[int] = []
		for id in session.enemies.keys():
			if session.enemy_world_pos(int(id)).distance_to(dest) <= radius:
				caught.append(int(id))
		for eid in caught:
			_hurt(session, eid, float(payload["dmg"]))
		_puff(session, FX_BLAST, dest, 1.6)


static func _hurt(session: TdSession, id: int, amount: float, killer: int = 0) -> void:
	if amount <= 0.0 or not session.enemies.has(id):
		return
	var st: Dictionary = session.enemies[id]
	st["hp"] = float(st["hp"]) - amount
	if float(st["hp"]) <= 0.0:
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
	while live.size() > 24:
		live.pop_front()
	session.fx = live
