extends Node
## Playtest stills: Betsy bars/telegraph, UFO channel/flight, chicken, chicks, buff ring.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts/pebble-shots")
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	await _betsy_shots()
	await _ufo_shots()
	await _chicken_shots()
	await _buff_shot()
	print("FEATURE SHOT DONE")
	get_tree().quit(0)


func _betsy_shots() -> void:
	_boot(&"level_1")
	var game := _boot_game()
	await _frames(10)
	var spawner := game.get_node_or_null("WaveSpawner") as WaveSpawner
	var boss: TractorBoss = null
	if spawner:
		boss = spawner.spawn_boss() as TractorBoss
	await _frames(8)
	if boss and is_instance_valid(boss):
		if Game.player:
			Game.player.global_position = Vector2.ZERO
		boss.global_position = Vector2(210, 30)
		boss._dir = Vector2.LEFT
		_cam(game, Vector2(70, 0), 1.15)
		boss._emit_hp()
		await _capture("betsy_l1_bars")
		boss._begin_rev()
		await _frames(18)
		await _capture("betsy_telegraph")
		if is_instance_valid(boss):
			boss._begin_charge()
		await _frames(8)
		await _capture("betsy_charge")
	game.queue_free()
	await _frames(4)

	_boot(&"level_3")
	var game3 := _boot_game()
	await _frames(10)
	var sp3 := game3.get_node_or_null("WaveSpawner") as WaveSpawner
	var b3: TractorBoss = null
	if sp3:
		b3 = sp3.spawn_boss() as TractorBoss
	await _frames(6)
	if b3 and is_instance_valid(b3):
		if Game.player:
			Game.player.global_position = Vector2.ZERO
		b3.global_position = Vector2(200, 24)
		b3.bar_index = 2
		b3.hp = 280.0
		b3._emit_hp()
		_cam(game3, Vector2(60, 0), 1.1)
		await _capture("betsy_l3_bars")
	game3.queue_free()
	await _frames(3)


func _ufo_shots() -> void:
	_boot(&"level_1")
	var game := _boot_game()
	await _frames(10)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	_cam(game, Vector2(40, 10), 1.25)
	var pad := UfoPad.spawn(get_tree(), Vector2(90, 20))
	await _frames(8)
	await _capture("ufo_map")
	if Game.player:
		Game.player.global_position = pad.global_position + Vector2(-8, 6)
	pad._on = true
	pad.progress = 1.85
	if pad._ring:
		pad._ring.value = pad.progress / pad._need
	pad._pull_gems(0.016)
	Vfx.sparks(pad.global_position, 8)
	await _frames(6)
	await _capture("ufo_channel")
	pad.visible = false
	var ride := UfoRide.new()
	game.add_child(ride)
	ride.begin(Vector2(40, 0))
	ride.stage = UfoRide.Stage.FLY
	ride._left = 4.2
	if Game.player:
		Game.player.global_position = Vector2(40, 0)
	var spawner := game.get_node_or_null("WaveSpawner") as WaveSpawner
	var lifted: Array[Node] = []
	if spawner:
		for i in 5:
			var f := spawner.spawn_named(&"farmer")
			if f:
				f.global_position = Vector2(28 + i * 14, 6)
				lifted.append(f)
	if ride and is_instance_valid(ride):
		ride._abduct_near()
	await _frames(4)
	await _capture("ufo_flight")
	if ride and is_instance_valid(ride):
		ride._start_land()
	await _frames(6)
	await _capture("ufo_land")
	if ride and is_instance_valid(ride):
		ride._finish_land()
	game.queue_free()
	await _frames(3)


func _chicken_shots() -> void:
	_boot(&"level_2")
	var game := _boot_game()
	await _frames(10)
	var spawner := game.get_node_or_null("WaveSpawner") as WaveSpawner
	var hen: ChickenBoss = null
	if spawner:
		hen = spawner.spawn_chicken_boss() as ChickenBoss
	await _frames(8)
	if hen and is_instance_valid(hen):
		if Game.player:
			Game.player.global_position = Vector2.ZERO
		hen.global_position = Vector2(150, 10)
		hen._emit_hp()
		_cam(game, Vector2(50, 20), 1.12)
		for i in 3:
			ChickenEgg.spawn(get_tree(), Vector2(40 + i * 46, 78))
		hen._begin_tele()
		await _frames(12)
		await _capture("chicken_boss")
	if spawner:
		for i in 8:
			var c := spawner.spawn_named(&"chick")
			if c:
				c.global_position = Vector2(-70 + (i % 4) * 42, 70 + (i / 4) * 36)
	_cam(game, Vector2(10, 50), 1.25)
	await _frames(10)
	await _capture("chicks_wave")
	game.queue_free()
	await _frames(3)


func _buff_shot() -> void:
	_boot(&"level_1")
	var game := _boot_game()
	await _frames(10)
	if Game.player:
		Game.player.global_position = Vector2(-20, 16)
	_cam(game, Vector2(40, 8), 1.35)
	var buff := BuffPickup.new()
	buff.kind = &"speed"
	game.add_child(buff)
	buff.global_position = Vector2(90, 4)
	buff._on = true
	buff.progress = 1.65
	buff.queue_redraw()
	await _frames(6)
	await _capture("buff_channel")
	game.queue_free()
	await _frames(2)


func _boot(id: StringName) -> void:
	Game.clear_boss_visuals()
	Game.selected_level_id = id
	Game.current_level = LevelCatalog.get_data(id)
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 12.0
	Game.kills = 0
	Game.combo = 0
	Game.god_mode = true
	Game.ufo_active = false
	Game.boss_arena = null
	Game.clear_buffs()
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size


func _boot_game() -> Node:
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	_mute(game)
	var hud := game.get_node_or_null("HUD") as HUD
	if hud and hud._wave_banner:
		hud._wave_banner.modulate.a = 0.0
	return game


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
		if Game.run_won.is_connected(rc._on_won):
			Game.run_won.disconnect(rc._on_won)
		if Game.player_died.is_connected(rc._on_died):
			Game.player_died.disconnect(rc._on_died)
	for path in ["LevelUp", "PauseMenu", "DeathScreen", "DebugPanel"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false


func _cam(game: Node, at: Vector2, zoom: float) -> void:
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(zoom, zoom)
		cam.global_position = at
		cam.position_smoothing_enabled = false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame


func _capture(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s.png" % [OUT, shot_name]
	img.save_png(path)
	var art := "/opt/cursor/artifacts/pebble-shots/%s.png" % shot_name
	img.save_png(art)
	print("SHOT ", path)
