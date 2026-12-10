extends Node2D
## Jagged additive bolt. Flickers 2–3 frames then fades. Line2D uses the pack's arc strip.

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _fork_to: Vector2 = Vector2.ZERO
var _has_fork: bool = false
var _life: float = 0.14
var _max_life: float = 0.14
var _flicker_left: float = 0.055
var _core: Line2D
var _glow: Line2D
var _fork: Line2D
var _fork_glow: Line2D
var _rng := RandomNumberGenerator.new()
var _busy: bool = false
var _on_done: Callable
var _arcs: Array = []
var _arc_i: int = 0
var _scroll: float = 0.0
var _width: float = 1.0
var _amp: float = 16.0
var _crackle: bool = false


func _ready() -> void:
	z_index = 14
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = _make_line(34.0, Color(0.45, 0.9, 1.0, 0.55), add)
	_core = _make_line(18.0, Color(1, 1, 1, 1), add)
	_fork_glow = _make_line(22.0, Color(0.4, 0.85, 1.0, 0.4), add)
	_fork = _make_line(12.0, Color(0.9, 1.0, 1.0, 0.95), add)
	_fork.visible = false
	_fork_glow.visible = false
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	set_process(false)


func fire(from: Vector2, to: Vector2, opts: Dictionary = {}) -> void:
	if _core == null:
		_ready()
	_from = to_local(from)
	_to = to_local(to)
	_has_fork = opts.has("fork_to")
	_fork_to = to_local(opts.get("fork_to", Vector2.ZERO)) if _has_fork else Vector2.ZERO
	_max_life = float(opts.get("life", 0.14))
	_life = _max_life
	_flicker_left = 0.055
	_width = float(opts.get("width", 1.0))
	_crackle = bool(opts.get("crackle", false))
	_amp = 16.0 * (1.55 if _crackle else 1.0) * maxf(_width, 1.0)
	_busy = true
	visible = true
	modulate = Color(1, 1, 1, 1)
	_arcs = opts.get("arc_frames", [])
	_arc_i = _rng.randi() % maxi(_arcs.size(), 1)
	_scroll = 0.0
	var tex: Texture2D = opts.get("texture", null)
	if tex == null and not _arcs.is_empty():
		tex = _arcs[0]
	_apply_tex(tex)
	_rebuild()
	set_process(true)


func is_busy() -> bool:
	return _busy


func bind_done(cb: Callable) -> void:
	_on_done = cb


func _process(delta: float) -> void:
	if not _busy:
		return
	_life -= delta
	_scroll += 220.0 * delta
	if _flicker_left > 0.0:
		_flicker_left -= delta
		_rebuild()
		if not _arcs.is_empty() and Engine.get_process_frames() % 2 == 0:
			_arc_i = (_arc_i + 1 + _rng.randi() % 2) % _arcs.size()
			_apply_tex(_arcs[_arc_i])
	var fade_u := clampf(_life / maxf(_max_life, 0.01), 0.0, 1.0)
	modulate.a = fade_u * fade_u
	if _core:
		_core.width = lerpf(8.0, 18.0, fade_u) * _width
		_glow.width = lerpf(14.0, 34.0, fade_u) * _width
		if _crackle and Engine.get_process_frames() % 2 == 0:
			_core.default_color = Color(1, 1, 1, 1) if Engine.get_process_frames() % 4 < 2 else Color(0.7, 0.95, 1.0, 1)
	if _life <= 0.0:
		_busy = false
		visible = false
		set_process(false)
		if _on_done.is_valid():
			_on_done.call(self)


func _apply_tex(tex: Texture2D) -> void:
	for l in [_core, _glow, _fork, _fork_glow]:
		if l == null:
			continue
		l.texture = tex
		l.texture_mode = Line2D.LINE_TEXTURE_TILE if tex else Line2D.LINE_TEXTURE_NONE


func _rebuild() -> void:
	_core.points = _jagged(_from, _to, 8 if not _crackle else 12, _amp)
	_glow.points = _core.points
	if _has_fork:
		var mid := _core.points[_core.points.size() / 2] if _core.points.size() > 2 else (_from + _to) * 0.5
		_fork.points = _jagged(mid, _fork_to, 5, 12.0)
		_fork_glow.points = _fork.points
		_fork.visible = true
		_fork_glow.visible = true
	else:
		_fork.visible = false
		_fork_glow.visible = false


func _jagged(a: Vector2, b: Vector2, segs: int, amp: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var d := b - a
	var n := Vector2(-d.y, d.x)
	if n.length_squared() < 0.001:
		n = Vector2.UP
	else:
		n = n.normalized()
	pts.append(a)
	for i in range(1, segs):
		var u := float(i) / float(segs)
		var wobble := n * _rng.randf_range(-amp, amp) * (1.0 - absf(u - 0.5) * 1.15)
		var along := d.normalized() * _rng.randf_range(-5.0, 5.0)
		pts.append(a + d * u + wobble + along)
	pts.append(b)
	return pts


func _make_line(width: float, col: Color, mat: CanvasItemMaterial) -> Line2D:
	var l := Line2D.new()
	l.width = width
	l.default_color = col
	l.antialiased = true
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.material = mat
	l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(l)
	return l
