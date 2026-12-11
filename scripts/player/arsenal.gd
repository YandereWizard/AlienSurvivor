class_name Arsenal
extends Node2D
## Non-handheld weapons: orbiting probes + floating emitters with idle/fire VFX.

## World-space orbit around Pebble. Tight r=52 read as glued-on and the old
## `rotation = ang + PI/2` flipped the sprite upside-down at the bottom of the loop.
const ORBIT_R := 120.0
const ORBIT_R_PER := 8.0
const ORBIT_R_MIN := 96.0
const ORBIT_SPIN := 1.4
const ORBIT_BOB := 2.4
const FOLDERS := {
	&"disintegrator": "res://art/weapons/disintegrator",
	&"probe": "res://art/weapons/probe",
	&"cryo": "res://art/weapons/cryo",
	&"grenade": "res://art/weapons/grenade",
	&"disc": "res://art/weapons/disc",
	&"goo": "res://art/weapons/goo",
}
const EMITTER_POS := {
	&"disintegrator": Vector2(16, -18),
	&"grenade": Vector2(16, -18),
	&"cryo": Vector2(-16, -14),
	&"disc": Vector2(-14, -20),
	&"goo": Vector2(18, -16),
}
const TINT := {
	&"disintegrator": Color("5CE0A8"),
	&"cryo": Color("8CE8FF"),
	&"grenade": Color("EF765E"),
	&"disc": Color("F48FB1"),
	&"goo": Color("8EE046"),
}

var _probe_drones: Array[Sprite2D] = []
var _emitters: Dictionary = {}
var _flashes: Dictionary = {}
var _glows: Dictionary = {}
var _cd: Dictionary = {}
var _kick: Dictionary = {}
var _orbit_t: float = 0.0
var _mist: Array[Sprite2D] = []
var _motes: Array[Sprite2D] = []
var _add_mat: CanvasItemMaterial
var _rain_sats: Array[Sprite2D] = []
var _saucers: Array[SaucerCraft] = []
var _tk: TelekinesisGun
var _shots: Dictionary = {}
var _still_t: float = 0.0


func _ready() -> void:
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rebuild()


func hush() -> void:
	for m in _mist:
		if is_instance_valid(m):
			m.queue_free()
	_mist.clear()
	for m in _motes:
		if is_instance_valid(m):
			m.visible = false
			m.queue_free()
	_motes.clear()
	for id in _flashes.keys():
		for f in _flashes[id]:
			if is_instance_valid(f):
				f.visible = false
				if f is AnimatedSprite2D:
					(f as AnimatedSprite2D).stop()


func rebuild() -> void:
	_sync_probes()
	_sync_emitter(&"disintegrator")
	_sync_emitter(&"grenade")
	_sync_emitter(&"cryo")
	_sync_emitter(&"disc")
	_sync_emitter(&"goo")
	_sync_rain()
	_sync_saucers()
	_sync_tk()
	_cd[&"probe"] = 0.0
	_cd[&"disintegrator"] = 0.0
	_cd[&"grenade"] = 0.0
	_cd[&"cryo"] = 0.0
	_cd[&"disc"] = 0.0
	_cd[&"goo"] = 0.0
	_cd[&"probe_rain"] = 0.0
	_kick[&"probe"] = 0.0
	_kick[&"disintegrator"] = 0.0
	_kick[&"grenade"] = 0.0
	_kick[&"cryo"] = 0.0
	_kick[&"disc"] = 0.0
	_kick[&"goo"] = 0.0


func _sync_probes() -> void:
	var want := 0
	if Game.owns_weapon(&"probe"):
		want = maxi(1, WeaponCatalog.resolve(&"probe").drones)
	while _probe_drones.size() < want:
		var s := Sprite2D.new()
		var path := "res://art/fx/drone.png"
		if ResourceLoader.exists("res://art/weapons/probe/drone.png"):
			path = "res://art/weapons/probe/drone.png"
		if ResourceLoader.exists(path):
			s.texture = load(path) as Texture2D
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.z_index = 5
		s.scale = Vector2(0.5, 0.5)
		s.centered = true
		s.top_level = true
		s.rotation = 0.0
		s.flip_v = false
		var glow := Sprite2D.new()
		glow.name = "Glow"
		glow.texture = s.texture
		glow.material = _add_mat
		glow.modulate = Color(0.78, 0.62, 1.0, 0.35)
		glow.scale = Vector2(1.12, 1.12)
		glow.z_index = -1
		s.add_child(glow)
		var thrust := Sprite2D.new()
		thrust.name = "Thrust"
		if ResourceLoader.exists("res://art/vfx/thrusters/vertical_thrust_01.png"):
			thrust.texture = load("res://art/vfx/thrusters/vertical_thrust_01.png") as Texture2D
			thrust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		thrust.position = Vector2(0, 10)
		thrust.z_index = -1
		s.add_child(thrust)
		_attach_flash(s, &"probe")
		add_child(s)
		_probe_drones.append(s)
	while _probe_drones.size() > want:
		var extra: Sprite2D = _probe_drones.pop_back()
		extra.queue_free()
	for s in _probe_drones:
		s.visible = want > 0


