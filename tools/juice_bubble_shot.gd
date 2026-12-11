extends Node
## Quiet studio shots: each juice layer + a grape pop sequence. No live run.

const OUT := "/opt/cursor/artifacts"
const TMP := "/tmp/juice-shots"
const GRASS := Color("C4D46A")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(TMP)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	Game.god_mode = true
	Game.damage_numbers = false
	Game.is_run_active = false
	Game.player = null
	Game.current_level = null
	var world := Node2D.new()
	world.name = "Studio"
	add_child(world)
	var bg := ColorRect.new()
	bg.color = GRASS
	bg.size = Vector2(2000, 1200)
	bg.position = Vector2(-1000, -600)
	bg.z_index = -20
	world.add_child(bg)
	# speckle the grass a little so refraction has something to bend
	for i in 80:
		var speck := ColorRect.new()
		speck.color = Color("B5C45C")
		speck.size = Vector2(6, 10)
		speck.position = Vector2(randf_range(-200, 200), randf_range(-120, 120))
		speck.z_index = -19
		world.add_child(speck)
	var cam := Camera2D.new()
	cam.enabled = true
	cam.position_smoothing_enabled = false
	world.add_child(cam)
	Vfx.bind_world(world)

	var names := ["strawberry", "blueberry", "lime", "lemon", "grapes"]
	var spawned: Array[JuiceBubble] = []
	for i in 5:
		var b := _mk(world, i + 1)
		b.global_position = Vector2(float(i) * 42.0 - 84.0, 0.0)
		b.set_physics_process(true)
		spawned.append(b)
	cam.zoom = Vector2(3.4, 3.4)
	cam.global_position = Vector2(0, -4)
	await _frames(14)
	await _capture("juice_family")

	for i in 5:
		for n in spawned:
			if is_instance_valid(n):
				n.visible = n == spawned[i]
		cam.global_position = spawned[i].global_position + Vector2(0, -4)
		cam.zoom = Vector2(5.2, 5.2)
		await _frames(8)
		await _capture("juice_%s" % names[i])
		if is_instance_valid(spawned[i]):
			spawned[i].visible = true
	for n in spawned:
		if is_instance_valid(n):
			n.queue_free()
	await _frames(2)

	var bunch := _mk(world, 5)
	bunch.global_position = Vector2.ZERO
	cam.global_position = Vector2(0, -6)
	cam.zoom = Vector2(4.6, 4.6)
	await _frames(10)
	await _capture("juice_pop_0_grapes")
	var frame := 1
	var tags := ["lemon", "lime", "blueberry", "strawberry", "gone"]
	while is_instance_valid(bunch) and frame <= 5:
		bunch._iframes = 0.0
		if bunch._dead:
			break
		bunch.take_hit(999.0, Vector2(-40, 0))
		if is_instance_valid(bunch):
			bunch._knock = Vector2.ZERO
			bunch._drift = Vector2.ZERO
			bunch.global_position = Vector2.ZERO
			bunch.velocity = Vector2.ZERO
		await _frames(6)
		var tag: String = tags[frame - 1] if frame - 1 < tags.size() else "gone"
		await _capture("juice_pop_%d_%s" % [frame, tag])
		frame += 1
	print("JUICE SHOT DONE")
	get_tree().quit(0)


func _mk(world: Node, layers: int) -> JuiceBubble:
	var path := "res://data/enemies/juice_lime.tres"
	if layers >= 5:
		path = "res://data/enemies/juice_grape.tres"
	elif layers == 4:
		path = "res://data/enemies/juice_lemon.tres"
	var b := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate() as JuiceBubble
	world.add_child(b)
	b.configure(load(path) as EnemyData, Callable())
	b.layers_left = clampi(layers, 1, 5)
	b._apply_layer(true)
	return b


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
	img.save_png("%s/%s.png" % [TMP, name])
	print("SHOT ", name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
