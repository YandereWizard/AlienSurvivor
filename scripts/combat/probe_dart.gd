class_name ProbeDart
extends Node2D
## Telegraph, then a finned dart drops onto the mark with a cyan ring.

const DART := "res://art/weapons/probe_rain/dart.png"
const RET := "res://art/weapons/probe_rain/reticle.png"

static var _pool: Array[ProbeDart] = []

var _mark: Vector2 = Vector2.ZERO
var _warn: float = 0.35
var _fall: float = 0.0
var _dmg: float = 11.0
var _splash: float = 28.0
var _crit: float = 0.0
var _uplink: bool = false
var _opts: Dictionary = {}
var _stage: int = 0
var _ret: Sprite2D
var _dart: Sprite2D
var _height: float = 90.0


static func drop(tree: SceneTree, mark: Vector2, dmg: float, opts: Dictionary = {}) -> ProbeDart:
	var d: ProbeDart = null
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			d = raw as ProbeDart
			if d:
				break
		d = null
	if d == null:
		d = ProbeDart.new()
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.current_scene
	if d.get_parent() != parent:
		if d.get_parent():
			d.get_parent().remove_child(d)
		parent.add_child(d)
	d._activate(mark, dmg, opts)
	return d


static func hide_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("probe_dart"):
		if not is_instance_valid(n):
			continue
		if n is ProbeDart:
			(n as ProbeDart)._release()


func _ready() -> void:
	add_to_group("probe_dart")
	z_index = 12
	if _ret == null:
		_ret = Sprite2D.new()
		_ret.centered = true
		_ret.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(RET):
			_ret.texture = load(RET) as Texture2D
		_ret.z_index = -1
		add_child(_ret)
	if _dart == null:
		_dart = Sprite2D.new()
		_dart.centered = true
		_dart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(DART):
			_dart.texture = load(DART) as Texture2D
		add_child(_dart)


func _activate(mark: Vector2, dmg: float, opts: Dictionary) -> void:
	_mark = mark
	_warn = maxf(float(opts.get("warn", 0.35)), 0.12)
	_fall = 0.0
	_dmg = dmg
	_splash = maxf(float(opts.get("splash", 28.0)), 12.0)
	_crit = float(opts.get("crit", 0.0))
	_uplink = bool(opts.get("uplink", false))
	_opts = opts.duplicate()
	_stage = 0
	_height = 96.0
	global_position = mark
	_ret.visible = true
	_ret.modulate = Color(0.45, 0.95, 1.0, 0.85)
	_ret.scale = Vector2(1.15, 1.15)
	_dart.visible = false
	_dart.position = Vector2(0, -_height)
	visible = true
	set_process(true)


func _process(delta: float) -> void:
	if _stage == 0:
		_warn -= delta
		var pulse := 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.02)
		_ret.modulate.a = pulse
		_ret.scale = Vector2.ONE * lerpf(1.2, 0.92, 1.0 - clampf(_warn / 0.35, 0.0, 1.0))
		if _warn <= 0.0:
			_stage = 1
			_dart.visible = true
			AudioMgr.play(&"probe_shot", 0.08, -12.0)
		return
	_fall += delta
	var u := clampf(_fall / 0.16, 0.0, 1.0)
	_dart.position.y = lerpf(-_height, 0.0, u * u)
	_dart.rotation = 0.08 * sin(_fall * 40.0)
	if u >= 1.0:
		_impact()


func _impact() -> void:
	set_process(false)
	_dart.visible = false
	_ret.visible = false
	if Vfx.has_method("weapon_impact"):
		Vfx.weapon_impact(&"probe", _mark)
	else:
		Vfx.sparks(_mark, 5)
	_ring()
	var crit := randf() < _crit
	var dmg := _dmg * (1.85 if crit else 1.0)
	var r2 := _splash * _splash
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		if _mark.distance_squared_to(n.global_position) > r2:
			continue
		if n.has_method("take_hit"):
			n.take_hit(dmg, _mark, false, &"electric", WeaponCatalog.class_status(&"probe_rain"))
	if bool(_opts.get("ring", false)):
		Foes.splash(_mark, float(_opts.get("ring_px", 90.0)), _dmg * float(_opts.get("ring_pct", 0.4)), _mark, &"electric")
	if bool(_opts.get("after", false)):
		EmberPool.drop(get_tree(), _mark, _splash, float(_opts.get("after_t", 1.5)), 0.5, float(_opts.get("after_dps", 12.0)))
	if _uplink and randf() < 0.28:
		XpGem.spawn(get_tree(), _mark + Vector2(randf_range(-8, 8), randf_range(-4, 4)), 4.0)
	_release()


func _ring() -> void:
	var fx := _Ring.new()
	fx.radius = _splash
	var parent := get_parent()
	if parent:
		parent.add_child(fx)
		fx.global_position = _mark


func _release() -> void:
	visible = false
	set_process(false)
	if self in _pool:
		return
	_pool.append(self)


class _Ring extends Node2D:
	var radius: float = 28.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 6
		z_as_relative = false

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > 0.28:
			queue_free()

	func _draw() -> void:
		var u := clampf(_t / 0.28, 0.0, 1.0)
		var r := radius * lerpf(0.35, 1.15, u)
		var a := 0.7 * (1.0 - u)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(0.45, 0.95, 1.0, a), 2.2, true)
		draw_arc(Vector2.ZERO, r * 0.55, 0.0, TAU, 20, Color(0.8, 1.0, 1.0, a * 0.5), 1.4, true)
