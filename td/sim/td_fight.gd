class_name TdFight
extends RefCounted
## Host combat for upgrade tags, evolutions, weapons, and abilities.
## TdCombat still moves projectiles and copies the draw list.

const SURGE_RADIUS := 220.0
const TILE := 32.0
const REVIVE_RANGE := 46.0
const REVIVE_TIME := 3.0
const LIFELINE_CHANNEL := 1.5
const LIFELINE_RADIUS := 192.0


static func tick(session: TdSession, delta: float) -> void:
	TdElites.tick(session, delta)
	_zones(session, delta)
	_burns(session, delta)
	_players(session, delta)
	_towers(session, delta)
	_revives(session, delta)
	_touch(session, delta)
	TdElites.flush(session)


static func try_cast(session: TdSession, peer: int) -> bool:
	if session.paused or session.defeated or session.reward_open or not session.players.has(peer):
		return false
	var st: Dictionary = session.players[peer]
	if float(st.get("hp", 1.0)) <= 0.0:
		return false
	if float(st.get("ability_cd", 0.0)) > 0.0:
		return false
	var weapon := String(st.get("weapon", "zapper"))
	var ab := TdProgress.ability(weapon)
	var mods := _weapon_mods(st)
	var cd := float(ab["cd"]) * float(mods.get("cd", 1.0)) * session.run.self_mul(peer, &"ability_cd")
	var dur := float(ab["dur"])
	if weapon == "zapper":
		dur += float(mods.get("surge", 0.0))
	elif weapon == "disintegrator":
		dur += float(mods.get("beam_dur", 0.0))
	st["ability_cd"] = cd
	st["ability_t"] = dur
	st["ability_aim"] = st.get("aim", Vector2.RIGHT)
	st["beam_tick"] = 0.0
	if weapon == "zapper":
		_surge(session, st, dur)
	elif weapon == "probe":
		_lifeline(session, peer, mods)
	_puff(session, TdCombat.FX_SURGE, st["pos"], st["pos"], 1.4 if weapon == "zapper" else 1.0)
	return true


static func xp_mul_at(session: TdSession, at: Vector2) -> float:
	var best := 1.0
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		if float(st.get("hp", 1.0)) <= 0.0:
			continue
		var mods := _weapon_mods(st)
		var bonus := float(mods.get("link_xp", 1.0))
		var reach := float(mods.get("link_range", 0.0))
		if bonus > best and reach > 0.0 and at.distance_to(st["pos"]) <= reach:
			best = bonus
	return best


static func in_fissure(session: TdSession, st: Dictionary) -> bool:
	for zone in session.zones:
		if int(zone.get("kind", 0)) != 2:
			continue
		if int(zone.get("path", -1)) != int(st.get("path", -2)):
			continue
		if absf(float(st.get("progress", 0.0)) - float(zone.get("p", 0.0))) <= float(zone.get("half", 0.06)):
			return true
	return false


static func scrap_extra(session: TdSession, killer: int, at: Vector2, base_gain: int, data: TdEnemyDef) -> void:
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		if String(st.get("weapon", "")) != "probe":
			continue
		var mods := _weapon_mods(st)
		var fetch := TdProgress.flag(mods, "fetch")
		var magnet := float(mods.get("magnet", 0.0))
		var near := fetch or (magnet > 0.0 and _drone_near(st, at, magnet))
		if not near:
			continue
		var mul := float(mods.get("scrap", 1.0))
		var bonus := int(round(float(base_gain) * mul))
		var extra := bonus if int(id) != killer else maxi(bonus - base_gain, 0)
		if extra > 0:
			st["scrap"] = int(st.get("scrap", 0)) + extra
		if fetch and data and float(mods.get("team", 0.0)) > 0.0:
			session.team_xp += int(round(float(data.xp) * float(mods["team"])))


static func _weapon_mods(st: Dictionary) -> Dictionary:
	return TdProgress.mods_for("weapon", String(st.get("weapon", "zapper")), TdProgress.paths_of(st))


static func _players(session: TdSession, delta: float) -> void:
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		if float(st.get("ability_cd", 0.0)) > 0.0:
			st["ability_cd"] = maxf(float(st["ability_cd"]) - delta, 0.0)
		if float(st.get("ability_t", 0.0)) > 0.0:
			st["ability_t"] = maxf(float(st["ability_t"]) - delta, 0.0)
		if float(st.get("hp", 1.0)) <= 0.0:
			continue
		_aim(session, st)
		var weapon := String(st.get("weapon", "zapper"))
		var mods := _weapon_mods(st)
		_shields(session, int(id), st, mods, delta)
		_heals(session, int(id), st, mods, delta)
		if weapon == "probe" and float(st.get("ability_t", 0.0)) > 0.0:
			_lifeline_heal(session, st, delta)
		if weapon == "disintegrator" and float(st.get("ability_t", 0.0)) > 0.0:
			_annihilate(session, int(id), st, mods, delta)
		match weapon:
			"disintegrator":
				_beam(session, int(id), st, mods, delta)
			"probe":
				_drones(session, int(id), st, mods, delta)
			_:
				_zapper(session, int(id), st, mods, delta)


static func _aim(session: TdSession, st: Dictionary) -> void:
	var origin: Vector2 = st["pos"]
	var who := TdCatalog.character(st.get("char_id", &"pebble"))
	var reach := who.shot_range if who else 210.0
	var mods := _weapon_mods(st)
	if String(st.get("weapon", "")) == "disintegrator":
		reach *= float(mods.get("range", 1.0))
	var target := TdCombat._nearest(session, origin, reach)
	if target >= 0:
		var aim := session.enemy_world_pos(target) - origin
		if aim.length_squared() > 1.0:
			st["aim"] = aim.normalized()
			st["face"] = 1.0 if aim.x >= 0.0 else -1.0
			return
	var inp: Vector2 = st.get("input", Vector2.ZERO)
	if absf(inp.x) > 0.1:
		st["face"] = signf(inp.x)
	st["aim"] = Vector2(float(st.get("face", 1.0)), 0.0)