func _sync_emitter(id: StringName) -> void:
	var node: Sprite2D = _emitters.get(id)
	if not Game.owns_weapon(id) or Game.has_companion_for(id):
		if node:
			node.visible = false
		return
	if node == null:
		node = Sprite2D.new()
		var data := WeaponCatalog.get_data(id)
		var path := data.emitter_sprite if data else ""
		if path != "" and ResourceLoader.exists(path):
			node.texture = load(path) as Texture2D
		if id == &"disc":
			node.texture = PinkDisc.pod_texture()
			node.scale = Vector2(1.05, 1.05)
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.z_index = 5
		node.scale = Vector2(0.82, 0.82) if id == &"goo" else Vector2(0.5, 0.5)
		var glow := Sprite2D.new()
		glow.name = "Glow"
		glow.texture = node.texture
		glow.material = _add_mat
		glow.modulate = Color(TINT[id].r, TINT[id].g, TINT[id].b, 0.4)
		glow.scale = Vector2(1.14, 1.14)
		glow.z_index = -1
		node.add_child(glow)
		_glows[id] = glow
		_attach_flash(node, id)
		add_child(node)
		_emitters[id] = node
	node.position = EMITTER_POS[id]
	node.modulate = Color.WHITE
	node.visible = true


func _attach_flash(host: Node2D, id: StringName) -> void:
	var folder: String = FOLDERS.get(id, "")
	if folder == "" or not ResourceLoader.exists("%s/muzzle_0.png" % folder):
		return
	var flash := AnimatedSprite2D.new()
	flash.name = "Muzzle"
	flash.centered = true
	flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flash.material = _add_mat
	flash.z_index = 6
	flash.sprite_frames = FrameSheets.from_folder(folder, {
		"flash": [3, 22.0, "muzzle"],
	}, {"flash": false})
	flash.visible = false
	flash.position = Vector2(10, 0) if id != &"probe" else Vector2(0, -8)
	host.add_child(flash)
	if not flash.animation_finished.is_connected(_on_flash_done.bind(flash)):
		flash.animation_finished.connect(_on_flash_done.bind(flash))
	if not _flashes.has(id):
		_flashes[id] = []
	(_flashes[id] as Array).append(flash)


func _on_flash_done(flash: AnimatedSprite2D) -> void:
	if is_instance_valid(flash):
		flash.visible = false


func _physics_process(delta: float) -> void:
	if Game.ufo_active:
		return
	var pnode := Game.live_player()
	if pnode == null or not pnode.is_alive() or Game.is_dead:
		return
	if get_tree().paused:
		return
	_orbit_t += delta
	for id in _kick.keys():
		_kick[id] = move_toward(float(_kick[id]), 0.0, delta * 14.0)
	_place_probes()
	_tick_weapon(&"probe", delta)
	_tick_weapon(&"disintegrator", delta)
	_tick_weapon(&"grenade", delta)
	_tick_weapon(&"cryo", delta)
	_tick_weapon(&"disc", delta)
	_tick_weapon(&"goo", delta)
	_tick_weapon(&"probe_rain", delta)
	_place_rain(delta)
	_idle_fx(delta)


func orbit_radius(drone_count: int = -1) -> float:
	var n := drone_count if drone_count >= 0 else _probe_drones.size()
	return maxf(ORBIT_R_MIN, ORBIT_R + ORBIT_R_PER * float(maxi(n - 1, 0)))


func _place_probes() -> void:
	var n := _probe_drones.size()
	if n == 0:
		return
	var origin: Vector2 = Game.weapon_origin(&"probe")
	var st := WeaponCatalog.resolve(&"probe")
	var spin := st.orbit_speed if st.orbit_speed > 0.1 else ORBIT_SPIN
	var rad := orbit_radius(n)
	for i in n:
		var ang := _orbit_t * spin + TAU * float(i) / float(n)
		var dir := Vector2.from_angle(ang)
		var travel := Vector2(-dir.y, dir.x)
		var bob := sin(_orbit_t * 3.4 + float(i) * 1.1) * ORBIT_BOB
		var drone := _probe_drones[i]
		drone.top_level = true
		var pos := origin + dir * rad + Vector2(0, bob)
		if st.has_flag(&"probe.chase"):
			rad = st.param("leash_set", 240.0)
			var prey := _nearest(drone.global_position if drone.is_inside_tree() else origin, st.param("chase_px", 280.0))
			if prey:
				pos = drone.global_position.move_toward(prey.global_position, 90.0) if drone.is_inside_tree() else prey.global_position
				if pos.distance_to(origin) > rad:
					pos = origin + (pos - origin).normalized() * rad
		drone.global_position = pos
		drone.rotation = clampf(travel.x * 0.04, -0.12, 0.12)
		drone.flip_v = false
		drone.flip_h = travel.x < 0.0
		var glow := drone.get_node_or_null("Glow") as Sprite2D
		if glow:
			glow.modulate.a = 0.28 + 0.22 * (0.5 + 0.5 * sin(_orbit_t * 5.0 + float(i)))
		var th := drone.get_node_or_null("Thrust") as Sprite2D
		if th:
			th.modulate.a = 0.55 + 0.45 * sin(_orbit_t * 14.0 + float(i))


