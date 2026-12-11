class_name WeaponCatalog
extends RefCounted

const ORDER: Array[StringName] = [&"zapper", &"probe", &"grenade", &"disintegrator", &"cryo", &"disc", &"goo", &"probe_rain", &"saucer", &"telekinesis"]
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
	&"telekinesis": "res://data/weapons/telekinesis.tres",
}
const FIELD_NUM := [
	"damage", "fire_rate", "attack_range", "projectile_speed", "splash_radius",
	"stun_chance", "mark_chance", "disintegrate_chance", "freeze_chance",
	"bolt_scale", "arc_width", "hit_shake", "orbit_speed", "orbit_radius",
	"charge_time", "blink_time", "arc_time", "knock_force", "pool_time",
	"pool_tick", "pool_dps", "slow_remain", "puddle_radius", "stuck_bonus",
	"crit_chance", "beam_width", "abduct_chance",
]
const FIELD_INT := [
	"chain_hops", "drones", "pierce", "burst_count", "grenade_count",
	"blob_count", "dart_count", "saucer_count",
]
const FIELD_BOOL := [
	"crackling", "fork_arcs", "overload_pop", "chain_explode", "double_shot",
	"acid", "homing", "uplink", "linger_burn", "abduct_on_kill",
]

static var _cache: Dictionary = {}


static func offer_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in [&"zapper", &"probe", &"grenade", &"cryo", &"disc", &"goo", &"probe_rain", &"saucer", &"telekinesis"]:
		var d := get_data(id)
		if d and d.enabled:
			out.append(id)
	return out


static func picker_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in [&"zapper", &"grenade", &"disc", &"probe", &"cryo", &"goo", &"probe_rain", &"saucer", &"telekinesis"]:
		var d := get_data(id)
		if d and d.enabled:
			out.append(id)
	return out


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
	_apply_base_kit(id, rt)
	var dmg_pct := 0.0
	var rate_mult := 1.0
	if Engine.get_main_loop() != null and typeof(Game) != TYPE_NIL:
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
				var applied := _apply_stat_dict(rt, t.stats)
				dmg_pct += applied.x
				rate_mult *= applied.y
	_apply_epic(id, rt)
	rt.damage *= 1.0 + dmg_pct
	rt.fire_rate *= rate_mult
	_scale_for_slot(id, rt)
	_apply_class_perks(id, rt)
	if Tuning.data and Tuning.data.zapper_chain_enabled and id == &"zapper":
		rt.chain_hops = maxi(rt.chain_hops, Tuning.data.zapper_chain_targets)
	return rt


static func _apply_base_kit(id: StringName, rt: WeaponRuntime) -> void:
	match String(id):
		"zapper":
			rt.charge_time = 0.18
			rt.params["hop_falloff"] = 1.0
		"probe":
			rt.burst_count = 3
			rt.orbit_speed = 1.4
			rt.orbit_radius = 120.0
		"grenade":
			rt.splash_radius = 70.0
			rt.grenade_count = 1
			rt.blink_time = 1.2
			rt.knock_force = 150.0
			rt.arc_time = 0.5
			rt.pool_tick = 0.35
		"cryo":
			rt.freeze_chance = 0.10
			rt.burst_count = 1
		"disc":
			rt.burst_count = 1
			rt.arc_time = 2.8
			rt.orbit_radius = 180.0
			rt.orbit_speed = 4.0
			rt.params["loops"] = 2.2
			rt.params["straight"] = 56.0
			rt.params["hit_cd"] = 0.14
		"goo":
			rt.blob_count = 1
			rt.slow_remain = 0.70
			rt.puddle_radius = 55.0
			rt.pool_time = 2.5
			rt.pool_tick = 0.4
			rt.pool_dps = 0.0
		"probe_rain":
			rt.dart_count = 1
			rt.splash_radius = 40.0
			rt.params["sats"] = 1.0
			rt.params["warn"] = 0.35
		"saucer":
			rt.saucer_count = 1
			rt.beam_width = 36.0
			rt.params["beam_on"] = 1.2
			rt.params["beam_off"] = 1.2
		"telekinesis":
			rt.splash_radius = 36.0
			rt.params["grabs"] = 1.0
			rt.params["lift_t"] = 0.5
			rt.params["boss_dot"] = 3.0
			rt.params["boss_tick"] = 0.4
		"disintegrator":
			rt.splash_radius = 22.0


