extends Node
## Headless: Juice Bubble 5-layer pops, particles, layered SFX, freed-safe, no old soap leftovers.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	Game.damage_numbers = false
	Game.god_mode = true
	Game.is_run_active = true
	Game.is_dead = false
	Game.current_level = null
	var world := Node2D.new()
	world.name = "JuiceWorld"
	add_child(world)
	Vfx.bind_world(world)

	_chain(errors, world)
	_xp_payout(errors, world)
	_spawn_ladder(errors, world)
	_temp_showcase(errors, world)
	_sounds(errors, world)
	await _freed_mid_pop(errors, world)
	_no_old_bubbles(errors)

	if errors.is_empty():
		print("JUICE_BUBBLE PASS")
		get_tree().quit(0)
	else:
		print("JUICE_BUBBLE FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		errors.append(msg)
		print("  FAIL  ", msg)


func _spawn(world: Node, layers: int) -> JuiceBubble:
	var paths := {
		1: "res://data/enemies/juice_strawberry.tres",
		2: "res://data/enemies/juice_blueberry.tres",
		3: "res://data/enemies/juice_lime.tres",
		4: "res://data/enemies/juice_lemon.tres",
		5: "res://data/enemies/juice_grape.tres",
	}
	var d := load(paths[clampi(layers, 1, 5)]) as EnemyData
	var b := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate() as JuiceBubble
	world.add_child(b)
	b.configure(d, Callable())
	b.layers_left = clampi(layers, 1, 5)
	b.spawn_layers = b.layers_left
	b._apply_layer(true)
	b.global_position = Vector2(80, 40)
	return b


func _armed_xp_total() -> float:
	var t := 0.0
	for g in XpGem.live:
		if g and is_instance_valid(g) and g._armed:
			t += g._value
	return t


func _armed_xp_count() -> int:
	var n := 0
	for g in XpGem.live:
		if g and is_instance_valid(g) and g._armed:
			n += 1
	return n


func _chain(errors: PackedStringArray, world: Node) -> void:
	var b := _spawn(world, 5)
	var names: Array[String] = ["", "strawberry", "blueberry", "lime", "lemon", "grapes"]
	var sizes: PackedFloat32Array = PackedFloat32Array()
	_ok(errors, b.layers_left == 5 and b.layer_key() == "grapes", "spawns as grapes (layer 5)")
	_ok(errors, b.spawn_layers == 5, "grape origin tracked")
	_ok(errors, is_equal_approx(b.hp, JuiceBubble.LAYER_HP[5]), "grape HP %.0f" % JuiceBubble.LAYER_HP[5])
	sizes.append(b._radius)
	for expect in [4, 3, 2, 1]:
		b._iframes = 0.0
		var popped := b.layers_left
		var xp_before := _armed_xp_total()
		var gems_before := _armed_xp_count()
		b.take_hit(999.0, Vector2.LEFT)
		_ok(errors, not b._dead and b.layers_left == expect, "pop %s -> %s" % [names[popped], names[expect]])
		_ok(errors, is_equal_approx(b.hp, JuiceBubble.LAYER_HP[expect]), "%s HP %.0f" % [names[expect], JuiceBubble.LAYER_HP[expect]])
		_ok(errors, b.layer_key() == names[expect], "look is %s" % names[expect])
		_ok(errors, b.last_pop_layer == popped, "recorded pop layer %d" % popped)
		_ok(errors, b.last_pop_xp == 0, "%s pop grants 0 XP" % names[popped])
		_ok(errors, _armed_xp_count() == gems_before and is_equal_approx(_armed_xp_total(), xp_before), "%s pop dropped no XP gem" % names[popped])
		var fx := b.last_pop_fx
		_ok(errors, fx != null and is_instance_valid(fx) and fx is JuicePopFx, "%s pop spawned JuicePopFx" % names[popped])
		if fx is JuicePopFx:
			_ok(errors, (fx as JuicePopFx).layer == popped, "%s fx layer %d" % [names[popped], popped])
			var parts := 0
			for c in fx.get_children():
				if c is CPUParticles2D:
					parts += 1
			_ok(errors, parts >= 1, "%s has particle burst (%d)" % [names[popped], parts])
			if popped == 5:
				_ok(errors, (fx as JuicePopFx)._beads.size() >= 4, "grape beads scatter")
		sizes.append(b._radius)
	# each layer ~15% smaller than the one outside it
	for i in range(1, sizes.size()):
		var ratio := sizes[i] / maxf(sizes[i - 1], 0.001)
		_ok(errors, ratio > 0.80 and ratio < 0.95, "size step %d ratio %.3f (~15%%)" % [i, ratio])
	b._iframes = 0.0
	var core_before := _armed_xp_total()
	var core_gems := _armed_xp_count()
	b.take_hit(999.0, Vector2.LEFT)
	_ok(errors, b._dead, "strawberry pop kills the bubble")
	_ok(errors, b.last_pop_layer == 1, "core pop was strawberry")
	_ok(errors, b.last_pop_xp == JuiceBubble.CORE_XP[5], "grape-origin strawberry drops %d XP" % JuiceBubble.CORE_XP[5])
	_ok(errors, _armed_xp_count() == core_gems + 1, "strawberry pop dropped one XP gem")
	_ok(errors, is_equal_approx(_armed_xp_total(), core_before + float(JuiceBubble.CORE_XP[5])), "strawberry gem value matches origin XP")
	_ok(errors, b.last_pop_fx != null and is_instance_valid(b.last_pop_fx), "strawberry particles outlive death")
	print("  ok  full grape chain HP=", JuiceBubble.LAYER_HP, " speed=", JuiceBubble.LAYER_SPEED)


func _xp_payout(errors: PackedStringArray, world: Node) -> void:
	var grape_xp := JuiceBubble.xp_for_origin(5)
	var lemon_xp := JuiceBubble.xp_for_origin(4)
	var lime_xp := JuiceBubble.xp_for_origin(3)
	_ok(errors, grape_xp == 35 and lemon_xp == 26 and lime_xp == 18, "core XP table grape 35 / lemon 26 / lime 18")
	_ok(errors, JuiceBubble.xp_for_origin(2) == 11 and JuiceBubble.xp_for_origin(1) == 5, "core XP table blueberry 11 / strawberry 5")
	_ok(errors, grape_xp > lemon_xp and lemon_xp > lime_xp, "grape-origin strawberry XP > lemon-origin > lime-origin")
	var got: Dictionary = {}
	for layers in [5, 4, 3, 2, 1]:
		var b := _spawn(world, layers)
		_ok(errors, b.spawn_layers == layers, "origin %d tracked on spawn" % layers)
		var gems_before := _armed_xp_count()
		while is_instance_valid(b) and not b._dead and b.layers_left > 1:
			b._iframes = 0.0
			var shell := b.layer_key()
			b.take_hit(999.0, Vector2.LEFT)
			_ok(errors, b.last_pop_xp == 0, "%s-origin %s pop grants 0 XP" % [JuiceBubble.LAYER_NAME[layers], shell])
			_ok(errors, _armed_xp_count() == gems_before, "%s-origin %s pop dropped no gem" % [JuiceBubble.LAYER_NAME[layers], shell])
		if is_instance_valid(b) and not b._dead:
			b._iframes = 0.0
			b.take_hit(999.0, Vector2.LEFT)
		var want: int = JuiceBubble.CORE_XP[layers]
		_ok(errors, is_instance_valid(b) and b._dead and b.last_pop_layer == 1, "%s-origin core popped" % JuiceBubble.LAYER_NAME[layers])
		_ok(errors, b.last_pop_xp == want, "%s-origin strawberry drops %d XP" % [JuiceBubble.LAYER_NAME[layers], want])
		_ok(errors, _armed_xp_count() == gems_before + 1, "%s-origin strawberry dropped a gem" % JuiceBubble.LAYER_NAME[layers])
		got[layers] = b.last_pop_xp
		if is_instance_valid(b):
			b.queue_free()
	_ok(errors, int(got[5]) > int(got[4]) and int(got[4]) > int(got[3]), "measured grape XP > lemon XP > lime XP")


func _juice_w(lv: LevelData, id: StringName) -> float:
	var i := lv.mix_ids.find(id)
	if i < 0 or i >= lv.mix_weights.size():
		return 0.0
	return lv.mix_weights[i]


func _juice_share(lv: LevelData) -> float:
	var t := 0.0
	for id in lv.mix_ids:
		if lv.mix_kind(id) == &"bubble":
			t += _juice_w(lv, id)
	return t


func _spawn_ladder(errors: PackedStringArray, world: Node) -> void:
	var straw_d := load("res://data/enemies/juice_strawberry.tres") as EnemyData
	var blue_d := load("res://data/enemies/juice_blueberry.tres") as EnemyData
	_ok(errors, straw_d != null and straw_d.bubble_layers == 1 and straw_d.xp_value == 5, "juice_strawberry data layers=1 XP=5")
	_ok(errors, blue_d != null and blue_d.bubble_layers == 2 and blue_d.xp_value == 11, "juice_blueberry data layers=2 XP=11")
	var straw := _spawn(world, 1)
	_ok(errors, straw.layers_left == 1 and straw.spawn_layers == 1 and straw.layer_key() == "strawberry", "direct strawberry spawn")
	straw.queue_free()
	var blue := _spawn(world, 2)
	_ok(errors, blue.layers_left == 2 and blue.spawn_layers == 2 and blue.layer_key() == "blueberry", "direct blueberry spawn")
	blue.queue_free()
	var src := FileAccess.get_file_as_string("res://scripts/world/wave_spawner.gd")
	_ok(errors, src.find("&\"juice_strawberry\"") >= 0 and src.find("&\"juice_blueberry\"") >= 0, "ENEMY_PATHS registers strawberry + blueberry")
	var l1 := LevelCatalog.get_data(&"level_1")
	var l2 := LevelCatalog.get_data(&"level_2")
	var l3 := LevelCatalog.get_data(&"level_3")
	var to := LevelCatalog.get_data(&"test_orbs")
	for lv in [l1, l2, l3, to]:
		if lv == null:
			_ok(errors, false, "missing level data")
			return
		for id in [&"juice_strawberry", &"juice_blueberry", &"juice_lime", &"juice_lemon", &"juice_grape"]:
			_ok(errors, lv.mix_ids.has(id), "%s mix has %s" % [lv.id, id])
	_ok(errors, is_equal_approx(_juice_share(l1), 0.34), "L1 bubble share 0.34")
	_ok(errors, is_equal_approx(_juice_share(l2), 0.28), "L2 bubble share 0.28")
	_ok(errors, is_equal_approx(_juice_share(l3), 0.34), "L3 bubble share 0.34")
	_ok(errors, _juice_w(l1, &"juice_strawberry") > _juice_w(l1, &"juice_blueberry") and _juice_w(l1, &"juice_blueberry") > _juice_w(l1, &"juice_lime"), "L1 weights step down strawberry → grape")
	_ok(errors, _juice_w(l3, &"juice_grape") > _juice_w(l3, &"juice_strawberry") and _juice_w(l3, &"juice_grape") > _juice_w(l1, &"juice_grape"), "L3 weights higher tiers more than L1")
	_ok(errors, is_equal_approx(l1.blueberry_unlock_at(), 24.0) and is_equal_approx(l1.lime_unlock_at(), 60.0), "L1 blueberry 0:24 / lime 1:00")
	_ok(errors, is_equal_approx(l1.lemon_unlock_at(), 110.0) and is_equal_approx(l1.grape_unlock_at(), 175.0), "L1 lemon 1:50 / grape 2:55")
	_ok(errors, is_equal_approx(l2.blueberry_unlock_at(), 0.0) and is_equal_approx(l2.lime_unlock_at(), 36.0), "L2 strawberry+blueberry from start, lime 0:36")
	_ok(errors, is_equal_approx(l2.lemon_unlock_at(), 90.0) and is_equal_approx(l2.grape_unlock_at(), 150.0), "L2 lemon 1:30 / grape 2:30")
	_ok(errors, is_equal_approx(l3.blueberry_unlock_at(), 0.0) and is_equal_approx(l3.lime_unlock_at(), 0.0) and is_equal_approx(l3.grape_unlock_at(), 0.0), "L3 all juice tiers from 0:00")
	_ok(errors, is_equal_approx(to.blueberry_unlock_at(), 30.0) and is_equal_approx(to.lime_unlock_at(), 60.0), "orbs blueberry 0:30 / lime 1:00")
	_ok(errors, is_equal_approx(to.lemon_unlock_at(), 90.0) and is_equal_approx(to.grape_unlock_at(), 135.0), "orbs lemon 1:30 / grape 2:15")
	_ok(errors, is_equal_approx(l1._bubble_tier_gate(&"juice_strawberry", 0.0, 55.0), 1.0), "L1 strawberry open at 0:00")
	_ok(errors, is_equal_approx(l1._bubble_tier_gate(&"juice_blueberry", 0.0, 55.0), 0.0), "L1 blueberry gated at 0:00")
	_ok(errors, is_equal_approx(l1._bubble_tier_gate(&"juice_grape", 0.0, 55.0), 0.0), "L1 grape gated at 0:00")
	_ok(errors, l1._bubble_tier_gate(&"juice_grape", 220.0, 55.0) > 0.9, "L1 grape open by 3:40")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var early: Dictionary = {}
	for i in 80:
		var id: StringName = l1.pick_enemy_id(rng, 0.0, 0, 0.0, 0)
		early[id] = int(early.get(id, 0)) + 1
	_ok(errors, int(early.get(&"juice_strawberry", 0)) > 0, "L1 t=0 can spawn strawberry")
	_ok(errors, int(early.get(&"juice_blueberry", 0)) == 0 and int(early.get(&"juice_lime", 0)) == 0, "L1 t=0 does not spawn blueberry/lime")
	_ok(errors, int(early.get(&"juice_lemon", 0)) == 0 and int(early.get(&"juice_grape", 0)) == 0, "L1 t=0 does not spawn lemon/grape")
	rng.seed = 3
	_ok(errors, l1._bump_bubble(&"juice_strawberry", rng, 1.0, 0.0) == &"juice_strawberry", "elite bump blocked while blueberry locked")
	_ok(errors, l1._bump_bubble(&"juice_strawberry", rng, 1.0, 40.0) == &"juice_blueberry", "elite bump strawberry → blueberry once unlocked")
	_ok(errors, l1._bump_bubble(&"juice_lime", rng, 1.0, 200.0) == &"juice_lemon", "elite bump lime → lemon")
	_ok(errors, l1._bump_bubble(&"juice_lemon", rng, 1.0, 200.0) == &"juice_grape", "elite bump lemon → grape")
	_ok(errors, l1._bump_bubble(&"juice_grape", rng, 1.0, 200.0) == &"juice_grape", "grape is the top of the ladder")


func _count_juice(root: Node) -> Dictionary:
	var by_layer: Dictionary = {}
	for c in root.get_children():
		if not (c is JuiceBubble):
			continue
		var b := c as JuiceBubble
		if not is_instance_valid(b) or b._dead or b.is_queued_for_deletion():
			continue
		var n: int = b.spawn_layers
		by_layer[n] = int(by_layer.get(n, 0)) + 1
	return by_layer


func _free_juice(root: Node) -> void:
	for c in root.get_children():
		if c is JuiceBubble:
			c.queue_free()


func _temp_showcase(errors: PackedStringArray, world: Node) -> void:
	var src := FileAccess.get_file_as_string("res://scripts/world/wave_spawner.gd")
	_ok(errors, src.find("TEMP_TEST_SPAWN_ALL_JUICE_TIERS") >= 0, "temp showcase flag exists")
	_ok(errors, src.find("TEMPORARY TEST CODE") >= 0, "temp showcase is marked for removal")
	_ok(errors, WaveSpawner.TEMP_TEST_SPAWN_ALL_JUICE_TIERS, "temp showcase flag is on for playtesting")
	var layer := Node2D.new()
	layer.name = "ShowcaseLayer"
	world.add_child(layer)
	var sp := WaveSpawner.new()
	world.add_child(sp)
	sp.entity_layer = layer
	var saved_lv := Game.current_level
	var saved_player := Game.player
	Game.player = null
	for lv_id in [&"level_1", &"level_2", &"level_3", &"test_orbs"]:
		_free_juice(layer)
		Game.current_level = LevelCatalog.get_data(lv_id)
		sp._temp_spawn_all_juice_tiers()
		var got := _count_juice(layer)
		_ok(errors, int(got.get(1, 0)) == 1 and int(got.get(2, 0)) == 1 and int(got.get(3, 0)) == 1, "%s showcase 1 strawberry/blueberry/lime" % lv_id)
		_ok(errors, int(got.get(4, 0)) == 1 and int(got.get(5, 0)) == 1, "%s showcase 1 lemon + 1 grape" % lv_id)
	_free_juice(layer)
	Game.current_level = LevelCatalog.get_data(&"test_farmers")
	sp._temp_spawn_all_juice_tiers()
	_ok(errors, _count_juice(layer).is_empty(), "test_farmers does not get the juice showcase")
	Game.current_level = LevelCatalog.get_data(&"test_chickens")
	sp._temp_spawn_all_juice_tiers()
	_ok(errors, _count_juice(layer).is_empty(), "test_chickens does not get the juice showcase")
	Game.current_level = saved_lv
	Game.player = saved_player
	_free_juice(layer)
	layer.queue_free()
	sp.queue_free()


func _sounds(errors: PackedStringArray, world: Node) -> void:
	var expect := {
		1: PackedStringArray([&"juice_pop"]),
		2: PackedStringArray([&"juice_pop"]),
		3: PackedStringArray([&"juice_pop"]),
		4: PackedStringArray([&"juice_pop", &"juice_fizz"]),
		5: PackedStringArray([&"juice_pop", &"juice_fizz", &"juice_cluster"]),
	}
	for layer in [1, 2, 3, 4, 5]:
		AudioMgr._bubble_pop_ms = PackedInt32Array()
		AudioMgr.last_juice_ids = PackedStringArray()
		var b := _spawn(world, layer)
		b._iframes = 0.0
		b.take_hit(999.0, Vector2.LEFT)
		var got := AudioMgr.last_juice_ids
		var want: PackedStringArray = expect[layer]
		_ok(errors, got == want, "layer %d sounds %s (got %s)" % [layer, str(want), str(got)])
		if is_instance_valid(b) and not b._dead:
			b.queue_free()
		elif is_instance_valid(b):
			pass


func _freed_mid_pop(errors: PackedStringArray, world: Node) -> void:
	var b := _spawn(world, 5)
	b._iframes = 0.0
	b.take_hit(999.0, Vector2.LEFT)
	var fx := b.last_pop_fx
	_ok(errors, fx != null and is_instance_valid(fx), "fx exists before free")
	var parent_ok := fx.get_parent() != b if fx else false
	_ok(errors, parent_ok, "fx is not a child of the enemy")
	b.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(errors, fx != null and is_instance_valid(fx), "fx survives enemy free mid-pop")
	var live := Foes.as_live(b)
	_ok(errors, live == null, "Foes.as_live is null after free")
	if is_instance_valid(fx):
		fx.queue_free()


func _no_old_bubbles(errors: PackedStringArray) -> void:
	var gone := [
		"res://data/enemies/bubble_1.tres",
		"res://data/enemies/bubble_2.tres",
		"res://data/enemies/bubble_3.tres",
		"res://scenes/entities/bubble.tscn",
		"res://scripts/enemies/bubble.gd",
		"res://art/characters/bubble/bubble_cyan.png",
		"res://art/characters/bubble/bubble_pink.png",
		"res://art/characters/bubble/bubble_gold.png",
		"res://art/characters/bubble/bubble_pop.png",
		"res://data/enemies/juice_plum.tres",
		"res://art/characters/juice_bubble/plum.png",
		"res://audio/sfx/juice_splat.wav",
	]
	for p in gone:
		_ok(errors, not ResourceLoader.exists(p) and not FileAccess.file_exists(p), "removed %s" % p)
	var banned := ["Soap Bubble", "Pink Bubble", "Gold Bubble", "bubble_cyan", "class_name Bubble", "juice_plum", "plum.png", "Juice Plum"]
	var roots := ["res://scripts", "res://data", "res://scenes", "res://tools"]
	for root in roots:
		_scan_banned(errors, root, banned)
	_ok(errors, ResourceLoader.exists("res://scenes/entities/juice_bubble.tscn"), "juice_bubble scene exists")
	_ok(errors, ResourceLoader.exists("res://shaders/juice_bubble.gdshader"), "shared juice shader exists")


func _scan_banned(errors: PackedStringArray, dir: String, banned: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if name.begins_with("."):
			name = d.get_next()
			continue
		var path := dir.path_join(name)
		if d.current_is_dir():
			_scan_banned(errors, path, banned)
		elif name.ends_with(".gd") or name.ends_with(".tres") or name.ends_with(".tscn"):
			var txt := FileAccess.get_file_as_string(path)
			for needle in banned:
				if txt.find(needle) >= 0:
					# juice_bubble_test itself mentions the old names while asserting they are gone
					if path.ends_with("juice_bubble_test.gd"):
						continue
					errors.append("%s still mentions %s" % [path, needle])
		name = d.get_next()
	d.list_dir_end()
