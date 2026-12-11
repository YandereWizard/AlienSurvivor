class_name Bolt
extends Area2D

const SCENE_PATH := "res://scenes/entities/bolt.tscn"
const BOLT_TEX := {
	&"zapper": "res://art/vfx/projectiles/projectile_blue.png",
	&"probe": "res://art/weapons/probe/bolt_core.png",
	&"disintegrator": "res://art/weapons/disintegrator/bolt_core.png",
	&"cryo": "res://art/weapons/cryo/bolt_core.png",
}
const GLOW_TEX := {
	&"probe": "res://art/weapons/probe/bolt_glow.png",
	&"disintegrator": "res://art/weapons/disintegrator/bolt_glow.png",
	&"cryo": "res://art/weapons/cryo/bolt_glow.png",
}

static var _scene: PackedScene
static var _pool: Array[Bolt] = []

var _dir: Vector2 = Vector2.RIGHT
var _speed: float = 560.0
var _damage: float = 9.0
var _life: float = 0.6
var _target: Node2D
var _spent: bool = false
var _effect: StringName = &"cooked"
var _slow: float = 0.0
var _chained: bool = false
var _kind: StringName = &"zapper"
var _pierce_left: int = 0
var _splash: float = 0.0
var _status: Dictionary = {}
var _hit: Array[Node] = []
var _home: bool = true
var _visual_only: bool = false
var _tier: float = 1.0
var _splinter: bool = false
var _splinter_pct: float = 0.5
var _glow: Sprite2D
var _tracer: Line2D


static func spawn(tree: SceneTree, origin: Vector2, target: Node2D, damage: float, speed: float, opts: Dictionary = {}) -> Bolt:
	if _scene == null:
		_scene = load(SCENE_PATH) as PackedScene
	var b: Bolt = null
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			b = raw as Bolt
			if b:
				break
		b = null
	if b == null:
		b = _scene.instantiate() as Bolt
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.current_scene
	if b.get_parent() != parent:
		if b.get_parent():
			b.get_parent().remove_child(b)
		parent.add_child(b)
	b._activate(origin, target, damage, speed, opts)
	return b


func _ready() -> void:
	add_to_group("bolt")
	monitoring = true
	monitorable = false
	collision_layer = 8
	collision_mask = 2
	if not area_entered.is_connected(_on_area):
		area_entered.connect(_on_area)
	if not body_entered.is_connected(_on_body):
		body_entered.connect(_on_body)
	if get_node_or_null("Glow") == null:
		_glow = Sprite2D.new()
		_glow.name = "Glow"
		_glow.centered = true
		_glow.z_index = -1
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = add
		add_child(_glow)
	else:
		_glow = get_node("Glow") as Sprite2D


func _activate(origin: Vector2, target: Node2D, damage: float, speed: float, opts: Dictionary = {}) -> void:
	global_position = origin
	_damage = damage
	_speed = speed
	_life = float(opts.get("life", 0.55))
	_spent = false
	_target = Foes.as_live(target)
	_kind = opts.get("kind", &"zapper")
	_effect = opts.get("effect", WeaponCatalog.effect_of(_kind))
	_slow = float(opts.get("slow", 0.0))
	_chained = bool(opts.get("chained", false))
	_pierce_left = int(opts.get("pierce", 0))
	_splash = float(opts.get("splash", 0.0))
	_status = opts.get("status", {})
	_hit.clear()
	_home = bool(opts.get("home", true))
	_visual_only = bool(opts.get("visual_only", false))
	_tier = float(opts.get("tier", 1.0))
	_splinter = bool(opts.get("splinter", false))
	_splinter_pct = float(opts.get("splinter_pct", 0.5))
	visible = true
	set_deferred("monitoring", true)
	modulate = Color.WHITE
	if _kind == &"cryo":
		modulate = Color("8CE8FF")
	elif _kind == &"probe":
		modulate = Color("C8A0FF")
	scale = Vector2.ONE * float(opts.get("scale", 1.0))
	var spr := get_node_or_null("Sprite") as Sprite2D
	if spr:
		var tex_path: String = BOLT_TEX.get(_kind, BOLT_TEX[&"zapper"])
		if ResourceLoader.exists(tex_path):
			spr.texture = load(tex_path) as Texture2D
		# Zapper keeps its existing linear projectile; others are crisp pixel cores.
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if _kind == &"zapper" else CanvasItem.TEXTURE_FILTER_NEAREST
	if _glow:
		var gpath: String = GLOW_TEX.get(_kind, "")
		if gpath != "" and ResourceLoader.exists(gpath) and _kind != &"zapper":
			_glow.texture = load(gpath) as Texture2D
			_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_glow.visible = true
			_glow.modulate = Color(1, 1, 1, 0.85)
		else:
			_glow.visible = false
	set_physics_process(true)
	if opts.has("dir"):
		_dir = (opts["dir"] as Vector2)
		if _dir.length_squared() > 0.0001:
			_dir = _dir.normalized()
	elif is_instance_valid(target):
		_dir = (target.global_position - origin).normalized()
	if _dir == Vector2.ZERO:
		_dir = Vector2.RIGHT
	rotation = _dir.angle()
	_style_projectile()


