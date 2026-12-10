class_name PinkDisc
extends Area2D
## Pink frisbee-boomerang. Loops out and circles Pebble, then vanishes.

static var _pool: Array[PinkDisc] = []

var _life: float = 2.2
var _ang: float = 0.0
var _spin: float = 4.2
var _radius: float = 28.0
var _goal_r: float = 92.0
var _dmg: float = 7.0
var _pierce: int = 2
var _spent: bool = false
var _hit: Array[Node] = []
var _t: float = 0.0
var _body: Sprite2D
var _glow: Sprite2D
var _trail: Line2D
var _add: CanvasItemMaterial


static func launch(tree: SceneTree, origin: Vector2, ang: float, dmg: float, opts: Dictionary = {}) -> PinkDisc:
	var d: PinkDisc
	while not _pool.is_empty():
		d = _pool.pop_back()
		if is_instance_valid(d):
			break
		d = null
	if d == null:
		d = PinkDisc.new()
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.current_scene
	if d.get_parent() != parent:
		if d.get_parent():
			d.get_parent().remove_child(d)
		parent.add_child(d)
	d._activate(origin, ang, dmg, opts)
	return d


static func hide_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("pink_disc"):
		if n is PinkDisc and is_instance_valid(n):
			(n as PinkDisc)._release()


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 8
	collision_mask = 2
	add_to_group("pink_disc")
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if _glow == null:
		_glow = Sprite2D.new()
		_glow.material = _add
		_glow.z_index = 6
		_glow.centered = true
		add_child(_glow)
		_paint_glow()
	if _body == null:
		_body = Sprite2D.new()
		_body.z_index = 7
		_body.centered = true
		_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_body)
		_paint_disc()
	if _trail == null:
		_trail = Line2D.new()
		_trail.width = 3.0
		_trail.default_color = Color(1.0, 0.55, 0.78, 0.55)
		_trail.antialiased = true
		_trail.z_index = 5
		_trail.material = _add
		add_child(_trail)
	if not body_entered.is_connected(_on_body):
		body_entered.connect(_on_body)
	var sh := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 10.0
	sh.shape = circ
	add_child(sh)


func _activate(origin: Vector2, ang: float, dmg: float, opts: Dictionary) -> void:
	_ang = ang
	_spin = float(opts.get("spin", 4.2))
	_goal_r = float(opts.get("radius", 92.0))
	_radius = 22.0
	_life = float(opts.get("life", 2.2))
	_dmg = dmg
	_pierce = int(opts.get("pierce", 2))
	_spent = false
	_hit.clear()
	_t = 0.0
	global_position = origin
	visible = true
	modulate = Color(1.0, 0.62, 0.82, 1.0)
	if _trail:
		_trail.clear_points()
	set_deferred("monitoring", true)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _spent:
		return
	_t += delta
	_life -= delta
	_ang += _spin * delta
	_radius = move_toward(_radius, _goal_r, delta * 140.0)
	var wob := 1.0 + 0.08 * sin(_t * 5.5)
	var host := Game.player
	var center := host.global_position if host and is_instance_valid(host) else global_position
	global_position = center + Vector2.from_angle(_ang) * (_radius * wob)
	rotation += delta * 10.0
	if _trail:
		_trail.add_point(to_local(global_position) * 0.0) # keep local empty; draw in world via points relative
		_trail.clear_points()
		for i in 6:
			var a := _ang - float(i) * 0.18
			var p := center + Vector2.from_angle(a) * _radius - global_position
			_trail.add_point(p)
		_trail.default_color.a = 0.45
	if _life <= 0.0:
		_release()


func _on_body(body: Node) -> void:
	if _spent or body == null:
		return
	if not body.is_in_group("enemies"):
		return
	if body in _hit:
		return
	if body.has_method("is_targetable") and not body.is_targetable():
		return
	_hit.append(body)
	if body.has_method("take_hit"):
		body.take_hit(_dmg, global_position, false, &"electric", {})
	Vfx.disc_spark(global_position)
	AudioMgr.play(&"disc_hit", 0.1, -12.0)
	_pierce -= 1
	if _pierce < 0:
		_release()


func _release() -> void:
	_spent = true
	visible = false
	set_physics_process(false)
	set_deferred("monitoring", false)
	if self in _pool:
		return
	_pool.append(self)


static func clear_pool() -> void:
	_pool.clear()


func _paint_disc() -> void:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var u := (float(x) - 7.5) / 7.2
			var v := (float(y) - 7.5) / 7.2
			var d := sqrt(u * u + v * v)
			if d < 1.0 and d > 0.28:
				var a := 1.0 if d < 0.92 else clampf((1.0 - d) / 0.08, 0.0, 1.0)
				var pink := Color(1.0, 0.45 + (1.0 - d) * 0.35, 0.78, a)
				im.set_pixel(x, y, pink)
			elif d <= 0.28:
				im.set_pixel(x, y, Color(1.0, 0.85, 0.92, 0.9))
	_body.texture = ImageTexture.create_from_image(im)


func _paint_glow() -> void:
	var im := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	for y in 18:
		for x in 18:
			var u := (float(x) - 8.5) / 8.0
			var v := (float(y) - 8.5) / 8.0
			var d2 := u * u + v * v
			if d2 < 1.0:
				im.set_pixel(x, y, Color(1.0, 0.5, 0.8, clampf(0.4 - d2 * 0.35, 0.0, 0.4)))
	_glow.texture = ImageTexture.create_from_image(im)
	_glow.scale = Vector2(1.25, 1.25)
