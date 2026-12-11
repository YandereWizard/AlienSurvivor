extends Node
## Walk blend + gun-arm aim. Fail on SCRIPT ERROR / wrong facing.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	Game.damage_numbers = false
	Game.god_mode = true
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	var world := Node2D.new()
	world.name = "FeelWorld"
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
	await _frames(2)

	_ok(errors, pebble.body.sprite_frames.get_frame_count("walk") >= 12, "walk has in-between frames")
	_ok(errors, pebble.gun_arm != null and pebble.zapper.get_parent() == pebble.gun_arm, "zapper is on GunArm")

	pebble.velocity = Vector2.ZERO
	await _frames(4)
	_ok(errors, pebble.body.animation == "idle", "idle while still")
	Input.action_press("move_right")
	await _frames(12)
	_ok(errors, pebble._gait > 0.4, "gait eases up while moving")
	_ok(errors, pebble.body.animation == "walk", "walk while moving")
	_ok(errors, absf(pebble._lean) > 0.02, "body leans into movement")
	Input.action_release("move_right")
	await _frames(6)
	_ok(errors, pebble._gait < 0.85, "gait eases down on stop (no snap)")
	await _frames(18)
	_ok(errors, pebble.body.animation == "idle" and pebble._gait < 0.2, "idle after stop blend")
	_ok(errors, absf(pebble._lean) < 0.04, "lean eases out")

	var foe := DummyFoe.new()
	foe.name = "DummyFoe"
	entities.add_child(foe)
	pebble.zapper._cooldown = 99.0

	await _aim_at(pebble, foe, Vector2(120, 0), errors, "right", 0.0, false)
	await _aim_at(pebble, foe, Vector2(0, -120), errors, "up", -PI * 0.5, false)
	await _aim_at(pebble, foe, Vector2(80, 80), errors, "down-right", PI * 0.25, false)
	await _aim_at(pebble, foe, Vector2(-120, 0), errors, "left", PI, true)
	await _aim_at(pebble, foe, Vector2(-80, 80), errors, "down-left", PI * 0.75, true)

	if errors.is_empty():
		print("PEBBLE_FEEL PASS")
		get_tree().quit(0)
	else:
		print("PEBBLE_FEEL FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _aim_at(pebble: Pebble9, foe: Node2D, offset: Vector2, errors: PackedStringArray, label: String, want_ang: float, want_flip: bool) -> void:
	foe.global_position = pebble.global_position + offset
	pebble.zapper._target = foe
	pebble.zapper._cooldown = 99.0
	pebble.zapper.set_physics_process(true)
	await _frames(22)
	var arm := pebble.zapper._aim_node()
	var got := wrapf(arm.rotation, -PI, PI)
	var want := wrapf(want_ang, -PI, PI)
	_ok(errors, absf(angle_difference(got, want)) < 0.35, "%s aim (got %.2f want %.2f)" % [label, got, want])
	if absf(offset.x) > 24.0:
		_ok(errors, pebble.zapper.sprite.flip_v == want_flip, "%s gun flip_v=%s" % [label, want_flip])
		_ok(errors, pebble._flip == (offset.x < 0.0), "%s body faces aim" % label)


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


class DummyFoe extends Node2D:
	func _ready() -> void:
		add_to_group("enemies")

	func is_targetable() -> bool:
		return true

	func take_damage(_amount: float, _from: Vector2 = Vector2.ZERO) -> void:
		pass
