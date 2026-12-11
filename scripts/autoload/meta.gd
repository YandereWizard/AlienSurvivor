extends Node
## Autoload `Meta` — persistent player level, shop upgrades, and loadout flags.

signal changed

const PATH := "user://meta.json"
const VERSION := 3

var catalog: MetaCatalog
var level: int = 1
var xp: float = 0.0
var points: int = 0
var ranks: Dictionary = {"max_health": 0, "pickup_radius": 0, "xp_value": 0}
var unlocked_levels: Array = [1]
var plasma_unlocked: bool = false
var heavy_weapon: String = "grenade"
var main_weapon: String = "zapper"
## Permanent companion-class perk ranks. Empty until the 20-level shop sells them.
## Keys: "support/quick_dispatch" etc. Never granted yet.
var class_perk_ranks: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	catalog = load("res://data/meta/catalog.tres") as MetaCatalog
	if catalog == null:
		catalog = MetaCatalog.new()
	load_meta()


## Account XP curve: `xp_base * level^xp_per_level_scale` (36 * L^1.15), cap 20.
## Run conversion (unchanged): `kills * 5 + seconds * 0.7`. One shop point per account level.
func xp_to_next(at_level: int = -1) -> float:
	var lv := at_level if at_level > 0 else level
	if lv >= catalog.max_level:
		return 0.0
	return catalog.xp_base * pow(float(lv), catalog.xp_per_level_scale)


func grant_xp(amount: float) -> int:
	if amount <= 0.0 or level >= catalog.max_level:
		return 0
	xp += amount
	var gained := 0
	while level < catalog.max_level and xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		points += 1
		gained += 1
	if level >= catalog.max_level:
		xp = 0.0
	save_meta()
	changed.emit()
	return gained


func helmet_pips() -> int:
	var base_hp := int(round(Tuning.data.player_max_hp))
	return mini(catalog.helmet_pip_cap, base_hp + int(ranks.get("max_health", 0)))


func pickup_mult() -> float:
	return 1.0 + catalog.pickup_pct_per_rank * float(ranks.get("pickup_radius", 0))


func xp_value_mult() -> float:
	return 1.0 + catalog.xp_value_pct_per_rank * float(ranks.get("xp_value", 0))


func max_rank(id: String) -> int:
	match id:
		"max_health":
			return catalog.health_max_rank
		"pickup_radius":
			return catalog.pickup_max_rank
		"xp_value":
			return catalog.xp_value_max_rank
		"plasma":
			return 1
	return 0


func cost_for(id: String) -> int:
	var r := int(ranks.get(id, 0))
	var costs: Array[int] = []
	match id:
		"max_health":
			costs = catalog.health_costs
		"pickup_radius":
			costs = catalog.pickup_costs
		"xp_value":
			costs = catalog.xp_value_costs
	if id == "plasma":
		return 0 if plasma_unlocked else catalog.plasma_cost
	if r >= costs.size():
		return 0
	return int(costs[r])


func can_buy(id: String) -> bool:
	if id == "plasma":
		return (not plasma_unlocked) and level >= catalog.plasma_min_level and points >= catalog.plasma_cost
	var r := int(ranks.get(id, 0))
	return r < max_rank(id) and points >= cost_for(id) and cost_for(id) > 0


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var c := cost_for(id)
	points -= c
	if id == "plasma":
		plasma_unlocked = true
	else:
		ranks[id] = int(ranks.get(id, 0)) + 1
	save_meta()
	changed.emit()
	return true


func refund_all() -> void:
	var spent := 0
	for id in ranks.keys():
		var r := int(ranks[id])
		var costs: Array[int] = catalog.health_costs
		if id == "pickup_radius":
			costs = catalog.pickup_costs
		elif id == "xp_value":
			costs = catalog.xp_value_costs
		for i in r:
			if i < costs.size():
				spent += int(costs[i])
		ranks[id] = 0
	points += spent
	save_meta()
	changed.emit()


func reset_all() -> void:
	level = 1
	xp = 0.0
	points = 0
	ranks = {"max_health": 0, "pickup_radius": 0, "xp_value": 0}
	unlocked_levels = [1]
	plasma_unlocked = false
	heavy_weapon = "grenade"
	main_weapon = "zapper"
	class_perk_ranks = {}
	save_meta()
	changed.emit()


func is_level_unlocked(idx: int) -> bool:
	return unlocked_levels.has(idx) or unlocked_levels.has(float(idx))


func is_level_open(id: StringName) -> bool:
	var d := LevelCatalog.get_data(id)
	if d != null and d.test_level:
		return true
	return is_level_unlocked(d.index if d else 1)


func unlock_next(cleared_id: StringName) -> void:
	var d := LevelCatalog.get_data(cleared_id)
	if d == null:
		return
	var nxt := d.index + 1
	if nxt > 3:
		return
	if not is_level_unlocked(nxt):
		unlocked_levels.append(nxt)
		save_meta()
		changed.emit()