static func _zapper(session: TdSession, peer: int, st: Dictionary, mods: Dictionary, delta: float) -> void:
	st["shot_cd"] = float(st.get("shot_cd", 0.0)) - delta
	if float(st["shot_cd"]) > 0.0:
		return
	var who := TdCatalog.character(st.get("char_id", &"pebble"))
	if who == null:
		return
	var origin: Vector2 = st["pos"]
	var target := TdCombat._nearest(session, origin, who.shot_range)
	if target < 0:
		return
	var rate := float(mods.get("rate", 1.0))
	st["shot_cd"] = who.shot_interval / maxf(rate, 0.2)
	st["shots"] = int(st.get("shots", 0)) + 1
	var dmg := who.shot_damage * float(mods.get("damage", 1.0))
	var pierce := int(mods.get("pierce", 0))
	var crack := TdProgress.flag(mods, "crack")
	var rail_every := int(mods.get("rail", 0))
	var kind := TdCombat.FX_ZAP
	if rail_every > 0 and int(st["shots"]) % rail_every == 0:
		pierce = maxi(pierce, 6)
		dmg *= 3.0
		crack = true
		kind = TdCombat.FX_LANCE
	var aim: Vector2 = session.enemy_world_pos(target) - origin
	var volley := maxi(int(mods.get("volley", 1)), 1)
	var fan := TdProgress.flag(mods, "fan")
	for i in volley:
		var dir := aim
		if volley > 1:
			var spread := 0.16 if fan else 0.05
			var ang := dir.angle() + (float(i) - (float(volley) - 1.0) * 0.5) * spread
			dir = Vector2.from_angle(ang) * maxf(dir.length(), 12.0)
		var muzzle := origin + Vector2(18.0 * signf(dir.x if absf(dir.x) > 0.01 else float(st.get("face", 1.0))), -28.0)
		TdCombat._launch(session, kind, muzzle, muzzle + dir, who.shot_speed, {
			"op": "bolt",
			"eid": target,
			"dmg": dmg,
			"owner": peer,
			"pierce": pierce,
			"crack": crack,
			"hit": [],
		})


static func _beam(session: TdSession, peer: int, st: Dictionary, mods: Dictionary, delta: float) -> void:
	st["shot_cd"] = float(st.get("shot_cd", 0.0)) - delta
	if float(st["shot_cd"]) > 0.0:
		return
	var who := TdCatalog.character(st.get("char_id", &"pebble"))
	if who == null:
		return
	var reach := who.shot_range * float(mods.get("range", 1.0))
	var origin: Vector2 = st["pos"] + Vector2(0, -20)
	var aim: Vector2 = st.get("aim", Vector2.RIGHT)
	var victims := _line_targets(session, origin, aim, reach, 26.0 if TdProgress.flag(mods, "line") else 0.0)
	if victims.is_empty():
		return
	st["shot_cd"] = 0.16
	var focus := int(victims[0])
	if int(st.get("beam_id", -1)) == focus:
		st["beam_t"] = float(st.get("beam_t", 0.0)) + 0.16
	else:
		st["beam_id"] = focus
		st["beam_t"] = 0.0
	var ramp_max := float(mods.get("ramp", 1.0))
	var ramp := 1.0
	if ramp_max > 1.0:
		ramp = lerpf(1.0, ramp_max, clampf(float(st["beam_t"]) / 1.6, 0.0, 1.0))
	var dmg := who.shot_damage * 0.5 * float(mods.get("damage", 1.0)) * ramp
	var far: Vector2 = origin
	for eid in victims:
		_gun_hit(session, int(eid), dmg, peer, mods, true)
		far = session.enemy_world_pos(int(eid))
	_puff(session, TdCombat.FX_BEAM, origin, far, 1.0)


static func _annihilate(session: TdSession, peer: int, st: Dictionary, mods: Dictionary, delta: float) -> void:
	st["beam_tick"] = float(st.get("beam_tick", 0.0)) - delta
	if float(st["beam_tick"]) > 0.0:
		return
	st["beam_tick"] = 0.2
	var who := TdCatalog.character(st.get("char_id", &"pebble"))
	var dmg := (who.shot_damage if who else 9.0) * 6.0 * float(mods.get("damage", 1.0))
	var origin: Vector2 = st["pos"] + Vector2(0, -16)
	var aim: Vector2 = st.get("ability_aim", st.get("aim", Vector2.RIGHT))
	var victims := _line_targets(session, origin, aim, 520.0, 36.0)
	var far := origin + aim.normalized() * 520.0
	for eid in victims:
		var cap := 0.03 if _is_elite(session, int(eid)) else 0.0
		TdCombat.hurt(session, int(eid), dmg, peer, 0, {
			"ignore_armor": true,
			"no_split": true,
			"expose": true,
			"cap_pct": cap,
		})
	_puff(session, TdCombat.FX_BEAM, origin, far, 2.2)


static func drone_point(origin: Vector2, index: int, count: int, time: float) -> Vector2:
	# Wide and low, so the probes circle the hips instead of the helmet.
	var ang := time * 2.2 + float(index) * TAU / float(maxi(count, 1))
	return origin + Vector2(cos(ang) * 96.0, sin(ang) * 46.0 + 26.0)


static func _drones(session: TdSession, peer: int, st: Dictionary, mods: Dictionary, delta: float) -> void:
	var count := maxi(int(mods.get("drones", 1)), 1)
	var rate := float(mods.get("drone_rate", 1.0))
	st["shot_cd"] = float(st.get("shot_cd", 0.0)) - delta
	var origin: Vector2 = st["pos"]
	var who := TdCatalog.character(st.get("char_id", &"pebble"))
	var dmg := (who.shot_damage if who else 9.0) * 0.55
	for i in count:
		var at := drone_point(origin, i, count, session.match_time)
		if TdProgress.flag(mods, "ram"):
			var ram := TdCombat._nearest(session, at, 22.0)
			if ram >= 0:
				TdCombat.hurt(session, ram, dmg * 1.4 * delta, peer, 0, {})
		if float(st["shot_cd"]) <= 0.0:
			var target := TdCombat._nearest(session, at, 170.0)
			if target >= 0:
				TdCombat._launch(session, TdCombat.FX_ZAP, at, session.enemy_world_pos(target), 720.0, {
					"op": "bolt",
					"eid": target,
					"dmg": dmg,
					"owner": peer,
					"pierce": 0,
					"hit": [],
				})
	if float(st["shot_cd"]) <= 0.0:
		st["shot_cd"] = 0.55 / maxf(rate, 0.2)


static func _gun_hit(session: TdSession, eid: int, dmg: float, peer: int, mods: Dictionary, beam: bool) -> void:
	var flags := {
		"crack": TdProgress.flag(mods, "crack"),
		"execute": TdProgress.flag(mods, "execute"),
		"no_split": beam,
		"scrap_mul": float(mods.get("scrap", 1.0)) if TdProgress.flag(mods, "execute") or TdProgress.flag(mods, "erase") else 1.0,
	}
	TdCombat.hurt(session, eid, dmg, peer, 0, flags)


static func _line_targets(session: TdSession, origin: Vector2, aim: Vector2, reach: float, width: float) -> Array:
	var dir := aim.normalized() if aim.length_squared() > 0.01 else Vector2.RIGHT
	var end := origin + dir * reach
	var found: Array = []
	for id in session.enemies.keys():
		var pos := session.enemy_world_pos(int(id))
		if width <= 0.0:
			if origin.distance_to(pos) <= reach and (pos - origin).dot(dir) > 0.0:
				if found.is_empty() or origin.distance_to(pos) < origin.distance_to(session.enemy_world_pos(int(found[0]))):
					found = [int(id)]
			continue
		if _dist_to_segment(pos, origin, end) <= width and (pos - origin).dot(dir) > -8.0:
			found.append(int(id))
	return found


