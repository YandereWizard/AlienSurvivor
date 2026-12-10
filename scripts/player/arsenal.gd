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
var _rain_sat: Sprite2D
var _saucers: Array[SaucerCraft] = []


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
	if not Game.owns_weapon(id):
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
	if Game.player == null or not Game.player.is_alive() or Game.is_dead:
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
	var player := Game.player as Node2D
	var origin: Vector2 = player.global_position if player and is_instance_valid(player) else global_position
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
		drone.global_position = origin + dir * rad + Vector2(0, bob)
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
	var origin := global_position
	var target: Node2D
	if id == &"probe":
		if _probe_drones.is_empty():
			return
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_kick[id] = 3.0
		for drone in _probe_drones:
			_fire_probe_burst(drone, st)
		return
	var host: Node2D = _emitters.get(id)
	origin = host.global_position if host else global_position
	if id == &"grenade":
		var land := _cluster_point(origin, st.attack_range)
		if land.x > 900000.0:
			return
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_kick[id] = 4.0
		_fire_grenades(st, origin, land, host)
		return
	if id == &"goo":
		var land_g := _cluster_point(origin, st.attack_range)
		if land_g.x > 900000.0:
			return
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_kick[id] = 3.5
		_fire_goo(st, origin, land_g, host)
		return
	if id == &"probe_rain":
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_fire_rain(st)
		return
	if id == &"disc":
		_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		_kick[id] = 3.0
		_fire_discs(st, origin, host)
		return
	if id == &"disintegrator":
		target = _strongest_or_nearest(origin, st.attack_range)
	else:
		target = _nearest(origin, st.attack_range)
	if target == null:
		return
	_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
	_kick[id] = 5.0 if id == &"disintegrator" else 3.5
	_fire_bolt(id, st, origin, target, host)


func _fire_bolt(id: StringName, st: WeaponRuntime, origin: Vector2, target: Node2D, host: Node2D = null) -> void:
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
	}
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
	Bolt.spawn(get_tree(), origin, target, st.damage * Game.buff_damage_mult(), st.projectile_speed, opts)
	if st.double_shot:
		var opts2 := opts.duplicate()
		Bolt.spawn(get_tree(), origin + Vector2(0, 10), target, st.damage * Game.buff_damage_mult() * 0.7, st.projectile_speed, opts2)


func _fire_probe_burst(drone: Node2D, st: WeaponRuntime) -> void:
	if drone == null or not is_instance_valid(drone):
		return
	var n := clampi(st.burst_count, 2, 5)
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
	for i in n:
		var ang := base + TAU * float(i) / float(n) + randf_range(-0.1, 0.1)
		var shot := opts.duplicate()
		shot["dir"] = Vector2.from_angle(ang)
		Bolt.spawn(get_tree(), origin, null, dmg, spd, shot)


func _fire_grenades(st: WeaponRuntime, origin: Vector2, land: Vector2, host: Node2D) -> void:
	var n := clampi(st.grenade_count, 1, 3)
	AudioMgr.play(&"grenade_thump", 0.06, -12.0)
	Vfx.muzzle_bloom(&"grenade", origin)
	_play_muzzle(&"grenade", host, null, 1.0)
	var dmg := st.damage * Game.buff_damage_mult()
	var splash := st.splash_radius
	if splash < 8.0:
		splash = 70.0
	var opts := {
		"arc": st.arc_time,
		"blink": st.blink_time,
		"knock": st.knock_force,
		"pool_time": st.pool_time,
		"pool_tick": st.pool_tick,
		"pool_dps": st.pool_dps,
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
		"acid": st.acid,
	}
	for i in n:
		var dest := land
		if n > 1:
			var side := float(i) - float(n - 1) * 0.5
			var along := land - origin
			if along.length_squared() < 16.0:
				along = Vector2.RIGHT * 80.0
			var perp := Vector2(-along.y, along.x).normalized()
			dest = land + perp * side * 38.0 + along.normalized() * side * 6.0
			opts = opts.duplicate()
			opts["arc"] = 0.4 + side * 0.03
		GooBlob.launch(get_tree(), origin, dest, dmg, opts)


func _fire_rain(st: WeaponRuntime) -> void:
	var n := clampi(st.dart_count, 1, 4)
	var origin := _rain_sat.global_position if _rain_sat else global_position
	var used: Array[Node2D] = []
	var dmg := st.damage * Game.buff_damage_mult()
	for i in n:
		var t: Node2D
		if st.homing:
			t = _strongest_or_nearest(origin, st.attack_range)
			if t in used:
				t = _nearest(origin, st.attack_range, used)
		else:
			t = _nearest(origin, st.attack_range, used)
		if t == null:
			break
		used.append(t)
		ProbeDart.drop(get_tree(), t.global_position, dmg, {
			"warn": 0.35,
			"splash": st.splash_radius if st.splash_radius > 8.0 else 28.0,
			"crit": st.crit_chance,
			"uplink": st.uplink,
		})


func _sync_rain() -> void:
	var want := Game.owns_weapon(&"probe_rain")
	if not want:
		if _rain_sat:
			_rain_sat.visible = false
		return
	if _rain_sat == null:
		_rain_sat = Sprite2D.new()
		if ResourceLoader.exists("res://art/weapons/probe_rain/sat.png"):
			_rain_sat.texture = load("res://art/weapons/probe_rain/sat.png") as Texture2D
		_rain_sat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_rain_sat.z_index = 7
		_rain_sat.centered = true
		_rain_sat.scale = Vector2(0.95, 0.95)
		var glow := Sprite2D.new()
		glow.name = "Glow"
		glow.texture = _rain_sat.texture
		glow.material = _add_mat
		glow.modulate = Color(0.4, 0.85, 1.0, 0.35)
		glow.scale = Vector2(1.12, 1.12)
		glow.z_index = -1
		_rain_sat.add_child(glow)
		add_child(_rain_sat)
	_rain_sat.visible = true
	_cd[&"probe_rain"] = 0.0


func _place_rain(_delta: float) -> void:
	if _rain_sat == null or not _rain_sat.visible:
		return
	var bob := sin(_orbit_t * 2.6) * 3.0
	_rain_sat.position = Vector2(22.0, -46.0 + bob)
	_rain_sat.rotation = sin(_orbit_t * 1.4) * 0.08
	var glow := _rain_sat.get_node_or_null("Glow") as Sprite2D
	if glow:
		glow.modulate.a = 0.28 + 0.22 * (0.5 + 0.5 * sin(_orbit_t * 5.0))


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


func _fire_discs(st: WeaponRuntime, origin: Vector2, host: Node2D) -> void:
	var n := clampi(st.burst_count, 1, 4)
	AudioMgr.play(&"disc_throw", 0.08, -14.0)
	_play_muzzle(&"disc", host, null, 1.0)
	Vfx.muzzle_bloom(&"disc", origin)
	var dmg := st.damage * Game.buff_damage_mult()
	for i in n:
		var ang := _orbit_t * 0.7 + TAU * float(i) / float(n)
		PinkDisc.launch(get_tree(), origin, ang, dmg, {
			"life": st.arc_time if st.arc_time > 0.4 else 2.2,
			"pierce": st.pierce,
			"radius": st.orbit_radius if st.orbit_radius > 40.0 else PinkDisc.ORBIT_RX,
			"spin": 4.0,
		})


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
			best = n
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
	if target and host:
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
	return s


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
			best = n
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
			best = n
	return best
