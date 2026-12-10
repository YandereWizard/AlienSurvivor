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
		var add := p.per_rank * float(r)
		match String(p.id):
			"targets":
				rt.chain_hops += int(round(add))
			"drones":
				rt.drones += int(round(add))
			"pierce":
				rt.pierce += int(round(add))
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
	if Tuning.data.zapper_chain_enabled and id == &"zapper":
		rt.chain_hops = maxi(rt.chain_hops, Tuning.data.zapper_chain_targets)
	return rt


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