static func _shields(session: TdSession, peer: int, st: Dictionary, mods: Dictionary, delta: float) -> void:
	if not TdProgress.flag(mods, "shield"):
		return
	st["shield_cd"] = float(st.get("shield_cd", 0.0)) - delta
	if int(st.get("shield", 0)) > 0 or float(st["shield_cd"]) > 0.0:
		return
	st["shield"] = 1
	st["shield_cd"] = 10.0
	var ally := _nearest_ally(session, peer, st["pos"], 420.0)
	if ally >= 0 and int(session.players[ally].get("shield", 0)) <= 0:
		session.players[ally]["shield"] = 1


static func _heals(session: TdSession, peer: int, st: Dictionary, mods: Dictionary, delta: float) -> void:
	var self_rate := float(mods.get("heal", 0.0))
	if self_rate > 0.0:
		_heal_player(session, peer, self_rate * delta)
	var ally_rate := float(mods.get("heal_ally", 0.0))
	if ally_rate <= 0.0:
		return
	for id in session.players.keys():
		if int(id) == peer:
			continue
		var other: Dictionary = session.players[id]
		if float(other.get("hp", 0.0)) <= 0.0:
			continue
		if (other["pos"] as Vector2).distance_to(st["pos"]) <= 140.0:
			_heal_player(session, int(id), ally_rate * delta)


static func _lifeline_heal(session: TdSession, st: Dictionary, delta: float) -> void:
	for id in session.players.keys():
		var other: Dictionary = session.players[id]
		if float(other.get("hp", 0.0)) <= 0.0:
			continue
		if (other["pos"] as Vector2).distance_to(st["pos"]) <= LIFELINE_RADIUS:
			_heal_player(session, int(id), 0.06 * delta)


static func _heal_player(session: TdSession, peer: int, fraction: float) -> void:
	if not session.players.has(peer) or fraction <= 0.0:
		return
	var st: Dictionary = session.players[peer]
	var cap := TdRewards.player_max_hp(st)
	var hp := float(st.get("hp", 0.0))
	if hp <= 0.0:
		return
	st["hp"] = minf(hp + cap * fraction, cap)


static func _surge(session: TdSession, st: Dictionary, dur: float) -> void:
	var origin: Vector2 = st["pos"]
	for id in session.towers.keys():
		var tower: Dictionary = session.towers[id]
		if (tower["pos"] as Vector2).distance_to(origin) > SURGE_RADIUS:
			continue
		var until := session.match_time + dur
		tower["surge_until"] = maxf(float(tower.get("surge_until", 0.0)), until)


static func _lifeline(session: TdSession, peer: int, mods: Dictionary) -> void:
	var mul := float(mods.get("revive", 1.0))
	if mul <= 0.0:
		mul = 1.0
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		if float(st.get("hp", 1.0)) > 0.0:
			continue
		var channel := LIFELINE_CHANNEL * mul
		st["revive_need"] = channel
		st["revive_at"] = session.match_time + channel
		_puff(session, TdCombat.FX_HEAL, session.players[peer]["pos"], st["pos"], 1.4)


static func _revives(session: TdSession, delta: float) -> void:
	if session.defeated:
		return
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		if float(st.get("hp", 1.0)) > 0.0:
			st["rev_acc"] = 0.0
			continue
		if float(st.get("revive_at", 0.0)) > 0.0 and session.match_time >= float(st["revive_at"]):
			_stand(session, int(id))
			continue
		var helper := _nearest_ally(session, int(id), st["pos"], REVIVE_RANGE)
		if helper < 0:
			st["rev_acc"] = maxf(float(st.get("rev_acc", 0.0)) - delta, 0.0)
			continue
		var mul := float(_weapon_mods(session.players[helper]).get("revive", 1.0))
		if mul <= 0.0:
			mul = 1.0
		st["rev_acc"] = float(st.get("rev_acc", 0.0)) + delta
		if float(st["rev_acc"]) >= REVIVE_TIME * mul:
			_stand(session, int(id))


static func _stand(session: TdSession, peer: int) -> void:
	if not session.players.has(peer):
		return
	var st: Dictionary = session.players[peer]
	var cap := TdRewards.player_max_hp(st)
	var frac := 0.4
	if session.balance:
		frac = session.balance.wipe_revive_hp_fraction
	st["hp"] = cap * frac
	st["rev_acc"] = 0.0
	st["revive_at"] = 0.0
	_puff(session, TdCombat.FX_HEAL, st["pos"], st["pos"], 1.2)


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
			session.damage_player(int(pid), dps * delta)


static func _towers(session: TdSession, delta: float) -> void:
	if session.lock_left > 0.0:
		return
	for id in session.towers.keys():
		var tower: Dictionary = session.towers[id]
		var data := TdCatalog.tower(tower["def_id"])
		if data == null:
			continue
		var tiers := TdProgress.paths_of(tower)
		var mods := TdProgress.mods_for("tower", String(data.id), tiers)
		var evo := _evo_id(tower, data)
		_passive(session, int(id), tower, data, mods, evo, delta)
		if evo in ["mothership", "aurora", "plasma", "wyrm", "sun"]:
			continue
		tower["cd"] = float(tower.get("cd", 0.0)) - delta
		if float(tower["cd"]) > 0.0:
			continue
		var owner := int(tower.get("owner", 0))
		var kind_id := String(data.id)
		var reach := data.range_px * float(mods.get("range", 1.0)) * session.run.team_mul(&"tower_range")
		reach *= 1.0 + session.perk_amount(owner, "range", kind_id)
		if evo == "skewer":
			reach = maxf(reach, 720.0)
		var prefer := TdProgress.flag(mods, "juice")
		var target := _pick(session, tower["pos"], reach, int(tower.get("priority", 0)), prefer)
		if target < 0:
			continue
		var level_rate := TdRules.level_rate_mul(int(tower.get("level", 1)))
		level_rate *= 1.0 + session.perk_amount(owner, "rate", kind_id)
		var rate := data.fire_rate * float(mods.get("rate", 1.0)) * rate_mul(session, tower) * level_rate
		var interval := 1.0 / maxf(rate, 0.05)
		if evo == "skewer":
			interval = 2.0 / maxf(rate_mul(session, tower) * level_rate, 0.25)
		tower["cd"] = interval
		tower["shots"] = int(tower.get("shots", 0)) + 1
		if evo == "skewer":
			_skewer(session, int(id), tower, data, mods, target)
		else:
			_shoot(session, int(id), tower, data, mods, evo, target)


