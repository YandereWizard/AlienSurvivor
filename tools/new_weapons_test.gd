extends Node
## Headless: new weapons fire, upgrade to cap, extra cap holds at 3.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	Meta.unlock_all()
	Game.god_mode = true
	Game.damage_numbers = false
	Game.is_run_active = true
	Game.is_dead = false
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"goo": WeaponCatalog.blank_entry(&"goo"),
		&"probe_rain": WeaponCatalog.blank_entry(&"probe_rain"),
		&"saucer": WeaponCatalog.blank_entry(&"saucer"),
	}
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(6)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.rebuild_arsenal()
	var layer: Node = game.get_node_or_null("Arena/Entities")
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var farmers: Array = []
	for p in [Vector2(70, 8), Vector2(100, 24), Vector2(88, -16)]:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		f.reset_farmer()
		f.max_hp = 400.0
		f.hp = 400.0
		f.global_position = p
		farmers.append(f)
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	_ok(errors, ars != null, "arsenal")
	if ars:
		ars._fire_goo(WeaponCatalog.resolve(&"goo"), Game.player.global_position + Vector2(18, -16), farmers[0].global_position, ars._emitters.get(&"goo"))
		ars._fire_rain(WeaponCatalog.resolve(&"probe_rain"))
		ars._sync_saucers()
		if not ars._saucers.is_empty():
			ars._saucers[0]._fire(WeaponCatalog.resolve(&"saucer"), farmers[0])
	await _frames(20)
	var blobs := 0
	var puddles := 0
	var darts := 0
	for n in get_tree().get_nodes_in_group("goo_blob"):
		if n is GooBlob and (n as GooBlob).visible:
			blobs += 1
	for n in get_tree().get_nodes_in_group("goo_puddle"):
		if n is GooPuddle and (n as GooPuddle).visible:
			puddles += 1
	for n in get_tree().get_nodes_in_group("probe_dart"):
		if n is ProbeDart and (n as ProbeDart).visible:
			darts += 1
	_ok(errors, blobs + puddles >= 1, "goo fired (blob or puddle live)")
	_ok(errors, darts >= 1, "probe rain dart/reticle live")
	_ok(errors, ars != null and ars._saucers.size() >= 1, "saucer craft spawned")
	Game.run_loadout[&"goo"] = {"owned": true, "paths": {"gloop": 6, "stickier": 0, "splatter": 0}}
	_ok(errors, WeaponCatalog.resolve(&"goo").acid, "goo upgrades to Acid Goo at 6")
	Game.run_loadout[&"probe_rain"] = {"owned": true, "paths": {"volley": 6, "homing": 6, "impact": 0}}
	# 6-cap: sum would be 12; resolve still reads the ranks we force
	_ok(errors, WeaponCatalog.resolve(&"probe_rain").dart_count == 3, "rain volley cap 3 darts")
	Game.run_loadout[&"saucer"] = {"owned": true, "paths": {"beam": 0, "squadron": 6, "abduct": 0}}
	_ok(errors, WeaponCatalog.resolve(&"saucer").saucer_count == 3, "saucer squadron cap 3")
	Game.run_main = &"grenade"
	Game.run_loadout = {&"grenade": WeaponCatalog.blank_entry(&"grenade")}
	Game.apply_offer({"id": &"zapper", "is_new": true})
	Game.apply_offer({"id": &"goo", "is_new": true})
	Game.apply_offer({"id": &"probe_rain", "is_new": true})
	_ok(errors, Game.extra_weapon_count() == 3, "3 extras with main=grenade")
	var any_new := false
	for o in Game.build_offers():
		if bool(o.get("is_new", false)):
			any_new = true
	_ok(errors, not any_new, "no new-weapon cards at extra cap")
	Game.apply_offer({"id": &"saucer", "is_new": true})
	_ok(errors, not Game.owns_weapon(&"saucer"), "4th extra blocked")
	if errors.is_empty():
		print("NEW_WEAPONS PASS")
		get_tree().quit(0)
	else:
		print("NEW_WEAPONS FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		errors.append(msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
