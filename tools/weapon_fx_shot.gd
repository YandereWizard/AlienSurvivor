extends Node
## Screenshots: Disintegrator / Probe / Cryo fire + impact, base and tier 6, plus a busy screen.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 10.0
	Game.god_mode = true
	Game.damage_numbers = false
	Tuning.data.damage_numbers = false
	Game.clear_buffs()
	_solo(&"disintegrator", 0)
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(3)
	_mute(game)
	await _frames(6)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.velocity = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(2.2, 2.2)
		cam.global_position = Vector2(36, 4)
		cam.position_smoothing_enabled = false
	var layer: Node = game.get_node_or_null("Arena/Entities")
	await _shot_weapon(game, layer, cam, &"disintegrator", "dis_base", 0)
	await _shot_weapon(game, layer, cam, &"disintegrator", "dis_t6", 6)
	await _shot_weapon(game, layer, cam, &"probe", "probe_base", 0)
	await _shot_weapon(game, layer, cam, &"probe", "probe_t6", 6)
	await _shot_weapon(game, layer, cam, &"cryo", "cryo_base", 0)
	await _shot_weapon(game, layer, cam, &"cryo", "cryo_t6", 6)
	await _shot_weapon(game, layer, cam, &"grenade", "grenade_base", 0)
	await _shot_weapon(game, layer, cam, &"grenade", "grenade_t6", 6)
	await _shot_weapon(game, layer, cam, &"disc", "disc_base", 0)
	await _shot_weapon(game, layer, cam, &"disc", "disc_t6", 6)
	await _shot_busy(game, layer, cam)
	print("WEAPON FX SHOT DONE")
	get_tree().quit(0)


func _solo(id: StringName, rank: int) -> void:
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		id: WeaponCatalog.blank_entry(id),
	}
	if rank > 0:
		var path_id := &"damage"
		if id == &"disintegrator":
			path_id = &"blast"
		elif id == &"probe":
			path_id = &"drones"
		elif id == &"cryo":
			path_id = &"pierce"
		elif id == &"grenade":
			path_id = &"trigger"
		elif id == &"disc":
			path_id = &"volley"
		Game.apply_offer({"id": id, "is_new": false, "path_id": path_id, "next": rank})


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
		if Game.run_won.is_connected(rc._on_won):
			Game.run_won.disconnect(rc._on_won)
		if Game.player_died.is_connected(rc._on_died):
			Game.player_died.disconnect(rc._on_died)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp", "HUD"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false
	var zap := game.get_node_or_null("Arena/Entities/Pebble9/Zapper") as Node2D
	if zap:
		zap.set_process(false)
		zap.set_physics_process(false)
		zap.visible = false
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)
	_clear_enemies()


func _shot_weapon(game: Node, layer: Node, cam: Camera2D, id: StringName, shot: String, rank: int) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	HitStop.cancel()
	_solo(id, rank)
	if Game.player:
		Game.player.rebuild_arsenal()
		Game.player.global_position = Vector2.ZERO
		Game.player.velocity = Vector2.ZERO
	_clear_enemies()
	Vfx.sweep_live()
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var farmers: Array = []
	var spots := [Vector2(88, 4), Vector2(118, 36), Vector2(108, -28)]
	for p in spots:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		f.reset_farmer()
		f.max_hp = 400.0
		f.hp = 400.0
		f.global_position = p
		farmers.append(f)
	if cam:
		cam.global_position = Vector2(48, 2)
		cam.zoom = Vector2(2.05, 2.05)
	await _frames(5)
	_force_fire(game, id, farmers)
	var wait := 12
	if id == &"disintegrator":
		wait = 16
	elif id == &"probe":
		wait = 10
	elif id == &"grenade":
		wait = 90
	elif id == &"disc":
		wait = 24
	await _frames(wait)
	await _capture(shot)
	for f in farmers:
		if is_instance_valid(f):
			f.queue_free()


func _shot_busy(game: Node, layer: Node, cam: Camera2D) -> void:
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"disintegrator": WeaponCatalog.blank_entry(&"disintegrator"),
		&"probe": WeaponCatalog.blank_entry(&"probe"),
		&"cryo": WeaponCatalog.blank_entry(&"cryo"),
	}
	Game.apply_offer({"id": &"disintegrator", "is_new": false, "path_id": &"blast", "next": 6})
	Game.apply_offer({"id": &"probe", "is_new": false, "path_id": &"drones", "next": 3})
	Game.apply_offer({"id": &"cryo", "is_new": false, "path_id": &"pierce", "next": 3})
	if Game.player:
		Game.player.rebuild_arsenal()
		Game.player.global_position = Vector2.ZERO
	_clear_enemies()
	Vfx.sweep_live()
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var spots := [Vector2(72, -24), Vector2(96, 4), Vector2(120, 28), Vector2(84, 36), Vector2(140, -10), Vector2(64, 20)]
	var farmers: Array = []
	for p in spots:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		f.reset_farmer()
		f.max_hp = 400.0
		f.hp = 400.0
		f.global_position = p
		farmers.append(f)
	if cam:
		cam.zoom = Vector2(1.7, 1.7)
		cam.global_position = Vector2(40, 4)
	await _frames(5)
	for id in [&"disintegrator", &"probe", &"cryo"]:
		_force_fire(game, id, farmers)
	await _frames(10)
	await _capture("weapons_busy")


func _force_fire(game: Node, id: StringName, farmers: Array) -> void:
	var ars: Arsenal = null
	if Game.player:
		ars = Game.player.arsenal
	if ars == null:
		ars = game.get_node_or_null("Arena/Entities/Pebble9/Arsenal") as Arsenal
	if ars == null or farmers.is_empty():
		return
	ars.set_physics_process(true)
	var st := WeaponCatalog.resolve(id)
	if id == &"probe":
		for drone in ars._probe_drones:
			ars._fire_probe_burst(drone, st)
		return
	var host: Node2D = ars._emitters.get(id)
	var origin := host.global_position if host else ars.global_position
	if id == &"grenade":
		ars._fire_grenades(st, origin, farmers[0].global_position, host)
		return
	if id == &"disc":
		ars._fire_discs(st, origin, host)
		return
	ars._fire_bolt(id, st, origin, farmers[0], host)


func _clear_enemies() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		if n and is_instance_valid(n) and not (n is TractorBoss):
			n.queue_free()


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			var path := "%s/%s.png" % [OUT, name]
			img.save_png(path)
			print("SHOT ", path)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