func _idle_fx(delta: float) -> void:
	for id in [&"disintegrator", &"grenade", &"cryo", &"disc", &"goo"]:
		var s: Sprite2D = _emitters.get(id)
		if s == null or not s.visible:
			continue
		var base: Vector2 = EMITTER_POS.get(id, Vector2.ZERO)
		var kick := float(_kick.get(id, 0.0))
		var bob := sin(_orbit_t * 3.0 + float(id.hash() % 7)) * 2.0
		s.position = base + Vector2(-kick if id == &"disintegrator" or id == &"grenade" or id == &"goo" else kick * 0.4, bob)
		var glow := s.get_node_or_null("Glow") as Sprite2D
		if glow:
			var pulse := 0.5 + 0.5 * sin(_orbit_t * (4.2 if id == &"disintegrator" else 2.6))
			glow.modulate.a = lerpf(0.22, 0.55, pulse)
			glow.scale = Vector2.ONE * lerpf(1.08, 1.22, pulse)
	if Game.owns_weapon(&"cryo"):
		_tick_mist(delta)
	_tick_motes(delta)


func _tick_mist(_delta: float) -> void:
	var emitter: Sprite2D = _emitters.get(&"cryo")
	if emitter == null or not emitter.visible:
		return
	if _mist.size() < 3 and randf() < 0.08:
		var m := Sprite2D.new()
		if ResourceLoader.exists("res://art/weapons/cryo/mist.png"):
			m.texture = load("res://art/weapons/cryo/mist.png") as Texture2D
		m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		m.z_index = 4
		m.scale = Vector2(0.7, 0.7)
		m.modulate = Color(0.8, 0.95, 1.0, 0.7)
		add_child(m)
		m.global_position = emitter.global_position + Vector2(randf_range(-4, 4), 2)
		_mist.append(m)
		var dest := m.global_position + Vector2(randf_range(-6, 6), randf_range(-16, -8))
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", dest, 0.45)
		tw.parallel().tween_property(m, "modulate:a", 0.0, 0.45)
		tw.tween_callback(func() -> void:
			if is_instance_valid(m):
				_mist.erase(m)
				m.queue_free()
		)


func _tick_motes(_delta: float) -> void:
	var cap := 6
	if _motes.size() >= cap:
		return
	for id in [&"disintegrator", &"grenade", &"cryo", &"disc", &"goo"]:
		if not Game.owns_weapon(id):
			continue
		if _motes.size() >= cap:
			return
		if randf() > 0.07:
			continue
		var host: Sprite2D = _emitters.get(id)
		if host == null or not host.visible:
			continue
		var m := Sprite2D.new()
		var tex := "res://art/vfx/spark.png"
		if id == &"cryo" and ResourceLoader.exists("res://art/weapons/cryo/mist.png"):
			tex = "res://art/weapons/cryo/mist.png"
		if ResourceLoader.exists(tex):
			m.texture = load(tex) as Texture2D
		m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		m.material = _add_mat
		m.z_index = 4
		m.scale = Vector2(0.28, 0.28) if id == &"disintegrator" else Vector2(0.34, 0.34)
		m.modulate = TINT[id]
		m.modulate.a = 0.7
		add_child(m)
		var ang := randf() * TAU
		var r := randf_range(10.0, 18.0)
		m.global_position = host.global_position + Vector2.from_angle(ang) * r
		_motes.append(m)
		var dest := host.global_position + Vector2.from_angle(ang + 1.6).normalized() * (r + 6.0)
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", dest, 0.38)
		tw.parallel().tween_property(m, "modulate:a", 0.0, 0.38)
		tw.tween_callback(func() -> void:
			if is_instance_valid(m):
				_motes.erase(m)
				m.queue_free()
		)