static func rate_mul(session: TdSession, tower: Dictionary) -> float:
	var mul := session.run.team_mul(&"attack_speed")
	if float(tower.get("surge_until", 0.0)) > session.match_time:
		mul *= 1.4
	var origin: Vector2 = tower["pos"]
	var best := 1.0
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		if float(st.get("hp", 1.0)) <= 0.0:
			continue
		var mods := _weapon_mods(st)
		var bonus := float(mods.get("link_rate", 1.0))
		var reach := float(mods.get("link_range", 0.0))
		if bonus > best and origin.distance_to(st["pos"]) <= reach:
			best = bonus
	mul *= best
	var cryo := false
	var aurora := false
	for id in session.towers.keys():
		var other: Dictionary = session.towers[id]
		if other == tower:
			continue
		var dist := origin.distance_to(other["pos"])
		var od := TdCatalog.tower(other["def_id"])
		if od == null:
			continue
		var om := TdProgress.mods_for("tower", String(od.id), TdProgress.paths_of(other))
		if not cryo and float(om.get("cryo", 0.0)) > 1.0 and dist <= 170.0:
			mul *= float(om["cryo"])
			cryo = true
		if not aurora and _evo_id(other, od) == "aurora" and dist <= od.range_px * float(om.get("range", 1.0)):
			mul *= 1.2
			aurora = true
	return mul


static func _evo_id(tower: Dictionary, data: TdTowerDef) -> String:
	var idx := int(tower.get("evo", -1))
	if idx < 0 or data == null:
		return ""
	var spec := TdProgress.evo_spec(String(data.id), idx)
	return String(spec.get("id", ""))


static func _shoot(session: TdSession, tid: int, tower: Dictionary, data: TdTowerDef, mods: Dictionary, evo: String, target: int) -> void:
	var origin := _muzzle(tower["pos"], String(data.id), int(tower.get("shots", 0)))
	var aim := session.enemy_world_pos(target)
	var dmg := scaled(session, tower, data.damage * float(mods.get("damage", 1.0)))
	var kind := TdCombat.FX_BOLT
	if float(tower.get("surge_until", 0.0)) > session.match_time:
		kind = TdCombat.FX_GOLD
	match data.role:
		&"splash":
			_shell(session, tid, data, mods, evo, origin, aim, target, dmg)
		&"slow":
			_frost_shot(session, tid, data, mods, origin, target, dmg)
		&"chain":
			_chain(session, tid, tower, data, mods, origin, target, dmg, int(tower.get("shots", 0)))
		&"dot":
			_flame_shot(session, tid, data, mods, origin, target, dmg)
		_:
			_gun_volley(session, tid, tower, data, mods, origin, aim, target, dmg, kind)
	if TdProgress.flag(mods, "drone"):
		var drone_at := (tower["pos"] as Vector2) + Vector2(34, -96)
		var extra := _pick(session, drone_at, data.range_px, TdRules.PRIORITY_CLOSEST, true)
		if extra < 0:
			extra = target
		_gun_volley(session, tid, tower, data, mods, drone_at, session.enemy_world_pos(extra), extra, dmg * 0.65, TdCombat.FX_BOLT)


static func _gun_volley(session: TdSession, tid: int, tower: Dictionary, data: TdTowerDef, mods: Dictionary, origin: Vector2, aim: Vector2, target: int, dmg: float, kind: int) -> void:
	var volley := maxi(int(mods.get("volley", 1)), 1)
	var pierce := int(mods.get("pierce", 0))
	var home := TdProgress.flag(mods, "home")
	var crack := TdProgress.flag(mods, "crack")
	if TdProgress.flag(mods, "rail"):
		kind = TdCombat.FX_LANCE
	var speed := data.projectile_speed if data.projectile_speed > 1.0 else 900.0
	var dir := aim - origin
	for i in volley:
		var ang := dir.angle()
		if volley > 1:
			ang += (float(i) - (float(volley) - 1.0) * 0.5) * 0.08
		var dest := origin + Vector2.from_angle(ang) * maxf(dir.length(), 24.0)
		TdCombat._launch(session, kind, origin, dest, speed, {
			"op": "bolt",
			"eid": target,
			"dmg": dmg,
			"tower": tid,
			"pierce": pierce,
			"crack": crack,
			"home": home,
			"from_tower": true,
			"hit": [],
		})


static func _shell(session: TdSession, tid: int, data: TdTowerDef, mods: Dictionary, evo: String, origin: Vector2, aim: Vector2, target: int, dmg: float) -> void:
	var radius := data.splash_radius * float(mods.get("splash", 1.0))
	var shots := 2 if TdProgress.flag(mods, "twin") else 1
	var foe: Dictionary = session.enemies.get(target, {})
	for i in shots:
		var dest := aim
		if shots > 1:
			dest += Vector2(-16.0 if i == 0 else 16.0, -8.0 if i == 0 else 8.0)
		TdCombat._launch(session, TdCombat.FX_SHELL, origin + Vector2(-10.0 if i == 0 else 10.0, 0), dest, data.projectile_speed, {
			"op": "splash",
			"x": dest.x,
			"y": dest.y,
			"radius": radius * (1.7 if TdProgress.flag(mods, "meteor") else 1.0),
			"dmg": dmg,
			"tower": tid,
			"cluster": int(mods.get("cluster", 0)),
			"seismic": TdProgress.flag(mods, "seismic"),
			"meteor": TdProgress.flag(mods, "meteor"),
			"crack": TdProgress.flag(mods, "crack"),
			"fissure": evo == "earthsplitter",
			"path": int(foe.get("path", 0)),
			"progress": float(foe.get("progress", 0.0)),
			"from_tower": true,
		})
	if int(mods.get("barrage", 0)) > 0 and int(session.towers[tid].get("shots", 0)) % int(mods["barrage"]) == 0:
		for r in 6:
			var spot := aim + Vector2.from_angle(float(r) / 6.0 * TAU) * (28.0 + float(r) * 6.0)
			TdCombat._launch(session, TdCombat.FX_SHELL, origin + Vector2(0, -20), spot, data.projectile_speed * 1.3, {
				"op": "splash",
				"x": spot.x,
				"y": spot.y,
				"radius": radius * 0.55,
				"dmg": dmg * 0.45,
				"tower": tid,
				"from_tower": true,
			})


static func _frost_shot(session: TdSession, tid: int, data: TdTowerDef, mods: Dictionary, origin: Vector2, target: int, dmg: float) -> void:
	var factor := data.slow_factor * float(mods.get("slow", 1.0))
	var brittle := TdProgress.flag(mods, "brittle")
	var split_slow := TdProgress.flag(mods, "split_slow")
	var victims: Array[int] = [target]
	if split_slow:
		victims = _in_radius(session, session.enemy_world_pos(target), data.range_px * 0.85)
		if victims.is_empty():
			victims = [target]
	for eid in victims:
		slow(session, eid, factor, data.slow_seconds, tid, brittle, split_slow)
		if dmg > 0.0:
			TdCombat.hurt(session, eid, dmg, 0, tid, {"from_tower": true})
	var shots := int(session.towers[tid].get("shots", 0))
	var every := int(mods.get("freeze", 0))
	if every > 0 and shots % every == 0:
		for eid in victims:
			_freeze(session, eid, 1.5, TdProgress.flag(mods, "shatter"), dmg, tid)
	_puff(session, TdCombat.FX_FROST, session.enemy_world_pos(target), session.enemy_world_pos(target), 1.2 if victims.size() > 1 else 1.0)


