class_name PinkDisc
extends Area2D
## Flat pink frisbee. Flies straight out, then widening loops. Spin is on the face only.

static var _pool: Array[PinkDisc] = []
static var _frames: Array[Texture2D] = []
static var _glow_tex: Texture2D
static var _spark_tex: Texture2D
static var _pod_tex: Texture2D

const ASPECT := 2.4
const ORBIT_RX := 180.0
const ORBIT_RATIO := 0.94
const FACE_FPS := 14.0
const TRAIL_N := 20
const HIT_R := 18.0

var _life: float = 2.2
var _ang: float = 0.0
var _spin: float = 4.2
var _radius: float = 24.0
var _goal_r: float = 180.0
var _dmg: float = 7.0
var _pierce: int = 2
var _spent: bool = true
var _hit_at: Dictionary = {}
var _t: float = 0.0
var _face_t: float = 0.0
var _body: Sprite2D
var _glow: Sprite2D
var _trail: Line2D
var _smear: Line2D
var _sparkles: Array[Sprite2D] = []
var _add: CanvasItemMaterial
var _opts: Dictionary = {}
var _spin_bonus: float = 0.0
var _last_hit: float = 0.0
var _dir: Vector2 = Vector2.RIGHT
var _phase: int = 0
var _straight: float = 0.0
var _straight_len: float = 52.0
var _loop_center: Vector2 = Vector2.ZERO
var _loop_ang: float = 0.0
var _r_per_turn: float = 36.0
var _hit_cd: float = 0.14
var _speed: float = 240.0
var _turns: float = 0.0
var _path: PackedVector2Array = PackedVector2Array()
var _world_orbit: bool = false
var _hits: int = 0
var _hit_r: float = HIT_R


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
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if _glow == null:
		_glow = Sprite2D.new()
		_glow.material = _add
		_glow.z_index = 6
		_glow.centered = true
		_glow.texture = _glow_tex
		add_child(_glow)
	if _body == null:
		_body = Sprite2D.new()
		_body.z_index = 7
		_body.centered = true
		_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_body.texture = _frames[0]
		add_child(_body)
	if _smear == null:
		_smear = Line2D.new()
		_smear.width = 22.0
		_smear.antialiased = true
		_smear.z_index = 4
		_smear.joint_mode = Line2D.LINE_JOINT_ROUND
		_smear.begin_cap_mode = Line2D.LINE_CAP_ROUND
		_smear.end_cap_mode = Line2D.LINE_CAP_ROUND
		_smear.gradient = _ribbon_grad(Color(1.0, 0.55, 0.8, 0.28), Color(1.0, 0.4, 0.7, 0.0))
		add_child(_smear)
	if _trail == null:
		_trail = Line2D.new()
		_trail.width = 14.0
		_trail.antialiased = true
		_trail.z_index = 5
		_trail.joint_mode = Line2D.LINE_JOINT_ROUND
		_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
		_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
		_trail.gradient = _ribbon_grad(Color(1.0, 0.72, 0.88, 0.7), Color(1.0, 0.45, 0.75, 0.0))
		add_child(_trail)
	if _sparkles.is_empty():
		for i in 4:
			var sp := Sprite2D.new()
			sp.texture = _spark_tex
			sp.centered = true
			sp.z_index = 6
			sp.material = _add
			sp.scale = Vector2(0.55, 0.55)
			add_child(sp)
			_sparkles.append(sp)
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
	_spin = float(opts.get("spin", 4.4))
	_goal_r = maxf(float(opts.get("radius", ORBIT_RX)), 90.0)
	_radius = 22.0
	_life = float(opts.get("life", 2.8))
	_dmg = dmg
	_pierce = int(opts.get("pierce", 8))
	_opts = opts.duplicate()
	_spin_bonus = 0.0
	_last_hit = 0.0
	_spent = false
	_hit_at.clear()
	_hits = 0
	_t = 0.0
	_face_t = 0.0
	_phase = 0
	_straight = 0.0
	_world_orbit = bool(opts.get("world_orbit", false))
	var raw_straight := float(opts.get("straight", 52.0))
	if _world_orbit:
		_straight_len = maxf(raw_straight, 0.0)
	else:
		_straight_len = clampf(raw_straight, 28.0, 72.0)
	_loop_center = origin
	_loop_ang = ang
	var loops := maxf(float(opts.get("loops", 2.2)), 1.2)
	_r_per_turn = maxf((_goal_r - 48.0) / loops, 18.0)
	if opts.has("r_per_turn"):
		_r_per_turn = maxf(float(opts.get("r_per_turn", _r_per_turn)), 16.0)
	_hit_cd = maxf(float(opts.get("hit_cd", 0.14)), 0.08)
	_speed = maxf(float(opts.get("speed", 240.0)), 80.0)
	_turns = 0.0
	_path = PackedVector2Array()
	_hit_r = HIT_R * maxf(float(opts.get("bolt_scale", 1.0)), 0.7)
	rotation = 0.0
	global_position = origin
	visible = true
	modulate = Color(1, 1, 1, 1)
	var scl := maxf(float(opts.get("bolt_scale", 1.0)), 0.5)
	if _body:
		_body.scale = Vector2(scl, scl)
	var hit := get_node_or_null("Hit") as CollisionShape2D
	if hit and hit.shape is CircleShape2D:
		(hit.shape as CircleShape2D).radius = _hit_r
	if _trail:
		_trail.clear_points()
		_trail.width = 14.0
	if _smear:
		_smear.clear_points()
		_smear.width = 22.0
	if _world_orbit and _straight_len <= 4.0:
		_begin_loop()
		_radius = _goal_r
	set_deferred("monitoring", true)
	set_physics_process(true)