func _tick_weapon(id: StringName, delta: float) -> void:
	if not Game.owns_weapon(id):
		return
	_cd[id] = float(_cd.get(id, 0.0)) - delta
	if float(_cd[id]) > 0.0:
		return
	var st := WeaponCatalog.resolve(id)
	var origin := Game.weapon_origin(id)
	var target: Node2D
	if id == &"probe":
		if _probe_drones.is_empty():
			return
		var rate := st.fire_rate * Game.buff_fire_mult()
		if Game.live_player() and _pvel().length_squared() < 40.0:
			_still_t += 1.0 / 60.0
		else:
			_still_t = maxf(_still_t - 0.3, 0.0)
		if st.has_flag(&"probe.sentry") and _still_t >= st.param("sentry_still", 0.5):
			rate *= st.param("sentry_rate", 2.2)
			st.damage *= 1.0 + st.param("sentry_pct", 0.3)
		_cd[id] = 1.0 / maxf(rate, 0.1)
		_kick[id] = 3.0
		_notify_use(id)
		for drone in _probe_drones:
			_fire_probe_burst(drone, st)
		return
	var host := Foes.as_live(_emitters.get(id))
	if not Game.has_companion_for(id) and host:
		origin = host.global_position
	if id == &"grenade":
		var land := _cluster_point(origin, st.attack_range)
		if st.has_flag(&"grenade.random"):
			var rnd := Foes.nearest(origin + Vector2(randf_range(-80, 80), randf_range(-80, 80)), st.attack_range)
			if rnd:
				land = rnd.global_position
		if land.x > 900000.0:
			return
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_kick[id] = 4.0
		_notify_use(id)
		if st.has_flag(&"grenade.carpet") and Game.live_player():
			var dir := _pvel().normalized() if _pvel().length_squared() > 16.0 else Vector2.RIGHT
			var n := int(st.param("carpet_n", 4.0))
			var gap := st.param("carpet_gap", 60.0)
			for i in n:
				_fire_grenades(st, origin, origin + dir * gap * float(i + 1), host)
			return
		_fire_grenades(st, origin, land, host)
		return
	if id == &"goo":
		var land_g := _cluster_point(origin, st.attack_range)
		if land_g.x > 900000.0:
			var near_g := Foes.nearest(origin, st.attack_range)
			if near_g:
				land_g = near_g.global_position
		if land_g.x > 900000.0:
			return
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_kick[id] = 3.5
		_notify_use(id)
		_fire_goo(st, origin, land_g, host)
		return
	if id == &"probe_rain":
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_notify_use(id)
		_fire_rain(st)
		return
	if id == &"disc":
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_kick[id] = 3.0
		_notify_use(id)
		_fire_discs(st, origin, host)
		return
	if id == &"disintegrator":
		target = Foes.as_live(_strongest_or_nearest(origin, st.attack_range))
	else:
		target = Foes.as_live(_nearest(origin, st.attack_range))
	if target == null:
		return
	_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
	_kick[id] = 5.0 if id == &"disintegrator" else 3.5
	_notify_use(id)
	if id == &"cryo":
		_shots[&"cryo"] = int(_shots.get(&"cryo", 0)) + 1
		var n := clampi(st.burst_count, 1, 6)
		var fan := st.has_flag(&"cryo.fan")
		for i in n:
			var dest := target.global_position
			if n > 1:
				var spread := st.param("spread_deg", 10.0)
				if st.params.has("spread_deg_set"):
					spread = st.param("spread_deg_set", 60.0)
				var side := float(i) - float(n - 1) * 0.5
				var ang := (dest - origin).angle() + deg_to_rad(spread) * side / maxf(float(n - 1), 1.0)
				dest = origin + Vector2.from_angle(ang) * origin.distance_to(target.global_position)
			var dmg_m := st.param("fan_pct", 0.7) if fan else 1.0
			_fire_bolt(id, st, origin, target, host, dest, dmg_m)
		if st.has_flag(&"cryo.trail"):
			var fh := get_parent().get_node_or_null("FlagHost")
			if fh and fh.has_method("_frost_patch"):
				fh._frost_patch(target.global_position, st.param("trail_px", 40.0), st.param("trail_t", 1.5), st.param("trail_slow", 0.75))
		return
	_fire_bolt(id, st, origin, target, host)


func _fire_bolt(id: StringName, st: WeaponRuntime, origin: Vector2, target: Node2D, host: Node2D = null, dest: Vector2 = Vector2.ZERO, dmg_mult: float = 1.0) -> void:
	var data := WeaponCatalog.get_data(id)
	var effect := data.kill_effect_id if data else &"electric"
	var tier := 1.0
	if st.bolt_scale > 1.0:
		tier = st.bolt_scale
	elif Game.path_rank(id, &"damage") >= 6 or Game.path_rank(id, &"blast") >= 6 or Game.path_rank(id, &"drones") >= 6 or Game.path_rank(id, &"pierce") >= 6:
		tier = 1.55
	elif Game.path_rank(id, &"damage") >= 3 or Game.path_rank(id, &"blast") >= 3 or Game.path_rank(id, &"drones") >= 3 or Game.path_rank(id, &"pierce") >= 3:
		tier = 1.25
	var opts := {
		"kind": id,
		"effect": effect,
		"slow": 1.6 if id == &"cryo" else 0.0,
		"pierce": st.pierce,
		"splash": st.splash_radius,
		"scale": (1.35 if id == &"disintegrator" else 1.0) * maxf(st.bolt_scale, 1.0) * (1.0 if st.bolt_scale > 1.0 else tier * 0.85 + 0.15),
		"life": 0.7 if id == &"disintegrator" else 0.55,
		"status": _status(id, st),
		"tier": tier,
		"rico": st.has_flag(&"cryo.rico"),
		"rico_n": st.param("rico_n", 3.0),
		"rico_px": st.param("rico_px", 160.0),
	}
	if id == &"cryo" and st.has_flag(&"cryo.deep") and int(_shots.get(&"cryo", 0)) % int(st.param("deep_every", 6.0)) == 0:
		opts["splash"] = st.param("deep_px", 80.0)
		var stt: Dictionary = opts.get("status", {}) as Dictionary
		stt["freeze"] = true
		opts["status"] = stt
	if dest != Vector2.ZERO:
		opts["dir"] = (dest - origin).normalized()
	var sfx := &"zap_shot"
	if id == &"disintegrator":
		AudioMgr.play(&"disintegrate_charge", 0.06, -8.0)
		sfx = &"disintegrate"
	elif id == &"cryo":
		sfx = &"cryo_shot"
	elif id == &"probe":
		sfx = &"probe_shot"
	AudioMgr.play(sfx, 0.1, -6.0)
	_play_muzzle(id, host, target, tier)
	Bolt.spawn(get_tree(), origin, target, st.damage * dmg_mult * Game.buff_damage_mult(), st.projectile_speed, opts)
	if st.double_shot:
		var opts2 := opts.duplicate()
		Bolt.spawn(get_tree(), origin + Vector2(0, 10), target, st.damage * Game.buff_damage_mult() * 0.7, st.projectile_speed, opts2)


