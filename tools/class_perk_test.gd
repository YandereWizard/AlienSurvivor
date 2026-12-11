extends Node
## Class Points: grant, costs, gating, persistence, respec, companion-gated apply, in-run cap.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	CompanionCatalog.clear_cache()
	WeaponCatalog.clear_cache()
	Meta.reset_all()

	_ok(errors, Meta.class_perk_cost_total() == 54, "all 15 perks cost 54")
	_ok(errors, _class_cost(&"support") == 18 and _class_cost(&"firepower") == 18 and _class_cost(&"psychic") == 18, "each class costs 18 to max")
	_ok(errors, Meta.class_points == 1 and Meta.class_points_granted == 1, "lv1 grants 1 class point")
	_ok(errors, Meta.can_buy_class_perk(&"support", &"quick_dispatch"), "rank 1 of 3-rank costs 1")
	_ok(errors, Meta.class_perk_cost(&"support", &"quick_dispatch") == 1, "quick dispatch R1 = 1")
	_ok(errors, not Meta.can_buy_class_perk(&"support", &"field_medic"), "field medic gated before QD1")
	_ok(errors, not Meta.can_buy_class_perk(&"support", &"overclock"), "overclock gated before QD1")
	_ok(errors, not Meta.can_buy_class_perk(&"firepower", &"executioner"), "executioner gated before HB1")
	_ok(errors, not Meta.can_buy_class_perk(&"psychic", &"mind_spike"), "mind spike gated before Focus 1")

	_ok(errors, Meta.buy_class_perk(&"support", &"quick_dispatch"), "buy QD1")
	_ok(errors, Meta.class_points == 0 and Meta.class_perk_meta_rank(&"support", &"quick_dispatch") == 1, "spent 1, rank 1")
	_ok(errors, Meta.can_buy_class_perk(&"support", &"field_medic") == false, "field medic costs 3, have 0")
	Meta.class_points = 10
	_ok(errors, Meta.class_perk_cost(&"support", &"quick_dispatch") == 2, "QD R2 costs 2")
	_ok(errors, Meta.buy_class_perk(&"support", &"quick_dispatch"), "buy QD2")
	_ok(errors, Meta.class_perk_cost(&"support", &"quick_dispatch") == 3, "QD R3 costs 3")
	_ok(errors, Meta.buy_class_perk(&"support", &"field_medic"), "field medic unlocked after QD1")
	_ok(errors, Meta.class_perk_meta_rank(&"support", &"field_medic") == 1, "field medic rank 1")
	_ok(errors, Meta.class_perk_cost(&"support", &"scrap_magnet") == 1, "2-rank R1 costs 1")
	_ok(errors, Meta.buy_class_perk(&"support", &"scrap_magnet"), "buy scrap R1")
	_ok(errors, Meta.class_perk_cost(&"support", &"scrap_magnet") == 2, "2-rank R2 costs 2")

	# Retroactive grant on old save (version 3, level 8, no class_points).
	var old := {
		"version": 3,
		"level": 8,
		"xp": 4.0,
		"points": 3,
		"ranks": {"max_health": 0, "pickup_radius": 0, "xp_value": 0},
		"unlocked_levels": [1],
		"plasma_unlocked": false,
		"heavy_weapon": "grenade",
		"main_weapon": "zapper",
	}
	var f := FileAccess.open(Meta.PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old, "\t"))
	f.close()
	Meta.class_points = 0
	Meta.class_points_granted = 0
	Meta.class_perk_ranks = {}
	Meta.load_meta()
	_ok(errors, Meta.level == 8 and Meta.class_points == 8 and Meta.class_points_granted == 8, "retroactive class points = account level")
	_ok(errors, int(JSON.parse_string(FileAccess.get_file_as_string(Meta.PATH)).get("version", 0)) == 4, "migrated save is version 4")

	Meta.reset_all()
	Meta.level = 12
	Meta.class_points = 0
	Meta.class_points_granted = 0
	_ok(errors, Meta._sync_class_point_grant() and Meta.class_points == 12, "sync grants 12 at lv12")
	Meta.save_meta()
	var pts := Meta.class_points
	Meta.buy_class_perk(&"psychic", &"focus")
	Meta.buy_class_perk(&"psychic", &"focus")
	var spent := Meta.class_perk_points_spent()
	_ok(errors, spent == 3 and Meta.class_perk_meta_rank(&"psychic", &"focus") == 2, "bought focus 2 (1+2)")
	Meta.class_points = 99
	Meta.load_meta()
	_ok(errors, Meta.class_perk_meta_rank(&"psychic", &"focus") == 2 and Meta.class_points == pts - 3, "ranks persist across reload")

	Meta.respec_class_perks()
	_ok(errors, Meta.class_perk_meta_rank(&"psychic", &"focus") == 0, "respec clears ranks")
	_ok(errors, Meta.class_points == pts, "respec refunds class points")

	# Apply only when that division's companion is present.
	Meta.reset_all()
	Meta.class_points = 20
	_ok(errors, Meta.buy_class_perk(&"firepower", &"hot_barrels"), "buy hot barrels")
	_ok(errors, Meta.buy_class_perk(&"support", &"quick_dispatch"), "buy QD for apply test")
	Game.is_run_active = true
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.run_class_ranks = Meta.seed_run_class_ranks()
	_ok(errors, Game.class_perk_rank(&"hot_barrels") == 1, "meta rank seeds the run")
	var z0 := WeaponCatalog.resolve(&"zapper")
	var z_want := WeaponCatalog.get_data(&"zapper").base_damage * Tuning.data.main_dmg_curve[0]
	_ok(errors, not Game.has_companion_for(&"zapper"), "main zapper has no companion")
	_ok(errors, is_equal_approx(z0.damage, z_want), "main firepower is not class-buffed without companion")
	Game.run_loadout[&"grenade"] = WeaponCatalog.blank_entry(&"grenade")
	Game.run_loadout[&"goo"] = WeaponCatalog.blank_entry(&"goo")
	_ok(errors, Game.has_companion_division(&"firepower") and Game.has_companion_for(&"grenade"), "grenade extra is firepower companion")
	var extra_m := Tuning.data.extra_weapon_damage_mult
	var g := WeaponCatalog.resolve(&"grenade")
	var g_base := WeaponCatalog.get_data(&"grenade").base_damage * extra_m
	_ok(errors, g.damage > g_base * 1.05, "hot barrels applies to firepower companion weapon")
	var goo := WeaponCatalog.resolve(&"goo")
	_ok(errors, goo.fire_rate > WeaponCatalog.get_data(&"goo").base_fire_rate * 1.05, "quick dispatch applies to support companion weapon")
	# Psychic perk seeded but no psychic companion: no focus area bump.
	Meta.buy_class_perk(&"psychic", &"focus")
	Game.run_class_ranks = Meta.seed_run_class_ranks()
	Game.run_loadout.erase(&"disc")
	_ok(errors, Game.class_perk_rank(&"focus") == 1 and not Game.has_companion_division(&"psychic"), "focus seeded, no psychic companion")
	Game.run_loadout[&"disc"] = WeaponCatalog.blank_entry(&"disc")
	var disc := WeaponCatalog.resolve(&"disc")
	_ok(errors, disc.attack_range > WeaponCatalog.get_data(&"disc").base_range * 1.05, "focus applies once a psychic companion joins")

	# In-run cards respect max_rank leftover only for original 6.
	Game.run_class_ranks = {"quick_dispatch": 2, "hot_barrels": 3}
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"goo": WeaponCatalog.blank_entry(&"goo"),
		&"grenade": WeaponCatalog.blank_entry(&"grenade"),
	}
	var saw_qd3 := false
	var saw_hb := false
	var saw_scrap := false
	for i in 90:
		for o in Game.build_offers():
			if not bool(o.get("is_class_perk", false)):
				continue
			var pid := String(o.get("perk_id", ""))
			if pid == "quick_dispatch":
				_ok(errors, int(o.get("from", -1)) == 2 and int(o.get("next", -1)) == 3, "in-run QD offers remaining rank 3")
				saw_qd3 = true
			if pid == "hot_barrels":
				saw_hb = true
			if pid == "scrap_magnet" or pid == "piercing_rounds" or pid == "third_eye":
				saw_scrap = true
		if saw_qd3:
			break
	_ok(errors, saw_qd3, "in-run offers leftover QD rank")
	_ok(errors, not saw_hb, "maxed hot barrels not offered in-run")
	_ok(errors, not saw_scrap, "meta-only perks never appear as in-run cards")
	Game.apply_offer({"id": &"quick_dispatch", "is_class_perk": true, "perk_id": &"quick_dispatch", "max_rank": 3})
	_ok(errors, Game.class_perk_rank(&"quick_dispatch") == 3, "in-run card caps at max_rank")
	_ok(errors, Meta.class_perk_meta_rank(&"support", &"quick_dispatch") == 1, "in-run rank does not write meta")

	# Level-up grants a Class Point without touching shop math beyond existing +1 shop point.
	Meta.reset_all()
	var shop0 := Meta.points
	var cp0 := Meta.class_points
	var gained := Meta.grant_xp(200.0)
	_ok(errors, gained >= 1 and Meta.class_points == cp0 + gained, "each account level grants 1 class point")
	_ok(errors, Meta.points == shop0 + gained, "shop points still +1 per level (separate pool)")

	if errors.is_empty():
		print("CLASS_PERK PASS")
		get_tree().quit(0)
	else:
		print("CLASS_PERK FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _class_cost(cid: StringName) -> int:
	var cc := CompanionCatalog.div_class(cid)
	var t := 0
	if cc:
		for p in cc.perks:
			if p:
				for i in p.max_rank:
					t += p.cost_for_next(i)
	return t


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		errors.append(msg)
