class_name WeaponCatalog
extends RefCounted

const ORDER: Array[StringName] = [&"zapper", &"probe", &"grenade", &"disintegrator", &"cryo", &"disc", &"goo", &"probe_rain", &"saucer"]
const PATHS := {
	&"zapper": "res://data/weapons/zapper.tres",
	&"probe": "res://data/weapons/probe_drone.tres",
	&"grenade": "res://data/weapons/grenade_launcher.tres",
	&"disintegrator": "res://data/weapons/disintegrator.tres",
	&"cryo": "res://data/weapons/cryo.tres",
	&"disc": "res://data/weapons/disc_launcher.tres",
	&"goo": "res://data/weapons/goo_blaster.tres",
	&"probe_rain": "res://data/weapons/probe_rain.tres",
	&"saucer": "res://data/weapons/saucer_shadow.tres",
}

static var _cache: Dictionary = {}


## In-run offer pool. Equal odds. Disintegrator is on hold; Grenade is always the heavy.
static func offer_ids() -> Array[StringName]:
	return [&"zapper", &"probe", &"grenade", &"cryo", &"disc", &"goo", &"probe_rain", &"saucer"]


static func picker_ids() -> Array[StringName]:
	return [&"zapper", &"grenade", &"disc", &"probe", &"cryo", &"goo", &"probe_rain", &"saucer"]


static func get_data(id: StringName) -> WeaponData:
	if _cache.has(id):
		return _cache[id]
	var path: String = PATHS.get(id, "")
	var d: WeaponData = load(path) as WeaponData if path != "" else null
	if d:
		_cache[id] = d
	return d


static func resolve(id: StringName) -> WeaponRuntime:
	var d := get_data(id)
	var rt := WeaponRuntime.new()
	if d == null:
		return rt
	rt.damage = d.base_damage
	rt.fire_rate = d.base_fire_rate
	rt.attack_range = d.base_range
	rt.projectile_speed = d.base_speed
	rt.chain_hops = d.base_chain
	rt.drones = d.base_drones
	rt.pierce = d.base_pierce
	for p in d.paths:
		if p == null:
			continue
		var r := Game.path_rank(id, p.id)
		if r <= 0:
			continue
		# Staying in a tree pays extra: each rank after 1 grows ~14%.
		var add := p.per_rank * float(r) * (1.0 + 0.14 * float(r - 1))
		match String(p.id):
			"targets":
				rt.chain_hops += int(round(p.per_rank * float(r)))
			"drones":
				rt.drones += int(round(p.per_rank * float(r)))
			"pierce":
				rt.pierce += int(round(p.per_rank * float(r)))
			"blast":
				rt.splash_radius += add
			"trigger":
				pass
			"barrage":
				pass
			"volley":
				pass
			"gloop":
				pass
			"stickier":
				pass
			"splatter":
				pass
			"homing":
				pass
			"impact":
				pass
			"beam":
				pass
			"squadron":
				pass
			"abduct":
				pass
			"orbit":
				rt.arc_time += p.per_rank * float(r)
			"edge":
				rt.damage += add
			"damage":
				rt.damage += add
			"stun":
				rt.stun_chance += add
			"mark":
				rt.mark_chance += add
			"execute":
				rt.disintegrate_chance += add
			"freeze":
				rt.freeze_chance += add
	_apply_milestones(id, rt)
	_apply_tier_flags(id, rt)
	_apply_epic(id, rt)
	_scale_for_slot(id, rt)
	if Tuning.data.zapper_chain_enabled and id == &"zapper":
		rt.chain_hops = maxi(rt.chain_hops, Tuning.data.zapper_chain_targets)
	return rt