func _fire_probe_burst(drone: Node2D, st: WeaponRuntime) -> void:
	if drone == null or not is_instance_valid(drone):
		return
	var n := clampi(st.burst_count, 1, 8)
	var live := maxi(_probe_drones.size(), 1)
	if live * n > 24:
		n = maxi(2, int(floor(24.0 / float(live))))
	var base := randf_range(-0.08, 0.08)
	var origin := drone.global_position
	var dmg := st.damage * Game.buff_damage_mult()
	var spd := st.projectile_speed
	var opts := {
		"kind": &"probe",
		"effect": WeaponCatalog.effect_of(&"probe"),
		"pierce": st.pierce,
		"status": _status(&"probe", st),
		"home": false,
		"life": 0.45,
		"tier": 1.0,
		"scale": 0.85,
	}
	AudioMgr.play(&"probe_shot", 0.1, -8.0)
	_play_muzzle(&"probe", drone, null, 1.0)
	var aim := Foes.nearest(origin, st.attack_range)
	if st.has_flag(&"probe.scanner"):
		for foe in Foes.living():
			var mv: Variant = foe.get("_marked")
			if typeof(mv) == TYPE_BOOL and bool(mv):
				aim = foe
				break
	for i in n:
		var ang := base + TAU * float(i) / float(n) + randf_range(-0.1, 0.1)
		if aim:
			ang = (aim.global_position - origin).angle() + randf_range(-0.12, 0.12)
		var shot := opts.duplicate()
		shot["dir"] = Vector2.from_angle(ang)
		var dd := dmg
		if st.has_flag(&"probe.rail") and i == n - 1:
			dd *= st.param("rail_mult", 3.5)
			shot["pierce"] = 12
			shot["scale"] = 1.15
		if st.has_flag(&"probe.splinter"):
			shot["splinter"] = true
			shot["splinter_pct"] = st.param("splinter_pct", 0.5)
		Bolt.spawn(get_tree(), origin, null, dd, spd, shot)


func _fire_grenades(st: WeaponRuntime, origin: Vector2, land: Vector2, host: Node2D) -> void:
	var n := clampi(st.grenade_count, 1, 5)
	AudioMgr.play(&"grenade_thump", 0.06, -12.0)
	Vfx.muzzle_bloom(&"grenade", origin)
	_play_muzzle(&"grenade", host, null, 1.0)
	_shots[&"grenade"] = int(_shots.get(&"grenade", 0)) + 1
	var splash := st.splash_radius
	if splash < 8.0:
		splash = 70.0
	var dmg := st.damage * Game.buff_damage_mult()
	if st.has_flag(&"grenade.bigone") and int(_shots[&"grenade"]) % int(st.param("big_every", 5.0)) == 0:
		dmg *= st.param("big_mult", 4.0)
		splash = st.param("big_px", 220.0)
	var opts := {
		"arc": st.arc_time,
		"blink": st.blink_time,
		"knock": st.knock_force,
		"pool_time": st.pool_time,
		"pool_tick": st.pool_tick,
		"pool_dps": st.pool_dps,
		"prox": st.has_flag(&"grenade.prox"),
		"prox_px": st.param("prox_px", 50.0),
		"sticky": st.has_flag(&"grenade.sticky"),
		"sticky_mult": st.param("sticky_mult", 2.0),
		"cluster": st.has_flag(&"grenade.cluster"),
		"bomblets": st.param("bomblets", 3.0),
		"bomblet_pct": st.param("bomblet_pct", 0.35),
		"bomblet_px": st.param("bomblet_px", 40.0),
		"bomblet_spread": st.param("bomblet_spread", 80.0),
		"shrapnel": st.has_flag(&"grenade.shrapnel"),
		"shards": st.param("shards", 8.0),
		"shard_px": st.param("shard_px", 140.0),
		"shard_pct": st.param("shard_pct", 0.30),
		"pool_scale": st.param("pool_scale", 1.0),
		"react": st.has_flag(&"grenade.react"),
		"chain_pct": st.param("chain_pct", 0.4),
		"chain_px": st.param("chain_px", 60.0),
		"chain_left": st.param("chain_cap", 3.0),
		"collide_dmg": st.param("collide_dmg", 10.0) if st.has_flag(&"grenade.concussive") else 0.0,
	}
	for i in n:
		var dest := land
		if n > 1:
			var side := float(i) - float(n - 1) * 0.5
			var along := (land - origin)
			if along.length_squared() < 16.0:
				along = Vector2.RIGHT * 80.0
			var perp := Vector2(-along.y, along.x).normalized()
			dest = land + perp * side * 46.0 + along.normalized() * side * 8.0
			opts = opts.duplicate()
			opts["arc"] = st.arc_time + side * 0.04
		Grenade.launch(get_tree(), origin, dest, dmg, splash, opts)