func _home() -> Vector2:
	if _world_orbit:
		return _loop_center
	var p := Game.live_player()
	if p and is_instance_valid(p):
		return p.global_position
	return _loop_center


func _begin_loop() -> void:
	_phase = 1
	var home := _home()
	var delta := global_position - home
	if delta.length_squared() < 64.0:
		delta = _dir * 36.0
	_loop_ang = delta.angle()
	if _world_orbit:
		_radius = maxf(delta.length(), 36.0)
		_loop_center = home
	else:
		_radius = clampf(delta.length(), 36.0, 80.0)


func _physics_process(delta: float) -> void:
	if _spent:
		return
	_t += delta
	_life -= delta
	_face_t += delta
	if bool(_opts.get("spin_up", false)) and _t - _last_hit > float(_opts.get("spin_reset", 1.5)):
		_spin_bonus = 0.0
	var prev := global_position
	if _phase == 0:
		global_position += _dir * _speed * delta
		_straight += _speed * delta
		if _straight >= _straight_len:
			_begin_loop()
	else:
		var home := _home()
		if bool(_opts.get("drift", false)) and not _world_orbit:
			var body := Game.live_body()
			var vel := body.velocity if body else Vector2.ZERO
			if vel.length_squared() > 16.0:
				home += vel.normalized() * float(_opts.get("drift_px", 60.0)) * 0.35
		if bool(_opts.get("roam", false)):
			var dens := Foes.densest_point(home, float(_opts.get("roam_px", 350.0)))
			if dens.x < 900000.0:
				home = home.lerp(dens, clampf(0.35 * delta, 0.0, 0.15))
		_loop_ang += _spin * delta
		_turns += absf(_spin) * delta / TAU
		var cap := _goal_r
		if bool(_opts.get("breathe", false)):
			var period := maxf(float(_opts.get("breathe_t", 3.0)), 0.4)
			var u := 0.5 + 0.5 * sin(_t * TAU / period)
			cap = lerpf(float(_opts.get("breathe_lo", 140.0)), float(_opts.get("breathe_hi", 270.0)), u)
		_radius = minf(_radius + _r_per_turn * absf(_spin) / TAU * delta, cap)
		var wob := 1.0 + 0.03 * sin(_t * 6.0)
		global_position = home + Vector2(cos(_loop_ang) * _radius * wob, sin(_loop_ang) * _radius * wob * ORBIT_RATIO)
	rotation = 0.0
	var tangent := global_position - prev
	if tangent.length_squared() > 0.0001 and _body:
		_body.rotation = tangent.angle()
		if _glow:
			_glow.rotation = _body.rotation
			_glow.modulate.a = 0.42 + 0.16 * (0.5 + 0.5 * sin(_t * 7.0))
	_path.append(global_position)
	if _path.size() > TRAIL_N + 8:
		_path.remove_at(0)
	_paint_face()
	_draw_ribbon(_home(), _radius, _radius * ORBIT_RATIO)
	_strike()
	if _life <= 0.0:
		_release()


func _paint_face() -> void:
	if _body == null or _frames.is_empty():
		return
	var i := int(floor(_face_t * FACE_FPS)) % _frames.size()
	_body.texture = _frames[i]


func _draw_ribbon(_center: Vector2, _rx: float, _ry: float) -> void:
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
	for i in _sparkles.size():
		var sp := _sparkles[i]
		if not is_instance_valid(sp):
			continue
		var u := float(i + 1) / float(_sparkles.size() + 1)
		var idx := n - 1 - int(u * float(maxi(n - 1, 1)))
		idx = clampi(idx, 0, maxi(n - 1, 0))
		if n == 0:
			sp.visible = false
			continue
		sp.visible = true
		sp.position = _path[idx] - global_position
		sp.modulate.a = 0.55 * (1.0 - u)
		sp.rotation = _body.rotation if _body else 0.0
		sp.scale = Vector2(0.45 + (1.0 - u) * 0.25, 0.28)


