extends Node
## UFO abduction beam with farmers rising in the cone.

const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(ART)
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		print("UFO BEAM SHOT TIMEOUT")
		get_tree().quit(0)
	)
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.god_mode = true
	Game.damage_numbers = false
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(4)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(1.45, 1.45)
		cam.global_position = Vector2(0, 10)
		cam.position_smoothing_enabled = false
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp", "HUD"]:
		var n := game.get_node_or_null(path)
		if n is CanvasLayer:
			(n as CanvasLayer).visible = false
	var ride := UfoRide.new()
	game.add_child(ride)
	ride.begin(Vector2.ZERO)
	ride.stage = UfoRide.Stage.FLY
	ride._left = 5.0
	ride._beam_u = 1.0
	ride._beam_on = true
	if ride._craft:
		ride._craft.scale = Vector2(0.55, 0.55)
		ride._craft.position.y = -22.0
	ride.queue_redraw()
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var layer: Node = game.get_node_or_null("Arena/Entities")
	for i in 5:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		else:
			game.add_child(f)
		f.reset_farmer()
		f.global_position = Vector2(-36.0 + float(i) * 18.0, 8.0 + float(i % 2) * 10.0)
	ride._abduct_near(0.016)
	print("UFO BEAM SHOT frames")
	await _frames(12)
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			img.save_png("%s/ufo_beam.png" % OUT)
			img.save_png("%s/ufo_beam.png" % ART)
			print("SHOT ufo_beam")
	print("UFO BEAM SHOT DONE")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
