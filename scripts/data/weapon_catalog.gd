class_name WeaponCatalog
extends RefCounted

const ORDER: Array[StringName] = [&"zapper", &"probe", &"disintegrator", &"cryo"]
const PATHS := {
	&"zapper": "res://data/weapons/zapper.tres",
	&"probe": "res://data/weapons/probe_drone.tres",
	&"disintegrator": "res://data/weapons/disintegrator.tres",
	&"cryo": "res://data/weapons/cryo.tres",
}

static var _cache: Dictionary = {}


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
	if Tuning.data.zapper_chain_enabled and id == &"zapper":
		rt.chain_hops = maxi(rt.chain_hops, Tuning.data.zapper_chain_targets)
	return rt


static func _apply_milestones(id: StringName, rt: WeaponRuntime) -> void:
	match String(id):
		"zapper":
			var chain_r := Game.path_rank(id, &"targets")
			var volt_r := Game.path_rank(id, &"damage")
			var over_r := Game.path_rank(id, &"stun")
			if chain_r >= 3:
				rt.chain_hops += 1
			if chain_r >= 6:
				rt.fork_arcs = true
			if volt_r >= 3:
				rt.arc_width = 1.55
				rt.crackling = true
				rt.damage += 4.0
				rt.bolt_scale = 1.25
			if volt_r >= 6:
				rt.arc_width = 2.25
				rt.bolt_scale = 1.85
				rt.hit_shake = 5.2
				rt.damage += 10.0
			if over_r >= 3:
				rt.overload_pop = true
				rt.stun_chance += 0.08
			if over_r >= 6:
				rt.chain_explode = true
				rt.stun_chance += 0.12
		"disintegrator":
			var blast_r := Game.path_rank(id, &"blast")
			var pay_r := Game.path_rank(id, &"damage")
			var sh_r := Game.path_rank(id, &"execute")
			if blast_r >= 3:
				rt.splash_radius += 22.0
			if blast_r >= 6:
				rt.splash_radius += 40.0
				rt.bolt_scale = 1.7
			if pay_r >= 3:
				rt.pierce += 1
				rt.damage += 10.0
			if pay_r >= 6:
				rt.double_shot = true
				rt.damage += 18.0
			if sh_r >= 3:
				rt.disintegrate_chance += 0.08
			if sh_r >= 6:
				rt.disintegrate_chance += 0.15
				rt.splash_radius += 28.0
		"probe":
			var swarm_r := Game.path_rank(id, &"drones")
			var needle_r := Game.path_rank(id, &"damage")
			var tag_r := Game.path_rank(id, &"mark")
			if swarm_r >= 3:
				rt.fire_rate += 0.45
			if swarm_r >= 6:
				rt.drones += 1
				rt.fire_rate += 0.55
			if needle_r >= 3:
				rt.pierce += 1
				rt.damage += 3.0
			if needle_r >= 6:
				rt.pierce += 1
				rt.damage += 6.0
			if tag_r >= 3:
				rt.mark_chance += 0.10
			if tag_r >= 6:
				rt.mark_chance += 0.16
		"cryo":
			var hail_r := Game.path_rank(id, &"pierce")
			var frost_r := Game.path_rank(id, &"damage")
			var peri_r := Game.path_rank(id, &"freeze")
			if hail_r >= 3:
				rt.pierce += 1
			if hail_r >= 6:
				rt.pierce += 2
			if frost_r >= 3:
				rt.damage += 4.0
			if frost_r >= 6:
				rt.damage += 8.0
				rt.splash_radius += 42.0
			if peri_r >= 3:
				rt.freeze_chance += 0.08
			if peri_r >= 6:
				rt.freeze_chance += 0.12
				rt.splash_radius += 24.0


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
	return {"owned": true, "paths": paths}


static func clear_cache() -> void:
	_cache.clear()
