class_name FlagHost
extends Node2D
## Periodic T3–T5 behaviour flags. Weapons still read has_flag() on fire.

var _cd: Dictionary = {}
var _wires: Array[Dictionary] = []
var _dive_i: int = 0
var _shots: Dictionary = {}


func _ready() -> void:
	z_index = 8
	set_process(true)


func _process(delta: float) -> void:
	if Game.ufo_active or Game.live_player() == null or Game.is_dead or get_tree().paused:
		return
	Foes.tick_dots(delta)
	_tick_zapper(delta)
	_tick_probe(delta)
	_tick_grenade(delta)
	_tick_cryo(delta)
	_tick_disc(delta)
	_tick_goo(delta)
	_tick_rain(delta)
	_tick_saucer(delta)
	queue_redraw()


func _pvel() -> Vector2:
	var body := Game.live_body()
	return body.velocity if body else Vector2.ZERO


func _due(key: String, cd: float, delta: float) -> bool:
	_cd[key] = float(_cd.get(key, 0.0)) - delta
	if float(_cd[key]) > 0.0:
		return false
	_cd[key] = cd
	return true


func _st(id: StringName) -> WeaponRuntime:
	return WeaponCatalog.resolve(id)


func _tick_zapper(delta: float) -> void:
	if not Game.owns_weapon(&"zapper"):
		_wires.clear()
		return
	var st := _st(&"zapper")
	var keep: Array[Dictionary] = []
	for w in _wires:
		var life := float(w.get("life", 0.0)) - delta
		w["life"] = life
		if life <= 0.0:
			continue
		var acc := float(w.get("acc", 0.0)) + delta
		var tick := st.param("wire_tick", 0.25)
		if acc >= tick:
			w["acc"] = 0.0
			var a: Vector2 = w["a"]
			var b: Vector2 = w["b"]
			for n in Foes.living():
				if _seg_dist(n.global_position, a, b) < 10.0:
					Foes.hit(n, st.param("wire_dmg", 3.0) * Game.buff_damage_mult(), a, &"cooked")
		else:
			w["acc"] = acc
		keep.append(w)
	_wires = keep
	if st.has_flag(&"zapper.cling") and _due("cling", st.param("cling_tick", 0.5), delta):
		for n in Foes.living():
			if not n.has_method("is_stunned") or not n.is_stunned():
				continue
			var nxt := Foes.nearest(n.global_position, st.param("cling_px", 120.0), [n])
			if nxt == null:
				continue
			Foes.hit(nxt, st.damage * st.param("cling_pct", 0.3) * Game.buff_damage_mult(), n.global_position, &"cooked", {
				"stun": randf() < st.param("cling_stun", 0.4),
			})
			Vfx.chain_arc(n.global_position, nxt.global_position, {"life": 0.1, "width": 1.1})


func add_wire(a: Vector2, b: Vector2, st: WeaponRuntime) -> void:
	if not st.has_flag(&"zapper.wires"):
		return
	while _wires.size() >= int(st.param("wire_cap", 6.0)):
		_wires.pop_front()
	_wires.append({"a": a, "b": b, "life": st.param("wire_time", 1.5), "acc": 0.0})


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := 0.0 if ab.length_squared() < 0.001 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _tick_probe(delta: float) -> void:
	if not Game.owns_weapon(&"probe"):
		return
	var st := _st(&"probe")
	if st.has_flag(&"probe.dive") and _due("dive", st.param("dive_cd", 6.0), delta):
		var origin := Game.weapon_origin(&"probe")
		var at := Foes.densest_point(origin, 320.0)
		if at.x < 900000.0:
			Foes.splash(at, st.param("dive_px", 60.0), st.param("dive_dmg", 30.0) * Game.buff_damage_mult(), origin, &"electric")
			Vfx.explosion(at, 0.55, Color(0.55, 0.75, 1.0))
	if st.has_flag(&"probe.tether"):
		var acc := float(_cd.get("tether_acc", 0.0)) + delta
		if acc >= st.param("tether_tick", 0.3):
			_cd["tether_acc"] = 0.0
			var drones: Array = []
			var pnode := Game.live_player()
			var ars := pnode.get_node_or_null("Arsenal") if pnode else null
			if ars:
				var raw: Variant = ars.get("_probe_drones")
				if raw is Array:
					drones = raw
			for i in drones.size() - 1:
				var a := Foes.as_live(drones[i])
				var b := Foes.as_live(drones[i + 1])
				if a == null or b == null:
					continue
				for n in Foes.living():
					if _seg_dist(n.global_position, a.global_position, b.global_position) < 12.0:
						Foes.hit(n, st.param("tether_dmg", 8.0) * Game.buff_damage_mult(), a.global_position, &"electric")
		else:
			_cd["tether_acc"] = acc
	if st.has_flag(&"probe.mass") and _due("mass", st.param("mass_cd", 10.0), delta):
		for n in Foes.living():
			if n.has_method("take_hit"):
				n.take_hit(0.0, n.global_position, false, &"electric", {"mark": true})
	if st.has_flag(&"probe.gravity"):
		var tagged: Array[Node2D] = []
		for n in Foes.living():
			var mv: Variant = n.get("_marked")
			if typeof(mv) == TYPE_BOOL and bool(mv):
				tagged.append(n)
				if n.has_method("apply_slow"):
					n.apply_slow(0.75, 0.3)
		if tagged.size() >= 2:
			var mid := Vector2.ZERO
			for n in tagged:
				mid += n.global_position
			mid /= float(tagged.size())
			for n in tagged:
				n.global_position = n.global_position.move_toward(mid, st.param("tag_drift", 30.0) * delta)


