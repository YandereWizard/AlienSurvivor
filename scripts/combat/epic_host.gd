class_name EpicHost
extends Node2D
## Periodic Epic transformations. Readable VFX, capped concurrent hits.

var _cd: Dictionary = {}
var _left: Dictionary = {}
var _fx: Dictionary = {}
var _t: float = 0.0
var _wasps: Array[Node2D] = []
var _gloopy: Node2D
var _cloud: Node2D
var _shake_gate: float = 0.0


func _ready() -> void:
	z_index = 12
	z_as_relative = false
	set_process(true)


func _process(delta: float) -> void:
	if Game.ufo_active or Game.live_player() == null or Game.is_dead or get_tree().paused:
		return
	_t += delta
	_shake_gate = maxf(_shake_gate - delta, 0.0)
	_tick_epic(&"zapper", &"epic.thundercloud", delta)
	_tick_epic(&"probe", &"epic.hive", delta)
	_tick_epic(&"grenade", &"epic.fireworks", delta)
	_tick_epic(&"cryo", &"epic.glacier", delta)
	_tick_epic(&"disc", &"epic.planetarium", delta)
	_tick_epic(&"goo", &"epic.blob", delta)
	_tick_epic(&"probe_rain", &"epic.starfall", delta)
	_tick_epic(&"saucer", &"epic.mothership", delta)
	_tick_epic(&"telekinesis", &"epic.well", delta)
	_tick_wasps(delta)
	_tick_gloopy(delta)
	queue_redraw()


func _tick_epic(id: StringName, flag: StringName, delta: float) -> void:
	if not Game.owns_weapon(id) or not Game.has_epic(id):
		_left[String(flag)] = 0.0
		return
	var st := WeaponCatalog.resolve(id)
	if not st.has_flag(flag):
		return
	var key := String(flag)
	_cd[key] = float(_cd.get(key, 0.0)) - delta
	_left[key] = float(_left.get(key, 0.0)) - delta
	if float(_cd[key]) > 0.0:
		if float(_left[key]) > 0.0:
			_run_active(id, st, delta)
		return
	var cd := st.param("cd", 12.0)
	_cd[key] = cd
	_left[key] = st.param("dur", 5.0)
	_start(id, st)


func _start(id: StringName, st: WeaponRuntime) -> void:
	var p := Game.live_player()
	var origin := p.global_position if p else global_position
	var at := Foes.densest_point(origin, 420.0)
	if at.x > 900000.0:
		at = origin + Vector2(0, -80)
	match String(id):
		"zapper":
			_cloud = _ensure("Cloud")
			_cloud.top_level = true
			_cloud.global_position = at + Vector2(0, -200)
		"probe":
			_spawn_wasps(st, origin)
		"grenade":
			_fireworks(st, at)
		"cryo":
			_glacier(st, at)
		"disc":
			_planetarium(st, origin)
		"goo":
			_spawn_gloopy(st, at)
		"probe_rain":
			_starfall(st, origin)
		"saucer":
			_mothership(st, at)
		"telekinesis":
			_well(st, at)


func _run_active(id: StringName, st: WeaponRuntime, delta: float) -> void:
	match String(id):
		"zapper":
			_thunder_tick(st, delta)
		"cryo":
			_glacier_tick(st, delta)
		"saucer":
			_mothership_tick(st, delta)
		"telekinesis":
			_well_tick(st, delta)
		"disc":
			pass


func _scale(st: WeaponRuntime, v: float) -> float:
	return v * st.epic_scale() * Game.buff_damage_mult()


func _thunder_tick(st: WeaponRuntime, _delta: float) -> void:
	if _cloud == null or not is_instance_valid(_cloud):
		return
	var tick := st.param("tick", 0.5)
	var acc := float(_cloud.get_meta("acc", 0.0)) + _delta_safe()
	if acc < tick:
		_cloud.set_meta("acc", acc)
		return
	_cloud.set_meta("acc", 0.0)
	var at: Vector2 = _cloud.global_position + Vector2(0, 200)
	var t := Foes.as_live(Foes.nearest(at, 180.0))
	if t == null:
		return
	var dmg := _scale(st, st.damage * st.param("dmg_pct", 0.6))
	var hops := int(st.param("hops", 4.0))
	var cur: Node2D = t
	var used: Array = []
	for i in hops:
		cur = Foes.as_live(cur)
		if cur == null:
			break
		used.append(cur)
		var from_pos := _cloud.global_position
		if i > 0:
			var prev := Foes.as_live(used[used.size() - 2])
			from_pos = prev.global_position if prev else cur.global_position
		Foes.hit(cur, dmg, _cloud.global_position, &"cooked", {"stun": st.stun_chance > 0.0 and randf() < st.stun_chance})
		Vfx.chain_arc(from_pos, cur.global_position, {"life": 0.12, "width": 1.4})
		dmg *= 0.85
		cur = Foes.as_live(Foes.nearest(cur.global_position, 140.0, used))
	var n := int(_cloud.get_meta("strikes", 0))
	_cloud.set_meta("strikes", mini(n + 1, 3))


