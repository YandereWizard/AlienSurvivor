class_name SkinCatalog
extends RefCounted
## Ordered list of alien skins. Index 0 is the default and is the byte written
## into match snapshots, so append new skins — do not reorder this list.

const PATHS: Array[String] = [
	"res://td/data/skins/pebble.tres",
	"res://td/data/skins/quill.tres",
]

static var _cache: Array[AlienSkin] = []


static func clear_cache() -> void:
	_cache.clear()


static func all() -> Array[AlienSkin]:
	if _cache.is_empty():
		for path in PATHS:
			var data := load(path) as AlienSkin
			if data:
				_cache.append(data)
	return _cache


static func get_skin(id: StringName) -> AlienSkin:
	var key := String(id)
	for data in all():
		if String(data.id) == key:
			return data
	var skins := all()
	return skins[0] if not skins.is_empty() else null


static func normalize(id: String) -> StringName:
	var data := get_skin(StringName(id))
	return data.id if data else &"pebble"


static func index_of(id: StringName) -> int:
	var skins := all()
	for i in skins.size():
		if skins[i].id == id:
			return i
	return 0


static func by_index(index: int) -> AlienSkin:
	var skins := all()
	if skins.is_empty():
		return null
	return skins[clampi(index, 0, skins.size() - 1)]


static func selected() -> AlienSkin:
	if Game == null:
		return get_skin(&"pebble")
	return get_skin(Game.skin_id)
