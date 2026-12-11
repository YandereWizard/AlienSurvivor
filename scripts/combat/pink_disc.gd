class_name PinkDisc
extends Area2D
## Glossy pink frisbee. Short throw eases into a frozen Archimedean spiral.

static var _pool: Array[PinkDisc] = []
static var _frames: Array[Texture2D] = []
static var _glow_tex: Texture2D
static var _spec_tex: Texture2D
static var _spark_tex: Texture2D
static var _pod_tex: Texture2D
static var _add_mat: CanvasItemMaterial

const ASPECT := 1.0
const ORBIT_RX := 180.0
const ORBIT_RATIO := 1.0
const FACE_SPIN := 22.0
const TRAIL_N := 40
const HIT_R := 18.0
const R0 := 44.0
const SIZE := 40


var _life: float = 2.8
var _ang: float = 0.0
var _spin: float = 4.0
var _radius: float = R0
var _goal_r: float = 180.0
var _dmg: float = 7.0
var _pierce: int = 2
var _spent: bool = true
var _hit_at: Dictionary = {}
var _t: float = 0.0
var _face_spin: float = 0.0
var _body: Sprite2D
var _glow: Sprite2D
var _spec: Sprite2D
var _trail: Line2D
var _smear: Line2D
var _opts: Dictionary = {}
var _spin_bonus: float = 0.0
var _last_hit: float = 0.0
var _dir: Vector2 = Vector2.RIGHT
var _phase: int = 0
var _hit_cd: float = 0.14
var _speed: float = 240.0
var _turns: float = 0.0
var _path: PackedVector2Array = PackedVector2Array()
var _hits: int = 0
var _hit_r: float = HIT_R
var _center: Vector2 = Vector2.ZERO
var _origin: Vector2 = Vector2.ZERO
var _r0: float = R0
var _b: float = 10.0
var _omega: float = 4.0
var _theta_join: float = 0.0
var _r_join: float = R0
var _t_in: float = 0.22
var _p0: Vector2 = Vector2.ZERO
var _p1: Vector2 = Vector2.ZERO
var _p2: Vector2 = Vector2.ZERO
var _p3: Vector2 = Vector2.ZERO
var _fading: bool = false
var _fade_gen: int = 0
var _body_scale: float = 1.0
var _world_orbit: bool = false
var _loop_center: Vector2 = Vector2.ZERO
var _loop_ang: float = 0.0
var _straight_len: float = 56.0


static func launch(tree: SceneTree, origin: Vector2, ang: float, dmg: float, opts: Dictionary = {}) -> PinkDisc:
	var d: PinkDisc = null
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			d = raw as PinkDisc
			if d != null:
				break
		d = null
	if d == null:
		d = PinkDisc.new()
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null or not is_instance_valid(parent):
		parent = tree.current_scene
	if parent == null or not is_instance_valid(parent):
		return d
	var old_p := d.get_parent()
	if old_p != parent:
		if is_instance_valid(old_p):
			old_p.remove_child(d)
		parent.add_child(d)
	d._activate(origin, ang, dmg, opts)
	return d


static func hide_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("pink_disc"):
		if not is_instance_valid(n):
			continue
		if n is PinkDisc:
			(n as PinkDisc)._release()


static func pod_texture() -> Texture2D:
	_ensure_art()
	return _pod_tex


