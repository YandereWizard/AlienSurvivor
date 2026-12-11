class_name TelekinesisGun
extends Node2D
## Grab nearest non-boss, lift, hurl at a dense cluster. Bosses take aura DoT. No insta-kill.

const VIOLET := Color("9B7AE8")
const VIOLET_A := Color(0.62, 0.48, 0.91, 0.28)
const VIOLET_LINE := Color(0.62, 0.48, 0.91, 0.35)

var _cd: float = 0.0
var _lifts: Array[Dictionary] = []
var _boss: Node2D
var _boss_acc: float = 0.0
var _aura: Texture2D


func _ready() -> void:
	z_index = 11
	z_as_relative = false
	if ResourceLoader.exists("res://art/weapons/telekinesis/aura.png"):
		_aura = load("res://art/weapons/telekinesis/aura.png") as Texture2D
	set_process(true)


func _exit_tree() -> void:
	_clear_lifts()
	_boss = null


func _process(delta: float) -> void:
	if Game.ufo_active or Game.live_player() == null or Game.is_dead or not Game.is_run_active:
		_clear_lifts()
		_boss = null
		return
	if get_tree() == null or get_tree().paused:
		return
	if not Game.owns_weapon(&"telekinesis"):
		_clear_lifts()
		_boss = null
		return
	var st := WeaponCatalog.resolve(&"telekinesis")
	_tick_lifts(st, delta)
	_tick_boss(st, delta)
	_cd -= delta
	if _cd <= 0.0:
		_cd = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.12)
		var p := Game.live_player()
		if p and p.has_method("companion_play_use"):
			p.companion_play_use(&"telekinesis")
		_fire(st)
	queue_redraw()


func _lift_node(g: Dictionary) -> Node2D:
	var raw: Variant = g.get("n")
	var n := Foes.as_live(raw)
	if n == null:
		_kill_lift_tween(g)
		return null
	if n.is_queued_for_deletion():
		_kill_lift_tween(g)
		return null
	if Foes.is_boss(n):
		return null
	if n.has_method("is_dying") and n.is_dying():
		return null
	return n


func _kill_lift_tween(g: Dictionary) -> void:
	var raw: Variant = g.get("tw")
	if is_instance_valid(raw) and raw is Tween:
		(raw as Tween).kill()
	g.erase("tw")


func _clear_lifts() -> void:
	for g in _lifts:
		_kill_lift_tween(g)
	_lifts.clear()


func _fire(st: WeaponRuntime) -> void:
	var origin := Game.weapon_origin(&"telekinesis")
	var r := st.attack_range
	var nearest := Foes.nearest(origin, r)
	if nearest != null and Foes.is_boss(nearest):
		_boss = nearest
		return
	_boss = null
	var n := maxi(int(st.param("grabs", 1.0)), 1)
	if st.has_flag(&"tk.crowd"):
		n += 1
	var used: Array = []
	for g in _lifts:
		var node := _lift_node(g)
		if node:
			used.append(node)
	var grabbed := 0
	for _i in n:
		var t := _nearest_liftable(origin, r, used)
		if t == null:
			break
		_start_lift(st, t, origin, grabbed == 0)
		used.append(t)
		grabbed += 1


func _nearest_liftable(from: Vector2, radius: float, exclude: Array) -> Node2D:
	var best: Node2D = null
	var best_d := radius * radius
	for n in Foes.living():
		if n in exclude or Foes.is_boss(n):
			continue
		var d := from.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func _tick_boss(st: WeaponRuntime, delta: float) -> void:
	_boss = Foes.as_live(_boss)
	if _boss == null or not Foes.is_boss(_boss):
		_boss = null
		_boss_acc = 0.0
		return
	var origin := Game.weapon_origin(&"telekinesis")
	if origin.distance_to(_boss.global_position) > st.attack_range:
		_boss = null
		_boss_acc = 0.0
		return
	_boss_acc += delta
	var every := st.param("boss_tick", 0.4)
	if _boss_acc < every:
		return
	_boss_acc = 0.0
	var tick_dmg := st.param("boss_dot", 3.0) * Game.buff_damage_mult() * (st.damage / 16.0)
	Foes.hit(_boss, tick_dmg, origin, &"electric")


func _start_lift(st: WeaponRuntime, t: Node2D, origin: Vector2, primary: bool) -> void:
	t = Foes.as_live(t)
	if t == null or Foes.is_boss(t):
		return
	if t.has_method("is_dying") and t.is_dying():
		return
	var dest := Foes.densest_point(t.global_position, 280.0)
	if dest.x > 900000.0:
		dest = origin + Vector2(80, 0)
	if st.has_flag(&"tk.puppet"):
		dest = Foes.densest_point(origin, 360.0)
		if dest.x > 900000.0:
			dest = t.global_position + Vector2(60, -10)
	var lift_t := st.param("lift_t", 0.5)
	if st.has_flag(&"tk.orbit"):
		lift_t += st.param("orbit_t", 0.4)
	if t.has_method("apply_stun"):
		t.apply_stun(lift_t + 0.35)
	var dmg := st.damage * Game.buff_damage_mult()
	if not primary:
		dmg *= st.param("crowd_pct", 0.7)
	_lifts.append({
		"n": t,
		"t": 0.0,
		"lift": lift_t,
		"from": t.global_position,
		"dest": dest,
		"dmg": dmg,
		"phase": 0,
	})
	if _lifts.size() > 6:
		var dropped: Dictionary = _lifts.pop_front()
		_kill_lift_tween(dropped)


