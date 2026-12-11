class_name GooPuddle
extends Node2D
## Sticky lime (or acid) puddle. Slows and ticks light damage.

const TEX := "res://art/weapons/goo/puddle.png"
const TEX_ACID := "res://art/weapons/goo/puddle_acid.png"
## Half-width of the opaque blob in puddle.png (see tools/gen_goo.py).
const TEX_R := 42.0
const SPREAD := 0.16
const SHRINK := 0.32

static var _pool: Array[GooPuddle] = []

var _life: float = 2.2
var _max_life: float = 2.2
var _tick: float = 0.4
var _cd: float = 0.0
var _dps: float = 3.5
var _radius: float = 34.0
var _remain: float = 0.7
var _stuck: float = 0.0
var _acid: bool = false
var _vuln: float = 1.0
var _t: float = 0.0
var _grow: float = 0.22
var _spr: Sprite2D
var _magnet: bool = false
var _opts: Dictionary = {}


static func drop(tree: SceneTree, at: Vector2, opts: Dictionary) -> GooPuddle:
	var p: GooPuddle = null
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			p = raw as GooPuddle
			if p:
				break
		p = null
	if p == null:
		p = GooPuddle.new()
	var parent := tree.get_first_node_in_group("entity_layer")
	if parent == null:
		parent = tree.current_scene
	if p.get_parent() != parent:
		if p.get_parent():
			p.get_parent().remove_child(p)
		parent.add_child(p)
	p._activate(at, opts)
	return p


static func hide_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("goo_puddle"):
		if not is_instance_valid(n):
			continue
		if n is GooPuddle:
			(n as GooPuddle)._release()


func _ready() -> void:
	add_to_group("goo_puddle")
	z_index = -2
	z_as_relative = false
	if _spr == null:
		_spr = Sprite2D.new()
		_spr.centered = true
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_spr)


func _activate(at: Vector2, opts: Dictionary) -> void:
	global_position = at
	_radius = maxf(float(opts.get("puddle_radius", 34.0)), 16.0)
	_life = maxf(float(opts.get("puddle_time", 2.2)), 0.6)
	_max_life = _life
	_tick = maxf(float(opts.get("pool_tick", 0.4)), 0.2)
	_dps = float(opts.get("pool_dps", 3.5))
	_remain = clampf(float(opts.get("slow_remain", 0.7)), 0.35, 0.95)
	_stuck = float(opts.get("stuck_bonus", 0.0))
	_acid = bool(opts.get("acid", false))
	_opts = opts.duplicate()
	_magnet = bool(opts.get("magnet", false))
	_vuln = 1.28 if _acid else 1.0
	_cd = 0.08
	_t = 0.0
	_grow = 0.22
	var path := TEX_ACID if _acid else TEX
	if ResourceLoader.exists(path):
		_spr.texture = load(path) as Texture2D
	_spr.modulate = Color(1, 1, 1, 0.94)
	_fit_sprite()
	visible = true
	set_process(true)
	queue_redraw()
	if bool(opts.get("merge", false)):
		_try_merge(float(opts.get("merge_max", 150.0)))
	if bool(opts.get("lagoon", false)) and _radius >= float(opts.get("lagoon_r", 100.0)):
		_dps *= float(opts.get("lagoon_mult", 3.0))
		_life = maxf(_life, float(opts.get("lagoon_t", 10.0)))
		_max_life = maxf(_max_life, _life)


func visual_radius() -> float:
	var shrink := 1.0
	if _life < SHRINK:
		shrink = clampf(_life / SHRINK, 0.12, 1.0)
	return _radius * _grow * shrink


func _fit_sprite() -> void:
	var r := visual_radius()
	_spr.scale = Vector2.ONE * (r / TEX_R)
	var pulse := 1.0 + 0.03 * sin(_t * 4.4)
	_spr.scale *= pulse
	var fade := 0.94
	if _life < SHRINK:
		fade = clampf(_life / SHRINK, 0.0, 0.94)
	_spr.modulate.a = fade


func _process(delta: float) -> void:
	_t += delta
	_life -= delta
	_cd -= delta
	_grow = minf(_grow + delta / SPREAD, 1.0)
	_fit_sprite()
	queue_redraw()
	if _cd <= 0.0:
		_cd = _tick
		_hurt()
	if _life <= 0.0:
		_release()


func _draw() -> void:
	if not visible:
		return
	var r := visual_radius()
	var fade := _spr.modulate.a if _spr else 0.8
	# Glisten bubbles that sit on the puddle while it's active.
	for i in 5:
		var a := _t * (1.6 + float(i) * 0.17) + float(i) * 1.3
		var rad := r * (0.18 + 0.22 * float(i % 3) / 2.0)
		var p := Vector2(cos(a), sin(a * 0.72) * 0.55) * rad
		var br := 1.6 + 1.1 * (0.5 + 0.5 * sin(_t * 5.0 + float(i)))
		var col := Color(0.78, 1.0, 0.55, 0.28 * fade) if not _acid else Color(0.95, 1.0, 0.45, 0.28 * fade)
		draw_circle(p, br, col)
		draw_circle(p + Vector2(-br * 0.3, -br * 0.35), br * 0.35, Color(1, 1, 1, 0.22 * fade))


func _hurt() -> void:
	var r := visual_radius()
	var r2 := r * r
	var tree := get_tree()
	if tree == null:
		return
	for n in tree.get_nodes_in_group("enemies"):
		var foe := Foes.as_live(n)
		if foe == null:
			continue
		if foe.has_method("is_targetable") and not foe.is_targetable():
			continue
		if global_position.distance_squared_to(foe.global_position) > r2:
			continue
		if foe.has_method("apply_slow"):
			foe.apply_slow(_remain, 0.45, _vuln)
		if _magnet:
			foe.global_position = foe.global_position.move_toward(global_position, float(_opts.get("magnet_px", 40.0)) * 0.4)
		var dmg := _dps
		var stuck: float = 1.0
		var raw: Variant = foe.get("_slow_remain")
		if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
			stuck = float(raw)
		if _stuck > 0.0 and stuck <= 0.45:
			dmg *= 1.0 + _stuck
		if foe.has_method("take_hit") and dmg > 0.0:
			foe.take_hit(dmg, global_position, false, &"cooked", {})


func _try_merge(cap: float) -> void:
	for n in get_tree().get_nodes_in_group("goo_puddle"):
		if n == self or n == null or not is_instance_valid(n) or not n.visible:
			continue
		if not (n is GooPuddle):
			continue
		var o := n as GooPuddle
		if global_position.distance_to(o.global_position) > visual_radius() + o.visual_radius():
			continue
		var a1 := PI * _radius * _radius
		var a2 := PI * o._radius * o._radius
		_radius = minf(sqrt((a1 + a2) / PI), cap)
		_life = maxf(_life, o._life)
		_max_life = maxf(_max_life, _life)
		o._release()
		_fit_sprite()
		break


func _release() -> void:
	visible = false
	set_process(false)
	if self in _pool:
		return
	_pool.append(self)