static func spark_texture() -> Texture2D:
	_ensure_art()
	return _spark_tex


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 8
	collision_mask = 2
	add_to_group("pink_disc")
	_ensure_art()
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if _glow == null:
		_glow = Sprite2D.new()
		_glow.material = _add_mat
		_glow.z_index = 5
		_glow.centered = true
		_glow.texture = _glow_tex
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_glow)
	if _body == null:
		_body = Sprite2D.new()
		_body.z_index = 7
		_body.centered = true
		_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_body.texture = _frames[0]
		add_child(_body)
	if _spec == null:
		_spec = Sprite2D.new()
		_spec.material = _add_mat
		_spec.z_index = 8
		_spec.centered = true
		_spec.texture = _spec_tex
		_spec.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_spec.position = Vector2(-4, -5)
		add_child(_spec)
	if _smear == null:
		_smear = Line2D.new()
		_smear.width = 14.0
		_smear.antialiased = true
		_smear.z_index = 4
		_smear.joint_mode = Line2D.LINE_JOINT_ROUND
		_smear.begin_cap_mode = Line2D.LINE_CAP_ROUND
		_smear.end_cap_mode = Line2D.LINE_CAP_ROUND
		_smear.gradient = _ribbon_grad()
		_smear.width_curve = _taper(0.0, 0.55)
		_smear.material = _add_mat
		add_child(_smear)
	if _trail == null:
		_trail = Line2D.new()
		_trail.width = 8.0
		_trail.antialiased = true
		_trail.z_index = 5
		_trail.joint_mode = Line2D.LINE_JOINT_ROUND
		_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
		_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
		_trail.gradient = _ribbon_grad()
		_trail.width_curve = _taper(0.0, 1.0)
		add_child(_trail)
	if not body_entered.is_connected(_on_body):
		body_entered.connect(_on_body)
	if get_node_or_null("Hit") == null:
		var sh := CollisionShape2D.new()
		sh.name = "Hit"
		var circ := CircleShape2D.new()
		circ.radius = HIT_R
		sh.shape = circ
		add_child(sh)


func _activate(origin: Vector2, ang: float, dmg: float, opts: Dictionary) -> void:
	_ang = ang
	_dir = Vector2.from_angle(ang)
	if _dir.length_squared() < 0.01:
		_dir = Vector2.RIGHT
	_omega = maxf(float(opts.get("spin", 4.0)), 1.6)
	_spin = _omega
	_goal_r = maxf(float(opts.get("radius", ORBIT_RX)), 90.0)
	_life = float(opts.get("life", 2.8))
	_dmg = dmg
	_pierce = int(opts.get("pierce", 8))
	_opts = opts.duplicate()
	_spin_bonus = 0.0
	_last_hit = 0.0
	_spent = false
	_fading = false
	_fade_gen += 1
	_hit_at.clear()
	_hits = 0
	_t = 0.0
	_face_spin = randf() * TAU
	_phase = 0
	_turns = 0.0
	_path = PackedVector2Array()
	_world_orbit = bool(opts.get("world_orbit", false))
	_speed = maxf(float(opts.get("speed", 240.0)), 80.0)
	_hit_cd = maxf(float(opts.get("hit_cd", 0.14)), 0.08)
	_hit_r = HIT_R * maxf(float(opts.get("bolt_scale", 1.0)), 0.7)
	_body_scale = maxf(float(opts.get("bolt_scale", 1.0)), 0.5)
	_r0 = R0
	var loops := maxf(float(opts.get("loops", 2.2)), 1.2)
	_b = maxf((_goal_r - _r0) / (loops * TAU), 4.0)
	if opts.has("r_per_turn"):
		_b = maxf(float(opts.get("r_per_turn", 36.0)) / TAU, 4.0)
	var raw_straight := float(opts.get("straight", 56.0))
	if _world_orbit:
		_straight_len = maxf(raw_straight, 0.0)
	else:
		_straight_len = clampf(raw_straight, 36.0, 80.0)
	_origin = origin
	_setup_path(opts)
	rotation = 0.0
	global_position = _eval(0.0)
	visible = true
	modulate = Color(1, 1, 1, 1)
	scale = Vector2.ONE
	if _body:
		_body.scale = Vector2(_body_scale, _body_scale)
		_body.rotation = _face_spin
		_body.modulate = Color(1, 1, 1, 1)
	if _glow:
		_glow.scale = Vector2(_body_scale * 1.05, _body_scale * 1.05)
		_glow.modulate = Color(1.0, 0.65, 0.88, 0.38)
	if _spec:
		_spec.scale = Vector2(_body_scale, _body_scale)
		_spec.modulate = Color(1, 1, 1, 0.85)
	var hit := get_node_or_null("Hit") as CollisionShape2D
	if hit and hit.shape is CircleShape2D:
		(hit.shape as CircleShape2D).radius = _hit_r
	if _trail:
		_trail.clear_points()
	if _smear:
		_smear.clear_points()
	set_deferred("monitoring", true)
	set_physics_process(true)
	set_process(true)