static func _flame_shot(session: TdSession, tid: int, data: TdTowerDef, mods: Dictionary, origin: Vector2, target: int, dmg: float) -> void:
	var aim := session.enemy_world_pos(target)
	var victims: Array[int] = [target]
	if TdProgress.flag(mods, "fan"):
		victims = _cone(session, origin, aim, data.range_px * float(mods.get("range", 1.0)), 0.7)
	elif TdProgress.flag(mods, "lane"):
		victims = _on_path(session, int(session.enemies[target]["path"]), origin, data.range_px * 2.2)
	if victims.is_empty():
		victims = [target]
	var burn_dps := scaled(session, session.towers[tid], data.dot_dps * float(mods.get("burn", 1.0)))
	for eid in victims:
		burn(session, eid, burn_dps, data.dot_seconds, mods, false, tid)
		var hit := dmg
		if TdProgress.flag(mods, "ignite"):
			hit += burn_dps * 0.35
		TdCombat.hurt(session, eid, hit, 0, tid, {"from_tower": true, "cinder": TdProgress.flag(mods, "cinder"), "furnace": TdProgress.flag(mods, "furnace")})
		if TdProgress.flag(mods, "napalm"):
			_zone_path(session, eid, 3, burn_dps * 0.45, 2.8, tid, false)
	_puff(session, TdCombat.FX_FLAME, origin, aim, 1.3 if victims.size() > 1 else 1.0)


static func _chain(session: TdSession, tid: int, tower: Dictionary, data: TdTowerDef, mods: Dictionary, origin: Vector2, first: int, dmg: float, shot_n: int) -> void:
	var jumps := data.chain_jumps + int(mods.get("jumps", 0))
	var cap := jumps + 1
	if int(mods.get("lattice", 0)) > 0:
		cap = int(mods["lattice"])
		jumps = cap
	var hop := data.chain_range * (1.7 if TdProgress.flag(mods, "rods") else 1.0)
	var thunder := int(mods.get("thunder", 0)) > 0 and shot_n % int(mods.get("thunder", 1)) == 0
	if thunder:
		dmg *= 2.4
	var hit: Array[int] = []
	var from := origin
	var current := first
	var relayed := false
	var guard := cap + 2
	while current >= 0 and hit.size() < cap and guard > 0:
		guard -= 1
		if not session.enemies.has(current):
			break
		var at := session.enemy_world_pos(current)
		TdCombat._arc(session, from, at)
		TdCombat.hurt(session, current, dmg, 0, tid, {"from_tower": true, "crack": TdProgress.flag(mods, "crack")})
		if session.enemies.has(current) and float(mods.get("stun", 0.0)) > 0.0 and randf() < float(mods["stun"]):
			session.enemies[current]["stun_until"] = session.match_time + 1.0
		hit.append(current)
		if TdProgress.flag(mods, "fork"):
			var side := _chain_next(session, at, hop, hit, false)
			if side >= 0:
				TdCombat._arc(session, at, session.enemy_world_pos(side))
				TdCombat.hurt(session, side, dmg * 0.7, 0, tid, {"from_tower": true})
				hit.append(side)
		from = at
		current = _chain_next(session, from, hop, hit, int(mods.get("lattice", 0)) > 0)
		if current < 0 and TdProgress.flag(mods, "pylon") and not relayed:
			relayed = true
			current = _relay(session, tower, hop, hit)
			if current >= 0:
				from = _relay_pos(session, tower, current)


static func _chain_next(session: TdSession, from: Vector2, hop: float, hit: Array[int], bounce: bool) -> int:
	var best := -1
	var best_d := hop
	for id in session.enemies.keys():
		var eid := int(id)
		if eid in hit:
			continue
		var pos := session.enemy_world_pos(eid)
		var dist := from.distance_to(pos)
		if dist > best_d or dist < 1.0:
			continue
		if not TdRules.los_clear(session.layout, from, pos):
			continue
		best_d = dist
		best = eid
	if bounce and best < 0 and hit.size() > 0:
		var back := int(hit[0])
		if session.enemies.has(back) and from.distance_to(session.enemy_world_pos(back)) <= hop:
			return back
	return best


static func _relay(session: TdSession, tower: Dictionary, hop: float, hit: Array[int]) -> int:
	var points: Array[Vector2] = [tower["pos"]]
	if TdProgress.flag(TdProgress.mods_for("tower", String(tower["def_id"]), TdProgress.paths_of(tower)), "pylon"):
		for id in session.towers.keys():
			var other: Dictionary = session.towers[id]
			if String(other["def_id"]) == "tesla":
				points.append(other["pos"])
	var best := -1
	var best_d := hop
	for point in points:
		for id in session.enemies.keys():
			var eid := int(id)
			if eid in hit:
				continue
			var dist := point.distance_to(session.enemy_world_pos(eid))
			if dist < best_d:
				best_d = dist
				best = eid
	return best


static func _relay_pos(session: TdSession, tower: Dictionary, eid: int) -> Vector2:
	var at := session.enemy_world_pos(eid)
	var best: Vector2 = tower["pos"]
	var best_d := best.distance_to(at)
	for id in session.towers.keys():
		var other: Dictionary = session.towers[id]
		if String(other["def_id"]) != "tesla":
			continue
		var dist := (other["pos"] as Vector2).distance_to(at)
		if dist < best_d:
			best_d = dist
			best = other["pos"]
	return best