func unlock_all() -> void:
	unlocked_levels = [1, 2, 3]
	plasma_unlocked = true
	save_meta()
	changed.emit()


func heavy_slot() -> StringName:
	# Disintegrator is on hold; Grenade is always the heavy weapon.
	return &"grenade"


func set_heavy_slot(id: StringName) -> void:
	if id == &"disintegrator" and not plasma_unlocked:
		return
	if id != &"grenade" and id != &"disintegrator":
		return
	heavy_weapon = String(id)
	save_meta()
	changed.emit()


func main_weapon_id() -> StringName:
	var id := StringName(main_weapon)
	if not WeaponCatalog.picker_ids().has(id) or WeaponCatalog.get_data(id) == null:
		return &"zapper"
	return id


func set_main_weapon(id: StringName) -> void:
	if not WeaponCatalog.picker_ids().has(id) or WeaponCatalog.get_data(id) == null:
		return
	main_weapon = String(id)
	if id == &"grenade":
		heavy_weapon = "grenade"
	save_meta()
	changed.emit()


func class_perk_key(class_id: StringName, perk_id: StringName) -> String:
	return "%s/%s" % [String(class_id), String(perk_id)]


func class_perk_meta_rank(class_id: StringName, perk_id: StringName) -> int:
	return int(class_perk_ranks.get(class_perk_key(class_id, perk_id), 0))


func can_buy_class_perk(_class_id: StringName, _perk_id: StringName) -> bool:
	## Stub: permanent class perks are not sold in the 20-level shop yet.
	return false


func buy_class_perk(_class_id: StringName, _perk_id: StringName) -> bool:
	## Stub hook for later: spend an account point to lock a class perk permanently.
	return false


func run_meta_xp(kills: int, seconds: float) -> float:
	return float(kills) * catalog.run_xp_per_kill + seconds * catalog.run_xp_per_second


func affordable_map() -> Dictionary:
	var out := {}
	for id in ["max_health", "pickup_radius", "xp_value", "plasma"]:
		out[id] = can_buy(id)
	return out


func unlock_cards(before: Dictionary) -> Array:
	var out: Array = []
	const NAMES := {
		"max_health": "MAX HEALTH",
		"pickup_radius": "PICKUP RADIUS",
		"xp_value": "XP VALUE",
		"plasma": "PLASMA WEAPON",
	}
	for id in ["max_health", "pickup_radius", "xp_value", "plasma"]:
		var now := can_buy(id)
		var was := bool(before.get(id, false))
		if now and not was:
			var r := int(ranks.get(id, 0))
			if id == "plasma":
				r = 0
			out.append({
				"id": id,
				"name": NAMES.get(id, id),
				"from": r,
				"to": r + 1,
				"cost": cost_for(id),
				"tag": "NOW AFFORDABLE",
			})
	return out


func load_meta() -> void:
	if not FileAccess.file_exists(PATH):
		save_meta()
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	var ver := int(d.get("version", 1))
	if ver > VERSION:
		push_warning("meta.json newer than this build")
	level = clampi(int(d.get("level", 1)), 1, catalog.max_level)
	xp = float(d.get("xp", 0.0))
	points = maxi(int(d.get("points", 0)), 0)
	var r: Variant = d.get("ranks", {})
	if typeof(r) == TYPE_DICTIONARY:
		ranks["max_health"] = int(r.get("max_health", 0))
		ranks["pickup_radius"] = int(r.get("pickup_radius", 0))
		ranks["xp_value"] = int(r.get("xp_value", 0))
	plasma_unlocked = bool(d.get("plasma_unlocked", false))
	var hw := String(d.get("heavy_weapon", "grenade"))
	heavy_weapon = hw if hw == "disintegrator" and plasma_unlocked else "grenade"
	var mw := String(d.get("main_weapon", "zapper"))
	main_weapon = mw
	if main_weapon == "disintegrator" and not plasma_unlocked:
		main_weapon = "zapper"
	var ul: Variant = d.get("unlocked_levels", [1])
	unlocked_levels = []
	if typeof(ul) == TYPE_ARRAY:
		for v in ul:
			unlocked_levels.append(int(v))
	if unlocked_levels.is_empty():
		unlocked_levels = [1]
	var cp: Variant = d.get("class_perk_ranks", {})
	class_perk_ranks = {}
	if typeof(cp) == TYPE_DICTIONARY:
		class_perk_ranks = (cp as Dictionary).duplicate()


func save_meta() -> void:
	var payload := {
		"version": VERSION,
		"level": level,
		"xp": xp,
		"points": points,
		"ranks": ranks.duplicate(),
		"unlocked_levels": unlocked_levels.duplicate(),
		"plasma_unlocked": plasma_unlocked,
		"heavy_weapon": heavy_weapon,
		"main_weapon": main_weapon,
		"class_perk_ranks": class_perk_ranks.duplicate(),
	}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write meta.json")
		return
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
