extends Node
## Screenshots: stacked boss bar mid-drain, Cluck hop shockwave.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	call_deferred("_go")


func _go() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.god_mode = true
	Game.active_boss_name = "BIG CLUCK"
	var bg := ColorRect.new()
	bg.color = Color("25354C")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate() as HUD
	add_child(hud)
	hud._on_boss(168.0, 420.0, 0, 3)
	if hud._boss_tw and hud._boss_tw.is_valid():
		hud._boss_tw.kill()
	hud.boss_bar.value = 168.0
	hud.boss_name.text = "BIG CLUCK"
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("boss_bar_layered")
	hud.queue_free()
	bg.queue_free()
	await get_tree().process_frame

	var world := Node2D.new()
	add_child(world)
	Vfx.bind_world(world)
	var entities := Node2D.new()
	entities.add_to_group("entity_layer")
	world.add_child(entities)
	var projectiles := Node2D.new()
	projectiles.add_to_group("projectile_layer")
	world.add_child(projectiles)
	var cam := Camera2D.new()
	cam.enabled = true
	cam.zoom = Vector2(1.15, 1.15)
	world.add_child(cam)
	cam.make_current()
	var hen := (load("res://scenes/entities/chicken_boss.tscn") as PackedScene).instantiate() as ChickenBoss
	entities.add_child(hen)
	hen.global_position = Vector2.ZERO
	var pebble := (load("res://scenes/entities/pebble9.tscn") as PackedScene).instantiate() as Pebble9
	entities.add_child(pebble)
	pebble.global_position = Vector2(180, 40)
	Game.player = pebble
	var wave := BossShockwave.spawn(get_tree(), Vector2.ZERO)
	wave.radius = 110.0
	wave.speed = 0.0
	await get_tree().process_frame
	wave.queue_redraw()
	await RenderingServer.frame_post_draw
	_save("boss_shockwave")
	wave.queue_free()
	var dust := BossShockwave.spawn(get_tree(), Vector2.ZERO, {"kind": &"dust"})
	dust.radius = 110.0
	dust.speed = 0.0
	await get_tree().process_frame
	dust.queue_redraw()
	await RenderingServer.frame_post_draw
	_save("boss_shockwave_dust")
	print("BOSS_FX SHOT DONE")
	get_tree().quit(0)


func _save(shot_name: String) -> void:
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	var path := "/opt/cursor/artifacts/%s.png" % shot_name
	img.save_png(path)
	print("SHOT ", path)