func _delta_safe() -> float:
	return get_process_delta_time()


func _spawn_wasps(st: WeaponRuntime, origin: Vector2) -> void:
	var n := int(st.param("wasps", 6.0))
	for i in n:
		var w := Node2D.new()
		w.set_meta("life", st.param("dur", 6.0))
		w.set_meta("dmg", _scale(st, st.param("dmg", 14.0)))
		w.global_position = origin + Vector2.from_angle(TAU * float(i) / float(n)) * 28.0
		w.z_index = 11
		add_child(w)
		_wasps.append(w)


func _tick_wasps(delta: float) -> void:
	var keep: Array[Node2D] = []
	for w in _wasps:
		if w == null or not is_instance_valid(w):
			continue
		var life := float(w.get_meta("life", 0.0)) - delta
		w.set_meta("life", life)
		if life <= 0.0:
			w.queue_free()
			continue
		var tagged := _tagged_near(w.global_position, 360.0)
		var t := Foes.as_live(tagged if tagged else Foes.nearest(w.global_position, 280.0))
		if t:
			w.global_position = w.global_position.move_toward(t.global_position, 280.0 * delta)
			if w.global_position.distance_to(t.global_position) < 14.0:
				Foes.hit(t, float(w.get_meta("dmg", 14.0)), w.global_position, &"electric", {"mark": true})
				w.set_meta("life", 0.0)
		keep.append(w)
	_wasps = keep


