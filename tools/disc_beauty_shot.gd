extends Node
## Frame-strip + motion-trail capture of the new Pink Disc path and sprite.

const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(ART)
	get_tree().create_timer(16.0).timeout.connect(func() -> void:
		print("DISC BEAUTY TIMEOUT")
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
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"disc": WeaponCatalog.blank_entry(&"disc"),
	}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(3)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.rebuild_arsenal()
		if Game.player.zapper:
			Game.player.zapper.set_process(false)
			Game.player.zapper.visible = false
		if Game.player.arsenal:
			Game.player.arsenal._cd[&"disc"] = 999.0
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(1.65, 1.65)
		cam.global_position = Vector2.ZERO
		cam.position_smoothing_enabled = false
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp", "HUD"]:
		var n := game.get_node_or_null(path)
		if n is CanvasLayer:
			(n as CanvasLayer).visible = false
		elif n is CanvasItem:
			(n as CanvasItem).visible = false
	var layer := get_tree().get_first_node_in_group("projectile_layer")
	if layer == null:
		layer = game
	_stamp_frame_strip(layer)
	PinkDisc.hide_live()
	var origin := Vector2(18, -8)
	if Game.player:
		origin = Game.weapon_origin(&"disc")
	var ghost := Node2D.new()
	ghost.z_index = 3
	layer.add_child(ghost)
	var path_line := Line2D.new()
	path_line.width = 3.0
	path_line.antialiased = true
	path_line.default_color = Color(1.0, 0.55, 0.78, 0.55)
	path_line.joint_mode = Line2D.LINE_JOINT_ROUND
	path_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	path_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	ghost.add_child(path_line)
	var disc := PinkDisc.launch(get_tree(), origin, 0.15, 9.0, {
		"life": 3.4,
		"radius": 160.0,
		"spin": 4.0,
		"loops": 2.2,
		"straight": 56.0,
		"speed": 240.0,
	})
	PinkDisc.launch(get_tree(), origin, 0.15, 9.0, {
		"life": 3.4,
		"radius": 160.0,
		"spin": 4.0,
		"loops": 2.2,
		"straight": 56.0,
		"speed": 240.0,
		"count": 2,
		"index": 1,
	})
	await _frames(8)
	await _capture("disc_after_throw")
	var stamp_every := 5
	var k := 0
	for i in 70:
		await _frames(1)
		k += 1
		if disc == null or not is_instance_valid(disc) or not disc.visible:
			continue
		path_line.add_point(disc.global_position)
		if k % stamp_every == 0:
			var g := Sprite2D.new()
			g.texture = disc._body.texture if disc._body else PinkDisc.pod_texture()
			g.centered = true
			g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			g.global_position = disc.global_position
			g.rotation = disc._body.rotation if disc._body else 0.0
			g.scale = Vector2(0.85, 0.85)
			g.modulate = Color(1.0, 0.85, 0.95, 0.42)
			g.z_index = 3
			ghost.add_child(g)
	await _capture("disc_path_strip")
	await _capture("disc_after_loop")
	print("DISC BEAUTY DONE")
	get_tree().quit(0)


func _stamp_frame_strip(layer: Node) -> void:
	PinkDisc.pod_texture()
	var bar := Node2D.new()
	bar.z_index = 40
	bar.position = Vector2(-220, -150)
	layer.add_child(bar)
	var frames: Array = PinkDisc._frames
	for i in frames.size():
		var s := Sprite2D.new()
		s.texture = frames[i]
		s.centered = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.position = Vector2(float(i) * 42.0, 0.0)
		bar.add_child(s)


func _capture(stem: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	img.save_png("%s/%s.png" % [OUT, stem])
	img.save_png("%s/%s.png" % [ART, stem])
	print("SHOT ", stem)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
