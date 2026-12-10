extends Node
## Boss-fight stills: HUD tractor, Betsy moving, charge, defeat, victory, next-level.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	_boot_level(&"level_1")
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(12)
	_mute(game)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	await _capture("boss_hud_pre")

	var spawner := game.get_node_or_null("WaveSpawner") as WaveSpawner
	var boss: TractorBoss = null
	if spawner:
		boss = spawner.spawn_boss()
	await _frames(8)
	if boss and is_instance_valid(boss):
		if Game.player:
			Game.player.global_position = Vector2.ZERO
		boss.global_position = Vector2(220, 40)
		boss._dir = Vector2.LEFT
		var cam := game.get_node_or_null("Camera") as Camera2D
		if cam:
			cam.zoom = Vector2(1.15, 1.15)
			cam.global_position = Vector2(80, 0)
			cam.position_smoothing_enabled = false
		await _capture("boss_spawn")
		boss._begin_rev()
		await _frames(10)
		await _capture("boss_rev")
		if is_instance_valid(boss):
			boss._begin_charge()
		await _frames(8)
		await _capture("boss_charge")
		if is_instance_valid(boss):
			boss._begin_skid()
		await _frames(6)
		await _capture("boss_skid")
		if is_instance_valid(boss) and not boss._dying:
			boss.hp = 1.0
			boss.take_hit(9.0, Vector2.LEFT)
		await _frames(10)
	await _capture("boss_defeat")
	var win := game.get_node_or_null("VictoryScreen") as CanvasLayer
	if win:
		win.visible = true
		if win.has_method("show_summary"):
			win.show_summary()
	await _frames(8)
	await _capture("boss_victory")
	game.queue_free()
	await _frames(4)

	# Next level / retry must not keep a Betsy overlay.
	_boot_level(&"level_2")
	var game2 := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game2)
	await _frames(12)
	_mute(game2)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	await _capture("boss_next_level")
	var hud := game2.get_node_or_null("HUD") as HUD
	var leftover := false
	if hud and hud.boss_root and hud.boss_root.visible:
		leftover = true
	for n in get_tree().get_nodes_in_group("boss"):
		if n and is_instance_valid(n) and n is CanvasItem and (n as CanvasItem).visible:
			leftover = true
	print("LEFTOVER_BOSS ", leftover)
	print("BOSS_BAR ", hud and hud.boss_root and hud.boss_root.visible)
	print("TRACTOR_SIZE ", hud._tractor.size if hud and hud._tractor else Vector2.ZERO)

	var spawner2 := game2.get_node_or_null("WaveSpawner") as WaveSpawner
	if spawner2:
		spawner2.spawn_boss()
	await _frames(6)
	Game.notify_death()
	if hud and hud.has_method("hide_boss_chrome"):
		hud.hide_boss_chrome()
	var death := game2.get_node_or_null("DeathScreen") as CanvasLayer
	if death:
		death.visible = true
		if death.has_method("show_summary"):
			death.show_summary()
	await _frames(8)
	await _capture("boss_death")
	var death_left := false
	for n in get_tree().get_nodes_in_group("boss"):
		if n and is_instance_valid(n) and n is CanvasItem and (n as CanvasItem).visible:
			death_left = true
	for n in get_tree().get_nodes_in_group("boss_debris"):
		if n and is_instance_valid(n) and n is CanvasItem and (n as CanvasItem).visible:
			death_left = true
	print("LEFTOVER_ON_DEATH ", death_left)
	print("BOSS SHOT DONE")
	get_tree().quit(0)


func _boot_level(id: StringName) -> void:
	Game.clear_boss_visuals()
	Game.selected_level_id = id
	Game.current_level = LevelCatalog.get_data(id)
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 8.0
	Game.kills = 0
	Game.combo = 0
	Game.god_mode = true
	Game.boss_arena = null
	Game.clear_buffs()
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size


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
	print("SHOT ", path)