func _fire_goo(st: WeaponRuntime, origin: Vector2, land: Vector2, host: Node2D) -> void:
	var n := clampi(st.blob_count, 1, 5)
	AudioMgr.play(&"grenade_thump", 0.08, -16.0)
	_play_muzzle(&"goo", host, null, 1.0)
	var dmg := st.damage * Game.buff_damage_mult()
	var opts := {
		"arc": 0.4,
		"splash": 16.0,
		"puddle_radius": st.puddle_radius,
		"puddle_time": st.pool_time,
		"pool_tick": st.pool_tick,
		"pool_dps": st.pool_dps,
		"slow_remain": st.slow_remain,
		"stuck_bonus": st.stuck_bonus,
		"acid": st.acid or st.has_flag(&"goo.acid"),
		"bounce": st.has_flag(&"goo.bounce"),
		"bounce_px": st.param("bounce_px", 40.0),
		"merge": st.has_flag(&"goo.merge"),
		"merge_max": st.param("merge_max", 150.0),
		"magnet": st.has_flag(&"goo.magnet"),
		"magnet_px": st.param("magnet", 40.0),
		"root": st.has_flag(&"goo.root"),
		"lagoon": st.has_flag(&"goo.lagoon"),
		"lagoon_r": st.param("lagoon_r", 100.0),
		"lagoon_mult": st.param("lagoon_mult", 3.0),
		"lagoon_t": st.param("lagoon_t", 10.0),
	}
	_shots[&"goo"] = int(_shots.get(&"goo", 0)) + 1
	if st.has_flag(&"goo.hose"):
		dmg *= st.param("hose_pct", 0.25)
	if st.has_flag(&"goo.mortar") and int(_shots[&"goo"]) % int(st.param("glob_every", 3.0)) == 0:
		dmg *= st.param("glob_mult", 3.0)
		opts["puddle_radius"] = st.param("glob_r", 140.0)
	for i in n:
		var dest := land
		if n > 1:
			var along := land - origin
			if along.length_squared() < 16.0:
				along = Vector2.RIGHT * 80.0
			var dist := along.length()
			var ang := along.angle()
			var side := float(i) - float(n - 1) * 0.5
			if st.has_flag(&"goo.fan"):
				var spread := deg_to_rad(st.param("spread_deg", 25.0))
				var u := 0.0 if n <= 1 else float(i) / float(n - 1) - 0.5
				dest = origin + Vector2.from_angle(ang + u * spread) * dist
			else:
				var perp := Vector2(-along.y, along.x).normalized()
				dest = land + perp * side * 38.0 + along.normalized() * side * 6.0
			opts = opts.duplicate()
			opts["arc"] = 0.4 + side * 0.03
		GooBlob.launch(get_tree(), origin, dest, dmg, opts)


func _fire_rain(st: WeaponRuntime) -> void:
	var origins: Array[Vector2] = []
	for sat in _rain_sats:
		if sat and is_instance_valid(sat) and sat.visible:
			origins.append(sat.global_position)
	if origins.is_empty():
		origins.append(global_position)
	for origin in origins:
		_fire_rain_from(st, origin)


func _fire_rain_from(st: WeaponRuntime, origin: Vector2) -> void:
	var n := clampi(st.dart_count, 1, 6)
	var used: Array[Node2D] = []
	var dmg := st.damage * Game.buff_damage_mult()
	for i in n:
		var t: Node2D
		if st.has_flag(&"rain.seek") or st.homing:
			t = Foes.strongest(origin, st.attack_range, used)
			if t == null:
				t = _nearest(origin, st.attack_range, used)
		else:
			t = _nearest(origin, st.attack_range, used)
		if t == null:
			break
		used.append(t)
		var warn := st.param("warn", 0.35)
		if st.params.has("warn_set"):
			warn = st.param("warn_set", 0.25)
		_shots[&"probe_rain"] = int(_shots.get(&"probe_rain", 0)) + 1
		var splash := st.splash_radius if st.splash_radius > 8.0 else 40.0
		var dd := dmg
		var mega := st.has_flag(&"rain.mega") or st.has_flag(&"rain.meteor")
		var every := int(st.param("mega_every", 4.0))
		if st.params.has("mega_every_set"):
			every = int(st.param("mega_every_set", 3.0))
		if mega and every > 0 and int(_shots[&"probe_rain"]) % every == 0:
			dd *= st.param("mega_mult", 3.0)
			splash = st.param("mega_px", 100.0)
		var mark := t.global_position
		if st.has_flag(&"rain.salvo") and n > 1:
			var move := Vector2.RIGHT
			if is_instance_valid(t) and t is CharacterBody2D:
				var vel := (t as CharacterBody2D).velocity
				if vel.length_squared() > 4.0:
					move = vel.normalized()
			if is_instance_valid(t):
				mark = t.global_position + move * st.param("salvo_gap", 50.0) * float(i)
		if is_instance_valid(t) and st.has_flag(&"rain.lock") and (t.is_in_group("boss") or (t.has_method("is_elite") and t.is_elite())):
			dd *= 1.0 + st.param("lock_pct", 0.50)
		ProbeDart.drop(get_tree(), mark, dd, {
			"warn": warn,
			"splash": splash,
			"crit": st.crit_chance,
			"uplink": st.uplink or st.has_flag(&"rain.uplink"),
			"ring": st.has_flag(&"rain.ring"),
			"ring_px": st.param("ring_px", 90.0),
			"ring_pct": st.param("ring_pct", 0.40),
			"after": st.has_flag(&"rain.after"),
			"after_t": st.param("after_t", 1.5),
			"after_dps": st.param("after_dps", 12.0),
			"mega": mega and every > 0 and int(_shots[&"probe_rain"]) % every == 0,
			"meteor": st.has_flag(&"rain.meteor"),
			"knock": st.param("mega_knock", 100.0) if mega else 0.0,
			"guide": st.has_flag(&"rain.lead"),
		})


