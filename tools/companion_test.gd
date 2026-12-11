extends Node
## Headless: companions spawn on extras not main; perk cards need a matching companion.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	WeaponCatalog.clear_cache()
	CompanionCatalog.clear_cache()
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.run_class_ranks = {}
	Game.is_run_active = false
	_ok(errors, not Game.has_companion_for(&"zapper"), "main zapper has no companion")
	_ok(errors, not Game.has_companion_division(&"support"), "no support companion at run start")
	var perks_at_start := 0
	for o in Game.build_offers():
		if bool(o.get("is_class_perk", false)):
			perks_at_start += 1
	_ok(errors, perks_at_start == 0, "no companion perk cards without a companion")
	Game.apply_offer({"id": &"goo", "is_new": true, "is_crate": true})
	_ok(errors, Game.has_companion_for(&"goo") and not Game.has_companion_for(&"zapper"), "goo extra gets a companion; main does not")
	_ok(errors, Game.has_companion_division(&"support") and not Game.has_companion_division(&"psychic"), "support companion only")
	var saw_support := false
	var saw_psychic := false
	var saw_fire := false
	for i in 80:
		for o in Game.build_offers():
			if not bool(o.get("is_class_perk", false)):
				continue
			var cid := StringName(o.get("class_id", &""))
			if cid == &"support":
				saw_support = true
			elif cid == &"psychic":
				saw_psychic = true
			elif cid == &"firepower":
				saw_fire = true
		if saw_support:
			break
	_ok(errors, saw_support, "support perk cards appear with a support companion")
	_ok(errors, not saw_psychic and not saw_fire, "psychic/firepower perk cards stay hidden")
	Game.apply_offer({"id": &"telekinesis", "is_new": true, "is_crate": true})
	_ok(errors, Game.has_companion_for(&"telekinesis") and Game.has_companion_division(&"psychic"), "tk extra companion is psychic")
	var saw_psy := false
	for i in 80:
		for o in Game.build_offers():
			if bool(o.get("is_class_perk", false)) and StringName(o.get("class_id", &"")) == &"psychic":
				saw_psy = true
		if saw_psy:
			break
	_ok(errors, saw_psy, "psychic perk cards appear once a psychic companion joins")
	Game.apply_offer({"id": &"quick_dispatch", "is_class_perk": true, "perk_id": &"quick_dispatch", "max_rank": 3})
	_ok(errors, Game.class_perk_rank(&"quick_dispatch") == 1, "class perk does not spend a weapon pick")
	_ok(errors, Game.weapon_level(&"goo") == 0 and Game.weapon_level(&"zapper") == 0, "weapon 6-cap untouched by class perk")
	_ok(errors, not Meta.can_buy_class_perk(&"support", &"quick_dispatch"), "meta class-perk shop is stubbed off")
	_ok(errors, Meta.buy_class_perk(&"support", &"quick_dispatch") == false, "buy_class_perk no-op")
	_ok(errors, Meta.class_perk_meta_rank(&"support", &"quick_dispatch") == 0, "no permanent class ranks yet")
	var sc := CompanionCatalog.div_class(&"support")
	_ok(errors, sc != null and sc.perks.size() == 2 and sc.perks[0].source == "run" and not sc.perks[0].permanent, "support perks are run placeholders")
	if errors.is_empty():
		print("COMPANION PASS")
		get_tree().quit(0)
	else:
		print("COMPANION FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		errors.append(msg)
