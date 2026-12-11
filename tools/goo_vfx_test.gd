extends Node
## Goo blob/puddle visuals + slime overlay apply/clear/freed-mid-slow.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	Game.damage_numbers = false
	Game.god_mode = true
	Game.is_run_active = true
	Game.is_dead = false
	var world := Node2D.new()
	add_child(world)
	Vfx.bind_world(world)
	var entities := Node2D.new()
	entities.add_to_group("entity_layer")
	world.add_child(entities)
	var projectiles := Node2D.new()
	projectiles.add_to_group("projectile_layer")
	world.add_child(projectiles)

	_ok(errors, ResourceLoader.exists("res://art/weapons/goo/blob.png"), "glossy blob art")
	_ok(errors, ResourceLoader.exists("res://art/weapons/goo/puddle.png"), "puddle art")
	_ok(errors, ResourceLoader.exists("res://art/weapons/goo/drip.png"), "drip art")
	_ok(errors, ResourceLoader.exists("res://art/weapons/goo/slime_overlay.png"), "slime overlay art")
	_ok(errors, ResourceLoader.exists("res://art/weapons/goo/splat.png"), "splat droplet art")
	_ok(errors, WeaponCatalog.get_data(&"goo") != null, "goo data loads")
	Game.run_loadout = {&"goo": WeaponCatalog.blank_entry(&"goo")}
	var rt := WeaponCatalog.resolve(&"goo")
	_ok(errors, is_equal_approx(rt.slow_remain, 0.70), "slow remain still 30% (0.70)")
	_ok(errors, is_equal_approx(rt.puddle_radius, 55.0), "puddle radius still 55")
	_ok(errors, is_equal_approx(rt.pool_time, 2.5), "puddle duration still 2.5s")
	_ok(errors, is_equal_approx(rt.pool_dps, 0.0), "base puddle dps still 0")

	var blob := GooBlob.launch(get_tree(), Vector2(0, 0), Vector2(80, 0), 7.0, {"arc": 0.4, "puddle_radius": 55.0, "puddle_time": 2.5, "slow_remain": 0.70, "pool_dps": 0.0})
	_ok(errors, blob != null and blob.visible, "blob launched")
	_ok(errors, blob._shadow != null and blob._shadow.visible, "blob has a ground shadow")
	_ok(errors, blob._spr != null and blob._spr.modulate.a < 0.96, "blob is translucent")
	await _frames(8)
	_ok(errors, blob._u > 0.15 and blob._u < 1.0, "blob still in flight")
	await _frames(40)
	var puddles := 0
	var live_p: GooPuddle = null
	for n in get_tree().get_nodes_in_group("goo_puddle"):
		if n is GooPuddle and (n as GooPuddle).visible:
			puddles += 1
			live_p = n as GooPuddle
	_ok(errors, puddles >= 1 and live_p != null, "impact spawned a puddle")
	if live_p:
		await _frames(14)
		var vr := live_p.visual_radius()
		_ok(errors, vr > 45.0 and vr < 62.0, "spread-in puddle matches r55 (got %.1f)" % vr)
		_ok(errors, absf(live_p._spr.scale.x * GooPuddle.TEX_R / (1.0 + 0.03) - vr) < 10.0, "sprite scale tracks visual radius")
		_ok(errors, is_equal_approx(live_p._remain, 0.70), "puddle slow remain unchanged")
		_ok(errors, is_equal_approx(live_p._dps, 0.0), "puddle dps unchanged")

	await _slime_cycle(errors, entities)
	await _slime_freed(errors, entities)
	await _slime_kinds(errors, entities)

	if errors.is_empty():
		print("GOO_VFX PASS")
		get_tree().quit(0)
	else:
		print("GOO_VFX FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _slime_cycle(errors: PackedStringArray, layer: Node) -> void:
	GooPuddle.hide_live()
	GooBlob.hide_live()
	var f := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	layer.add_child(f)
	f.reset_farmer()
	f.max_hp = 400.0
	f.hp = 400.0
	f.global_position = Vector2(240, 180)
	_ok(errors, f.get_node_or_null("GooSlime") == null, "farmer starts unslimed")
	f.apply_slow(0.70, 0.55)
	await _frames(2)
	var slime := f.get_node_or_null("GooSlime")
	_ok(errors, slime is GooSlime and (slime as GooSlime).visible, "slime overlay applies on slow")
	_ok(errors, is_equal_approx(f._slow_remain, 0.70), "slow amount unchanged")
	await _frames(50)
	_ok(errors, f.get_node_or_null("GooSlime") == null or not is_instance_valid(f.get_node_or_null("GooSlime")), "slime overlay clears after slow ends")
	_ok(errors, f._slow_left <= 0.02, "slow timer expired")
	f.queue_free()
	await _frames(2)


func _slime_freed(errors: PackedStringArray, layer: Node) -> void:
	var f := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	layer.add_child(f)
	f.reset_farmer()
	f.max_hp = 400.0
	f.hp = 400.0
	f.apply_slow(0.70, 2.0)
	await _frames(2)
	_ok(errors, f.get_node_or_null("GooSlime") is GooSlime, "slime on farmer before free")
	Foes.slime(f, 2.0)
	f.queue_free()
	await _frames(8)
	_ok(errors, Foes.as_live(f) == null, "freed farmer is as_live null")
	# Covering a freed node must no-op.
	Foes.slime(f, 1.0)
	_ok(errors, true, "slime cover on freed node did not throw")


func _slime_kinds(errors: PackedStringArray, layer: Node) -> void:
	var chick := (load("res://scenes/entities/chick.tscn") as PackedScene).instantiate() as Chick
	layer.add_child(chick)
	chick.global_position = Vector2(-20, 12)
	chick.apply_slow(0.70, 0.4)
	await _frames(2)
	_ok(errors, chick.get_node_or_null("GooSlime") is GooSlime, "chick slime overlay")
	var bub := (load("res://scenes/entities/bubble.tscn") as PackedScene).instantiate() as Bubble
	layer.add_child(bub)
	bub.global_position = Vector2(20, -12)
	bub.apply_slow(0.70, 0.4)
	await _frames(2)
	_ok(errors, bub.get_node_or_null("GooSlime") is GooSlime, "bubble slime overlay")
	chick.queue_free()
	bub.queue_free()
	await _frames(2)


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
