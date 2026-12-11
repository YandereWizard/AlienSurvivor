class_name GooBlob
extends Node2D
## Lime goo blob. Lobs with squash/stretch, then splats into a sticky puddle.

const BLOB := "res://art/weapons/goo/blob.png"
const SHADOW := "res://art/vfx/shadow.png"

static var _pool: Array[GooBlob] = []

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _u: float = 0.0
var _air: float = 0.42
var _height: float = 64.0
var _dmg: float = 8.0
var _opts: Dictionary = {}
var _spent: bool = false
var _spr: Sprite2D
var _shadow: Sprite2D
var _wobble: float = 0.0


static func launch(tree: SceneTree, origin: Vector2, dest: Vector2, dmg: float, opts: Dictionary = {}) -> GooBlob:
	var g: GooBlob = null
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			g = raw as GooBlob
			if g:
				break
		g = null
	if g == null:
		g = GooBlob.new()
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.current_scene
	if g.get_parent() != parent:
		if g.get_parent():
			g.get_parent().remove_child(g)
		parent.add_child(g)
	g._activate(origin, dest, dmg, opts)
	return g


static func hide_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("goo_blob"):
		if not is_instance_valid(n):
			continue
		if n is GooBlob:
			(n as GooBlob)._release()


func _ready() -> void:
	add_to_group("goo_blob")
	z_index = 10
	if _shadow == null:
		_shadow = Sprite2D.new()
		_shadow.z_index = -3
		_shadow.z_as_relative = false
		if ResourceLoader.exists(SHADOW):
			_shadow.texture = load(SHADOW) as Texture2D
		_shadow.modulate = Color(0.08, 0.1, 0.16, 0.45)
		_shadow.scale = Vector2(0.38, 0.18)
		add_child(_shadow)
	if _spr == null:
		_spr = Sprite2D.new()
		_spr.centered = true
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(BLOB):
			_spr.texture = load(BLOB) as Texture2D
		add_child(_spr)


func _activate(origin: Vector2, dest: Vector2, dmg: float, opts: Dictionary) -> void:
	_from = origin
	_to = dest
	_u = 0.0
	_air = maxf(float(opts.get("arc", 0.42)), 0.22)
	_height = 58.0 + randf_range(-8.0, 10.0)
	_dmg = dmg
	_opts = opts.duplicate()
	_spent = false
	_wobble = randf() * TAU
	global_position = origin
	visible = true
	modulate = Color.WHITE
	rotation = 0.0
	scale = Vector2.ONE
	set_process(true)


func _process(delta: float) -> void:
	if _spent:
		return
	_u = minf(_u + delta / _air, 1.0)
	_wobble += delta * 14.0
	var ground := _from.lerp(_to, _u)
	var h := sin(_u * PI) * _height
	global_position = ground + Vector2(0, -h)
	var stretch := 1.0 + 0.22 * sin(_wobble)
	var squash := 1.0 / maxf(stretch, 0.55)
	scale = Vector2(stretch, squash)
	rotation = sin(_wobble * 0.7) * 0.35
	if _shadow:
		_shadow.global_position = ground + Vector2(0, 8)
		_shadow.scale = Vector2(0.4, 0.18) * (1.0 - h / 220.0)
		_shadow.modulate.a = clampf(0.48 - h / 280.0, 0.12, 0.48)
	if _u >= 1.0:
		_splat()


func _splat() -> void:
	if _spent:
		return
	_spent = true
	set_process(false)
	visible = false
	var at := _to
	AudioMgr.play(&"grenade_thump", 0.08, -16.0)
	Vfx.sparks(at, 3)
	var splash := float(_opts.get("splash", 18.0))
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		if at.distance_squared_to(n.global_position) > splash * splash:
			continue
		if n.has_method("take_hit"):
			n.take_hit(_dmg, at, false, &"cooked", {})
	GooPuddle.drop(get_tree(), at, _opts)
	if bool(_opts.get("bounce", false)) and not bool(_opts.get("bounced", false)):
		var nxt := _opts.duplicate()
		nxt["bounced"] = true
		var bounce := at + Vector2.from_angle(randf() * TAU) * float(_opts.get("bounce_px", 40.0))
		GooPuddle.drop(get_tree(), bounce, nxt)
	_release()


func _release() -> void:
	visible = false
	set_process(false)
	if self in _pool:
		return
	_pool.append(self)