func _tick_lifts(st: WeaponRuntime, delta: float) -> void:
	var keep: Array[Dictionary] = []
	for g in _lifts:
		var n := _lift_node(g)
		if n == null:
			continue
		g["t"] = float(g["t"]) + delta
		var lift_t := float(g["lift"])
		var phase := int(g["phase"])
		if phase == 0:
			var u := clampf(float(g["t"]) / maxf(lift_t, 0.05), 0.0, 1.0)
			var from: Vector2 = g["from"]
			if is_instance_valid(n):
				n.global_position = from + Vector2(0, -28.0 * u)
			if u >= 1.0:
				g["phase"] = 1
				g["t"] = 0.0
				if is_instance_valid(n):
					g["from"] = n.global_position
		else:
			var dest: Vector2 = g["dest"]
			var u2 := clampf(float(g["t"]) / 0.28, 0.0, 1.0)
			if is_instance_valid(n):
				n.global_position = (g["from"] as Vector2).lerp(dest, u2 * u2)
			if u2 >= 1.0:
				if is_instance_valid(n):
					_slam(st, n, dest, float(g["dmg"]))
				continue
		keep.append(g)
	_lifts = keep


func _slam(st: WeaponRuntime, n: Node2D, at: Vector2, dmg: float) -> void:
	n = Foes.as_live(n)
	if n == null or Foes.is_boss(n):
		return
	var splash := st.splash_radius if st.splash_radius > 4.0 else 36.0
	if st.has_flag(&"tk.meteor"):
		splash = st.param("meteor_px", 90.0)
		dmg *= st.param("meteor_mult", 2.0)
	var splash_dmg := dmg
	if st.has_flag(&"tk.betray"):
		splash_dmg *= 1.0 + st.param("betray_pct", 0.4)
	var land: Dictionary = WeaponCatalog.class_status(&"telekinesis", st, {})
	if st.has_flag(&"tk.fog") or st.stun_chance > 0.0:
		land["stun"] = true
		land["stun_time"] = st.param("land_stun", 0.5)
	Foes.hit(n, dmg, at, &"cooked", land)
	for o in Foes.in_radius(at, splash):
		var other := Foes.as_live(o)
		if other == null or other == n or Foes.is_boss(other):
			continue
		Foes.hit(other, splash_dmg, at, &"cooked", land)
	Vfx.explosion(at, 0.35, VIOLET)
	if st.has_flag(&"tk.pinball"):
		var nxt := Foes.nearest(at, st.param("pin_px", 140.0), [n])
		nxt = Foes.as_live(nxt)
		if nxt and not Foes.is_boss(nxt):
			Foes.hit(nxt, dmg * 0.45, at, &"cooked", land)
	if st.has_flag(&"tk.hive"):
		var i := 0
		for o in Foes.in_radius(at, 90.0):
			var other := Foes.as_live(o)
			if other == null or other == n or Foes.is_boss(other):
				continue
			other.global_position = other.global_position.move_toward(at, 50.0)
			i += 1
			if i >= 3:
				break
	if st.has_flag(&"tk.panic"):
		var panic := Foes.as_live(Foes.nearest(at, 80.0, [n]))
		if panic and not Foes.is_boss(panic) and randf() < st.param("panic_ch", 0.25) and panic.has_method("apply_stun"):
			panic.apply_stun(0.7)
	var died := false
	n = Foes.as_live(n)
	if n == null:
		died = true
	elif n.has_method("is_dying"):
		died = n.is_dying()
	elif "hp" in n:
		died = float(n.hp) <= 0.0
	if st.has_flag(&"tk.chain") and died:
		var nxt2 := _nearest_liftable(at, st.attack_range, [n])
		if nxt2:
			_start_lift(st, nxt2, at, false)


func _draw() -> void:
	var origin := to_local(Game.weapon_origin(&"telekinesis"))
	if _aura:
		draw_texture(_aura, origin - _aura.get_size() * 0.5)
	else:
		draw_arc(origin, 22.0, 0.0, TAU, 20, Color(0.62, 0.48, 0.91, 0.35), 1.4, true)
	_boss = Foes.as_live(_boss)
	if _boss:
		var bp := to_local(_boss.global_position)
		draw_arc(bp, 28.0, 0.0, TAU, 22, Color(0.62, 0.48, 0.91, 0.55), 2.0, true)
		draw_circle(bp, 14.0, VIOLET_A)
	for g in _lifts:
		var n := _lift_node(g)
		if n == null:
			continue
		var p := to_local(n.global_position)
		draw_arc(p, 18.0, 0.0, TAU, 18, Color(0.62, 0.48, 0.91, 0.55), 1.6, true)
		draw_circle(p, 10.0, VIOLET_A)
		if int(g.get("phase", 0)) == 1:
			draw_line(p, to_local(g["dest"] as Vector2), VIOLET_LINE, 1.2)
