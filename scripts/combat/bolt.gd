class_name Bolt
extends Area2D

const SCENE_PATH := "res://scenes/entities/bolt.tscn"
static var _scene: PackedScene
static var _pool: Array[Bolt] = []

var _dir: Vector2 = Vector2.RIGHT
var _speed: float = 560.0
var _damage: float = 9.0
var _life: float = 0.6
var _target: Node2D
var _spent: bool = false


static func spawn(tree: SceneTree, origin: Vector2, target: Node2D, damage: float, speed: float) -> Bolt:
	if _scene == null:
		_scene = load(SCENE_PATH) as PackedScene
	var b: Bolt
	if _pool.is_empty():
		b = _scene.instantiate() as Bolt
	else:
		b = _pool.pop_back()
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.current_scene
	if b.get_parent() != parent:
		if b.get_parent():
			b.get_parent().remove_child(b)
		parent.add_child(b)
	b._activate(origin, target, damage, speed)
	return b


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 8
	collision_mask = 2
	area_entered.connect(_on_area)
	body_entered.connect(_on_body)


func _activate(origin: Vector2, target: Node2D, damage: float, speed: float) -> void:
	global_position = origin
	_damage = damage
	_speed = speed
	_life = 0.55
	_spent = false
	_target = target
	visible = true
	monitoring = true
	set_physics_process(true)
	if target and is_instance_valid(target):
		_dir = (target.global_position - origin).normalized()
	rotation = _dir.angle()


func _physics_process(delta: float) -> void:
	if _target and is_instance_valid(_target):
		var desired := (_target.global_position - global_position).normalized()
		_dir = _dir.lerp(desired, 0.35).normalized()
		rotation = _dir.angle()
	global_position += _dir * _speed * delta
	_life -= delta
	if _life <= 0.0:
		_release()


func _on_area(area: Area2D) -> void:
	_try_hit(area.get_parent())


func _on_body(body: Node) -> void:
	_try_hit(body)


func _try_hit(node: Node) -> void:
	if _spent or node == null:
		return
	if not node.is_in_group("enemies"):
		return
	if node.has_method("is_targetable") and not node.is_targetable():
		return
	_spent = true
	if node.has_method("take_hit"):
		node.take_hit(_damage, global_position, false)
	Vfx.sparks(global_position, 4)
	_release()


func _release() -> void:
	set_physics_process(false)
	monitoring = false
	visible = false
	_target = null
	if self in _pool:
		return
	_pool.append(self)


static func clear_pool() -> void:
	_pool.clear()
