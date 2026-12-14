class_name TdElites
extends RefCounted
## Host-side elite and boss tricks. Shield, burst, aura, and the boss pulse
## change the same enemy records the snapshot already replicates.

static var _queued: Array[Dictionary] = []


static func tick(session: TdSession, delta: float) -> void:
	_clocks(session, delta)
	var ids: Array = session.enemies.keys()
	for id in ids:
		_one(session, int(id), delta)
	flush(session)


static func drop() -> void:
	_queued.clear()


static func flush(session: TdSession) -> void:
	if _queued.is_empty():
		return
	var jobs := _queued.duplicate()
	_queued.clear()
	for job in jobs:
		var count := int(job["count"])
		for i in count:
			var along := maxf(float(job["progress"]) - float(i) * 0.035, 0.0)
			session.spawn_enemy(job["enemy_id"], int(job["path"]), along, -1.0, 0.0)


static func mitigate(session: TdSession, id: int, amount: float, flags: Dictionary, tower_id: int = 0) -> float:
	if amount <= 0.0 or not session.enemies.has(id):
		return 0.0
	var st: Dictionary = session.enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	var dealt := amount
	if not bool(flags.get("ignore_armor", false)):
		var armor := data.armor if data else 0.0
		if float(st.get("crack_until", 0.0)) > session.match_time:
			armor = 0.0
		if _pierces(data, _role_of(session, flags, tower_id)):
			armor = 0.0
		dealt *= 1.0 - clampf(armor, 0.0, 0.85)
	var shield := float(st.get("shield", 0.0))
	if shield > 0.0 and not bool(flags.get("ignore_shield", false)):
		var use := minf(shield, dealt)
		st["shield"] = shield - use
		dealt -= use
		if data and data.ability == &"shield":
			st["shield_delay"] = data.ability_c
		if float(st["shield"]) <= 0.05:
			st["shield"] = 0.0
	return maxf(dealt, 0.0)


static func note(session: TdSession, id: int) -> void:
	if not session.enemies.has(id):
		return
	var st: Dictionary = session.enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	if data == null or data.ability != &"boss" or data.phase_at.is_empty():
		return
	var ratio := float(st["hp"]) / session.enemy_hp_cap(st)
	var phase := 0
	for threshold in data.phase_at:
		if ratio <= float(threshold):
			phase += 1
	var prev := int(st.get("phase", 0))
	if phase <= prev:
		return
	st["phase"] = phase
	for _step in range(prev, phase):
		_queue_minions(st, data)
	st["pulse_cd"] = minf(float(st.get("pulse_cd", 1.0)), 1.4)
	session.announce_kind = 2
	session.announce_left = 2.4


static func on_boss_down(session: TdSession) -> void:
	if session.telegraph_left > 0.0:
		session.telegraph_left = 0.0
	session.announce_kind = 5
	session.announce_left = 3.4


static func _clocks(session: TdSession, delta: float) -> void:
	if session.announce_left > 0.0:
		session.announce_left = maxf(session.announce_left - delta, 0.0)
	if session.telegraph_left > 0.0:
		session.telegraph_left = maxf(session.telegraph_left - delta, 0.0)
		if session.telegraph_left <= 0.0:
			var dur := 3.0
			var boss := _living_boss(session)
			if boss >= 0:
				var data := TdCatalog.enemy(session.enemies[boss]["def_id"])
				if data:
					dur = data.ability_c
			session.lock_left = dur
			session.announce_kind = 4
			session.announce_left = dur
	elif session.lock_left > 0.0:
		session.lock_left = maxf(session.lock_left - delta, 0.0)


static func _one(session: TdSession, id: int, delta: float) -> void:
	if not session.enemies.has(id):
		return
	var st: Dictionary = session.enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	if data == null:
		return
	match data.ability:
		&"shield":
			_shield(session, st, data, delta)
		&"burst":
			_burst(session, st, data, delta)
		&"aura":
			_aura(session, id, st, data, delta)
		&"boss":
			note(session, id)
			_pulse(session, st, data, delta)


