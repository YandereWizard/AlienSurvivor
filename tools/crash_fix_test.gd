extends Node
## Headless: Betsy plow through bubbles/cows (L1 + L3) + disc/bolt egg hatch.
## Passes only if those paths run without SCRIPT ERROR / query-flush / freed-lambda.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	Game.damage_numbers = false
	Game.god_mode = true
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	if Tuning.data:
		Tuning.data.chicken_baby_cap = 40
		Tuning.data.chicken_egg_hp = 1.0
	var world := Node2D.new()
	world.name = "CrashWorld"
	add_child(world)
	Vfx.bind_world(world)
	var entities := Node2D.new()
	entities.name = "Entities"
	entities.add_to_group("entity_layer")
	world.add_child(entities)
	var projectiles := Node2D.new()
	projectiles.name = "Projectiles"
	projectiles.add_to_group("projectile_layer")
	world.add_child(projectiles)
	var props := Node2D.new()
	props.name = "Props"
	props.add_to_group("prop_layer")
	world.add_child(props)

	var pebble := (load("res://scenes/entities/pebble9.tscn") as PackedScene).instantiate() as Pebble9
	entities.add_child(pebble)
	pebble.global_position = Vector2(0, 180)
	Game.player = pebble

	await _plow_pass(entities, &"level_1", "L1 plow")
	await _plow_pass(entities, &"level_3", "L3 plow")
	await _hatch_pass(entities, projectiles)
	await _grenade_pass(entities)
	await _golden_pass(entities)
	await get_tree().process_frame
	await get_tree().process_frame
	print("CRASH_FIX PASS")
	get_tree().quit(0)


func _plow_pass(entities: Node2D, level_id: StringName, label: String) -> void:
	Game.current_level = LevelCatalog.get_data(level_id)
	Game.selected_level_id = level_id
	var boss := (load("res://scenes/entities/tractor_boss.tscn") as PackedScene).instantiate() as TractorBoss
	entities.add_child(boss)
	boss.global_position = Vector2.ZERO
	boss._dir = Vector2.RIGHT
	var b1 := load("res://data/enemies/juice_lime.tres") as EnemyData
	var bubbles: Array[JuiceBubble] = []
	for i in 3:
		var bub := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate() as JuiceBubble
		entities.add_child(bub)
		bub.configure(b1, Callable())
		bub.global_position = Vector2(24.0 + float(i) * 8.0, float(i - 1) * 10.0)
		bubbles.append(bub)
	var cows: Array[Cow] = []
	for i in 2:
		var cow := (load("res://scenes/entities/cow.tscn") as PackedScene).instantiate() as Cow
		entities.add_child(cow)
		cow.global_position = Vector2(30.0, 16.0 - float(i) * 18.0)
		cows.append(cow)
	await get_tree().physics_frame
	boss._begin_charge()
	boss._dir = Vector2.RIGHT
	for _i in 24:
		await get_tree().physics_frame
		if boss.phase != TractorBoss.Phase.CHARGE:
			boss._begin_charge()
			boss._dir = Vector2.RIGHT
		boss._plow()
	print("  ok  %s charge through %d bubbles + %d cows (knock %s / %s)" % [
		label,
		bubbles.size(),
		cows.size(),
		str(bubbles[0]._knock),
		str(cows[0]._knock),
	])
	for n in bubbles:
		if is_instance_valid(n):
			n.queue_free()
	for n in cows:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(boss):
		boss.queue_free()
	await get_tree().process_frame


func _hatch_pass(entities: Node2D, projectiles: Node2D) -> void:
	var egg_a := ChickenEgg.spawn(get_tree(), Vector2(80, 0))
	egg_a.hp = 1.0
	var egg_b := ChickenEgg.spawn(get_tree(), Vector2(-80, 0))
	egg_b.hp = 1.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var disc := PinkDisc.launch(get_tree(), egg_a.global_position, 0.0, 12.0, {"life": 2.0, "radius": 8.0})
	var bolt := Bolt.spawn(get_tree(), egg_b.global_position + Vector2(-6, 0), egg_b, 12.0, 40.0, {
		"dir": Vector2.RIGHT,
		"home": false,
		"life": 1.0,
		"kind": &"zapper",
	})
	var probe := _hit_probe(projectiles, egg_a.global_position)
	var probe2 := _hit_probe(projectiles, egg_b.global_position)
	for _i in 4:
		await get_tree().physics_frame
	if is_instance_valid(disc):
		disc._release()
	if is_instance_valid(bolt):
		bolt._release()
	for _i in 16:
		await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var chicks := get_tree().get_nodes_in_group("chicks")
	print("  ok  disc/bolt hatch spawned %d chicks (eggs alive=%s/%s)" % [
		chicks.size(),
		str(is_instance_valid(egg_a)),
		str(is_instance_valid(egg_b)),
	])
	if is_instance_valid(disc):
		disc._release()
	if is_instance_valid(bolt):
		bolt._release()
	if is_instance_valid(probe):
		probe.queue_free()
	if is_instance_valid(probe2):
		probe2.queue_free()
	for n in chicks:
		if is_instance_valid(n):
			n.queue_free()
	await get_tree().process_frame


func _grenade_pass(entities: Node2D) -> void:
	var b1 := load("res://data/enemies/juice_lime.tres") as EnemyData
	var bub := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate() as JuiceBubble
	entities.add_child(bub)
	bub.configure(b1, Callable())
	bub.global_position = Vector2(40, 40)
	var cow := (load("res://scenes/entities/cow.tscn") as PackedScene).instantiate() as Cow
	entities.add_child(cow)
	cow.global_position = Vector2(48, 40)
	await get_tree().physics_frame
	var g := Grenade.launch(get_tree(), Vector2(44, 40), Vector2(44, 40), 8.0, 80.0, {
		"blink": 0.4,
		"arc": 0.18,
		"pool_time": 0.8,
		"pool_dps": 2.0,
		"knock": 200.0,
	})
	g._landed = true
	g._to = Vector2(44, 40)
	g._detonate()
	await get_tree().process_frame
	await get_tree().physics_frame
	print("  ok  grenade splash knock bubble=%s cow=%s" % [str(bub._knock), str(cow._knock)])
	if is_instance_valid(bub):
		bub.queue_free()
	if is_instance_valid(cow):
		cow.queue_free()
	EmberPool.hide_live()
	Grenade.hide_live()
	await get_tree().process_frame


func _golden_pass(_entities: Node2D) -> void:
	var egg := GoldenEgg.drop(get_tree(), Vector2(120, 40), false)
	egg._life = 0.0
	egg._burst()
	for _i in 8:
		await get_tree().process_frame
	var gold := get_tree().get_nodes_in_group("golden_chicks")
	print("  ok  golden egg burst chicks=%d" % gold.size())
	for n in gold:
		if is_instance_valid(n):
			n.queue_free()
	GoldenEgg.clear_live()
	await get_tree().process_frame


func _hit_probe(parent: Node, at: Vector2) -> Area2D:
	var probe := Area2D.new()
	probe.collision_layer = 8
	probe.collision_mask = 2
	probe.monitoring = true
	probe.monitorable = false
	var sh := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 22.0
	sh.shape = circ
	probe.add_child(sh)
	probe.body_entered.connect(func(body: Node) -> void:
		if body != null and is_instance_valid(body) and body.has_method("take_hit"):
			body.take_hit(99.0, probe.global_position)
		probe.queue_free()
	)
	parent.add_child(probe)
	probe.global_position = at
	return probe