func _make_rain_sat() -> Sprite2D:
	var sat := Sprite2D.new()
	if ResourceLoader.exists("res://art/weapons/probe_rain/sat.png"):
		sat.texture = load("res://art/weapons/probe_rain/sat.png") as Texture2D
	sat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sat.z_index = 7
	sat.centered = true
	sat.scale = Vector2(0.95, 0.95)
	var glow := Sprite2D.new()
	glow.name = "Glow"
	glow.texture = sat.texture
	glow.material = _add_mat
	glow.modulate = Color(0.4, 0.85, 1.0, 0.35)
	glow.scale = Vector2(1.12, 1.12)
	glow.z_index = -1
	sat.add_child(glow)
	add_child(sat)
	return sat


func _sync_rain() -> void:
	var want := 0
	if Game.owns_weapon(&"probe_rain"):
		want = maxi(1, int(WeaponCatalog.resolve(&"probe_rain").param("sats", 1.0)))
	while _rain_sats.size() < want:
		_rain_sats.append(_make_rain_sat())
	while _rain_sats.size() > want:
		var extra: Sprite2D = _rain_sats.pop_back()
		if extra:
			extra.queue_free()
	for sat in _rain_sats:
		if sat:
			sat.visible = want > 0
	if want > 0:
		_cd[&"probe_rain"] = 0.0


func _place_rain(_delta: float) -> void:
	if _rain_sats.is_empty():
		return
	var offsets: Array[Vector2] = [Vector2(22.0, -46.0), Vector2(-22.0, -46.0), Vector2(0.0, -58.0)]
	var bob := sin(_orbit_t * 2.6) * 3.0
	var origin := Game.weapon_origin(&"probe_rain") if Game.has_companion_for(&"probe_rain") else global_position
	var companion := Game.has_companion_for(&"probe_rain")
	for i in _rain_sats.size():
		var sat := _rain_sats[i]
		if sat == null or not is_instance_valid(sat) or not sat.visible:
			continue
		var off: Vector2 = offsets[i % offsets.size()]
		if companion:
			sat.global_position = origin + Vector2(off.x * 0.55, -22.0 + bob + off.y * 0.15)
		else:
			sat.position = off + Vector2(0, bob)
		sat.rotation = sin(_orbit_t * 1.4 + float(i)) * 0.08
		var glow := sat.get_node_or_null("Glow") as Sprite2D
		if glow:
			glow.modulate.a = 0.28 + 0.22 * (0.5 + 0.5 * sin(_orbit_t * 5.0 + float(i)))


func _sync_saucers() -> void:
	var want := 0
	if Game.owns_weapon(&"saucer"):
		want = maxi(1, WeaponCatalog.resolve(&"saucer").saucer_count)
	while _saucers.size() < want:
		var s := SaucerCraft.new()
		s.index = _saucers.size()
		add_child(s)
		_saucers.append(s)
	while _saucers.size() > want:
		var extra: SaucerCraft = _saucers.pop_back()
		extra.queue_free()
	for i in _saucers.size():
		_saucers[i].index = i
		_saucers[i].of = want
		_saucers[i].visible = want > 0


func _sync_tk() -> void:
	var want := Game.owns_weapon(&"telekinesis")
	if not want:
		if _tk:
			_tk.visible = false
			_tk.set_process(false)
		return
	if _tk == null:
		_tk = TelekinesisGun.new()
		_tk.name = "Telekinesis"
		add_child(_tk)
	_tk.visible = true
	_tk.set_process(true)


func _notify_use(id: StringName) -> void:
	var p := Game.live_player()
	if p and p.has_method("companion_play_use"):
		p.companion_play_use(id)


func force_fire(id: StringName) -> void:
	_cd[id] = 0.0
	_tick_weapon(id, 0.0)


func _disc_opts(st: WeaponRuntime, extra: Dictionary = {}) -> Dictionary:
	var opts := {
		"life": st.arc_time if st.arc_time > 0.4 else 2.8,
		"pierce": st.pierce,
		"radius": st.orbit_radius if st.orbit_radius > 40.0 else PinkDisc.ORBIT_RX,
		"spin": st.orbit_speed if st.orbit_speed > 1.5 else 4.0,
		"loops": st.param("loops", 2.2),
		"straight": st.param("straight", 56.0),
		"hit_cd": st.param("hit_cd", 0.14),
		"speed": st.projectile_speed if st.projectile_speed > 40.0 else 240.0,
		"bolt_scale": st.bolt_scale,
		"breathe": st.has_flag(&"disc.breathe"),
		"breathe_lo": st.param("breathe_lo", 140.0),
		"breathe_hi": st.param("breathe_hi", 270.0),
		"breathe_t": st.param("breathe_t", 3.0),
		"drift": st.has_flag(&"disc.drift"),
		"drift_px": st.param("drift_px", 60.0),
		"roam": st.has_flag(&"disc.roam"),
		"roam_px": st.param("roam_px", 350.0),
		"spin_up": st.has_flag(&"disc.spin"),
		"spin_pct": st.param("spin_pct", 0.08),
		"spin_cap": st.param("spin_cap", 0.40),
		"bounce": st.has_flag(&"disc.bounce"),
		"rim_knock": st.param("rim_knock", 60.0),
		"vacuum": st.has_flag(&"disc.vacuum"),
		"razor": st.has_flag(&"disc.razor"),
		"crit": st.crit_chance,
		"crit_mult": st.param("crit_mult", 2.5),
	}
	for k in extra.keys():
		opts[k] = extra[k]
	return opts


