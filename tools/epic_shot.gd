extends Node
## Screenshots of four Epics without booting the full game scene.

const OUT := "/tmp/pebble-shots"
const RECIPES := {
	&"zapper": {"a": 2, "b": 2, "c": 2},
	&"cryo": {"b": 3, "c": 3},
	&"goo": {"b": 2, "c": 4},
	&"disc": {"a": 4, "b": 2},
}


func _ready() -> void:
	print("EPIC SHOT START")
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(OUT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var watchdog := get_tree().create_timer(28.0, true, true, true)
	watchdog.timeout.connect(func() -> void:
		printerr("EPIC SHOT TIMEOUT")
		get_tree().quit(1)
	)
	call_deferred("_go")


func _go() -> void:
	print("EPIC SHOT GO")
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.god_mode = true
	Game.damage_numbers = false
	Tuning.data.damage_numbers = false
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size

	var world := Node2D.new()
	world.name = "World"
	add_child(world)
	world.add_to_group("projectile_layer")
	world.add_to_group("entity_layer")
	Vfx.bind_world(world)

	var sky := Polygon2D.new()
	sky.color = Color("3A5A7A")
	sky.polygon = PackedVector2Array([Vector2(-2000, -2000), Vector2(2000, -2000), Vector2(2000, 48), Vector2(-2000, 48)])
	sky.z_index = -20
	world.add_child(sky)
	var ground := Polygon2D.new()
	ground.color = Color("3A6B32")
	ground.polygon = PackedVector2Array([Vector2(-2000, 48), Vector2(2000, 48), Vector2(2000, 2000), Vector2(-2000, 2000)])
	ground.z_index = -19
	world.add_child(ground)

	var cam := Camera2D.new()
	cam.enabled = true
	cam.position_smoothing_enabled = false
	add_child(cam)
	cam.make_current()

	var pebble_scene := load("res://scenes/entities/pebble9.tscn") as PackedScene
	var pebble: Node2D = pebble_scene.instantiate() as Node2D
	world.add_child(pebble)
	pebble.global_position = Vector2.ZERO
	pebble.set_process(false)
	pebble.set_physics_process(false)
	Game.player = pebble

	await _shot(world, cam, &"zapper", "epic_thundercloud", Vector2(70, -70), 1.15)
	await _shot(world, cam, &"cryo", "epic_glacier", Vector2(80, 10), 0.95)
	await _shot(world, cam, &"goo", "epic_blob", Vector2(70, 8), 1.2)
	await _shot(world, cam, &"disc", "epic_planetarium", Vector2(20, 0), 0.72)
	print("EPIC SHOT DONE")
	get_tree().quit(0)


func _apply_recipe(id: StringName) -> void:
	Game.run_main = id
	Game.run_loadout = {id: WeaponCatalog.blank_entry(id)}
	var recipe: Dictionary = RECIPES[id]
	for pid in recipe.keys():
		var need := int(recipe[pid])
		for _i in need:
			var path_id := StringName(pid)
			Game.apply_offer({"id": id, "is_new": false, "path_id": path_id, "next": Game.path_rank(id, path_id) + 1})
	Game.apply_offer({"id": id, "is_epic": true})


func _hush_weapons() -> void:
	if Game.player == null:
		return
	Game.player.set_process(false)
	Game.player.set_physics_process(false)
	for child_name in ["Zapper", "Arsenal", "FlagHost"]:
		var n := Game.player.get_node_or_null(child_name)
		if n:
			n.set_process(false)
			n.set_physics_process(false)
	var ar: Node = Game.player.get_node_or_null("Arsenal")
	if ar and ar.has_method("hush"):
		ar.hush()
	var old := Game.player.get_node_or_null("EpicHost")
	if old:
		Game.player.remove_child(old)
		old.free()
	PinkDisc.hide_live()


func _clear_group(g: StringName) -> void:
	for n in get_tree().get_nodes_in_group(g):
		if n and is_instance_valid(n):
			n.queue_free()


func _shot(world: Node2D, cam: Camera2D, id: StringName, shot_name: String, cam_at: Vector2, zoom: float) -> void:
	print("EPIC SHOT ", shot_name)
	_apply_recipe(id)
	if Game.player and Game.player.has_method("rebuild_arsenal"):
		Game.player.rebuild_arsenal()
		Game.player.global_position = Vector2.ZERO
	_hush_weapons()
	_clear_group(&"enemies")
	_clear_group(&"goo_puddle")
	_clear_group(&"pink_disc")
	await get_tree().create_timer(0.04, true, true, true).timeout
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	for p in [Vector2(78, 10), Vector2(118, 28), Vector2(102, -16), Vector2(148, 12), Vector2(58, 34)]:
		var f := packed.instantiate() as Farmer
		world.add_child(f)
		f.reset_farmer()
		f.max_hp = 800.0
		f.hp = 800.0
		f.global_position = p
		f.modulate = Color.WHITE
		f.set_process(false)
		f.set_physics_process(false)
	if id == &"goo":
		for p in [Vector2(90, 16), Vector2(50, 20), Vector2(130, 24)]:
			GooPuddle.drop(get_tree(), p, {"puddle_radius": 48.0, "puddle_time": 8.0, "slow_remain": 0.5})
		for n in get_tree().get_nodes_in_group("goo_puddle"):
			if n:
				n.set_process(false)
				n.set_physics_process(false)
	cam.zoom = Vector2(zoom, zoom)
	cam.global_position = cam_at
	HitStop.cancel()
	Engine.time_scale = 1.0
	get_tree().paused = false
	await get_tree().create_timer(0.05, true, true, true).timeout
	var eh: EpicHost = Game.player.get_node_or_null("EpicHost") as EpicHost
	if eh == null:
		eh = EpicHost.new()
		eh.name = "EpicHost"
		Game.player.add_child(eh)
	eh.set_process(false)
	var flag := "epic.thundercloud"
	match String(id):
		"cryo":
			flag = "epic.glacier"
		"goo":
			flag = "epic.blob"
		"disc":
			flag = "epic.planetarium"
	eh._cd[flag] = 20.0
	eh._left[flag] = 8.0
	eh._start(id, WeaponCatalog.resolve(id))
	if eh._cloud and is_instance_valid(eh._cloud):
		eh._cloud.global_position = Vector2(70, -150)
	if eh._gloopy and is_instance_valid(eh._gloopy):
		eh._gloopy.global_position = Vector2(96, 8)
		eh._gloopy.set_meta("r", 70.0)
	eh.queue_redraw()
	print("  epic started")
	HitStop.cancel()
	Engine.time_scale = 1.0
	# Let Pink Disc orbits settle for the planetarium shot only.
	if id == &"disc":
		await get_tree().create_timer(0.35, true, true, true).timeout
	else:
		await get_tree().create_timer(0.12, true, true, true).timeout
	for n in get_tree().get_nodes_in_group("enemies"):
		if n:
			n.modulate = Color.WHITE
			if "_flash" in n:
				n._flash = 0.0
			if "_fx_mat" in n and n._fx_mat:
				n._fx_mat.set_shader_parameter("flash", 0.0)
	eh.queue_redraw()
	await _capture(shot_name)


func _capture(shot: String) -> void:
	print("  capture ", shot)
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		print("  capture no tex")
		return
	var img: Image = tex.get_image()
	if img == null:
		print("  capture no image")
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s.png" % [OUT, shot]
	img.save_png(path)
	print("SHOT ", path)