func _strike() -> void:
	if _spent:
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
	if _spent or not is_instance_valid(body):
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
	visible = false
	set_physics_process(false)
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


static func _ribbon_grad(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray([a, b])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	return g


static func _ensure_art() -> void:
	if not _frames.is_empty() and _glow_tex and _spark_tex and _pod_tex:
		return
	_frames.clear()
	for i in 4:
		_frames.append(_paint_disc(i))
	_glow_tex = _paint_glow()
	_spark_tex = _paint_sparkle()
	_pod_tex = _paint_pod()


static func _paint_disc(frame: int) -> Texture2D:
	var w := 42
	var h := 18
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := (float(w) - 1.0) * 0.5
	var cy := (float(h) - 1.0) * 0.5
	var rx := cx - 0.4
	var ry := cy - 0.4
	var spin := float(frame) * TAU * 0.25
	for y in h:
		for x in w:
			var u := (float(x) - cx) / rx
			var v := (float(y) - cy) / ry
			var d := sqrt(u * u + v * v)
			if d > 1.0:
				continue
			var ang := atan2(v * ASPECT, u) + spin
			var col: Color
			if d > 0.84:
				var notch := fposmod(ang, TAU / 7.0)
				if notch < 0.28:
					col = Color(0.58, 0.12, 0.36, 1.0)
				else:
					col = Color(0.84, 0.20, 0.50, 1.0)
			elif d > 0.30:
				# Flat plate: a wide equator band, never a sphere speckle.
				var band := 1.0 if absf(v) < 0.18 else 0.0
				col = Color(0.98, 0.62 + band * 0.12, 0.80, 1.0)
				if absf(fposmod(ang, 1.15) - 0.55) < 0.09 and d > 0.42:
					col = Color(0.92, 0.42, 0.66, 1.0)
			elif d > 0.16:
				col = Color(0.72, 0.18, 0.44, 1.0)
			else:
				col = Color(1.0, 0.82, 0.90, 1.0)
			if d > 0.96:
				col.a = clampf((1.0 - d) / 0.04, 0.0, 1.0)
			im.set_pixel(x, y, col)
	return ImageTexture.create_from_image(im)


static func _paint_glow() -> Texture2D:
	var w := 46
	var h := 20
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := (float(w) - 1.0) * 0.5
	var cy := (float(h) - 1.0) * 0.5
	var rx := cx - 0.4
	var ry := cy - 0.4
	for y in h:
		for x in w:
			var u := (float(x) - cx) / rx
			var v := (float(y) - cy) / ry
			var d := sqrt(u * u + v * v)
			if d < 1.0:
				var a := clampf(0.38 * (1.0 - d * 0.85), 0.0, 0.38)
				im.set_pixel(x, y, Color(1.0, 0.55, 0.82, a))
	return ImageTexture.create_from_image(im)


static func _paint_sparkle() -> Texture2D:
	var im := Image.create(7, 5, false, Image.FORMAT_RGBA8)
	for y in 5:
		for x in 7:
			var u := (float(x) - 3.0) / 3.2
			var v := (float(y) - 2.0) / 2.0
			var d := sqrt(u * u + v * v)
			if d < 1.0:
				im.set_pixel(x, y, Color(1.0, 0.85, 0.95, clampf(1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)


static func _paint_pod() -> Texture2D:
	var w := 28
	var h := 22
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	_stamp_ellipse(im, Vector2(13.5, 16.0), 11.0, 4.2, Color(0.72, 0.18, 0.44, 1.0), 0.0)
	_stamp_ellipse(im, Vector2(13.5, 12.5), 11.5, 4.4, Color(0.92, 0.38, 0.62, 1.0), 0.4)
	_stamp_ellipse(im, Vector2(13.5, 9.0), 12.0, 4.6, Color(1.0, 0.58, 0.78, 1.0), 0.8)
	return ImageTexture.create_from_image(im)


static func _stamp_ellipse(im: Image, at: Vector2, rx: float, ry: float, col: Color, spin: float) -> void:
	var w := im.get_width()
	var h := im.get_height()
	for y in h:
		for x in w:
			var u := (float(x) - at.x) / rx
			var v := (float(y) - at.y) / ry
			var d := sqrt(u * u + v * v)
			if d > 1.0:
				continue
			var out := col
			if d > 0.82:
				out = col.darkened(0.18)
			elif d < 0.22:
				out = col.lightened(0.25)
			var ang := atan2(v, u) + spin
			if d > 0.5 and fposmod(ang, 1.2) < 0.12:
				out = out.darkened(0.12)
			im.set_pixel(x, y, out)