func _tick_grenade(delta: float) -> void:
	if not Game.owns_weapon(&"grenade"):
		return
	var st := _st(&"grenade")
	if st.has_flag(&"grenade.airstrike") and _due("air", st.param("air_cd", 10.0), delta):
		var origin := Game.weapon_origin(&"grenade")
		var dir := _pvel().normalized() if _pvel().length_squared() > 16.0 else Vector2.RIGHT
		var at := origin + dir * 120.0
		var n := int(st.param("air_n", 8.0))
		var dur := st.param("air_t", 2.5)
		for i in n:
			var tw := create_tween()
			tw.tween_interval(dur * float(i) / float(maxi(n, 1)))
			var dest := at + Vector2(randf_range(-70, 70), randf_range(-70, 70))
			tw.tween_callback(_air_drop.bind(dest, st.damage * Game.buff_damage_mult(), st.splash_radius))


func _air_drop(at: Vector2, dmg: float, splash: float) -> void:
	Grenade.launch(get_tree(), at + Vector2(0, -80), at, dmg, splash, {"arc": 0.28, "blink": 0.35})


func _tick_cryo(delta: float) -> void:
	if not Game.owns_weapon(&"cryo"):
		return
	var st := _st(&"cryo")
	var pnode := Game.live_player()
	if st.has_flag(&"cryo.hail") and _due("hail", st.param("hail_cd", 4.0) if not st.params.has("hail_cd_set") else st.param("hail_cd_set", 3.0), delta):
		var t := Foes.as_live(Foes.nearest(pnode.global_position if pnode else Vector2.ZERO, st.attack_range))
		var at := t.global_position if t else (pnode.global_position + Vector2(40, 0) if pnode else Vector2.ZERO)
		var n := int(st.param("hail_n", 8.0))
		for i in n:
			var p := at + Vector2(randf_range(-st.param("hail_px", 140.0), st.param("hail_px", 140.0)), randf_range(-40, 40))
			Foes.splash(p, 18.0, st.damage * st.param("hail_pct", 0.5) * Game.buff_damage_mult(), p, &"ice", {"slow": 1.2})
	if st.has_flag(&"cryo.skates"):
		if pnode and _pvel().length_squared() > 40.0 and _due("skate", 0.35, delta):
			_frost_patch(pnode.global_position, 28.0, st.param("skate_t", 2.0), st.param("skate_slow", 0.65))
	if st.has_flag(&"cryo.aura"):
		if pnode == null:
			return
		for foe in Foes.in_radius(pnode.global_position, st.param("aura_px", 110.0)):
			if foe.has_method("apply_slow"):
				foe.apply_slow(st.param("aura_slow", 0.7), 0.3)
		if _due("aura", st.param("aura_cd", 8.0), delta):
			for foe in Foes.in_radius(pnode.global_position, st.param("aura_px", 110.0)):
				if Foes.is_boss(foe):
					continue
				Foes.hit(foe, 1.0, pnode.global_position, &"ice", {"freeze": true})