func _disc_aim(origin: Vector2, st: WeaponRuntime) -> float:
	var tgt := _nearest(origin, st.attack_range)
	if tgt:
		return origin.angle_to_point(tgt.global_position)
	var pebble := Game.live_player()
	if pebble is Pebble9 and (pebble as Pebble9)._flip:
		return PI
	var vel := _pvel()
	if vel.length_squared() > 16.0:
		return vel.angle()
	return 0.0


func _fire_discs(st: WeaponRuntime, origin: Vector2, host: Node2D) -> void:
	var n := clampi(st.burst_count, 1, 6)
	AudioMgr.play(&"disc_throw", 0.06, -10.0)
	_play_muzzle(&"disc", host, null, 1.0)
	Vfx.muzzle_bloom(&"disc", origin)
	var dmg := st.damage * Game.buff_damage_mult()
	var base_ang := _disc_aim(origin, st)
	for i in n:
		PinkDisc.launch(get_tree(), origin, base_ang, dmg, _disc_opts(st, {"count": n, "index": i}))


func _cluster_point(from: Vector2, radius: float) -> Vector2:
	var best: Node2D = null
	var best_score := -1.0
	var r2 := radius * radius
	var foes: Array = get_tree().get_nodes_in_group("enemies")
	for n in foes:
		if n == null or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		var d2: float = from.distance_squared_to(n.global_position)
		if d2 > r2:
			continue
		var near := 1
		for o in foes:
			if o == n or o == null or not is_instance_valid(o):
				continue
			if n.global_position.distance_squared_to(o.global_position) < 78.0 * 78.0:
				near += 1
		var score := float(near) * 10000.0 - d2
		if score > best_score:
			best_score = score
			best = Foes.as_live(n)
	if best == null:
		return Vector2(1000000, 1000000)
	return best.global_position


func _play_muzzle(id: StringName, host: Node2D, target: Node2D, tier: float) -> void:
	var flash: AnimatedSprite2D = null
	if host:
		flash = host.get_node_or_null("Muzzle") as AnimatedSprite2D
	if flash == null:
		var list: Array = _flashes.get(id, [])
		for f in list:
			if is_instance_valid(f):
				flash = f
				break
	if flash == null:
		return
	if is_instance_valid(target) and is_instance_valid(host):
		flash.rotation = (target.global_position - host.global_position).angle()
	flash.visible = true
	flash.scale = Vector2.ONE * clampf(tier, 1.0, 1.8)
	flash.modulate = Color(1, 1, 1, 1)
	flash.play("flash")
	flash.frame = 0
	if id == &"disintegrator" or id == &"cryo":
		var grow := 1.25 if id == &"disintegrator" else 1.15
		flash.scale = Vector2.ONE * clampf(tier, 1.0, 1.8) * 0.72
		var tw := flash.create_tween()
		tw.tween_property(flash, "scale", Vector2.ONE * clampf(tier, 1.0, 1.8) * grow, 0.06)
		if host:
			Vfx.muzzle_bloom(id, host.global_position)


func _status(id: StringName, st: WeaponRuntime) -> Dictionary:
	var s := {}
	if id == &"probe":
		s["mark"] = randf() < st.mark_chance
	if id == &"disintegrator":
		s["disintegrate"] = randf() < st.disintegrate_chance
	if id == &"cryo":
		s["freeze"] = randf() < st.freeze_chance
		s["slow"] = 2.0
		if st.has_flag(&"cryo.bite"):
			s["frostbite_dps"] = st.param("frostbite_dps", 3.0)
			s["frostbite_t"] = st.param("frostbite_t", 3.0)
	if id == &"probe" and st.has_flag(&"probe.tag"):
		s["mark"] = randf() < st.mark_chance
	return WeaponCatalog.class_status(id, st, s)


func _pvel() -> Vector2:
	var body := Game.live_body()
	return body.velocity if body else Vector2.ZERO


func _nearest(from: Vector2, radius: float, exclude: Array[Node2D] = []) -> Node2D:
	var best: Node2D = null
	var best_d := radius * radius
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n in exclude:
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		var d: float = from.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best = Foes.as_live(n)
	return best


func _strongest_or_nearest(from: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_hp := -1.0
	var best_d := radius * radius
	var r2 := radius * radius
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		var d: float = from.distance_squared_to(n.global_position)
		if d > r2:
			continue
		var hp := float(n.hp) if "hp" in n else 0.0
		if hp > best_hp or (is_equal_approx(hp, best_hp) and d < best_d):
			best_hp = hp
			best_d = d
			best = Foes.as_live(n)
	return best