static func _passive(session: TdSession, tid: int, tower: Dictionary, data: TdTowerDef, mods: Dictionary, evo: String, delta: float) -> void:
	var origin: Vector2 = tower["pos"]
	if float(mods.get("static", 0.0)) > 0.0:
		for eid in _in_radius(session, origin, 88.0):
			TdCombat.hurt(session, eid, float(mods["static"]) * delta, 0, tid, {"from_tower": true})
	if float(mods.get("aura", 0.0)) > 0.0:
		tower["aura_cd"] = float(tower.get("aura_cd", 0.0)) - delta
		if float(tower["aura_cd"]) <= 0.0:
			tower["aura_cd"] = 0.45
			for eid in _in_radius(session, origin, 96.0):
				slow(session, eid, float(mods["aura"]), 0.6, tid, TdProgress.flag(mods, "brittle"), false)
	if float(mods.get("glacier", 0.0)) > 0.0:
		tower["glacier_cd"] = float(tower.get("glacier_cd", 0.0)) - delta
		if float(tower["glacier_cd"]) <= 0.0:
			tower["glacier_cd"] = float(mods["glacier"])
			var reach := data.range_px * float(mods.get("range", 1.0)) * 1.15
			for eid in _in_radius(session, origin, reach):
				slow(session, eid, data.slow_factor * float(mods.get("slow", 1.0)) * 0.85, 1.4, tid, TdProgress.flag(mods, "brittle"), TdProgress.flag(mods, "split_slow"))
			_puff(session, TdCombat.FX_FROST, origin, origin, 1.8)
	tower["special"] = float(tower.get("special", 0.0)) - delta
	match evo:
		"hailstorm":
			if float(tower["special"]) <= 0.0:
				tower["special"] = 4.0
				var boom := scaled(session, tower, data.damage * float(mods.get("damage", 1.0)) * 1.4)
				for eid in session.enemies.keys():
					TdCombat.hurt(session, int(eid), boom, 0, tid, {"from_tower": true})
				_puff(session, TdCombat.FX_NOVA, origin, origin, 2.4)
		"monolith":
			if float(tower["special"]) <= 0.0:
				tower["special"] = 12.0
				for eid in session.enemies.keys():
					_freeze(session, int(eid), 3.0, true, scaled(session, tower, data.damage), tid)
					session.enemies[int(eid)]["glass"] = true
				_puff(session, TdCombat.FX_FROST, origin, origin, 3.0)
		"tempest":
			if float(tower["special"]) <= 0.0:
				tower["special"] = 0.42
				var pool := _in_radius(session, origin, data.range_px * 1.8)
				if pool.is_empty():
					for eid in session.enemies.keys():
						pool.append(int(eid))
				if not pool.is_empty():
					var pick := int(pool[randi() % pool.size()])
					_chain(session, tid, tower, data, mods, origin, pick, scaled(session, tower, data.damage * float(mods.get("damage", 1.0))), 1)
		"aurora":
			session.core_hp = minf(session.core_hp + session.core_max_hp * 0.01 * delta, session.core_max_hp)
			tower["aura_cd"] = float(tower.get("aura_cd", 0.0)) - delta
			if float(tower["aura_cd"]) <= 0.0:
				tower["aura_cd"] = 0.4
				for eid in _in_radius(session, origin, data.range_px * float(mods.get("range", 1.0))):
					slow(session, eid, 0.55, 0.55, tid, true, false)
		"mothership":
			if float(tower["special"]) <= 0.0:
				tower["special"] = 15.0
				_mothership(session, tid, data, mods)
		"plasma":
			_plasma(session, tid, tower, data, mods, delta)
		"wyrm":
			_wyrm(session, tid, tower, data, mods, delta)
		"sun":
			if float(tower["special"]) <= 0.0:
				tower["special"] = 10.0
				_mini_sun(session, tid, tower, data, mods)


static func _skewer(session: TdSession, tid: int, tower: Dictionary, data: TdTowerDef, mods: Dictionary, target: int) -> void:
	var path := int(session.enemies[target]["path"])
	var dmg := scaled(session, tower, data.damage * float(mods.get("damage", 1.0)) * 3.6)
	var far := session.enemy_world_pos(target)
	for eid in _on_path(session, path, tower["pos"], 4000.0):
		TdCombat.hurt(session, eid, dmg, 0, tid, {"from_tower": true, "mark": true, "crack": true})
		var at := session.enemy_world_pos(eid)
		if tower["pos"].distance_to(at) > tower["pos"].distance_to(far):
			far = at
	_puff(session, TdCombat.FX_LANCE, _muzzle(tower["pos"], "machine_gun", 0), far, 1.6)


static func _mothership(session: TdSession, tid: int, data: TdTowerDef, mods: Dictionary) -> void:
	var best := Vector2.ZERO
	var best_n := 0
	var have := false
	for id in session.enemies.keys():
		var pos := session.enemy_world_pos(int(id))
		var n := 0
		for other in session.enemies.keys():
			if pos.distance_to(session.enemy_world_pos(int(other))) <= 110.0:
				n += 1
		if n > best_n:
			best_n = n
			best = pos
			have = true
	if not have:
		return
	var tower: Dictionary = session.towers.get(tid, {})
	var dmg := scaled(session, tower, data.damage * float(mods.get("damage", 1.0)))
	var radius := data.splash_radius * float(mods.get("splash", 1.0))
	for i in 6:
		var spot := best + Vector2.from_angle(float(i) * TAU / 6.0) * 36.0
		for eid in _in_radius(session, spot, radius * 0.65):
			TdCombat.hurt(session, eid, dmg * 0.7, 0, tid, {"from_tower": true, "crack": TdProgress.flag(mods, "crack")})
		_puff(session, TdCombat.FX_BLAST, spot, spot, 1.5)
	_puff(session, TdCombat.FX_NOVA, best, best, 2.0)


static func _plasma(session: TdSession, tid: int, tower: Dictionary, data: TdTowerDef, mods: Dictionary, delta: float) -> void:
	var lead := -1
	var best_p := -1.0
	for id in session.enemies.keys():
		var prog := float(session.enemies[id]["progress"])
		if prog > best_p:
			best_p = prog
			lead = int(id)
	if lead < 0:
		return
	var want := session.enemy_world_pos(lead)
	var eye := Vector2(float(tower.get("eye_x", want.x)), float(tower.get("eye_y", want.y)))
	eye = eye.move_toward(want, 220.0 * delta)
	tower["eye_x"] = eye.x
	tower["eye_y"] = eye.y
	var dmg := scaled(session, tower, data.damage * float(mods.get("damage", 1.0)) * 2.2 * delta)
	for eid in _in_radius(session, eye, 56.0):
		TdCombat.hurt(session, eid, dmg, 0, tid, {"from_tower": true})
		burn(session, eid, dmg * 2.0, 0.4, mods, false, tid)
	if int(session.match_time * 8.0) % 2 == 0:
		_puff(session, TdCombat.FX_BEAM, eye + Vector2(0, -30), eye, 0.8)


static func _wyrm(session: TdSession, tid: int, tower: Dictionary, data: TdTowerDef, mods: Dictionary, delta: float) -> void:
	var origin: Vector2 = tower["pos"]
	var nearest := TdCombat._nearest(session, origin, 900.0)
	if nearest < 0:
		return
	var path := int(session.enemies[nearest]["path"])
	var dps := scaled(session, tower, data.dot_dps * float(mods.get("burn", 1.0)) * 1.6)
	for eid in _on_path(session, path, origin, 4000.0):
		TdCombat.hurt(session, eid, dps * delta, 0, tid, {"from_tower": true})
		burn(session, eid, dps, 0.4, mods, true, tid)
	if int(session.match_time * 6.0) % 2 == 0:
		_puff(session, TdCombat.FX_FLAME, origin, session.enemy_world_pos(nearest), 1.6)


