extends Node
## Tight crop of Pebble firing the Zapper. Pass `shot_name` via `-- --name=zapper_before`.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	var shot_name := "zapper_after"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--name="):
			shot_name = arg.trim_prefix("--name=")
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 8.0
	Game.god_mode = true
	Game.clear_buffs()
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(10)
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
		if Game.run_won.is_connected(rc._on_won):
			Game.run_won.disconnect(rc._on_won)
		if Game.player_died.is_connected(rc._on_died):
			Game.player_died.disconnect(rc._on_died)
	for path in ["LevelUp", "PauseMenu", "VictoryScreen", "DeathScreen", "HUD", "DebugPanel"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.velocity = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(2.55, 2.55)
		cam.global_position = Vector2(48, -8)
		cam.position_smoothing_enabled = false
	var layer: Node = game.get_node_or_null("Arena/Entities")
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var a := packed.instantiate() as Farmer
	var b := packed.instantiate() as Farmer
	if layer:
		layer.add_child(a)
		layer.add_child(b)
	a.reset_farmer()
	b.reset_farmer()
	a.global_position = Vector2(108, 10)
	b.global_position = Vector2(168, 36)
	a.set_physics_process(false)
	b.set_physics_process(false)
	await _frames(8)
	if Game.player and Game.player.zapper:
		var zap: Zapper = Game.player.zapper
		zap._target = a
		zap._begin_fire(WeaponCatalog.resolve(&"zapper"))
	# fire_0 anticipation then fire_1 flash / arc
	await _frames(6)
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			var path := "%s/%s.png" % [OUT, shot_name]
			img.save_png(path)
			print("SHOT ", path)
	print("ZAPPER SHOT DONE ", shot_name)
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
