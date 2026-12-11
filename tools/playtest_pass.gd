extends Node
## Playtest stills: probe orbit, small bubbles, grenade blink/pool, disc, golden egg, zapper charge.

const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(ART)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	await _probe_shot()
	await _bubble_shot()
	await _grenade_shot()
	await _disc_shot()
	await _egg_shot()
	await _zapper_shot()
	print("PLAYTEST PASS SHOTS DONE")
	get_tree().quit(0)


func _boot(loadout: Dictionary) -> Node:
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 10.0
	Game.god_mode = true
	Game.damage_numbers = false
	Game.clear_buffs()
	Game.run_loadout = loadout
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(6)
	_mute(game)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.velocity = Vector2.ZERO
		if Game.player.has_method("rebuild_arsenal"):
			Game.player.rebuild_arsenal()
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(2.0, 2.0)
		cam.global_position = Vector2(24, 0)
		cam.position_smoothing_enabled = false
	return game


func _probe_shot() -> void:
	var game := await _boot({
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"probe": WeaponCatalog.blank_entry(&"probe"),
	})
	for i in 5:
		Game.apply_offer({"id": &"probe", "is_new": false, "path_id": &"a", "next": i + 1})
	if Game.player:
		Game.player.rebuild_arsenal()
	await _frames(20)
	await _capture("probe_orbit")
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	if ars:
		var st := WeaponCatalog.resolve(&"probe")
		for drone in ars._probe_drones:
			ars._fire_probe_burst(drone, st)
	await _frames(8)
	await _capture("probe_spray")
	game.queue_free()
	await _frames(2)


func _bubble_shot() -> void:
	var game := await _boot({&"zapper": WeaponCatalog.blank_entry(&"zapper")})
	var layer: Node = game.get_node_or_null("Arena/Entities")
	for i in 5:
		var b := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate() as JuiceBubble
		if layer:
			layer.add_child(b)
		b.configure(load("res://data/enemies/juice_grape.tres") as EnemyData, Callable())
		b.global_position = Vector2(40 + i * 22, -8 + (i % 2) * 18)
	await _frames(10)
	await _capture("bubbles_small")
	game.queue_free()
	await _frames(2)


func _grenade_shot() -> void:
	var game := await _boot({
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"grenade": WeaponCatalog.blank_entry(&"grenade"),
	})
	Game.run_loadout[&"grenade"] = {"owned": true, "paths": {"blast": 0, "trigger": 3, "barrage": 0}}
	if Game.player:
		Game.player.rebuild_arsenal()
	var layer: Node = game.get_node_or_null("Arena/Entities")
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var farmers: Array = []
	for p in [Vector2(90, -10), Vector2(110, 16), Vector2(80, 28)]:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		f.reset_farmer()
		f.max_hp = 400.0
		f.hp = 400.0
		f.global_position = p
		farmers.append(f)
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	if ars and farmers.size() > 0:
		var st := WeaponCatalog.resolve(&"grenade")
		var host: Node2D = ars._emitters.get(&"grenade")
		var origin := host.global_position if host else ars.global_position
		ars._fire_grenades(st, origin, farmers[0].global_position, host)
	await _frames(40)
	await _capture("grenade_blink")
	await _frames(50)
	await _capture("grenade_pool")
	game.queue_free()
	await _frames(2)


func _disc_shot() -> void:
	var game := await _boot({
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"disc": WeaponCatalog.blank_entry(&"disc"),
	})
	for i in 4:
		Game.apply_offer({"id": &"disc", "is_new": false, "path_id": &"a", "next": i + 1})
	if Game.player:
		Game.player.rebuild_arsenal()
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	if ars:
		ars._fire_discs(WeaponCatalog.resolve(&"disc"), ars.global_position, ars._emitters.get(&"disc"))
	await _frames(18)
	await _capture("disc_orbit")
	game.queue_free()
	await _frames(2)


func _egg_shot() -> void:
	var game := await _boot({&"zapper": WeaponCatalog.blank_entry(&"zapper")})
	GoldenEgg.drop(get_tree(), Vector2(48, 8), false)
	await _frames(20)
	await _capture("golden_egg")
	for n in get_tree().get_nodes_in_group("golden_egg"):
		if n is GoldenEgg:
			(n as GoldenEgg)._burst()
	await _frames(10)
	await _capture("golden_egg_burst")
	game.queue_free()
	await _frames(2)


func _zapper_shot() -> void:
	var game := await _boot({&"zapper": WeaponCatalog.blank_entry(&"zapper")})
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var layer: Node = game.get_node_or_null("Arena/Entities")
	var f := packed.instantiate() as Farmer
	if layer:
		layer.add_child(f)
	f.reset_farmer()
	f.global_position = Vector2(90, 0)
	await _frames(16)
	await _capture("zapper_charge")
	game.queue_free()
	await _frames(2)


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


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png("%s/%s.png" % [OUT, name])
	img.save_png("%s/%s.png" % [ART, name])
	print("SHOT ", name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