func _setup_path(opts: Dictionary) -> void:
	var n := maxi(int(opts.get("count", 1)), 1)
	var idx := clampi(int(opts.get("index", 0)), 0, n - 1)
	var perp := Vector2(-_dir.y, _dir.x)
	if _world_orbit and _straight_len <= 4.0:
		_center = _origin
		_loop_center = _center
		_t_in = 0.0
		_theta_join = _ang
		_r_join = _goal_r
		_r0 = _goal_r
		_radius = _goal_r
		_p0 = _origin
		_p1 = _origin
		_p2 = _origin
		_p3 = _origin + Vector2.from_angle(_theta_join) * _r_join
		_phase = 1
		return
	_center = _origin + _dir * _straight_len + perp * _r0
	_loop_center = _center
	var theta0 := (-perp).angle()
	var mid := (float(n) - 1.0) * 0.5
	var total := 0.0 if n <= 1 else minf(1.2 * float(n - 1), 2.6)
	_theta_join = theta0
	if n > 1:
		_theta_join = theta0 + (float(idx) - mid) * (total / float(n - 1))
	_p3 = _center + Vector2.from_angle(_theta_join) * _r0
	_r_join = _r0
	var tang := Vector2.from_angle(_theta_join + PI * 0.5)
	_t_in = _straight_len / _speed
	var handle := _omega * _r0 * _t_in / 3.0
	_p0 = _origin
	_p1 = _origin + _dir * (_straight_len / 3.0)
	_p2 = _p3 - tang * handle
	_radius = _r0


func _eval(t: float) -> Vector2:
	if t <= _t_in and _t_in > 0.001:
		var u := clampf(t / _t_in, 0.0, 1.0)
		return _bezier(u)
	var ts := maxf(t - _t_in, 0.0)
	var cap := _cap_r(t)
	var theta := _theta_join + _omega * ts
	var r := minf(_r_join + _b * _omega * ts, cap)
	return _center + Vector2.from_angle(theta) * r


func _cap_r(t: float) -> float:
	if bool(_opts.get("breathe", false)):
		var period := maxf(float(_opts.get("breathe_t", 3.0)), 0.4)
		var u := 0.5 + 0.5 * sin(t * TAU / period)
		return lerpf(float(_opts.get("breathe_lo", 140.0)), float(_opts.get("breathe_hi", 270.0)), u)
	return _goal_r


func _bezier(u: float) -> Vector2:
	var o := 1.0 - u
	return _p0 * (o * o * o) + _p1 * (3.0 * o * o * u) + _p2 * (3.0 * o * u * u) + _p3 * (u * u * u)


