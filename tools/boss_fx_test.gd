extends Node
## Boss bar color layering, Cluck shockwave hit-once, 3-egg lays after bar 1.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	Meta.reset_all()
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.run_class_ranks = {}
	Game.god_mode = false
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.damage_numbers = false
	var world := Node2D.new()
	world.name = "BossFxWorld"
	add_child(world)
	Vfx.bind_world(world)
	var entities := Node2D.new()
	entities.add_to_group("entity_layer")
	world.add_child(entities)
	var projectiles := Node2D.new()
	projectiles.add_to_group("projectile_layer")
	world.add_child(projectiles)

	_check_bars(errors)
	await _check_shockwave(errors, entities)
	_check_eggs(errors, world)
	_check_betsy(errors, world)

	if errors.is_empty():
		print("BOSS_FX PASS")
		get_tree().quit(0)
	else:
		print("BOSS_FX FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _check_bars(errors: PackedStringArray) -> void:
	_ok(errors, HUD.boss_bar_color(0).is_equal_approx(Color("E24B4B")), "bar 1 is red")
	_ok(errors, HUD.boss_bar_color(1).is_equal_approx(Color("F08A3A")), "bar 2 is orange")
	_ok(errors, HUD.boss_bar_color(2).is_equal_approx(Color("F3C75E")), "bar 3 is yellow")
	_ok(errors, HUD.boss_bar_color(3).is_equal_approx(Color("3DBE72")), "bar 4 is green")
	_ok(errors, HUD.boss_bar_color(4).is_equal_approx(Color("7B6CD9")), "bar 5 is purple")
	_ok(errors, HUD.boss_bar_color(5).is_equal_approx(Color("3A8EE2")), "bar 6 is blue")
	_ok(errors, HUD.boss_under_color(0, 2).is_equal_approx(HUD.boss_bar_color(1)), "bar 1 under is bar 2 orange")
	_ok(errors, HUD.boss_under_color(1, 2).is_equal_approx(HUD.BOSS_BAR_EMPTY), "last bar under is empty/dark")
	_ok(errors, HUD.boss_under_color(5, 6).is_equal_approx(HUD.BOSS_BAR_EMPTY), "6th bar under is empty")
	_ok(errors, HUD.boss_under_color(2, 6).is_equal_approx(HUD.boss_bar_color(3)), "bar 3 under is bar 4 green")

	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate() as HUD
	add_child(hud)
	hud._on_boss(210.0, 420.0, 0, 3)
	_ok(errors, hud._boss_under != null, "underlay ColorRect exists")
	_ok(errors, hud._boss_under.get_index() < hud.boss_bar.get_index(), "next-bar color is drawn under the fill")
	_ok(errors, hud._boss_under.color.is_equal_approx(HUD.boss_bar_color(1)), "mid-drain underlay is orange")
	var fill := hud.boss_bar.get_theme_stylebox("fill") as StyleBoxFlat
	_ok(errors, fill != null and fill.bg_color.is_equal_approx(HUD.boss_bar_color(0)), "current fill is red")
	var bg := hud.boss_bar.get_theme_stylebox("background") as StyleBoxFlat
	_ok(errors, bg != null and bg.bg_color.a < 0.05, "fill bar background is transparent so underlay shows")
	hud._on_boss(80.0, 420.0, 1, 2)
	_ok(errors, hud._boss_under.color.is_equal_approx(HUD.BOSS_BAR_EMPTY), "last bar drains onto dark empty")
	fill = hud.boss_bar.get_theme_stylebox("fill") as StyleBoxFlat
	_ok(errors, fill != null and fill.bg_color.is_equal_approx(HUD.boss_bar_color(1)), "second bar fill is orange")
	hud._on_boss(100.0, 420.0, 2, 6)
	_ok(errors, hud._boss_under.color.is_equal_approx(HUD.boss_bar_color(3)), "6-bar stack: yellow over green")
	_ok(errors, hud._boss_pip_dots.size() >= 6, "pip count unchanged")
	hud.queue_free()


func _check_shockwave(errors: PackedStringArray, entities: Node2D) -> void:
	var pebble := (load("res://scenes/entities/pebble9.tscn") as PackedScene).instantiate() as Pebble9
	entities.add_child(pebble)
	pebble.global_position = Vector2(80, 0)
	Game.player = pebble
	Game.god_mode = false
	pebble._iframes = 0.0
	var hp0 := pebble.hp
	var wave := BossShockwave.spawn(get_tree(), Vector2.ZERO)
	wave.radius = 80.0
	wave.speed = 0.0
	_ok(errors, wave.is_in_group("boss_shockwave"), "shockwave is grouped")
	_ok(errors, is_equal_approx(BossShockwave.THICK, 16.0) and is_equal_approx(BossShockwave.MAX_R, 260.0), "ring 16px thick, 260px max")
	var hit := wave.try_hit()
	_ok(errors, hit and wave.hit_once, "ring damages Pebble on contact")
	_ok(errors, pebble.hp == hp0 - 1.0, "shockwave deals 1 pip")
	pebble._iframes = 0.0
	var hp1 := pebble.hp
	_ok(errors, not wave.try_hit() and pebble.hp == hp1, "same ring cannot damage twice")
	# Standing still inside the band after the first tick still only counts once.
	wave.radius = 80.0
	pebble.global_position = Vector2(80, 0)
	pebble._iframes = 0.0
	_ok(errors, not wave.try_hit(), "repeat contact on the same ring is ignored")
	wave.queue_free()

	var miss := BossShockwave.spawn(get_tree(), Vector2.ZERO)
	miss.radius = 80.0
	miss.speed = 0.0
	pebble.global_position = Vector2(200, 0)
	pebble._iframes = 0.0
	_ok(errors, not miss.try_hit() and not miss.hit_once, "ring misses when Pebble is outside the band")
	miss.queue_free()

	var hen := (load("res://scenes/entities/chicken_boss.tscn") as PackedScene).instantiate() as ChickenBoss
	entities.add_child(hen)
	hen.global_position = Vector2(40, 80)
	hen._to = hen.global_position
	Game.god_mode = true
	hen._begin_land()
	var waves := 0
	for n in get_tree().get_nodes_in_group("boss_shockwave"):
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			waves += 1
	_ok(errors, waves >= 1, "hop landing emits a shockwave ring")
	Game.god_mode = false
	hen.queue_free()
	pebble.queue_free()
	Game.player = null
	await get_tree().process_frame


func _check_eggs(errors: PackedStringArray, world: Node2D) -> void:
	Game.current_level = LevelCatalog.get_data(&"level_2")
	var hen := (load("res://scenes/entities/chicken_boss.tscn") as PackedScene).instantiate() as ChickenBoss
	world.add_child(hen)
	hen.global_position = Vector2.ZERO
	hen.bar_index = 0
	_ok(errors, hen.eggs_this_lay() == 1, "bar 0 lays 1 egg")
	var before := _live_eggs()
	hen._drop_egg()
	_ok(errors, _live_eggs() == before + 1, "first-bar lay still drops 1 egg")
	hen.bar_index = 1
	_ok(errors, hen.eggs_this_lay() == 3, "after bar 1, lays 3")
	before = _live_eggs()
	hen._drop_egg()
	_ok(errors, _live_eggs() == before + 3, "bar_index >= 1 drops 3 eggs at once")
	var pts: Array[Vector2] = []
	for n in get_tree().get_nodes_in_group("chicken_egg"):
		if is_instance_valid(n) and n is Node2D and not n.is_queued_for_deletion():
			pts.append((n as Node2D).global_position)
	var spread := false
	if pts.size() >= 3:
		spread = pts[pts.size() - 1].distance_to(pts[pts.size() - 2]) > 8.0
		spread = spread and pts[pts.size() - 2].distance_to(pts[pts.size() - 3]) > 8.0
	_ok(errors, spread, "triple lay spreads eggs around Cluck")
	hen.queue_free()


func _check_betsy(errors: PackedStringArray, world: Node2D) -> void:
	Game.current_level = LevelCatalog.get_data(&"level_1")
	var betsy := (load("res://scenes/entities/tractor_boss.tscn") as PackedScene).instantiate() as TractorBoss
	world.add_child(betsy)
	betsy.global_position = Vector2(80, 0)
	betsy.bar_index = 0
	_ok(errors, not betsy.is_enraged(), "Betsy bar 0 is not enraged")
	_ok(errors, is_equal_approx(betsy.telegraph_time(), Tuning.data.boss_telegraph), "bar 0 telegraph is the base windup")
	_ok(errors, is_equal_approx(betsy.charge_mult(), 1.0), "bar 0 charge is 1.0×")
	_ok(errors, betsy.salvo_count() == 1, "bar 0 spit/summon is 1")
	var before := _live_waves()
	betsy._begin_skid()
	_ok(errors, _live_waves() == before + 1, "charge stop/skid emits a dust shockwave")
	var dust: BossShockwave = null
	for n in get_tree().get_nodes_in_group("boss_shockwave"):
		if is_instance_valid(n) and n is BossShockwave and not n.is_queued_for_deletion():
			dust = n as BossShockwave
	_ok(errors, dust != null and dust.kind == &"dust", "Betsy ring is the dust tint")
	betsy.bar_index = 1
	_ok(errors, betsy.is_enraged(), "after bar 1 Betsy is permanently enraged")
	_ok(errors, is_equal_approx(betsy.telegraph_time(), 0.65), "enraged telegraph is 0.65s")
	_ok(errors, is_equal_approx(betsy.charge_mult(), 1.25), "enraged charge is 1.25×")
	_ok(errors, betsy.salvo_count() == 3, "enraged spit/summon is 3")
	betsy._begin_rev()
	_ok(errors, betsy._double, "enraged rev always queues a double charge")
	_ok(errors, is_equal_approx(betsy._windup, 0.65), "enraged rev uses the short telegraph")
	betsy.queue_free()


func _live_waves() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("boss_shockwave"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			n += 1
	return n


func _live_eggs() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("chicken_egg"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			n += 1
	return n


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		errors.append(msg)
