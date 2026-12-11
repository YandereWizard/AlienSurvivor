class_name CompanionCatalog
extends RefCounted

const ORDER: Array[StringName] = [&"support", &"firepower", &"psychic"]
const PATHS := {
	&"support": "res://data/companions/support.tres",
	&"firepower": "res://data/companions/firepower.tres",
	&"psychic": "res://data/companions/psychic.tres",
}

static var _cache: Dictionary = {}


static func div_class(id: StringName) -> CompanionClass:
	if _cache.has(id):
		return _cache[id]
	var path: String = PATHS.get(id, "")
	var d: CompanionClass = load(path) as CompanionClass if path != "" else null
	if d:
		_cache[id] = d
	return d


static func all_perks() -> Array[CompanionPerk]:
	var out: Array[CompanionPerk] = []
	for id in ORDER:
		var c := div_class(id)
		if c == null:
			continue
		for p in c.perks:
			if p:
				out.append(p)
	return out


static func class_of_perk(perk_id: StringName) -> CompanionClass:
	for id in ORDER:
		var c := div_class(id)
		if c and c.perk_by_id(perk_id):
			return c
	return null


static func clear_cache() -> void:
	_cache.clear()