func _tagged_near(from: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_d := radius * radius
	for n in Foes.living():
		var marked := false
		var mv: Variant = n.get("_marked")
		if typeof(mv) == TYPE_BOOL:
			marked = bool(mv)
		if not marked:
			continue
		var d := from.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func _fireworks(st: WeaponRuntime, at: Vector2) -> void:
	var n := int(st.param("n", 24.0))
	var dur := st.param("dur", 4.0)
	var dmg := _scale(st, st.damage * st.param("dmg_pct", 0.6))
	for i in n:
		var tw := create_tween()
		tw.tween_interval(dur * float(i) / float(maxi(n, 1)))
		var dest := at + Vector2(randf_range(-150, 150), randf_range(-150, 150))
		tw.tween_callback(_fw_pop.bind(dest, dmg, st))


func _fw_pop(at: Vector2, dmg: float, st: WeaponRuntime) -> void:
	Vfx.explosion(at, 0.55, Color(1.0, 0.55, 0.75))
	Foes.splash(at, maxf(st.splash_radius * 0.7, 40.0), dmg, at, &"cooked")
	if st.has_flag(&"grenade.shrapnel"):
		for i in 6:
			var p := at + Vector2.from_angle(TAU * float(i) / 6.0) * 50.0
			Foes.hit(Foes.nearest(p, 36.0), dmg * 0.3, at, &"cooked")


func _glacier(st: WeaponRuntime, at: Vector2) -> void:
	var fx := _ensure("Glacier")
	fx.global_position = at
	fx.set_meta("r", st.param("px", 260.0))
	fx.set_meta("acc", 0.0)


func _glacier_tick(st: WeaponRuntime, delta: float) -> void:
	var fx := _fx_node("Glacier")
	if fx == null:
		return
	var r := float(fx.get_meta("r", 260.0))
	var acc := float(fx.get_meta("acc", 0.0)) + delta
	var every := st.param("freeze_every", 1.2)
	for n in Foes.in_radius(fx.global_position, r):
		var live := Foes.as_live(n)
		if live == null:
			continue
		if live.has_method("apply_slow"):
			live.apply_slow(0.5, 0.4)
	if acc >= every:
		fx.set_meta("acc", 0.0)
		for n in Foes.in_radius(fx.global_position, r):
			var live := Foes.as_live(n)
			if live == null or Foes.is_boss(live):
				continue
			Foes.hit(live, _scale(st, 2.0), fx.global_position, &"ice", {"freeze": true})
	else:
		fx.set_meta("acc", acc)


func _planetarium(st: WeaponRuntime, origin: Vector2) -> void:
	var fx := _ensure("Rings")
	fx.global_position = origin
	for ring_i in 3:
		var radii: Array[float] = [140.0, 220.0, 300.0]
		var rx: float = radii[ring_i]
		var n := 4
		for k in n:
			PinkDisc.launch(get_tree(), origin, TAU * float(k) / float(n) + float(ring_i), _scale(st, st.damage * st.param("dmg_pct", 0.6)), {
				"life": 8.0,
				"radius": rx,
				"spin": 3.0 + float(ring_i),
				"loops": 4.0,
				"straight": 0.0,
				"world_orbit": true,
			})


func _spawn_gloopy(st: WeaponRuntime, at: Vector2) -> void:
	if is_instance_valid(_gloopy):
		_gloopy.queue_free()
	_gloopy = Node2D.new()
	_gloopy.global_position = at
	_gloopy.set_meta("life", st.param("dur", 9.0))
	_gloopy.set_meta("r", 48.0)
	_gloopy.set_meta("dps", _scale(st, st.param("dps", 20.0)))
	_gloopy.z_index = 10
	add_child(_gloopy)


func _tick_gloopy(delta: float) -> void:
	if _gloopy == null or not is_instance_valid(_gloopy):
		return
	var life := float(_gloopy.get_meta("life", 0.0)) - delta
	_gloopy.set_meta("life", life)
	if life <= 0.0:
		for i in 6:
			var p := _gloopy.global_position + Vector2.from_angle(TAU * float(i) / 6.0) * 36.0
			GooPuddle.drop(get_tree(), p, {
				"puddle_radius": 60.0,
				"puddle_time": 2.5,
				"slow_remain": 0.5,
			})
		_gloopy.queue_free()
		_gloopy = null
		return
	var t := Foes.as_live(Foes.nearest(_gloopy.global_position, 360.0))
	if t:
		_gloopy.global_position = _gloopy.global_position.move_toward(t.global_position, 90.0 * delta)
	var r2 := float(_gloopy.get_meta("r", 48.0))
	for n in get_tree().get_nodes_in_group("goo_puddle"):
		if n == null or not is_instance_valid(n) or not n.visible:
			continue
		if _gloopy.global_position.distance_squared_to(n.global_position) > (r2 + 20.0) * (r2 + 20.0):
			continue
		r2 = minf(r2 + 8.0, _blob_r_max())
		_gloopy.set_meta("r", r2)
		if n.has_method("_release"):
			n._release()
		break
	var dps := float(_gloopy.get_meta("dps", 20.0))
	for n in Foes.in_radius(_gloopy.global_position, r2):
		var live := Foes.as_live(n)
		if live == null:
			continue
		Foes.hit(live, dps * delta, _gloopy.global_position, &"cooked")
		if live.has_method("apply_slow"):
			live.apply_slow(0.5, 0.4)


func _blob_r_max() -> float:
	if Game.owns_weapon(&"goo"):
		return WeaponCatalog.resolve(&"goo").param("max_r", 130.0)
	return 130.0


func _starfall(st: WeaponRuntime, origin: Vector2) -> void:
	var dir := Vector2.RIGHT
	var body := Game.live_body()
	if body:
		var vel := body.velocity
		if vel.length_squared() > 16.0:
			dir = vel.normalized()
	var n := int(st.param("n", 18.0))
	var dur := st.param("dur", 3.0)
	var dmg := _scale(st, st.damage * st.param("dmg_pct", 1.5))
	var aoe := st.param("aoe", 70.0)
	for i in n:
		var tw := create_tween()
		tw.tween_interval(dur * float(i) / float(maxi(n, 1)))
		var dest := origin + dir * (40.0 + 28.0 * float(i)) + Vector2(-dir.y, dir.x) * sin(float(i)) * 18.0
		tw.tween_callback(_star_drop.bind(dest, dmg, aoe))


func _star_drop(dest: Vector2, dmg: float, aoe: float) -> void:
	ProbeDart.drop(get_tree(), dest, dmg, {"warn": 0.12, "splash": aoe, "guide": true})


func _mothership(st: WeaponRuntime, at: Vector2) -> void:
	var fx := _ensure("Mothership")
	fx.global_position = at + Vector2(0, -90)
	fx.set_meta("at", at)
	fx.set_meta("r", st.param("px", 220.0))
	fx.set_meta("dps", _scale(st, st.param("dps", 25.0)))


func _mothership_tick(st: WeaponRuntime, delta: float) -> void:
	var fx := _fx_node("Mothership")
	if fx == null:
		return
	var at: Vector2 = fx.get_meta("at", fx.global_position) as Vector2
	var r := float(fx.get_meta("r", 220.0))
	var dps := float(fx.get_meta("dps", 25.0))
	for n in Foes.in_radius(at, r):
		var live := Foes.as_live(n)
		if live == null:
			continue
		if Foes.is_boss(live):
			if live.has_method("apply_slow"):
				live.apply_slow(0.5, 0.3)
			continue
		Foes.hit(live, dps * delta, at, &"cooked")
		if is_instance_valid(live):
			live.global_position = live.global_position.lerp(at + Vector2(0, -40), 1.0 - exp(-delta * 2.0))
	if float(_left.get("epic.mothership", 0.0)) <= delta:
		_drop_cows(st, at)


func _well(st: WeaponRuntime, at: Vector2) -> void:
	var fx := _ensure("Well")
	fx.global_position = at
	fx.set_meta("r", st.param("px", 160.0))
	fx.set_meta("acc", 0.0)
	var r := float(fx.get_meta("r", 160.0))
	for n in Foes.in_radius(at, r):
		var live := Foes.as_live(n)
		if live == null or Foes.is_boss(live):
			continue
		if live.has_method("apply_stun"):
			live.apply_stun(st.param("dur", 4.0))
		live.global_position += Vector2(0, -22)


func _well_tick(st: WeaponRuntime, delta: float) -> void:
	var fx := _fx_node("Well")
	if fx == null:
		return
	var at := fx.global_position
	var r := float(fx.get_meta("r", 160.0))
	var acc := float(fx.get_meta("acc", 0.0)) + delta
	for n in Foes.in_radius(at, r):
		var live := Foes.as_live(n)
		if live == null:
			continue
		if Foes.is_boss(live):
			Foes.hit(live, _scale(st, st.param("boss_dot", 4.0)) * delta, at, &"electric")
			continue
		live.global_position = live.global_position.lerp(at + Vector2(0, -28), 1.0 - exp(-delta * 3.0))
		if live.has_method("apply_stun"):
			live.apply_stun(0.35)
	if acc < st.param("tick", 0.8):
		fx.set_meta("acc", acc)
		return
	fx.set_meta("acc", 0.0)
	var slam := _scale(st, st.param("slam", 11.0))
	for n in Foes.in_radius(at, r):
		var live := Foes.as_live(n)
		if live == null or Foes.is_boss(live):
			continue
		Foes.hit(live, slam, at, &"cooked")
		live = Foes.as_live(live)
		if live:
			live.global_position = at + (live.global_position - at).normalized() * 18.0
	Vfx.explosion(at, 0.45, Color("9B7AE8"))


func _drop_cows(st: WeaponRuntime, at: Vector2) -> void:
	var n := int(st.param("cows", 6.0))
	var dmg := _scale(st, st.param("cow_dmg", 60.0))
	var px := st.param("cow_px", 80.0)
	for i in n:
		var p := at + Vector2.from_angle(TAU * float(i) / float(n)) * 50.0
		Foes.splash(p, px, dmg, p, &"cooked", {"stun": true})
		Vfx.explosion(p, 0.7, Color(0.95, 0.85, 0.45))


func _fx_node(key: String) -> Node2D:
	var raw: Variant = _fx.get(key)
	if not is_instance_valid(raw):
		_fx.erase(key)
		return null
	return raw as Node2D


func _ensure(key: String) -> Node2D:
	var n := _fx_node(key)
	if n:
		return n
	n = Node2D.new()
	n.name = key
	n.z_index = 12
	n.top_level = true
	add_child(n)
	_fx[key] = n
	return n


func _draw() -> void:
	# Cloud
	if is_instance_valid(_cloud) and float(_left.get("epic.thundercloud", 0.0)) > 0.0:
		var p := to_local(_cloud.global_position)
		draw_circle(p, 36.0, Color(0.55, 0.65, 0.78, 0.78))
		draw_circle(p + Vector2(-20, 8), 22.0, Color(0.5, 0.6, 0.75, 0.7))
		draw_circle(p + Vector2(22, 10), 20.0, Color(0.6, 0.7, 0.82, 0.7))
		draw_circle(p + Vector2(0, 6), 8.0, Color(1, 0.75, 0.8, 0.9))
		draw_circle(p + Vector2(-6, 3), 2.2, Color(0.2, 0.25, 0.35, 0.9))
		draw_circle(p + Vector2(6, 3), 2.2, Color(0.2, 0.25, 0.35, 0.9))
		var ground := p + Vector2(0, 200)
		draw_circle(ground, 22.0, Color(0.7, 0.95, 1.0, 0.22))
		for i in 8:
			var rx := float((i * 37) % 40) - 20.0
			var ry := float((i * 19) % 90)
			draw_line(p + Vector2(rx, 12.0), p + Vector2(rx * 0.4, 12.0 + ry), Color(0.55, 0.85, 1.0, 0.35), 1.2)
	# Glacier
	var gl := _fx_node("Glacier")
	if gl and float(_left.get("epic.glacier", 0.0)) > 0.0:
		var gp := to_local(gl.global_position)
		var r := float(gl.get_meta("r", 260.0))
		draw_circle(gp, r, Color(0.7, 0.9, 1.0, 0.18))
		draw_arc(gp, r, 0.0, TAU, 40, Color(0.75, 0.95, 1.0, 0.45), 2.0, true)
		for i in 6:
			var hay := gp + Vector2.from_angle(TAU * float(i) / 6.0 + 0.3) * (r * 0.45)
			draw_colored_polygon(PackedVector2Array([
				hay + Vector2(0, -18), hay + Vector2(12, 10), hay + Vector2(-12, 10)
			]), Color(0.75, 0.92, 1.0, 0.55))
	# Planetarium rings
	var rg := _fx_node("Rings")
	if rg and float(_left.get("epic.planetarium", 0.0)) > 0.0:
		var rp := to_local(rg.global_position)
		var ring_r: Array[float] = [140.0, 220.0, 300.0]
		for i in 3:
			draw_arc(rp, ring_r[i], 0.0, TAU, 48, Color(1.0, 0.55, 0.78, 0.35), 2.0, true)
	# Mothership
	var ms := _fx_node("Mothership")
	if ms and float(_left.get("epic.mothership", 0.0)) > 0.0:
		var mp := to_local(ms.global_position)
		draw_circle(mp, 34.0, Color(0.95, 0.85, 0.45, 0.7))
		draw_circle(mp + Vector2(0, 10), 18.0, Color(0.55, 0.95, 0.75, 0.35))
		var at: Vector2 = ms.get_meta("at", ms.global_position) as Vector2
		draw_circle(to_local(at), float(ms.get_meta("r", 220.0)), Color(0.55, 0.95, 0.7, 0.12))
	# Gloopy
	if is_instance_valid(_gloopy):
		var gp2 := to_local(_gloopy.global_position)
		var rr := float(_gloopy.get_meta("r", 48.0))
		draw_circle(gp2, rr, Color(0.55, 0.88, 0.28, 0.7))
		draw_circle(gp2 + Vector2(-10, -8), 6.0, Color(1, 1, 1, 0.95))
		draw_circle(gp2 + Vector2(10, -8), 6.0, Color(1, 1, 1, 0.95))
		draw_circle(gp2 + Vector2(-10, -8), 2.4, Color(0.15, 0.2, 0.12, 0.95))
		draw_circle(gp2 + Vector2(10, -8), 2.4, Color(0.15, 0.2, 0.12, 0.95))
	# Gravity Well
	var well := _fx_node("Well")
	if well and float(_left.get("epic.well", 0.0)) > 0.0:
		var well_p := to_local(well.global_position)
		var wr := float(well.get_meta("r", 160.0))
		draw_circle(well_p, wr, Color(0.45, 0.32, 0.78, 0.16))
		draw_arc(well_p, wr, 0.0, TAU, 36, Color(0.62, 0.48, 0.91, 0.5), 2.0, true)
		draw_arc(well_p, wr * 0.55, 0.0, TAU, 24, Color(0.75, 0.62, 1.0, 0.4), 1.4, true)
		draw_circle(well_p, 10.0, Color(0.62, 0.48, 0.91, 0.45))
	# Wasps
	for w in _wasps:
		if w and is_instance_valid(w):
			var wp := to_local(w.global_position)
			draw_circle(wp, 5.0, Color(0.75, 0.85, 1.0, 0.9))
			draw_circle(wp + Vector2(4, 0), 2.2, Color(0.4, 0.95, 1.0, 0.8))
