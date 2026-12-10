class_name Grenade
extends Node2D
## Red ball. Lobs on an arc, lands, blinks red/white (~1.2s, speeding up), then explodes.

const BLINK := 1.2
const SHADOW := "res://art/vfx/shadow.png"

static var _pool: Array[Grenade] = []

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _u: float = 0.0
var _air: float = 0.5
var _blink_left: float = 1.2
var _blink_need: float = 1.2
var _height: float = 82.0
var _dmg: float = 22.0
var _splash: float = 70.0
var _knock: float = 150.0
var _pool_time: float = 0.0
var _pool_tick: float = 0.35
var _pool_dps: float = 0.0
var _landed: bool = false
var _spent: bool = false
var _flash_t: float = 0.0
var _ball: Sprite2D
var _glow: Sprite2D
var _shadow: Sprite2D
var _add: CanvasItemMaterial


static func launch(tree: SceneTree, origin: Vector2, dest: Vector2, dmg: float, splash: float, opts: Dictionary = {}) -> Grenade:
	var g: Grenade
	while not _pool.is_empty():
		g = _pool.pop_back()
		if is_instance_valid(g):
			break
		g = null
	if g == null:
		g = Grenade.new()
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.current_scene
	if g.get_parent() != parent:
		if g.get_parent():
			g.get_parent().remove_child(g)
		parent.add_child(g)
	g._activate(origin, dest, dmg, splash, opts)
	return g


static func hide_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("grenade"):
		if n is Grenade and is_instance_valid(n):
			(n as Grenade)._release()


func _ready() -> void:
	add_to_group("grenade")
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if _shadow == null:
		_shadow = Sprite2D.new()
		_shadow.z_index = -3
		_shadow.z_as_relative = false
		if ResourceLoader.exists(SHADOW):
			_shadow.texture = load(SHADOW) as Texture2D
		_shadow.modulate = Color(0.08, 0.1, 0.16, 0.5)
		_shadow.scale = Vector2(0.4, 0.2)
		add_child(_shadow)
	if _glow == null:
		_glow = Sprite2D.new()
		_glow.material = _add
		_glow.z_index = 7
		_glow.centered = true
		add_child(_glow)
		_paint_glow()
	if _ball == null:
		_ball = Sprite2D.new()
		_ball.z_index = 8
		_ball.centered = true
		_ball.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_ball)
		_paint_ball()


func _activate(origin: Vector2, dest: Vector2, dmg: float, splash: float, opts: Dictionary) -> void:
	_from = origin
	_to = dest
	_u = 0.0
	_air = maxf(float(opts.get("arc", 0.5)), 0.18)
	_blink_need = maxf(float(opts.get("blink", BLINK)), 0.4)
	_blink_left = _blink_need
	_height = 82.0
	_dmg = dmg
	_splash = maxf(splash, 24.0)
	_knock = float(opts.get("knock", 150.0))
	_pool_time = float(opts.get("pool_time", 0.0))
	_pool_tick = float(opts.get("pool_tick", 0.35))
	_pool_dps = float(opts.get("pool_dps", 0.0))
	_landed = false
	_spent = false
	_flash_t = 0.0
	global_position = origin
	visible = true
	modulate = Color(1.0, 0.22, 0.18, 1.0)
	scale = Vector2.ONE
	z_index = 10
	set_process(true)


func _process(delta: float) -> void:
	if _spent:
		return
	if not _landed:
		_u = minf(_u + delta / _air, 1.0)
		var ground := _from.lerp(_to, _u)
		var h := sin(_u * PI) * _height
		global_position = ground + Vector2(0, -h)
		if _shadow:
			_shadow.global_position = ground + Vector2(0, 8)
			_shadow.scale = Vector2(0.44, 0.2) * (1.0 - h / 240.0)
			_shadow.modulate.a = clampf(0.5 - h / 300.0, 0.15, 0.5)
		if _u >= 1.0:
			_landed = true
			global_position = _to
			if _shadow:
				_shadow.global_position = _to + Vector2(0, 8)
		return
	_blink_left = maxf(_blink_left - delta, 0.0)
	var ripe := 1.0 - clampf(_blink_left / maxf(_blink_need, 0.05), 0.0, 1.0)
	var hz := lerpf(3.5, 14.0, ripe * ripe)
	_flash_t += delta * hz
	var on := fmod(_flash_t, 1.0) < 0.5
	modulate = Color(1.0, 0.95, 0.92, 1.0) if on else Color(0.95, 0.12, 0.1, 1.0)
	if _glow:
		_glow.modulate.a = 0.85 if on else 0.28
	if _blink_left <= 0.0:
		_detonate()


func _detonate() -> void:
	if _spent:
		return
	_spent = true
	set_process(false)
	visible = false
	var at := _to if _landed else global_position
	Vfx.grenade_boom(at, _splash)
	AudioMgr.play(&"grenade_boom", 0.06, -10.0)
	_splash_damage(at)
	if _pool_time > 0.04 and _pool_dps > 0.0:
		EmberPool.drop(get_tree(), at, _splash * 0.9, _pool_time, _pool_tick, _pool_dps)
	_release()


func _splash_damage(at: Vector2) -> void:
	var r := _splash
	var r2 := r * r
	var tree := get_tree()
	if tree == null:
		return
	for n in tree.get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		var d: float = at.distance_to(n.global_position)
		if d * d > r2:
			continue
		var fall := clampf(1.0 - d / maxf(r, 1.0), 0.35, 1.0)
		if n.has_method("take_hit"):
			n.take_hit(_dmg * fall, at, false, &"cooked", {})
		_push(n, at, _knock * fall)


func _push(n: Node, at: Vector2, force: float) -> void:
	var dir: Vector2 = n.global_position - at
	if dir.length_squared() < 0.0001:
		dir = Vector2.RIGHT.rotated(randf() * TAU)
	else:
		dir = dir.normalized()
	var mag := force
	if n is Bubble:
		mag = minf(mag, Bubble.KNOCK_MAX)
		(n as Bubble)._knock = dir * mag
	elif "_knock" in n:
		n._knock = dir * mag
	elif "_knockback" in n:
		n._knockback = dir * mag


func _release() -> void:
	visible = false
	set_process(false)
	if self in _pool:
		return
	_pool.append(self)


static func clear_pool() -> void:
	_pool.clear()


func _paint_ball() -> void:
	var im := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 14:
			var u := (float(x) - 6.5) / 6.2
			var v := (float(y) - 6.5) / 6.2
			var d2 := u * u + v * v
			if d2 < 1.0:
				var hi := clampf(1.0 - ((u + 0.3) * (u + 0.3) + (v + 0.35) * (v + 0.35)), 0.0, 1.0)
				im.set_pixel(x, y, Color(0.92 + hi * 0.08, 0.12 + hi * 0.35, 0.1, 1.0))
	_ball.texture = ImageTexture.create_from_image(im)


func _paint_glow() -> void:
	var im := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	for y in 20:
		for x in 20:
			var u := (float(x) - 9.5) / 9.0
			var v := (float(y) - 9.5) / 9.0
			var d2 := u * u + v * v
			if d2 < 1.0:
				im.set_pixel(x, y, Color(1.0, 0.25, 0.15, clampf(0.5 - d2 * 0.45, 0.0, 0.5)))
	_glow.texture = ImageTexture.create_from_image(im)
	_glow.scale = Vector2(1.35, 1.35)
