class_name TdRun
extends RefCounted
## Rewards already locked in this run. Ids are the source of truth.
## Every peer rebuilds the same numbers from the shared book.


var seed: int = 0
var offer_n: int = 0
var team_ids: PackedStringArray = PackedStringArray()
var self_ids: Dictionary = {}


func team_mul(stat: StringName) -> float:
	return _fold(team_ids, stat, true)


func team_add(stat: StringName) -> float:
	return _fold(team_ids, stat, false)


func self_mul(peer: int, stat: StringName) -> float:
	return _fold(_row(peer), stat, true)


func self_add(peer: int, stat: StringName) -> float:
	return _fold(_row(peer), stat, false)


func _row(peer: int) -> PackedStringArray:
	if not self_ids.has(peer):
		return PackedStringArray()
	var row: Variant = self_ids[peer]
	if row is PackedStringArray:
		return row
	var out := PackedStringArray()
	if row is Array:
		for item in row:
			out.append(String(item))
	return out


func _fold(ids: PackedStringArray, stat: StringName, mul: bool) -> float:
	var acc := 1.0 if mul else 0.0
	for id in ids:
		var data := TdCatalog.reward(StringName(id))
		if data == null or data.stat != stat:
			continue
		if mul and data.mode == &"mul":
			acc *= data.amount
		elif not mul and data.mode == &"add":
			acc += data.amount
	return acc