static func _apply_milestones(id: StringName, rt: WeaponRuntime) -> void:
	match String(id):
		"zapper":
			var chain_r := Game.path_rank(id, &"targets")
			var volt_r := Game.path_rank(id, &"damage")
			var over_r := Game.path_rank(id, &"stun")
			var charge_base := Tuning.data.zapper_charge_time if Tuning.data else 0.18
			rt.charge_time = charge_base * (1.0 - float(clampi(over_r, 0, 5)) / 5.0)
			if chain_r >= 3:
				rt.chain_hops += 1
			if chain_r >= 5:
				rt.fork_arcs = true
			if volt_r >= 3:
				rt.arc_width = 1.55
				rt.crackling = true
				rt.damage += 4.0
				rt.bolt_scale = 1.25
			if volt_r >= 5:
				rt.arc_width = 2.25
				rt.bolt_scale = 1.85
				rt.hit_shake = 5.2
				rt.damage += 10.0
			if over_r >= 3:
				rt.overload_pop = true
				rt.stun_chance += 0.08
			if over_r >= 5:
				rt.chain_explode = true
				rt.stun_chance += 0.12
		"disintegrator":
			var blast_r := Game.path_rank(id, &"blast")
			var pay_r := Game.path_rank(id, &"damage")
			var sh_r := Game.path_rank(id, &"execute")
			if blast_r >= 3:
				rt.splash_radius += 22.0
			if blast_r >= 5:
				rt.splash_radius += 40.0
				rt.bolt_scale = 1.7
			if pay_r >= 3:
				rt.pierce += 1
				rt.damage += 10.0
			if pay_r >= 5:
				rt.double_shot = true
				rt.damage += 18.0
			if sh_r >= 3:
				rt.disintegrate_chance += 0.08
			if sh_r >= 5:
				rt.disintegrate_chance += 0.15
				rt.splash_radius += 28.0
		"grenade":
			var g_blast := Game.path_rank(id, &"blast")
			var g_trig := Game.path_rank(id, &"trigger")
			var g_bar := Game.path_rank(id, &"barrage")
			rt.splash_radius = 70.0 + 10.0 * float(g_blast)
			rt.damage += 3.0 * float(g_blast)
			rt.grenade_count = 1
			rt.arc_time = 0.5
			rt.knock_force = 150.0
			rt.blink_time = WeaponPath.blink_seconds(g_trig)
			rt.pool_tick = 0.35
			# Trigger 0: no pool. Rank 1+ leaves an ember linger after the boom.
			var pool_t: Array = [0.0, 1.4, 1.7, 2.0, 2.3, 2.6, 3.0]
			var pool_d: Array = [0.0, 4.0, 5.0, 6.0, 7.0, 8.0, 10.0]
			var ti := clampi(g_trig, 0, 6)
			rt.pool_time = float(pool_t[ti])
			rt.pool_dps = float(pool_d[ti])
			if g_blast >= 3:
				rt.splash_radius += 16.0
				rt.damage += 5.0
			if g_blast >= 5:
				rt.splash_radius += 24.0
				rt.damage += 8.0
			if g_bar >= 3:
				rt.grenade_count = 2
			if g_bar >= 5:
				rt.grenade_count = 3
		"probe":
			var swarm_r := Game.path_rank(id, &"drones")
			var needle_r := Game.path_rank(id, &"damage")
			var tag_r := Game.path_rank(id, &"mark")
			rt.burst_count = 3
			rt.orbit_speed = 1.4
			if swarm_r >= 3:
				rt.burst_count += 1
				rt.fire_rate += 0.45
			if swarm_r >= 5:
				rt.drones += 1
				rt.burst_count += 1
				rt.fire_rate += 0.55
			if needle_r >= 3:
				rt.pierce += 1
				rt.damage += 3.0
				rt.projectile_speed += 40.0
			if needle_r >= 5:
				rt.pierce += 1
				rt.damage += 6.0
				rt.projectile_speed += 80.0
			if tag_r >= 3:
				rt.mark_chance += 0.10
			if tag_r >= 5:
				rt.mark_chance += 0.16
		"cryo":
			var hail_r := Game.path_rank(id, &"pierce")
			var frost_r := Game.path_rank(id, &"damage")
			var peri_r := Game.path_rank(id, &"freeze")
			if hail_r >= 3:
				rt.pierce += 1
			if hail_r >= 5:
				rt.pierce += 2
			if frost_r >= 3:
				rt.damage += 4.0
			if frost_r >= 5:
				rt.damage += 8.0
				rt.splash_radius += 42.0
			if peri_r >= 3:
				rt.freeze_chance += 0.08
			if peri_r >= 5:
				rt.freeze_chance += 0.12
				rt.splash_radius += 24.0
		"disc":
			var vol_r := Game.path_rank(id, &"volley")
			var orb_r := Game.path_rank(id, &"orbit")
			var ed_r := Game.path_rank(id, &"edge")
			rt.burst_count = 1
			rt.arc_time = 2.2
			rt.orbit_radius = PinkDisc.ORBIT_RX + 10.0 * float(orb_r)
			if orb_r >= 5:
				rt.orbit_radius += 20.0
			if vol_r >= 3:
				rt.burst_count = 2
			if vol_r >= 5:
				rt.burst_count = 3
			if orb_r >= 3:
				rt.arc_time += 0.7
				rt.pierce += 1
			if orb_r >= 5:
				rt.arc_time += 1.1
				rt.pierce += 2
			if ed_r >= 3:
				rt.damage += 3.0
			if ed_r >= 5:
				rt.damage += 6.0
		"goo":
			var gl := Game.path_rank(id, &"gloop")
			var sk := Game.path_rank(id, &"stickier")
			var sp := Game.path_rank(id, &"splatter")
			rt.blob_count = 1
			rt.slow_remain = lerpf(0.70, 0.40, float(sk) / 6.0)
			rt.puddle_radius = 34.0 + 4.0 * float(gl)
			rt.pool_time = 2.2 + 0.28 * float(gl)
			rt.pool_tick = 0.4
			rt.pool_dps = 3.5 + 0.4 * float(gl)
			rt.stuck_bonus = 0.0
			rt.acid = false
			if gl >= 3:
				rt.puddle_radius += 10.0
				rt.pool_time += 0.6
			if gl >= 5:
				rt.acid = true
				rt.puddle_radius += 8.0
				rt.pool_dps += 3.5
				rt.pool_time += 0.5
			if sk >= 3:
				rt.stuck_bonus = 0.35
			if sk >= 5:
				rt.stuck_bonus = 0.6
				rt.slow_remain = 0.40
			if sp >= 3:
				rt.blob_count = 3
			if sp >= 5:
				rt.blob_count = 5
		"probe_rain":
			var vol := Game.path_rank(id, &"volley")
			var hom := Game.path_rank(id, &"homing")
			var imp := Game.path_rank(id, &"impact")
			rt.dart_count = 1
			rt.homing = hom >= 1
			rt.crit_chance = 0.0
			rt.uplink = false
			rt.splash_radius = 28.0 + 3.0 * float(imp)
			rt.damage += 1.4 * float(imp)
			if vol >= 3:
				rt.dart_count = 2
			if vol >= 5:
				rt.dart_count = 3
			if hom >= 3:
				rt.homing = true
			if hom >= 5:
				rt.crit_chance = 0.28
				rt.uplink = true
			if imp >= 3:
				rt.splash_radius += 10.0
				rt.damage += 4.0
			if imp >= 5:
				rt.splash_radius += 16.0
				rt.damage += 7.0
		"saucer":
			var bm := Game.path_rank(id, &"beam")
			var sq := Game.path_rank(id, &"squadron")
			var ab := Game.path_rank(id, &"abduct")
			rt.saucer_count = 1
			rt.beam_width = 12.0 + 1.6 * float(bm)
			rt.linger_burn = false
			rt.pool_dps = 0.0
			rt.abduct_on_kill = ab >= 1
			rt.abduct_chance = 0.08 * float(ab)
			if bm >= 3:
				rt.beam_width += 8.0
				rt.linger_burn = true
				rt.pool_dps = 3.2
			if bm >= 5:
				rt.beam_width += 10.0
				rt.pool_dps = 5.5
				rt.damage += 4.0
			if sq >= 3:
				rt.saucer_count = 2
			if sq >= 5:
				rt.saucer_count = 3
			if ab >= 3:
				rt.abduct_on_kill = true
				rt.abduct_chance = 0.28
			if ab >= 5:
				rt.abduct_chance = 0.45
				rt.abduct_on_kill = true


