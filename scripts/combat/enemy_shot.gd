class_name EnemyShot
extends Area2D
## Warm, readable enemy bullet. Slow enough to dodge.

const SCENE_PATH := "res://scenes/entities/enemy_shot.tscn"
const TEX := {
	&"pellet": "res://art/fx/bullet_farmer.png",
	&"tracer": "res://art/fx/bullet_police.png",
	&"hay": "res://art/weapons/enemy/hay_proj.png",
}
const PIVOT := {
	&"pellet": Vector2(-12, 0), ## 56×26 canvas, pellet centre (40,13)
	&"tracer": Vector2(-33, 0), ## 74×18 canvas, tip (70,9)
}

static var _scene: PackedScene
static var _pool: Array[EnemyShot] = []

var _dir: Vector2 = Vector2.RIGHT
var _speed: float = 180.0
var _life: float = 1.4
var _spent: bool = false
var _kind: StringName = &"pellet"


static func spawn(tree: SceneTree, origin: Vector2, dir: Vector2, speed: float, opts: Dictionary = {}) -> EnemyShot:
	if _scene == null:
		_scene = load(SCENE_PATH) as PackedScene
	var b: EnemyShot = null
	while not _pool.is_empty():
		var cand: Variant = _pool.pop_back()
		if cand is EnemyShot and is_instance_valid(cand):
			b = cand as EnemyShot
			break
	if b == null:
		b = _scene.instantiate() as EnemyShot
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.current_scene
	if b.get_parent() != parent:
		if b.get_parent():
			b.get_parent().remove_child(b)
		parent.add_child(b)
	b._activate(origin, dir, speed, opts)
	return b


static func clear_pool() -> void:
	_pool.clear()


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 8
	collision_mask = 1
	if not body_entered.is_connected(_on_body):
		body_entered.connect(_on_body)


func _activate(origin: Vector2, dir: Vector2, speed: float, opts: Dictionary = {}) -> void:
	global_position = origin
	_dir = dir.normalized()
	if _dir == Vector2.ZERO:
		_dir = Vector2.RIGHT
	_speed = speed
	_life = float(opts.get("life", 1.35))
	_kind = opts.get("kind", &"pellet")
	_spent = false
	visible = true
	set_deferred("monitoring", true)
	rotation = _dir.angle()
	scale = Vector2.ONE * float(opts.get("scale", 0.55))
	var spr := get_node_or_null("Sprite") as Sprite2D
	if spr:
		var path: String = TEX.get(_kind, TEX[&"pellet"])
		if not ResourceLoader.exists(path):
			path = "res://art/weapons/enemy/pellet.png" if _kind != &"tracer" else "res://art/weapons/enemy/tracer.png"
		if ResourceLoader.exists(path):
			spr.texture = load(path) as Texture2D
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.modulate = Color.WHITE
		spr.centered = true
		spr.offset = PIVOT.get(_kind, Vector2.ZERO)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	global_position += _dir * _speed * delta
	_life -= delta
	if _life <= 0.0:
		_release()


func _on_body(body: Node) -> void:
	if _spent:
		return
	if body is Pebble9 or body.is_in_group("player"):
		_spent = true
		if body.has_method("take_damage"):
			body.take_damage(1.0, global_position)
		_release()


func _release() -> void:
	set_physics_process(false)
	set_deferred("monitoring", false)
	visible = false
	if not is_instance_valid(self) or self in _pool:
		return
	_pool.append(self)
