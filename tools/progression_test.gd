extends Node
## Headless: each weapon's Epic recipe, 6-pick cap, crate, Disintegrator hold.


const RECIPES := {
	&"zapper": {"a": 2, "b": 2, "c": 2},
	&"probe": {"a": 4, "c": 2},
	&"grenade": {"a": 3, "b": 2, "c": 1},
	&"cryo": {"b": 3, "c": 3},
	&"disc": {"a": 4, "b": 2},
	&"goo": {"b": 2, "c": 4},
	&"probe_rain": {"a": 3, "b": 3},
	&"saucer": {"a": 3, "c": 3},
	&"telekinesis": {"a": 4, "c": 2},
}


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	WeaponCatalog.clear_cache()
	_ok(errors, not WeaponCatalog.offer_ids().has(&"disintegrator"), "Disintegrator not in offer pool")
	_ok(errors, not WeaponCatalog.picker_ids().has(&"disintegrator"), "Disintegrator not in picker")
	var dis := WeaponCatalog.get_data(&"disintegrator")
	_ok(errors, dis != null and not dis.enabled, "Disintegrator enabled=false")
	_ok(errors, WeaponCatalog.epic_of(&"zapper") != null and String(WeaponCatalog.epic_of(&"zapper").id) != "epic", "placeholder Overdrive removed")
	_ok(errors, WeaponCatalog.epic_of(&"zapper").display_name.find("Overdrive") < 0, "no Overdrive name")
	for id in RECIPES.keys():
		_check_weapon(errors, id)
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.is_run_active = false
	var crate_seen := false
	for i in 12:
		for o in Game.build_offers():
			if bool(o.get("is_crate", false)) or StringName(o.get("id", &"")) != &"zapper" and bool(o.get("is_new", false)):
				crate_seen = true
	_ok(errors, crate_seen, "Weapon Crate appears while under extra cap")
	Game.apply_offer({"id": &"probe", "is_new": true, "is_crate": true})
	Game.apply_offer({"id": &"cryo", "is_new": true, "is_crate": true})
	Game.apply_offer({"id": &"disc", "is_new": true, "is_crate": true})
	_ok(errors, Game.extra_weapon_count() == 3, "3 extras owned")
	var crate_at_cap := false
	for o in Game.build_offers():
		if bool(o.get("is_crate", false)):
			crate_at_cap = true
	_ok(errors, not crate_at_cap, "crate hidden at 3 extras")
	Game.run_main = &"grenade"
	Game.run_loadout = {&"grenade": WeaponCatalog.blank_entry(&"grenade")}
	var zap_ok := false
	for i in 80:
		for o in Game.build_offers():
			if StringName(o.get("id", &"")) == &"zapper" and (bool(o.get("is_crate", false)) or bool(o.get("is_new", false))):
				zap_ok = true
		if zap_ok:
			break
	_ok(errors, zap_ok, "Zapper can crate when not main")
	if errors.is_empty():
		print("PROGRESSION PASS")
		get_tree().quit(0)
	else:
		print("PROGRESSION FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _check_weapon(errors: PackedStringArray, id: StringName) -> void:
	var data := WeaponCatalog.get_data(id)
	_ok(errors, data != null and data.paths.size() == 3, "%s 3 paths" % String(id))
	_ok(errors, data.enabled, "%s enabled" % String(id))
	for p in data.paths:
		_ok(errors, p != null and p.tiers.size() == 5, "%s path %s has 5 tiers" % [String(id), String(p.id)])
	var epic := WeaponCatalog.epic_of(id)
	_ok(errors, epic != null and not epic.counts_as_pick, "%s epic is bonus pick" % String(id))
	_ok(errors, epic.picks_needed() == 6, "%s epic recipe sums to 6" % String(id))
	Game.run_main = id
	Game.run_loadout = {id: WeaponCatalog.blank_entry(id)}
	Game.is_run_active = false
	var recipe: Dictionary = RECIPES[id]
	var picks := 0
	for pid in recipe.keys():
		var need := int(recipe[pid])
		for r in need:
			Game.apply_offer({"id": id, "is_new": false, "path_id": StringName(pid), "next": r + 1})
			picks += 1
	_ok(errors, Game.weapon_level(id) == 6, "%s 6 picks after recipe" % String(id))
	_ok(errors, Game.weapon_level(id) == picks, "%s pick count matches" % String(id))
	_ok(errors, epic.met(Game.run_loadout[id]["paths"]), "%s epic prereqs met" % String(id))
	var saw := false
	var off := Game.build_offers()
	for o in off:
		if bool(o.get("is_epic", false)) and StringName(o.get("id", &"")) == id:
			saw = true
	_ok(errors, saw, "%s Epic pinned in offer" % String(id))
	_ok(errors, off.size() == 3, "%s offer size 3" % String(id))
	Game.apply_offer({"id": id, "is_epic": true})
	_ok(errors, Game.has_epic(id), "%s epic applied" % String(id))
	_ok(errors, Game.weapon_level(id) == 6, "%s epic does not spend a pick" % String(id))
	var before := Game.weapon_level(id)
	Game.apply_offer({"id": id, "is_new": false, "path_id": &"a", "next": Game.path_rank(id, &"a") + 1})
	_ok(errors, Game.weapon_level(id) == before, "%s 6-cap refuses extra tier" % String(id))
	var rt := WeaponCatalog.resolve(id)
	_ok(errors, rt.has_flag(epic.flag), "%s runtime has epic flag" % String(id))


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		errors.append(msg)