static func effect_of(id: StringName) -> StringName:
	var d := get_data(id)
	return d.kill_effect_id if d else &"electric"


static func blank_entry(id: StringName) -> Dictionary:
	var paths := {}
	var d := get_data(id)
	if d:
		for p in d.paths:
			if p:
				paths[String(p.id)] = 0
	return {"owned": true, "paths": paths, "epic": false, "picks": 0}


static func epic_of(id: StringName) -> WeaponEpic:
	var d := get_data(id)
	if d == null:
		return null
	if d.epic:
		return d.epic
	return _placeholder_epic(d)


static func _placeholder_epic(d: WeaponData) -> WeaponEpic:
	if d == null or d.paths.size() < 2:
		return null
	var e := WeaponEpic.new()
	e.id = &"epic"
	e.display_name = "%s Overdrive" % d.display_name
	e.blurb = "A bonus evolution. Fill this in from the design doc."
	e.requires = {String(d.paths[0].id): 4, String(d.paths[1].id): 2}
	e.counts_as_pick = false
	e.flag = &"overdrive"
	return e


static func _apply_tier_flags(id: StringName, rt: WeaponRuntime) -> void:
	var d := get_data(id)
	if d == null:
		return
	for p in d.paths:
		if p == null:
			continue
		var r := Game.path_rank(id, p.id)
		for k in r:
			var t := p.tier_at(k + 1)
			if t == null:
				continue
			if t.flag != &"":
				rt.flags[String(t.flag)] = true
			_apply_stat_dict(rt, t.stats)


