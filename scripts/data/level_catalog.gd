class_name LevelCatalog
extends RefCounted

const ORDER: Array[StringName] = [&"level_1", &"level_2", &"level_3"]
const TEST_IDS: Array[StringName] = [&"test_farmers", &"test_chickens", &"test_orbs"]
const PATHS := {
	&"level_1": "res://data/levels/level_1.tres",
	&"level_2": "res://data/levels/level_2.tres",
	&"level_3": "res://data/levels/level_3.tres",
	&"test_farmers": "res://data/levels/test_farmers.tres",
	&"test_chickens": "res://data/levels/test_chickens.tres",
	&"test_orbs": "res://data/levels/test_orbs.tres",
}

static var _cache: Dictionary = {}


static func get_data(id: StringName) -> LevelData:
	if _cache.has(id):
		return _cache[id]
	var path: String = PATHS.get(id, "")
	var d: LevelData = load(path) as LevelData if path != "" else null
	if d:
		_cache[id] = d
	return d


static func by_index(idx: int) -> LevelData:
	if idx < 1 or idx > ORDER.size():
		return get_data(&"level_1")
	return get_data(ORDER[idx - 1])


static func next_id(id: StringName) -> StringName:
	var i := ORDER.find(id)
	if i < 0 or i + 1 >= ORDER.size():
		return &""
	return ORDER[i + 1]


static func clear_cache() -> void:
	_cache.clear()