static func _mini_sun(session: TdSession, tid: int, tower: Dictionary, data: TdTowerDef, mods: Dictionary) -> void:
	var origin: Vector2 = tower["pos"]
	var target := TdCombat._nearest(session, origin, 900.0)
	if target < 0:
		return
	var dps := scaled(session, tower, data.dot_dps * float(mods.get("burn", 1.0)) * 2.4)
	_zone_path(session, target, 4, dps, 6.0, tid, false)
	var path := int(session.enemies[target]["path"])
	var flares := 0
	for id in session.enemies.keys():
		if int(session.enemies[id]["path"]) == path or flares >= 2:
			continue
		_zone_path(session, int(id), 5, dps * 0.45, 3.0, tid, false)
		flares += 1
	_puff(session, TdCombat.FX_BLAST, session.enemy_world_pos(target), session.enemy_world_pos(target), 1.8)


static func scaled(session: TdSession, tower: Dictionary, amount: float) -> float:
	if amount == 0.0:
		return 0.0
	var level := int(tower.get("level", 1))
	var mul := TdRules.level_damage_mul(level)
	var owner := int(tower.get("owner", 0))
	mul *= 1.0 + session.perk_amount(owner, "damage", String(tower.get("def_id", "")))
	return amount * mul


static func slow(session: TdSession, eid: int, factor: float, seconds: float, tower_id: int, brittle: bool, split_slow: bool) -> void:
	if not session.enemies.has(eid):
		return
	var st: Dictionary = session.enemies[eid]
	if tower_id > 0 and session.towers.has(tower_id):
		var tower: Dictionary = session.towers[tower_id]
		if String(tower.get("def_id", "")) == "frost":
			var extra := session.perk_amount(int(tower.get("owner", 0)), "frost_slow", "frost")
			if extra > 0.0:
				factor = 1.0 - (1.0 - factor) * (1.0 + extra)
	var mul := clampf(factor, 0.12, 1.0)
	if float(st.get("slow_until", 0.0)) <= session.match_time or mul < float(st.get("slow_mul", 1.0)):
		st["slow_mul"] = mul
	st["slow_until"] = maxf(float(st.get("slow_until", 0.0)), session.match_time + seconds)
	if brittle:
		st["brittle_until"] = maxf(float(st.get("brittle_until", 0.0)), session.match_time + seconds)
	if split_slow:
		st["split_slow"] = true
	if tower_id > 0 and session.match_time >= float(st.get("slow_xp_at", 0.0)):
		st["slow_xp_at"] = session.match_time + 0.45
		var gain := 6.0
		if session.balance:
			gain = session.balance.tower_xp_per_slow
		var at: Vector2 = session.towers[tower_id]["pos"] if session.towers.has(tower_id) else Vector2.ZERO
		session.grant_tower_xp(tower_id, gain * xp_mul_at(session, at))
		session.note_owner_xp(tower_id, "slow", 1.0)


static func burn(session: TdSession, eid: int, dps: float, seconds: float, mods: Dictionary, wyrm: bool, tower_id: int = 0) -> void:
	if not session.enemies.has(eid) or dps <= 0.0:
		return
	var st: Dictionary = session.enemies[eid]
	st["burn_dps"] = maxf(float(st.get("burn_dps", 0.0)), dps)
	st["burn_until"] = maxf(float(st.get("burn_until", 0.0)), session.match_time + seconds)
	if tower_id > 0:
		st["burn_tower"] = tower_id
	if TdProgress.flag(mods, "furnace"):
		st["furnace"] = true
	if TdProgress.flag(mods, "cinder"):
		st["cinder"] = true
	if wyrm:
		st["stun_until"] = float(st["burn_until"])
	if TdProgress.flag(mods, "spread") and not bool(st.get("spread_done", false)):
		st["spread_done"] = true
		for other in _in_radius(session, session.enemy_world_pos(eid), 52.0):
			if other == eid:
				continue
			burn(session, other, dps * 0.65, seconds * 0.7, {"burn": 1.0}, false)


static func _freeze(session: TdSession, eid: int, seconds: float, shatter: bool, dmg: float, tower_id: int) -> void:
	if not session.enemies.has(eid):
		return
	var st: Dictionary = session.enemies[eid]
	st["freeze_until"] = maxf(float(st.get("freeze_until", 0.0)), session.match_time + seconds)
	if shatter and dmg > 0.0:
		for other in _in_radius(session, session.enemy_world_pos(eid), 62.0):
			TdCombat.hurt(session, other, dmg * 0.8, 0, tower_id, {"from_tower": true, "no_chain": true})


static func _burns(session: TdSession, delta: float) -> void:
	var doomed: Array[int] = []
	for id in session.enemies.keys():
		var st: Dictionary = session.enemies[id]
		if float(st.get("burn_until", 0.0)) <= session.match_time:
			st["burn_time"] = 0.0
			continue
		var scale := 1.0
		if bool(st.get("furnace", false)):
			st["burn_time"] = float(st.get("burn_time", 0.0)) + delta
			scale = 1.0 + float(st["burn_time"]) * 0.55
		var tick_dmg := float(st.get("burn_dps", 0.0)) * scale * delta
		var tid := int(st.get("burn_tower", 0))
		var role := ""
		if tid > 0 and session.towers.has(tid):
			var tower_data := TdCatalog.tower(session.towers[tid]["def_id"])
			if tower_data:
				role = String(tower_data.role)
		var dealt := TdElites.mitigate(session, int(id), tick_dmg, {"role": role}, tid)
		st["hp"] = float(st["hp"]) - dealt
		if dealt > 0.0 and tid > 0 and session.towers.has(tid):
			session.note_damage(String(session.towers[tid]["def_id"]), dealt)
		TdElites.note(session, int(id))
		if tid > 0 and dealt > 0.0:
			var per := 1.0
			if session.balance:
				per = session.balance.tower_xp_per_damage
			var at: Vector2 = session.towers[tid]["pos"] if session.towers.has(tid) else Vector2.ZERO
			session.grant_tower_xp(tid, dealt * per * xp_mul_at(session, at))
			session.note_owner_xp(tid, "damage", dealt)
		if float(st["hp"]) <= 0.0:
			doomed.append(int(id))
	for id in doomed:
		session.kill_enemy(id)


static func _zones(session: TdSession, delta: float) -> void:
	var keep: Array[Dictionary] = []
	for zone in session.zones:
		if float(zone.get("until", 0.0)) <= session.match_time:
			continue
		keep.append(zone)
		var dps := float(zone.get("dps", 0.0))
		var slow_f := float(zone.get("slow", 1.0))
		var tid := int(zone.get("tower", 0))
		for id in session.enemies.keys():
			if not _zone_hits(session, zone, int(id)):
				continue
			if dps > 0.0:
				TdCombat.hurt(session, int(id), dps * delta, 0, tid, {"from_tower": true})
			if slow_f < 1.0:
				slow(session, int(id), slow_f, 0.3, tid, false, false)
	session.zones = keep


