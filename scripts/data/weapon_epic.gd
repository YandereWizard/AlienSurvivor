class_name WeaponEpic
extends Resource
## Bonus card unlocked by path-tier prerequisites. Default: does not spend a pick.

@export var id: StringName = &"epic"
@export var display_name: String = "Epic"
@export var blurb: String = ""
## path id (String) -> minimum tier. Example: {"targets": 4, "damage": 2}
@export var requires: Dictionary = {}
@export var stats: Dictionary = {}
@export var flag: StringName = &""
## When false (default) the Epic is a bonus 7th pick and does not count toward the 6-pick cap.
@export var counts_as_pick: bool = false


func met(ranks: Dictionary) -> bool:
	if requires.is_empty():
		return false
	for k in requires.keys():
		var need := int(requires[k])
		var have := int(ranks.get(String(k), ranks.get(k, 0)))
		if have < need:
			return false
	return true


func req_line() -> String:
	var bits: PackedStringArray = []
	for k in requires.keys():
		bits.append("%s %d" % [String(k).capitalize(), int(requires[k])])
	return " + ".join(bits)
