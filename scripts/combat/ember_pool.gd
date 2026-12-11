class_name EmberPool
extends Node2D
## Red/ember linger under a grenade blast. Ticks DoT on enemies standing in it.

static var _pool: Array[EmberPool] = []

var _life: float = 2.0
var _tick: float = 0.35
var _cd: float = 0.0
var _dmg: float = 4.0
var _radius: float = 56.0
var _t: float = 0.0


static func drop(tree: SceneTree, at: Vector2, radius: float, life: float, tick: float, dmg: float) -> EmberPool:
	if life <= 0.04 or dmg <= 0.0:
		return null
	var e: EmberPool = null
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			e = raw as EmberPool
			if e:
				break
		e = null
	if e == null:
		e = EmberPool.new()
	var parent := tree.get_first_node_in_group("entity_layer")
	if parent == null:
		parent = tree.current_scene
	if e.get_parent() != parent:
		if e.get_parent():
			e.get_parent().remove_child(e)
		parent.add_child(e)
	e._activate(at, radius, life, tick, dmg)
	return e


static func hide_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("ember_pool"):
		if not is_instance_valid(n):
			continue
		if n is EmberPool:
			(n as EmberPool)._release()


func _ready() -> void:
	add_to_group("ember_pool")
	z_index = -2
	z_as_relative = false


func _activate(at: Vector2, radius: float, life: float, tick: float, dmg: float) -> void:
	global_position = at
	_radius = maxf(radius, 18.0)
	_life = life
	_tick = maxf(tick, 0.2)
	_dmg = dmg
	_cd = 0.12
	_t = 0.0
	visible = true
	modulate.a = 0.9
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_life -= delta
	_cd -= delta
	queue_redraw()
	if _cd <= 0.0:
		_cd = _tick
		_hurt()
	if _life <= 0.0:
		_release()


func _hurt() -> void:
	var r2 := _radius * _radius
	var tree := get_tree()
	if tree == null:
		return
	for n in tree.get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		if global_position.distance_squared_to(n.global_position) > r2:
			continue
		if n.has_method("take_hit"):
			n.take_hit(_dmg, global_position, false, &"cooked", {})


func _draw() -> void:
	var u := clampf(_life / 3.2, 0.0, 1.0)
	var r := _radius * lerpf(0.82, 1.0, 0.5 + 0.5 * sin(_t * 5.0))
	draw_circle(Vector2.ZERO, r, Color(0.55, 0.08, 0.05, 0.22 + 0.12 * u))
	draw_circle(Vector2.ZERO, r * 0.55, Color(0.95, 0.28, 0.1, 0.18 + 0.1 * u))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(1.0, 0.45, 0.18, 0.35 * u), 2.0, true)


func _release() -> void:
	visible = false
	set_process(false)
	if self in _pool:
		return
	_pool.append(self)
