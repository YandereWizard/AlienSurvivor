extends Node
## Every enabled weapon node/Epic (except Plasma) changes a measurable stat or flag,
## and previously stubbed effects actually run.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	WeaponCatalog.clear_cache()
	Meta.reset_all()
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.god_mode = true
	Game.damage_numbers = false
	Game.run_main = &"disc"
	Game.run_loadout = {&"disc": WeaponCatalog.blank_entry(&"disc")}
	Game.run_class_ranks = {}
	Game.clear_buffs()

	_check_every_node(errors)
	_check_stub_stats(errors)
	await _check_stub_behavior(errors)

	if errors.is_empty():
		print("NODE_EFFECT PASS")
		get_tree().quit(0)
	else:
		print("NODE_EFFECT FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _check_every_node(errors: PackedStringArray) -> void:
	var checked := 0
	for id in WeaponCatalog.ORDER:
		if id == &"disintegrator":
			continue
		var data := WeaponCatalog.get_data(id)
		if data == null or not data.enabled:
			continue
		for p in data.paths:
			if p == null:
				continue
			var prev := ""
			for rank in range(0, p.max_rank + 1):
				var fp := _fp_at(id, StringName(p.id), rank, false)
				if rank > 0:
					_ok(errors, fp != prev, "%s path %s rank %d changes a stat/flag" % [String(id), String(p.id), rank])
					checked += 1
				prev = fp
		var epic := WeaponCatalog.epic_of(id)
		if epic:
			var base := _fp_at(id, &"a", 0, false)
			var with := _fp_at(id, &"a", 0, true)
			_ok(errors, with != base, "%s Epic changes a stat/flag" % String(id))
			checked += 1
	_ok(errors, checked >= 9 * 15, "checked every enabled path rank plus Epics")
	print("  checked ", checked, " nodes/epics")


func _fp_at(id: StringName, path_id: StringName, rank: int, epic: bool) -> String:
	var entry := WeaponCatalog.blank_entry(id)
	entry["paths"][String(path_id)] = rank
	entry["epic"] = epic
	Game.run_loadout = {
		&"disc": WeaponCatalog.blank_entry(&"disc"),
		id: entry,
	}
	if id == &"disc":
		Game.run_main = &"zapper"
		Game.run_loadout[&"zapper"] = WeaponCatalog.blank_entry(&"zapper")
	else:
		Game.run_main = &"disc"
	return WeaponCatalog.fingerprint(WeaponCatalog.resolve(id))


func _check_stub_stats(errors: PackedStringArray) -> void:
	Game.run_main = &"disc"
	var probe := _resolve_rank(&"probe", &"b", 3)
	_ok(errors, probe.has_flag(&"probe.splinter") and probe.param("splinter_pct", 0.0) == 0.5, "probe.splinter sets flag + 50% mini dmg")
	var rain := _resolve_rank(&"probe_rain", &"a", 4)
	_ok(errors, rain.has_flag(&"rain.dual") and int(rain.param("sats", 0.0)) == 2, "rain.dual sets 2 satellites")
	var rain5 := _resolve_rank(&"probe_rain", &"a", 5)
	_ok(errors, int(rain5.param("sats", 0.0)) == 3, "constellation sets 3 satellites")
	var cryo := _resolve_rank(&"cryo", &"b", 2)
	_ok(errors, cryo.has_flag(&"cryo.bite") and cryo.param("frostbite_dps", 0.0) == 3.0, "cryo.bite frostbite 3 dps")
	var nade := _resolve_rank(&"grenade", &"b", 3)
	_ok(errors, nade.has_flag(&"grenade.concussive") and nade.param("collide_dmg", 0.0) == 10.0, "concussive collide_dmg 10")
	var goo := _resolve_rank(&"goo", &"a", 2)
	_ok(errors, goo.has_flag(&"goo.fan") and goo.param("spread_deg", 0.0) == 25.0 and goo.blob_count == 3, "goo.fan 3 blobs / 25°")
	var disc := _resolve_rank(&"disc", &"c", 4)
	_ok(errors, disc.has_flag(&"disc.vacuum") and disc.param("vac_pickup", 0.0) == 0.1, "disc vacuum +10% pickup")
	Game.run_loadout = {&"disc": WeaponCatalog.blank_entry(&"disc")}
	Game.run_loadout[&"disc"]["paths"]["c"] = 4
	var r0 := Tuning.data.pickup_radius * Meta.pickup_mult()
	_ok(errors, Game.pickup_radius() > r0 * 1.05, "Vacuum Rim widens XP pickup radius")
	var tri := _resolve_rank(&"saucer", &"a", 3)
	_ok(errors, tri.has_flag(&"saucer.triangle") and tri.saucer_count == 3 and tri.param("tri_pct", 0.0) == 0.25, "triangle fleet 3 saucers")
	var heat := _resolve_rank(&"saucer", &"b", 3)
	_ok(errors, heat.has_flag(&"saucer.heat") and heat.param("heat_pct", 0.0) == 0.1, "heat focus +10%/tick")
	var cargo := _resolve_rank(&"saucer", &"c", 3)
	_ok(errors, cargo.has_flag(&"saucer.cargo") and cargo.param("cargo_n", 0.0) == 8.0, "cow cargo every 8")
	var buff := _resolve_rank(&"saucer", &"c", 4)
	_ok(errors, buff.has_flag(&"saucer.buff") and buff.param("buff_t", 0.0) == 6.0, "buff beam 6s")


func _resolve_rank(id: StringName, path_id: StringName, rank: int) -> WeaponRuntime:
	var entry := WeaponCatalog.blank_entry(id)
	entry["paths"][String(path_id)] = rank
	Game.run_loadout = {&"disc": WeaponCatalog.blank_entry(&"disc"), id: entry}
	if id == &"disc":
		Game.run_main = &"zapper"
		Game.run_loadout[&"zapper"] = WeaponCatalog.blank_entry(&"zapper")
	else:
		Game.run_main = &"disc"
	return WeaponCatalog.resolve(id)


func _check_stub_behavior(errors: PackedStringArray) -> void:
	var world := Node2D.new()
	add_child(world)
	Vfx.bind_world(world)
	var entities := Node2D.new()
	entities.add_to_group("entity_layer")
	world.add_child(entities)
	var projectiles := Node2D.new()
	projectiles.add_to_group("projectile_layer")
	world.add_child(projectiles)

	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var a: Farmer = packed.instantiate()
	var b: Farmer = packed.instantiate()
	entities.add_child(a)
	entities.add_child(b)
	a.global_position = Vector2(0, 0)
	b.global_position = Vector2(28, 0)
	a.hp = 40.0
	a.max_hp = 40.0
	b.hp = 40.0
	b.max_hp = 40.0
	var hp_b := b.hp
	Knock.apply(a, Vector2.RIGHT * 80.0, 10.0)
	_ok(errors, b.hp < hp_b, "concussive collide damages a neighbour")

	var c: Farmer = packed.instantiate()
	entities.add_child(c)
	c.global_position = Vector2(80, 0)
	c.hp = 20.0
	c.max_hp = 20.0
	Foes.seed_status(c, {"frostbite_dps": 3.0, "frostbite_t": 3.0})
	_ok(errors, c.has_meta("frostbite_dps") and float(c.get_meta("frostbite_dps")) == 3.0, "frostbite seeds DoT on the target")
	var hp0 := c.hp
	Foes.tick_dots(0.26)
	_ok(errors, c.hp < hp0, "frostbite tick deals measurable damage")

	var d: Farmer = packed.instantiate()
	entities.add_child(d)
	d.global_position = Vector2(160, 0)
	d.hp = 1.0
	d.max_hp = 20.0
	var bolts_before := _live_bolts()
	var needle := Bolt.spawn(get_tree(), d.global_position + Vector2(-6, 0), d, 20.0, 400.0, {
		"kind": &"probe",
		"life": 0.4,
		"home": false,
		"dir": Vector2.RIGHT,
		"splinter": true,
		"splinter_pct": 0.5,
		"pierce": 0,
	})
	needle._try_hit(d)
	await get_tree().process_frame
	_ok(errors, d.hp <= 0.01, "splinter source needle can kill")
	_ok(errors, _live_bolts() >= bolts_before + 1, "splinter spawns mini needles on kill")

	Game.grant_abduct_buff(6.0)
	_ok(errors, Game.abduct_buff_stacks(&"spd") + Game.abduct_buff_stacks(&"atk") + Game.abduct_buff_stacks(&"pick") >= 1, "buff beam grants a stacked abduct buff")
	SaucerCraft.reset_abducts()
	SaucerCraft.abducts = 7
	var craft := SaucerCraft.new()
	entities.add_child(craft)
	var st := _resolve_rank(&"saucer", &"c", 3)
	var dummy: Farmer = packed.instantiate()
	entities.add_child(dummy)
	dummy.global_position = Vector2(200, 40)
	craft._abduct(dummy, st)
	_ok(errors, SaucerCraft.abducts == 8, "8th abduction counts for cow cargo")
	await get_tree().process_frame
	var cows := 0
	for n in get_tree().get_nodes_in_group("saucer_cow"):
		if is_instance_valid(n):
			cows += 1
	_ok(errors, cows >= 1, "8th abduction drops a cow bomb")

	_ok(errors, FlagHost._in_triangle(Vector2(0, 0), Vector2(-10, -10), Vector2(10, -10), Vector2(0, 10)), "triangle helper contains interior point")
	_ok(errors, not FlagHost._in_triangle(Vector2(40, 40), Vector2(-10, -10), Vector2(10, -10), Vector2(0, 10)), "triangle helper rejects exterior point")

	var pebble := (load("res://scenes/entities/pebble9.tscn") as PackedScene).instantiate() as Pebble9
	entities.add_child(pebble)
	Game.player = pebble
	var ars := pebble.get_node_or_null("Arsenal") as Arsenal
	if ars:
		Game.run_main = &"disc"
		var rain_e := WeaponCatalog.blank_entry(&"probe_rain")
		rain_e["paths"]["a"] = 4
		Game.run_loadout = {&"disc": WeaponCatalog.blank_entry(&"disc"), &"probe_rain": rain_e}
		ars._sync_rain()
		_ok(errors, ars._rain_sats.size() == 2, "Second Satellite actually spawns 2 sat sprites")
		rain_e["paths"]["a"] = 5
		Game.run_loadout[&"probe_rain"] = rain_e
		ars._sync_rain()
		_ok(errors, ars._rain_sats.size() == 3, "Constellation spawns 3 sat sprites")
	else:
		errors.append("Pebble has no Arsenal for rain sat check")

	Game.player = null
	await get_tree().process_frame


func _live_bolts() -> int:
	var n := 0
	for b in get_tree().get_nodes_in_group("bolt"):
		if is_instance_valid(b) and b is Bolt and (b as CanvasItem).visible:
			n += 1
	return n


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		errors.append(msg)