func _style_projectile() -> void:
	# Zapper bolt/chain look stays as-is. Probe/Disintegrator/Cryo get a soft core,
	# crisp edge, and a short additive tracer that dies with the pooled bolt.
	var spr := get_node_or_null("Sprite") as Sprite2D
	if _kind == &"zapper":
		if _tracer:
			_tracer.visible = false
		return
	if spr:
		spr.centered = true
	if _glow:
		match String(_kind):
			"disintegrator":
				_glow.modulate = Color(0.55, 0.95, 0.82, 0.58)
				_glow.scale = Vector2(1.55, 1.2)
			"cryo":
				_glow.modulate = Color(0.75, 0.96, 1.0, 0.62)
				_glow.scale = Vector2(1.5, 1.18)
			"probe":
				_glow.modulate = Color(0.78, 0.86, 1.0, 0.55)
				_glow.scale = Vector2(1.35, 1.12)
			_:
				_glow.scale = Vector2.ONE
	_ensure_tracer()
	if _tracer:
		_tracer.visible = true
		match String(_kind):
			"disintegrator":
				_tracer.default_color = Color(0.42, 0.92, 0.78, 0.7)
			"cryo":
				_tracer.default_color = Color(0.72, 0.95, 1.0, 0.75)
			_:
				_tracer.default_color = Color(0.7, 0.82, 1.0, 0.65)


func _ensure_tracer() -> void:
	if _tracer != null:
		return
	_tracer = Line2D.new()
	_tracer.name = "Tracer"
	_tracer.width = 2.4
	_tracer.antialiased = true
	_tracer.z_index = -2
	_tracer.points = PackedVector2Array([Vector2(-16, 0), Vector2(2, 0)])
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_tracer.material = add
	add_child(_tracer)


func _physics_process(delta: float) -> void:
	if _home and is_instance_valid(_target):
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
	if _spent or not is_instance_valid(node):
		return
	if not node.is_in_group("enemies"):
		return
	if node in _hit:
		return
	if node.has_method("is_targetable") and not node.is_targetable():
		return
	if _visual_only:
		_hit.append(node)
		_home = false
		if _pierce_left > 0:
			_pierce_left -= 1
			return
		_spent = true
		_release()
		return
	_hit.append(node)
	_home = false
	var st: Dictionary = _status.duplicate()
	if _slow > 0.0:
		st["slow"] = _slow
	Foes.seed_status(node, st)
	var was_hp := _hp_of(node)
	if node.has_method("take_hit"):
		node.take_hit(_damage, global_position, _chained, _effect, st)
	if _splinter and not _chained and was_hp > 0.0 and _hp_of(node) <= 0.01 and not Foes.is_boss(node):
		_spawn_splinters()
	_splash_near(node)
	if _kind == &"zapper":
		Vfx.sparks(global_position, 4)
	else:
		Vfx.weapon_impact(_kind, global_position, _tier)
	if _kind == &"zapper" or _kind == &"disintegrator":
		var farm := Game.live_farm()
		if farm and farm.player_in_corn(global_position):
			Vfx.kernels(global_position, 4)
	if _pierce_left > 0:
		_pierce_left -= 1
		return
	_spent = true
	_release()


func _hp_of(n: Node) -> float:
	if n == null or not is_instance_valid(n):
		return 0.0
	var hpv: Variant = n.get("hp")
	if typeof(hpv) == TYPE_FLOAT or typeof(hpv) == TYPE_INT:
		return float(hpv)
	return 0.0


func _spawn_splinters() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var pct := _splinter_pct if _splinter_pct > 0.0 else 0.5
	for i in 2:
		var ang := randf() * TAU
		Bolt.spawn(tree, global_position, null, _damage * pct, _speed * 0.85, {
			"kind": _kind,
			"effect": _effect,
			"pierce": 0,
			"life": 0.32,
			"scale": 0.55,
			"home": false,
			"splinter": false,
			"dir": Vector2.from_angle(ang),
			"status": {},
		})


func _splash_near(primary: Node) -> void:
	if _splash <= 1.0:
		return
	var r2 := _splash * _splash
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or n == primary or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		if global_position.distance_squared_to(n.global_position) > r2:
			continue
		if n.has_method("take_hit"):
			n.take_hit(_damage * 0.55, global_position, true, _effect, _status)


func _release() -> void:
	set_physics_process(false)
	set_deferred("monitoring", false)
	visible = false
	if _tracer:
		_tracer.visible = false
	_target = null
	_hit.clear()
	if self in _pool:
		return
	_pool.append(self)


static func clear_pool() -> void:
	_pool.clear()


static func hide_live() -> void:
	for b in _pool:
		if is_instance_valid(b) and b.visible:
			b._release()
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var layer := tree.get_first_node_in_group("projectile_layer")
	if layer == null:
		return
	for c in layer.get_children():
		if not is_instance_valid(c):
			continue
		if c is Bolt and (c as Bolt).visible:
			(c as Bolt)._release()
