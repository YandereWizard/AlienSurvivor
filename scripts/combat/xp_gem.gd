class_name XpGem
extends Node2D
## Teal XP gem. Magnets toward Pebble inside the pickup radius.

const TEX := {
	&"small": "res://art/vfx/gem_small.png",
	&"medium": "res://art/vfx/gem_medium.png",
	&"large": "res://art/vfx/gem_large.png",
}

static var _pool: Array[XpGem] = []

var _value: float = 3.0
var _vel: Vector2 = Vector2.ZERO
var _life: float = 18.0
var _armed: bool = false


static func spawn(tree: SceneTree, origin: Vector2, value: float) -> XpGem:
	var g: XpGem
	if _pool.is_empty():
		g = XpGem.new()
		var spr := Sprite2D.new()
		spr.name = "Sprite"
		g.add_child(spr)
	else:
		g = _pool.pop_back()
	var parent := tree.get_first_node_in_group("prop_layer")
	if parent == null:
		parent = tree.current_scene
	if g.get_parent() != parent:
		if g.get_parent():
			g.get_parent().remove_child(g)
		parent.add_child(g)
	g._activate(origin, value)
	return g


static func clear_pool() -> void:
	_pool.clear()


func _activate(origin: Vector2, value: float) -> void:
	global_position = origin
	_value = maxf(value, 1.0)
	_life = 18.0
	_armed = true
	visible = true
	modulate = Color(0.45, 0.92, 0.88, 1)
	z_index = 7
	_vel = Vector2.UP.rotated(randf_range(-0.7, 0.7)) * randf_range(40.0, 90.0)
	var kind := &"small"
	if _value >= 8.0:
		kind = &"large"
	elif _value >= 3.0:
		kind = &"medium"
	var spr := get_node_or_null("Sprite") as Sprite2D
	if spr and ResourceLoader.exists(TEX[kind]):
		spr.texture = load(TEX[kind]) as Texture2D
	set_process(true)


func _process(delta: float) -> void:
	if not _armed:
		return
	_life -= delta
	if _life <= 0.0:
		_release()
		return
	var player := Game.player
	var magnet := Tuning.data.pickup_radius * Meta.pickup_mult()
	if player and is_instance_valid(player) and player.is_alive():
		var to_p: Vector2 = player.global_position - global_position
		var dist := to_p.length()
		if dist <= 14.0:
			Game.add_run_xp(_value)
			AudioMgr.play(&"xp_pickup", 0.08, -8.0)
			_release()
			return
		if dist <= magnet:
			_vel = to_p.normalized() * Tuning.data.gem_magnet
		else:
			_vel = _vel.move_toward(Vector2.ZERO, 80.0 * delta)
	global_position += _vel * delta
	rotation += delta * 2.5
	modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)


func _release() -> void:
	_armed = false
	visible = false
	set_process(false)
	if self in _pool:
		return
	_pool.append(self)
