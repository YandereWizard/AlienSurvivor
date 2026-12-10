class_name WeaponEpic
extends Resource
## Bonus 7th pick unlocked by path-tier prerequisites. Does not spend a pick.

@export var id: StringName = &"epic"
@export var display_name: String = "Epic"
@export var blurb: String = ""
## path id (String) -> minimum tier. Example: {"a": 4, "c": 2}
@export var requires: Dictionary = {}
@export var stats: Dictionary = {}
@export var flag: StringName = &""
@export var params: Dictionary = {}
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


func picks_needed() -> int:
	var s := 0
	for k in requires.keys():
		s += int(requires[k])
	return s


func req_line() -> String:
	var bits: PackedStringArray = []
	for k in requires.keys():
		var letter := String(k).to_upper()
		bits.append("%s%d" % [letter, int(requires[k])])
	return " + ".join(bits)
