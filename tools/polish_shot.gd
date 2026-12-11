extends Node
## Before/after visual-polish stills: L1/L2/L3, busy fight, level-up, boss intro.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	var tag := "after"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			tag = arg.trim_prefix("--tag=")
	Meta.unlock_all()
	await _shot_level(&"level_1", "vis_l1_%s" % tag, false)
	await _shot_level(&"level_2", "vis_l2_%s" % tag, false)
	await _shot_level(&"level_3", "vis_l3_%s" % tag, false)
	await _shot_level(&"level_1", "vis_busy_%s" % tag, true)
	await _shot_levelup("vis_levelup_%s" % tag)
	await _shot_boss("vis_boss_%s" % tag)
	print("POLISH SHOT DONE ", tag)
	get_tree().quit(0)


func _boot(level_id: StringName) -> Node:
	Game.selected_level_id = level_id
	Game.current_level = LevelCatalog.get_data(level_id)
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 40.0
	Game.god_mode = true
	Game.clear_buffs()
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"probe": WeaponCatalog.blank_entry(&"probe"),
		&"disintegrator": WeaponCatalog.blank_entry(&"disintegrator"),
		&"cryo": WeaponCatalog.blank_entry(&"cryo"),
	}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	return game


func _drop_fade(game: Node) -> void:
	for c in game.get_children():
		if c is CanvasLayer and (c as CanvasLayer).layer >= 80:
			c.queue_free()


func _mute(game: Node, keep_hud: bool = true) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
		if Game.run_won.is_connected(rc._on_won):
			Game.run_won.disconnect(rc._on_won)
		if Game.player_died.is_connected(rc._on_died):
			Game.player_died.disconnect(rc._on_died)
		if Game.boss_spawned.is_connected(rc._on_boss_intro):
			Game.boss_spawned.disconnect(rc._on_boss_intro)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false
	if not keep_hud:
		var hud := game.get_node_or_null("HUD") as CanvasLayer
		if hud:
			hud.visible = false
	var lv := game.get_node_or_null("LevelUp") as CanvasLayer
	if lv:
		lv.visible = false
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)


func _shot_level(level_id: StringName, shot: String, busy: bool) -> void:
	var game := _boot(level_id)
	await _frames(6)
	_drop_fade(game)
	_mute(game)
	await _frames(10)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.velocity = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.set_physics_process(false)
		cam.zoom = Vector2(1.55, 1.55) if busy else Vector2(1.7, 1.7)
		cam.global_position = Vector2(40, 8)
		cam.position_smoothing_enabled = false
	var layer: Node = game.get_node_or_null("Arena/Entities")
	_clear_enemies()
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var n := 10 if busy else 4
	for i in n:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		f.reset_farmer()
		f.max_hp = 400.0
		f.hp = 400.0
		f.global_position = Vector2(70 + (i % 5) * 28, -20 + (i / 5) * 36)
	for i in 5:
		XpGem.spawn(get_tree(), Vector2(30 + i * 18, 24), 4.0)
	if Game.player:
		Game.apply_buff(&"speed", 8.0)
		Game.notify_hp(Game.player.hp, Game.player.max_hp)
	Game.run_xp = 4.0
	Game.xp_changed.emit(Game.run_xp, Game.xp_to_next(), Game.run_level)
	if busy:
		Game.wave_incoming.emit(PackedInt32Array([0, 1]), 2.0)
	await _frames(10)
	await _capture(shot)
	game.queue_free()
	await _frames(2)


func _shot_levelup(shot: String) -> void:
	var game := _boot(&"level_1")
	await _frames(6)
	_drop_fade(game)
	_mute(game)
	await _frames(8)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.set_physics_process(false)
		cam.zoom = Vector2(1.35, 1.35)
		cam.global_position = Vector2.ZERO
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	var lv := game.get_node_or_null("LevelUp") as LevelUp
	if lv:
		lv.offer(Game.build_offers())
	await _frames(12)
	await _capture(shot)
	get_tree().paused = false
	game.queue_free()
	await _frames(2)


func _shot_boss(shot: String) -> void:
	var game := _boot(&"level_1")
	await _frames(6)
	_drop_fade(game)
	_mute(game)
	await _frames(8)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.set_physics_process(false)
		cam.zoom = Vector2(0.95, 0.95)
		cam.global_position = Vector2(120, 10)
	var layer: Node = game.get_node_or_null("Arena/Entities")
	var packed := load("res://scenes/entities/tractor_boss.tscn") as PackedScene
	var boss := packed.instantiate() as Node2D
	if layer:
		layer.add_child(boss)
	boss.global_position = Vector2(240, 20)
	boss.set_physics_process(false)
	var hud := game.get_node_or_null("HUD")
	if hud and hud.has_method("show_boss_banner"):
		hud.show_boss_banner()
	await _frames(12)
	await _capture(shot)
	game.queue_free()
	await _frames(2)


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
			img.save_png("%s/%s.png" % [OUT, name])
			print("SHOT ", name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
