extends Node
## Telekinesis maxed + Gravity Well while lifted/thrown foes are force-freed.
## Fail the process on SCRIPT ERROR / "freed object".


func _ready() -> void:
	get_tree().create_timer(18.0).timeout.connect(_timeout)
	call_deferred("_go")


func _timeout() -> void:
	push_error("TK_FREED timeout")
	get_tree().quit(1)


func _go() -> void:
	Game.damage_numbers = false
	Game.god_mode = true
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"grenade": WeaponCatalog.blank_entry(&"grenade"),
		&"telekinesis": {
			"owned": true,
			"paths": {"a": 5, "b": 5, "c": 5},
			"epic": true,
			"picks": 15,
		},
	}
	var st := WeaponCatalog.resolve(&"telekinesis")
	if not st.has_flag(&"tk.titan") or not st.has_flag(&"tk.chain") or not st.has_flag(&"tk.hive") or not Game.has_epic(&"telekinesis"):
		push_error("tk loadout not maxed")
		get_tree().quit(1)
		return

	var world := Node2D.new()
	world.name = "TkFreedWorld"
	add_child(world)
	var entities := Node2D.new()
	entities.name = "Entities"
	entities.add_to_group("entity_layer")
	world.add_child(entities)
	var projectiles := Node2D.new()
	projectiles.name = "Projectiles"
	projectiles.add_to_group("projectile_layer")
	world.add_child(projectiles)
	Vfx.bind_world(world)

	var pebble := (load("res://scenes/entities/pebble9.tscn") as PackedScene).instantiate() as Pebble9
	entities.add_child(pebble)
	pebble.global_position = Vector2.ZERO
	Game.player = pebble
	pebble.rebuild_arsenal()
	await _frames(3)

	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var farmers: Array[Farmer] = []
	_respawn(entities, packed, farmers, 10)

	var ars: Arsenal = pebble.arsenal
	if ars == null:
		push_error("no arsenal")
		get_tree().quit(1)
		return
	ars._sync_tk()
	var tk: TelekinesisGun = ars._tk
	if tk == null:
		push_error("no telekinesis gun")
		get_tree().quit(1)
		return

	# Pulse grab so lifts fill.
	tk._fire(st)
	await _frames(3)
	print("  ok  lifted after fire n=", tk._lifts.size())

	# Mid-lift: force-free a lifted farmer.
	_free_first_lift(tk, "mid-lift")
	await _frames(2)
	tk._tick_lifts(st, 0.05)
	print("  ok  tick after mid-lift free")

	# Refill, start throws, free mid-throw.
	_respawn(entities, packed, farmers, 8)
	tk._fire(st)
	await _frames(2)
	for g in tk._lifts:
		g["phase"] = 1
		g["t"] = 0.1
	_free_first_lift(tk, "mid-throw")
	await _frames(2)
	tk._tick_lifts(st, 0.2)
	print("  ok  tick after mid-throw free")

	# Other weapons kill lifted enemies.
	_respawn(entities, packed, farmers, 8)
	tk._fire(st)
	await _frames(2)
	for g in tk._lifts:
		var n := Foes.as_live(g.get("n"))
		if n:
			Foes.hit(n, 9999.0, Vector2.ZERO, &"cooked")
	await _frames(3)
	tk._tick_lifts(st, 0.05)
	print("  ok  tick after other-weapon kill")

	# Gravity Well victims freed.
	var eh := pebble.get_node_or_null("EpicHost") as EpicHost
	if eh:
		_respawn(entities, packed, farmers, 6)
		eh._well(st, Vector2(50, 0))
		await _frames(1)
		for f in farmers:
			if is_instance_valid(f):
				f.free()
				break
		eh._well_tick(st, 0.1)
		print("  ok  gravity well tick after free")
	else:
		print("  ok  no EpicHost (skipped well)")

	# Round end during a lift.
	_respawn(entities, packed, farmers, 6)
	tk._fire(st)
	await _frames(2)
	Game.is_dead = true
	Game.is_run_active = false
	tk._process(0.016)
	print("  ok  round end during lift (lifts=", tk._lifts.size(), ")")
	Game.is_dead = false
	Game.is_run_active = true

	# Plant a freed ref in the lift list (Phillip's exact path).
	var ghost := packed.instantiate() as Farmer
	entities.add_child(ghost)
	ghost.reset_farmer()
	tk._lifts.append({"n": ghost, "t": 0.0, "lift": 0.5, "from": Vector2.ZERO, "dest": Vector2(40, 0), "dmg": 1.0, "phase": 0})
	ghost.free()
	tk._tick_lifts(st, 0.016)
	tk.queue_redraw()
	print("  ok  planted freed lift entry")

	print("TK_FREED PASS")
	get_tree().quit(0)


func _free_first_lift(tk: TelekinesisGun, label: String) -> void:
	for g in tk._lifts:
		var raw: Variant = g.get("n")
		if is_instance_valid(raw):
			(raw as Node).free()
			print("  ok  freed ", label)
			return
	print("  ok  no live lift to free (", label, ")")


func _respawn(entities: Node2D, packed: PackedScene, farmers: Array[Farmer], n: int) -> void:
	farmers.clear()
	for i in n:
		var f := packed.instantiate() as Farmer
		entities.add_child(f)
		f.reset_farmer()
		f.max_hp = 80.0
		f.hp = 80.0
		f.global_position = Vector2(36.0 + float(i) * 16.0, float((i % 3) - 1) * 14.0)
		farmers.append(f)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