func _frost_patch(at: Vector2, r: float, life: float, remain: float) -> void:
	var n := Node2D.new()
	n.global_position = at
	n.z_index = -1
	n.set_meta("r", r)
	n.set_meta("life", life)
	n.set_meta("remain", remain)
	add_child(n)
	var tw := n.create_tween()
	tw.tween_interval(0.2)
	tw.tween_callback(_frost_tick.bind(n))


func _frost_tick(n: Node2D) -> void:
	if n == null or not is_instance_valid(n):
		return
	var life := float(n.get_meta("life", 0.0)) - 0.2
	n.set_meta("life", life)
	var r := float(n.get_meta("r", 40.0))
	var remain := float(n.get_meta("remain", 0.75))
	for e in Foes.in_radius(n.global_position, r):
		if e.has_method("apply_slow"):
			e.apply_slow(remain, 0.35)
	if life <= 0.0:
		n.queue_free()
		return
	var tw := n.create_tween()
	tw.tween_interval(0.2)
	tw.tween_callback(_frost_tick.bind(n))


func _tick_disc(delta: float) -> void:
	if not Game.owns_weapon(&"disc"):
		return
	var st := _st(&"disc")
	var origin := Game.weapon_origin(&"disc")
	if st.has_flag(&"disc.boom") and _due("boom", st.param("boom_cd", 5.0), delta):
		var tgt := Foes.nearest(origin, 420.0)
		var ang := origin.angle_to_point(tgt.global_position) if tgt else randf() * TAU
		PinkDisc.launch(get_tree(), origin, ang, st.damage * Game.buff_damage_mult(), {
			"life": st.arc_time + 0.8,
			"radius": st.orbit_radius,
			"spin": st.orbit_speed + 1.2,
			"loops": st.param("loops", 2.2) + 1.5,
			"straight": 64.0,
			"speed": 280.0,
		})
	if st.has_flag(&"disc.star") and _due("star", st.param("star_cd", 6.0), delta):
		var n := clampi(st.burst_count, 1, 6)
		for i in n:
			PinkDisc.launch(get_tree(), origin, TAU * float(i) / float(n), st.damage * Game.buff_damage_mult(), {
				"life": st.param("star_t", 1.2) + 0.8,
				"radius": st.param("star_px", 300.0),
				"spin": 7.0,
				"loops": st.param("loops", 2.2) + 1.0,
				"straight": 0.0,
				"world_orbit": true,
			})
	if st.has_flag(&"disc.outer") and _due("outer", 2.4, delta):
		var on := int(st.param("outer_n", 2.0))
		var pnode := Game.live_player()
		var oang := origin.angle_to_point(pnode.global_position) if pnode else 0.0
		for i in on:
			PinkDisc.launch(get_tree(), origin, oang, st.damage * st.param("outer_pct", 0.6) * Game.buff_damage_mult(), {
				"life": st.arc_time + 0.4,
				"radius": st.param("outer_rx", 310.0),
				"spin": 3.6,
				"loops": st.param("loops", 2.2) + 1.0,
				"straight": 64.0,
				"count": on,
				"index": i,
			})


func _tick_goo(delta: float) -> void:
	if not Game.owns_weapon(&"goo"):
		return
	var st := _st(&"goo")
	if st.has_flag(&"goo.burp") and _due("burp", st.param("burp_t", 1.0), delta):
		var puddles := get_tree().get_nodes_in_group("goo_puddle")
		for p in puddles:
			if p == null or not is_instance_valid(p) or not p.visible:
				continue
			var off := Vector2.from_angle(randf() * TAU) * randf_range(4.0, 18.0)
			Foes.splash(p.global_position + off, st.param("burp_px", 40.0), st.param("burp_dmg", 12.0) * Game.buff_damage_mult(), p.global_position, &"cooked")
	if st.has_flag(&"goo.trail") and _due("gtrail", 0.45, delta):
		for n in Foes.living():
			var sr: Variant = n.get("_slow_remain")
			if typeof(sr) != TYPE_FLOAT and typeof(sr) != TYPE_INT:
				continue
			if float(sr) >= 0.95:
				continue
			GooPuddle.drop(get_tree(), n.global_position, {
				"puddle_radius": st.param("trail_r", 20.0),
				"puddle_time": st.param("trail_t", 1.5),
				"slow_remain": st.slow_remain,
				"pool_dps": 0.0,
			})