func _process(delta: float) -> void:
	if _spent:
		return
	_t += delta
	_life -= delta
	_face_spin += FACE_SPIN * delta
	if bool(_opts.get("spin_up", false)) and _t - _last_hit > float(_opts.get("spin_reset", 1.5)):
		_spin_bonus = 0.0
	_nudge_center(delta)
	var pos := _eval(_t)
	global_position = pos
	rotation = 0.0
	if _t >= _t_in:
		_phase = 1
		var ts := _t - _t_in
		_turns = _omega * ts / TAU
		_radius = minf(_r_join + _b * _omega * ts, _cap_r(_t))
		_loop_ang = _theta_join + _omega * ts
	else:
		_phase = 0
		_radius = pos.distance_to(_center)
	if _body:
		_body.rotation = _face_spin
		var fi := int(floor(_face_spin / TAU * float(_frames.size()))) % _frames.size()
		if fi < 0:
			fi += _frames.size()
		_body.texture = _frames[fi]
	if _glow:
		_glow.modulate.a = 0.42 + 0.14 * (0.5 + 0.5 * sin(_t * 6.0))
	_stamp_trail(pos)
	_draw_ribbon()
	if _life <= 0.18 and not _fading:
		_begin_fade()
	elif _life <= 0.0 and not _fading:
		_begin_fade()


func _physics_process(_delta: float) -> void:
	if _spent or _fading:
		return
	_strike()


func _nudge_center(delta: float) -> void:
	if _world_orbit:
		return
	if bool(_opts.get("drift", false)):
		var body := Game.live_body()
		var vel := body.velocity if body else Vector2.ZERO
		if vel.length_squared() > 16.0:
			_center += vel.normalized() * float(_opts.get("drift_px", 60.0)) * delta * 0.35
			_loop_center = _center
	if bool(_opts.get("roam", false)):
		var dens := Foes.densest_point(_center, float(_opts.get("roam_px", 350.0)))
		if dens.x < 900000.0:
			_center = _center.lerp(dens, clampf(0.18 * delta, 0.0, 0.08))
			_loop_center = _center


func _stamp_trail(pos: Vector2) -> void:
	if _path.is_empty():
		_path.append(pos)
		return
	var last := _path[_path.size() - 1]
	var gap := pos.distance_to(last)
	if gap > 8.0:
		var steps := clampi(int(gap / 4.0), 1, 8)
		for k in range(1, steps):
			_path.append(last.lerp(pos, float(k) / float(steps)))
	if gap >= 1.2:
		_path.append(pos)
	while _path.size() > TRAIL_N:
		_path.remove_at(0)


func _draw_ribbon() -> void:
	if _trail == null:
		return
	_trail.clear_points()
	if _smear:
		_smear.clear_points()
	var n := _path.size()
	var start := maxi(n - TRAIL_N, 0)
	for i in range(start, n):
		var p := _path[i] - global_position
		_trail.add_point(p)
		if _smear:
			_smear.add_point(p)


func _begin_fade() -> void:
	if _fading:
		return
	_fading = true
	_fade_gen += 1
	var gen := _fade_gen
	set_deferred("monitoring", false)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.22)
	if _body:
		tw.tween_property(_body, "scale", Vector2(_body_scale * 0.42, _body_scale * 0.42), 0.22)
	if _glow:
		tw.tween_property(_glow, "modulate:a", 0.0, 0.22)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		if gen == _fade_gen:
			_release()
	)


func _strike() -> void:
	if _spent or _fading:
		return
	var reach := _hit_r + 12.0
	var r2 := reach * reach
	for n in Foes.living():
		if global_position.distance_squared_to(n.global_position) > r2:
			continue
		_hit_body(n)
	if monitoring:
		for b in get_overlapping_bodies():
			_hit_body(b)


func _on_body(body: Node) -> void:
	_hit_body(body)


