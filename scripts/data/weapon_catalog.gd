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


static func stats(id: StringName, level: int) -> WeaponLevel:
	var d := get_data(id)
	if d == null:
		return WeaponLevel.new()
	return d.stats_at(level)


static func effect_of(id: StringName) -> StringName:
	var d := get_data(id)
	return d.kill_effect_id if d else &"electric"


static func clear_cache() -> void:
	_cache.clear()