func _tick_rain(delta: float) -> void:
	if not Game.owns_weapon(&"probe_rain"):
		return
	var st := _st(&"probe_rain")
	if st.has_flag(&"rain.constellation") and _due("const", st.param("const_cd", 10.0), delta):
		var pnode := Game.live_player()
		var origin := pnode.global_position if pnode else Vector2.ZERO
		var at := Foes.densest_point(origin, 400.0)
		if at.x > 900000.0:
			at = origin + Vector2(80, 0)
		var n := int(st.param("const_n", 12.0))
		for i in n:
			var p := at + Vector2.from_angle(TAU * float(i) / float(n)) * 70.0
			ProbeDart.drop(get_tree(), p, st.damage * Game.buff_damage_mult(), {"warn": 0.18, "splash": st.splash_radius})


func _tick_saucer(delta: float) -> void:
	if not Game.owns_weapon(&"saucer"):
		return
	var st := _st(&"saucer")
	if st.has_flag(&"saucer.triangle") and st.saucer_count >= 3 and _due("tri", 0.4, delta):
		_tick_triangle(st)
	if st.has_flag(&"saucer.fleet") and _due("fleet", st.param("sweep_cd", 12.0), delta):
		var origin := Game.weapon_origin(&"saucer")
		var dir := _pvel().normalized() if _pvel().length_squared() > 16.0 else Vector2.RIGHT
		var along := dir * st.param("sweep_px", 400.0)
		var steps := 8
		for i in steps:
			var tw := create_tween()
			tw.tween_interval(st.param("sweep_t", 1.5) * float(i) / float(steps))
			var at := origin + along * (float(i) / float(steps))
			tw.tween_callback(_fleet_strip.bind(at, st.damage * Game.buff_damage_mult(), st.beam_width))


func _tick_triangle(st: WeaponRuntime) -> void:
	var crafts: Array[Vector2] = []
	for n in get_tree().get_nodes_in_group("saucer_craft"):
		if n == null or not is_instance_valid(n) or not (n as CanvasItem).visible:
			continue
		if n is Node2D:
			crafts.append((n as Node2D).global_position)
		if crafts.size() >= 3:
			break
	if crafts.size() < 3:
		return
	var a := crafts[0]
	var b := crafts[1]
	var c := crafts[2]
	var dmg := st.damage * st.param("tri_pct", 0.25) * Game.buff_damage_mult()
	for n in Foes.living():
		if _in_triangle(n.global_position, a, b, c):
			Foes.hit(n, dmg, a, &"cooked")


static func _in_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1 := _tri_sign(p, a, b)
	var d2 := _tri_sign(p, b, c)
	var d3 := _tri_sign(p, c, a)
	var has_neg := d1 < 0.0 or d2 < 0.0 or d3 < 0.0
	var has_pos := d1 > 0.0 or d2 > 0.0 or d3 > 0.0
	return not (has_neg and has_pos)


static func _tri_sign(p: Vector2, a: Vector2, b: Vector2) -> float:
	return (p.x - b.x) * (a.y - b.y) - (a.x - b.x) * (p.y - b.y)


func _fleet_strip(at: Vector2, dmg: float, w: float) -> void:
	Foes.splash(at, maxf(w, 40.0), dmg, at, &"cooked")
	Vfx.sparks(at, 4)


func _draw() -> void:
	var pnode := Game.live_player()
	if pnode == null:
		return
	for w in _wires:
		var a: Vector2 = to_local(w["a"])
		var b: Vector2 = to_local(w["b"])
		draw_line(a, b, Color(0.55, 0.9, 1.0, 0.45), 1.6, true)
	if Game.owns_weapon(&"probe") and _st(&"probe").has_flag(&"probe.tether"):
		var ars := pnode.get_node_or_null("Arsenal")
		var drones: Array = []
		if ars:
			var raw: Variant = ars.get("_probe_drones")
			if raw is Array:
				drones = raw
		for i in drones.size() - 1:
			var a := Foes.as_live(drones[i])
			var b := Foes.as_live(drones[i + 1])
			if a == null or b == null:
				continue
			draw_line(to_local(a.global_position), to_local(b.global_position), Color(0.45, 0.85, 1.0, 0.35), 1.4, true)
	if Game.owns_weapon(&"cryo") and _st(&"cryo").has_flag(&"cryo.aura"):
		draw_arc(to_local(pnode.global_position), _st(&"cryo").param("aura_px", 110.0), 0.0, TAU, 36, Color(0.7, 0.9, 1.0, 0.28), 1.6, true)