func _hit_body(body: Node) -> void:
	if _spent or _fading or not is_instance_valid(body):
		return
	if not body.is_in_group("enemies"):
		return
	if body.has_method("is_targetable") and not body.is_targetable():
		return
	var hid := body.get_instance_id()
	var last := float(_hit_at.get(hid, -999.0))
	if _t - last < _hit_cd:
		return
	_hit_at[hid] = _t
	_last_hit = _t
	_hits += 1
	var dmg := _dmg
	if bool(_opts.get("spin_up", false)):
		_spin_bonus = minf(_spin_bonus + float(_opts.get("spin_pct", 0.08)), float(_opts.get("spin_cap", 0.40)))
		dmg *= 1.0 + _spin_bonus
	if bool(_opts.get("razor", false)) and randf() < float(_opts.get("crit", 0.2)):
		dmg *= float(_opts.get("crit_mult", 2.5))
		Vfx.explosion(global_position, 0.45, Color(1.0, 0.55, 0.85))
	if body.has_method("take_hit"):
		body.take_hit(dmg, global_position, false, &"electric", WeaponCatalog.class_status(&"disc"))
	if bool(_opts.get("bounce", false)):
		Knock.apply(body, (body.global_position - global_position).normalized() * float(_opts.get("rim_knock", 60.0)))
	if bool(_opts.get("vacuum", false)):
		for g in get_tree().get_nodes_in_group("xp_gem"):
			if not is_instance_valid(g):
				continue
			if g is Node2D and global_position.distance_squared_to(g.global_position) < 36.0 * 36.0:
				var pnode := Game.live_player()
				g.global_position = g.global_position.move_toward(pnode.global_position if pnode else g.global_position, 40.0)
	Vfx.disc_spark(global_position)
	AudioMgr.play(&"disc_hit", 0.08, -8.0)


func _release() -> void:
	_spent = true
	_fading = false
	visible = false
	set_physics_process(false)
	set_process(false)
	set_deferred("monitoring", false)
	if not is_instance_valid(self) or is_queued_for_deletion():
		return
	if self in _pool:
		return
	_pool.append(self)


static func clear_pool() -> void:
	hide_live()
	for raw in _pool:
		if is_instance_valid(raw) and not (raw as Node).is_queued_for_deletion():
			(raw as Node).queue_free()
	_pool.clear()


static func _ribbon_grad() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 0.45, 0.72, 0.0),
		Color(1.0, 0.62, 0.84, 0.28),
		Color(1.0, 0.82, 0.94, 0.85),
	])
	return g


static func _taper(lo: float, hi: float) -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, lo))
	c.add_point(Vector2(0.55, lerpf(lo, hi, 0.45)))
	c.add_point(Vector2(1.0, hi))
	return c


static func _ensure_art() -> void:
	if not _frames.is_empty() and _glow_tex and _spark_tex and _pod_tex and _spec_tex:
		return
	_frames.clear()
	for i in 8:
		_frames.append(_paint_disc(i))
	_glow_tex = _paint_glow()
	_spec_tex = _paint_spec()
	_spark_tex = _paint_sparkle()
	_pod_tex = _paint_pod()


static func _paint_disc(frame: int) -> Texture2D:
	var w := SIZE
	var h := SIZE
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := (float(w) - 1.0) * 0.5
	var cy := (float(h) - 1.0) * 0.5
	var rr := 15.4
	var spin := float(frame) * TAU / 8.0
	var outline := Color(0.36, 0.05, 0.22, 1.0)
	var rim := Color(1.0, 0.84, 0.93, 1.0)
	var plate := Color(0.96, 0.38, 0.66, 1.0)
	var rose := Color(0.84, 0.18, 0.48, 1.0)
	var gloss := Color(1.0, 0.94, 0.98, 1.0)
	for y in h:
		for x in w:
			var u := float(x) - cx
			var v := float(y) - cy
			var d := sqrt(u * u + v * v)
			if d > rr + 0.65:
				continue
			var ang := atan2(v, u) + spin
			var col: Color
			if d > rr - 0.75:
				col = outline
				col.a = clampf((rr + 0.65 - d) / 1.2, 0.0, 1.0)
			elif d > rr - 2.4:
				var shine := 0.45 + 0.55 * cos(ang * 2.0 - 0.6)
				col = rim.lerp(Color(1.0, 0.96, 0.99, 1.0), shine * 0.5)
			else:
				var nd := d / rr
				var ring := 0.5 + 0.5 * cos(nd * TAU * 1.6)
				var blade := 0.5 + 0.5 * cos(ang * 3.0)
				col = plate.lerp(rose, 0.22 + 0.28 * ring)
				col = col.lerp(Color(1.0, 0.58, 0.78, 1.0), blade * 0.28 * nd)
				# Filled hub, not a hole.
				if d < 5.2:
					col = col.lerp(Color(0.72, 0.14, 0.42, 1.0), 0.35)
				if d < 2.4:
					col = Color(0.98, 0.62, 0.80, 1.0)
				var nx := u / rr
				var ny := v / rr
				var spec := clampf(1.0 - ((nx + 0.28) * (nx + 0.28) + (ny + 0.38) * (ny + 0.38)) * 5.4, 0.0, 1.0)
				col = col.lerp(gloss, spec * spec * 0.62)
			im.set_pixel(x, y, col)
	return ImageTexture.create_from_image(im)