static func _apply_epic(id: StringName, rt: WeaponRuntime) -> void:
	if Engine.get_main_loop() == null or typeof(Game) == TYPE_NIL:
		return
	if not Game.has_epic(id):
		return
	var e := epic_of(id)
	if e == null:
		return
	if e.flag != &"":
		rt.flags[String(e.flag)] = true
	_apply_stat_dict(rt, e.stats)


static func _apply_stat_dict(rt: WeaponRuntime, stats: Dictionary) -> void:
	if stats.is_empty():
		return
	for k in stats.keys():
		var key := String(k)
		var cur: Variant = rt.get(key)
		if typeof(cur) == TYPE_NIL:
			continue
		var add: Variant = stats[k]
		if typeof(cur) == TYPE_BOOL:
			rt.set(key, bool(add))
		elif typeof(cur) == TYPE_INT:
			rt.set(key, int(cur) + int(add))
		elif typeof(cur) == TYPE_FLOAT:
			rt.set(key, float(cur) + float(add))


static func _scale_for_slot(id: StringName, rt: WeaponRuntime) -> void:
	var d := get_data(id)
	if d == null or Tuning.data == null:
		return
	var is_main := false
	if Engine.get_main_loop() != null and typeof(Game) != TYPE_NIL:
		is_main = id == Game.run_main
		if not Game.is_run_active:
			rt.is_main = is_main
			return
	rt.is_main = is_main
	var base := d.base_damage
	var bonus := rt.damage - base
	var dmg_m := Tuning.data.main_weapon_damage_mult if is_main else Tuning.data.extra_weapon_damage_mult
	var tier_m := Tuning.data.main_tier_scale if is_main else Tuning.data.extra_tier_scale
	rt.damage = base * dmg_m + bonus * tier_m


static func clear_cache() -> void:
	_cache.clear()