static func _shield(session: TdSession, st: Dictionary, data: TdEnemyDef, delta: float) -> void:
	var delay := float(st.get("shield_delay", 0.0))
	if delay > 0.0:
		st["shield_delay"] = maxf(delay - delta, 0.0)
		return
	var cap := float(st.get("shield_max", data.ability_a))
	var pool := float(st.get("shield", 0.0))
	if pool < cap:
		st["shield"] = minf(pool + data.ability_b * delta, cap)


static func _burst(session: TdSession, st: Dictionary, data: TdEnemyDef, delta: float) -> void:
	if float(st.get("burst_until", 0.0)) > session.match_time:
		return
	st["burst_cd"] = float(st.get("burst_cd", 0.0)) - delta
	if float(st["burst_cd"]) > 0.0:
		return
	st["burst_until"] = session.match_time + data.ability_b
	st["burst_mul"] = maxf(data.ability_a, 1.0)
	st["burst_cd"] = data.ability_c


static func _aura(session: TdSession, id: int, st: Dictionary, data: TdEnemyDef, delta: float) -> void:
	var at := session.enemy_world_pos(id)
	var radius := data.ability_a
	var heal := data.ability_b * delta
	var mul := 1.0 + maxf(data.ability_c, 0.0)
	for other in session.enemies.keys():
		var oid := int(other)
		if oid == id:
			continue
		if at.distance_to(session.enemy_world_pos(oid)) > radius:
			continue
		var foe: Dictionary = session.enemies[oid]
		var kind := TdCatalog.enemy(foe["def_id"])
		if kind == null or kind.ability == &"boss":
			continue
		foe["hp"] = minf(float(foe["hp"]) + heal, session.enemy_hp_cap(foe))
		foe["boost_until"] = session.match_time + 0.35
		foe["boost_mul"] = mul


static func _pulse(session: TdSession, st: Dictionary, data: TdEnemyDef, delta: float) -> void:
	if session.telegraph_left > 0.0 or session.lock_left > 0.0:
		return
	# Walk in from the lane entrance. The clock can finish off-screen,
	# but the telegraph waits until the crown is below the HUD.
	if not _boss_visible(session, st, data):
		st["pulse_cd"] = maxf(float(st.get("pulse_cd", 0.0)) - delta, 0.0)
		return
	if not bool(st.get("entered", false)):
		st["entered"] = true
		if float(st.get("pulse_cd", 0.0)) > 0.8:
			session.announce_kind = 1
			session.announce_left = minf(float(st["pulse_cd"]), 2.4)
	st["pulse_cd"] = float(st.get("pulse_cd", 0.0)) - delta
	if float(st["pulse_cd"]) > 0.0:
		return
	var phase := int(st.get("phase", 0))
	var period := data.ability_a
	if phase >= 2:
		period *= 0.55
	elif phase == 1:
		period *= 0.75
	session.telegraph_left = data.ability_b
	session.announce_kind = 3
	session.announce_left = data.ability_b
	st["pulse_cd"] = maxf(period, data.ability_b + 0.4)


static func _boss_visible(session: TdSession, st: Dictionary, data: TdEnemyDef) -> bool:
	var at := session.sample(int(st["path"]), float(st["progress"]))
	return TdEnemyView.crown_world_y(data, at.y) >= session.hud_floor_y()


static func _queue_minions(st: Dictionary, data: TdEnemyDef) -> void:
	if data.minion_id == &"" or data.minion_count <= 0:
		return
	_queued.append({
		"enemy_id": data.minion_id,
		"path": int(st["path"]),
		"progress": maxf(float(st["progress"]) - 0.05, 0.0),
		"count": data.minion_count,
	})


static func _living_boss(session: TdSession) -> int:
	for id in session.enemies.keys():
		var data := TdCatalog.enemy(session.enemies[id]["def_id"])
		if data and data.ability == &"boss":
			return int(id)
	return -1


static func _role_of(session: TdSession, flags: Dictionary, tower_id: int) -> String:
	var role := String(flags.get("role", ""))
	if role != "":
		return role
	if tower_id > 0 and session.towers.has(tower_id):
		var data := TdCatalog.tower(session.towers[tower_id]["def_id"])
		if data:
			return String(data.role)
	return ""


static func _pierces(data: TdEnemyDef, role: String) -> bool:
	if data == null or role == "":
		return false
	if role == String(data.pierce_role):
		return true
	return data.pierce_role_b != &"" and role == String(data.pierce_role_b)