static func _paint_glow() -> Texture2D:
	var w := 44
	var h := 44
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := (float(w) - 1.0) * 0.5
	var cy := (float(h) - 1.0) * 0.5
	var rr := 19.0
	for y in h:
		for x in w:
			var u := (float(x) - cx) / rr
			var v := (float(y) - cy) / rr
			var d := sqrt(u * u + v * v)
			if d < 1.0:
				var a := clampf((1.0 - d) * (1.0 - d) * 0.42, 0.0, 0.42)
				im.set_pixel(x, y, Color(1.0, 0.58, 0.84, a))
	return ImageTexture.create_from_image(im)


static func _paint_spec() -> Texture2D:
	var im := Image.create(18, 14, false, Image.FORMAT_RGBA8)
	var cx := 8.0
	var cy := 6.0
	for y in 14:
		for x in 18:
			var u := (float(x) - cx) / 7.2
			var v := (float(y) - cy) / 4.4
			var d := sqrt(u * u + v * v)
			if d < 1.0:
				var a := clampf((1.0 - d) * (1.0 - d) * 0.9, 0.0, 0.9)
				im.set_pixel(x, y, Color(1.0, 0.92, 0.98, a))
	return ImageTexture.create_from_image(im)


static func _paint_sparkle() -> Texture2D:
	var im := Image.create(11, 11, false, Image.FORMAT_RGBA8)
	var cx := 5.0
	var cy := 5.0
	for y in 11:
		for x in 11:
			var u := float(x) - cx
			var v := float(y) - cy
			var d := sqrt(u * u + v * v)
			var a := 0.0
			if absf(u) < 0.6 or absf(v) < 0.6:
				a = clampf(1.0 - d / 5.4, 0.0, 1.0)
			a = maxf(a, clampf(1.0 - d / 2.2, 0.0, 1.0) * 0.85)
			if a > 0.02:
				im.set_pixel(x, y, Color(1.0, 0.88, 0.96, a))
	return ImageTexture.create_from_image(im)


static func _paint_pod() -> Texture2D:
	var w := 28
	var h := 28
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := 13.5
	var cy := 13.5
	for y in h:
		for x in w:
			var u := float(x) - cx
			var v := float(y) - cy
			var d := sqrt(u * u + v * v)
			if d > 12.2:
				continue
			var col: Color
			if d > 11.2:
				col = Color(0.42, 0.07, 0.26, 1.0)
			elif d > 8.6:
				col = Color(1.0, 0.76, 0.90, 1.0)
			elif d > 4.0:
				col = Color(0.93, 0.34, 0.62, 1.0)
			else:
				col = Color(0.55, 0.10, 0.34, 1.0)
			var spec := clampf(1.0 - ((u + 3.0) * (u + 3.0) + (v + 4.0) * (v + 4.0)) / 40.0, 0.0, 1.0)
			col = col.lerp(Color(1.0, 0.9, 0.96, 1.0), spec * spec * 0.5)
			im.set_pixel(x, y, col)
	return ImageTexture.create_from_image(im)
