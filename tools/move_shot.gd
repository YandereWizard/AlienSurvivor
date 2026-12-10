extends Node
## Movement stills: start squash, run bob + dust, hard stop, camera stick.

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
	Game.run_time = 12.0
	Game.god_mode = true
	Game.clear_buffs()
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(10)
	_mute(game)
	var p := Game.player as Pebble9
	if p == null:
		print("MOVE SHOT FAIL no player")
		get_tree().quit(1)
		return
	p.global_position = Vector2.ZERO
	p.velocity = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(1.6, 1.6)
		cam.global_position = Vector2.ZERO
		cam.position_smoothing_enabled = false
	await _capture("move_idle")

	Input.action_press("move_right")
	await _frames(3)
	await _capture("move_start")
	await _frames(10)
	await _capture("move_run")
	var run_speed := p.velocity.length()
	var cam_lag := 0.0
	if cam:
		cam_lag = cam.global_position.distance_to(p.global_position)
	Input.action_release("move_right")
	await _frames(5)
	await _capture("move_stop")
	var stop_speed := p.velocity.length()
	print("RUN_SPEED ", run_speed, " STOP_SPEED ", stop_speed, " CAM_LAG ", cam_lag)

	Input.action_press("move_left")
	await _frames(8)
	await _capture("move_turn")
	Input.action_release("move_left")
	await _frames(6)
	await _capture("move_stopped")
	print("FINAL_SPEED ", p.velocity.length())
	print("MOVE SHOT DONE")
	get_tree().quit(0)


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
		if Game.run_won.is_connected(rc._on_won):
			Game.run_won.disconnect(rc._on_won)
		if Game.player_died.is_connected(rc._on_died):
			Game.player_died.disconnect(rc._on_died)
	for path in ["LevelUp", "PauseMenu", "DeathScreen", "DebugPanel", "VictoryScreen"]:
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