static func _apply_stat_dict(rt: WeaponRuntime, stats: Dictionary) -> Vector2:
	var dmg_pct := 0.0
	var rate_mult := 1.0
	if stats.is_empty():
		return Vector2(dmg_pct, rate_mult)
	for k in stats.keys():
		var key := String(k)
		var add: Variant = stats[k]
		if key == "damage_pct":
			dmg_pct += float(add)
			continue
		if key == "fire_rate_mult":
			rate_mult *= float(add)
			continue
		var set_mode := key.ends_with("_set")
		var field := key.substr(0, key.length() - 4) if set_mode else key
		if field in FIELD_BOOL:
			rt.set(field, bool(add))
			continue
		if field in FIELD_INT:
			if set_mode:
				rt.set(field, int(add))
			else:
				rt.set(field, int(rt.get(field)) + int(add))
			continue
		if field in FIELD_NUM:
			if set_mode:
				rt.set(field, float(add))
			else:
				rt.set(field, float(rt.get(field)) + float(add))
			continue
		if typeof(add) == TYPE_BOOL:
			rt.params[field] = 1.0 if bool(add) else 0.0
		elif set_mode or not rt.params.has(field):
			rt.params[field] = float(add) if typeof(add) != TYPE_STRING else 0.0
		else:
			rt.params[field] = float(rt.params[field]) + float(add)
	return Vector2(dmg_pct, rate_mult)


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
	return d.epic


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
	for k in e.params.keys():
		rt.params[String(k)] = e.params[k]
	_apply_stat_dict(rt, e.stats)


static func fingerprint(rt: WeaponRuntime) -> String:
	var bits: PackedStringArray = []
	for f in FIELD_NUM:
		bits.append("%s=%.5f" % [f, float(rt.get(f))])
	for f in FIELD_INT:
		bits.append("%s=%d" % [f, int(rt.get(f))])
	for f in FIELD_BOOL:
		bits.append("%s=%s" % [f, str(bool(rt.get(f)))])
	var fk: Array = rt.flags.keys()
	fk.sort()
	for k in fk:
		if bool(rt.flags[k]):
			bits.append("flag:%s" % String(k))
	var pk: Array = rt.params.keys()
	pk.sort()
	for k in pk:
		bits.append("p:%s=%s" % [String(k), str(rt.params[k])])
	return ",".join(bits)


static func _scale_for_slot(id: StringName, rt: WeaponRuntime) -> void:
	var d := get_data(id)
	if d == null or Tuning.data == null:
		return
	var is_main := false
	var picks := 0
	if Engine.get_main_loop() != null and typeof(Game) != TYPE_NIL:
		is_main = id == Game.run_main
		picks = Game.weapon_level(id)
		if not Game.is_run_active:
			rt.is_main = is_main
			rt.picks = picks
			return
	rt.is_main = is_main
	rt.picks = picks
	if is_main:
		var curve := Tuning.data.main_dmg_curve
		var i := clampi(picks, 0, maxi(curve.size() - 1, 0))
		var m := curve[i] if curve.size() > 0 else 2.4
		rt.damage *= m
	else:
		rt.damage *= Tuning.data.extra_weapon_damage_mult


static func class_status(id: StringName, st: WeaponRuntime = null, extra: Dictionary = {}) -> Dictionary:
	var out := extra.duplicate()
	var data := get_data(id)
	if data:
		out["class"] = String(data.division)
	if st == null:
		return out
	if st.crit_chance > 0.0:
		out["crit"] = st.crit_chance
		out["crit_mult"] = st.param("crit_mult", 2.0) if st.param("crit_mult", 0.0) > 0.0 else 2.0
	return out


static func _apply_class_perks(id: StringName, rt: WeaponRuntime) -> void:
	if Engine.get_main_loop() == null or typeof(Game) == TYPE_NIL:
		return
	if not Game.has_companion_for(id):
		return
	var data := get_data(id)
	if data == null:
		return
	match String(data.division):
		"support":
			var qd := Game.class_perk_rank(&"quick_dispatch")
			if qd > 0:
				rt.fire_rate *= 1.0 + 0.10 * float(qd)
			if Game.overclock_left > 0.0 and Game.class_perk_rank(&"overclock") >= 1:
				rt.fire_rate *= 2.0
		"firepower":
			var hb := Game.class_perk_rank(&"hot_barrels")
			if hb > 0:
				rt.damage *= 1.0 + 0.08 * float(hb)
			var pr := Game.class_perk_rank(&"piercing_rounds")
			if pr > 0:
				if id == &"grenade":
					rt.splash_radius *= 1.0 + 0.15 * float(pr)
				else:
					rt.pierce += pr
			var bb := Game.class_perk_rank(&"big_bang")
			if bb > 0:
				rt.splash_radius *= 1.0 + 0.20 * float(bb)
		"psychic":
			var fo := Game.class_perk_rank(&"focus")
			if fo > 0:
				var m := 1.0 + 0.12 * float(fo)
				rt.splash_radius *= m
				rt.attack_range *= m
			var lt := Game.class_perk_rank(&"lingering_thoughts")
			if lt > 0:
				var dur := 1.0 + 0.20 * float(lt)
				rt.arc_time *= dur
				rt.params["lift_t"] = rt.param("lift_t", 0.5) * dur
				rt.params["warn"] = rt.param("warn", 0.35) * dur
			var te := Game.class_perk_rank(&"third_eye")
			if te > 0:
				rt.crit_chance += 0.08 * float(te)
				rt.params["crit_mult"] = 2.0


static func clear_cache() -> void:
	_cache.clear()