static func lay_fissure(session: TdSession, path: int, progress: float, dps: float, tower_id: int) -> void:
	var at := session.sample(path, progress)
	session.zones.append({
		"kind": 2,
		"path": path,
		"p": progress,
		"half": 0.075,
		"until": session.match_time + 8.0,
		"dps": dps,
		"slow": 0.5,
		"tower": tower_id,
		"x": at.x,
		"y": at.y,
		"r": 46.0,
	})


static func _zone_path(session: TdSession, eid: int, kind: int, dps: float, seconds: float, tower_id: int, fissure: bool) -> void:
	if not session.enemies.has(eid):
		return
	var st: Dictionary = session.enemies[eid]
	var at := session.enemy_world_pos(eid)
	if fissure:
		lay_fissure(session, int(st["path"]), float(st["progress"]), dps, tower_id)
		return
	session.zones.append({
		"kind": kind,
		"path": int(st["path"]),
		"p": float(st["progress"]),
		"half": 0.05,
		"until": session.match_time + seconds,
		"dps": dps,
		"slow": 1.0,
		"tower": tower_id,
		"x": at.x,
		"y": at.y,
		"r": 70.0 if kind == 4 else 48.0,
	})


static func _zone_hits(session: TdSession, zone: Dictionary, eid: int) -> bool:
	var kind := int(zone.get("kind", 0))
	var st: Dictionary = session.enemies[eid]
	var on_path := int(zone.get("path", -1)) == int(st["path"]) and absf(float(st["progress"]) - float(zone.get("p", 0.0))) <= float(zone.get("half", 0.05))
	if kind == 2:
		return on_path
	if kind >= 3 and on_path:
		return true
	var at := session.enemy_world_pos(eid)
	return at.distance_to(Vector2(float(zone.get("x", 0.0)), float(zone.get("y", 0.0)))) <= float(zone.get("r", 40.0))


static func cinder_pop(session: TdSession, eid: int) -> void:
	if not session.enemies.has(eid):
		return
	var at := session.enemy_world_pos(eid)
	for other in _in_radius(session, at, 56.0):
		if other == eid:
			continue
		burn(session, other, 16.0, 1.4, {"cinder": true}, false)
		TdCombat.hurt(session, other, 12.0, 0, 0, {"no_chain": true})
	_puff(session, TdCombat.FX_BLAST, at, at, 1.1)


static func _pick(session: TdSession, origin: Vector2, reach: float, priority: int, prefer_juice: bool) -> int:
	if prefer_juice:
		var best := -1
		var best_score := 0.0
		var have := false
		for id in session.enemies.keys():
			var def := String(session.enemies[id]["def_id"])
			if not def.begins_with("juice"):
				continue
			var pos := session.enemy_world_pos(int(id))
			var dist := origin.distance_to(pos)
			if dist > reach or not TdRules.los_clear(session.layout, origin, pos):
				continue
			var score := dist if priority == TdRules.PRIORITY_CLOSEST else float(session.enemies[id]["progress"])
			var better := (not have) or (score < best_score if priority == TdRules.PRIORITY_CLOSEST or priority == TdRules.PRIORITY_LAST else score > best_score)
			if better:
				have = true
				best = int(id)
				best_score = score
		if best >= 0:
			return best
	return TdCombat._pick(session, origin, reach, priority)


static func _in_radius(session: TdSession, at: Vector2, radius: float) -> Array[int]:
	var out: Array[int] = []
	for id in session.enemies.keys():
		if session.enemy_world_pos(int(id)).distance_to(at) <= radius:
			out.append(int(id))
	return out


static func _on_path(session: TdSession, path: int, origin: Vector2, reach: float) -> Array[int]:
	var out: Array[int] = []
	for id in session.enemies.keys():
		if int(session.enemies[id]["path"]) != path:
			continue
		if origin.distance_to(session.enemy_world_pos(int(id))) <= reach:
			out.append(int(id))
	return out


static func _cone(session: TdSession, origin: Vector2, aim: Vector2, reach: float, ang: float) -> Array[int]:
	var out: Array[int] = []
	var dir := aim - origin
	if dir.length_squared() < 1.0:
		return out
	for id in session.enemies.keys():
		var pos := session.enemy_world_pos(int(id))
		var to := pos - origin
		if to.length() > reach:
			continue
		if absf(wrapf(to.angle() - dir.angle(), -PI, PI)) <= ang:
			out.append(int(id))
	return out


static func _muzzle(origin: Vector2, id: String, shot_n: int) -> Vector2:
	var lift := 110.0
	var side := -8.0 if shot_n % 2 == 0 else 8.0
	match id:
		"cannon":
			lift = 118.0
		"flamethrower":
			lift = 122.0
		"tesla":
			lift = 118.0
		"frost":
			lift = 88.0
			side = 0.0
		_:
			lift = 110.0
	return origin + Vector2(side, -lift)


static func _nearest_ally(session: TdSession, self_id: int, at: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach
	for id in session.players.keys():
		if int(id) == self_id:
			continue
		var st: Dictionary = session.players[id]
		if float(st.get("hp", 1.0)) <= 0.0:
			continue
		var dist := at.distance_to(st["pos"])
		if dist <= best_d:
			best_d = dist
			best = int(id)
	return best


static func _drone_near(st: Dictionary, at: Vector2, reach: float) -> bool:
	var origin: Vector2 = st["pos"]
	var count := maxi(int(_weapon_mods(st).get("drones", 1)), 1)
	if origin.distance_to(at) <= reach:
		return true
	for i in count:
		var ang := float(i) * TAU / float(count)
		if at.distance_to(origin + Vector2(cos(ang), sin(ang)) * 48.0) <= reach:
			return true
	return false


static func _is_elite(session: TdSession, eid: int) -> bool:
	if not session.enemies.has(eid):
		return false
	var data := TdCatalog.enemy(session.enemies[eid]["def_id"])
	if data == null:
		return false
	return data.elite or data.max_hp >= 500.0


static func _dist_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom < 0.001:
		return point.distance_to(a)
	var t := clampf((point - a).dot(ab) / denom, 0.0, 1.0)
	return point.distance_to(a + ab * t)


static func _puff(session: TdSession, kind: int, a: Vector2, b: Vector2, scale: float) -> void:
	session.impacts.append({
		"kind": kind,
		"x": a.x,
		"y": a.y,
		"tx": b.x,
		"ty": b.y,
		"age": 0.0,
		"life": 0.55,
		"speed": 0.0,
		"scale": scale,
	})
