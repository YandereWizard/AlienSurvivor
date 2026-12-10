class_name Arsenal
extends Node2D
## Non-handheld weapons: orbiting probes + floating emitters.

const ORBIT_R := 30.0

var _probe_drones: Array[Sprite2D] = []
var _emitters: Dictionary = {}
var _cd: Dictionary = {}
var _orbit_t: float = 0.0


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	_sync_probes()
	_sync_emitter(&"disintegrator", Vector2(16, -18), Color("5CE0A8"))
	_sync_emitter(&"cryo", Vector2(-16, -14), Color("8CE8FF"))
	_cd[&"probe"] = 0.0
	_cd[&"disintegrator"] = 0.0
	_cd[&"cryo"] = 0.0


func _sync_probes() -> void:
	var want := 0
	if Game.owns_weapon(&"probe"):
		want = maxi(1, WeaponCatalog.resolve(&"probe").drones)
	while _probe_drones.size() < want:
		var s := Sprite2D.new()
		var path := "res://art/fx/drone.png"
		if not ResourceLoader.exists(path):
			path = "res://art/weapons/probe/drone.png"
		if ResourceLoader.exists(path):
			s.texture = load(path) as Texture2D
		s.z_index = 5
		s.scale = Vector2(0.5, 0.5)
		var thrust := Sprite2D.new()
		thrust.name = "Thrust"
		if ResourceLoader.exists("res://art/vfx/thrusters/vertical_thrust_01.png"):
			thrust.texture = load("res://art/vfx/thrusters/vertical_thrust_01.png") as Texture2D
		thrust.position = Vector2(0, 10)
		thrust.z_index = -1
		s.add_child(thrust)
		add_child(s)
		_probe_drones.append(s)
	while _probe_drones.size() > want:
		var extra: Sprite2D = _probe_drones.pop_back()
		extra.queue_free()
	for s in _probe_drones:
		s.visible = want > 0


func _sync_emitter(id: StringName, pos: Vector2, tint: Color) -> void:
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
		node.z_index = 5
		node.scale = Vector2(0.5, 0.5)
		add_child(node)
		_emitters[id] = node
	node.position = pos
	node.modulate = tint
	node.visible = true


func _physics_process(delta: float) -> void:
	if Game.player == null or not Game.player.is_alive() or Game.is_dead:
		return
	if get_tree().paused:
		return
	_orbit_t += delta
	_place_probes()
	_tick_weapon(&"probe", delta)
	_tick_weapon(&"disintegrator", delta)
	_tick_weapon(&"cryo", delta)
	_bob_emitters()


func _place_probes() -> void:
	var n := _probe_drones.size()
	if n == 0:
		return
	for i in n:
		var ang := _orbit_t * 2.2 + TAU * float(i) / float(n)
		_probe_drones[i].position = Vector2(cos(ang), sin(ang) * 0.72) * ORBIT_R
		_probe_drones[i].rotation = ang + PI * 0.5
		var th := _probe_drones[i].get_node_or_null("Thrust") as Sprite2D
		if th:
			th.modulate.a = 0.55 + 0.45 * sin(_orbit_t * 14.0 + float(i))


func _bob_emitters() -> void:
	for id in _emitters.keys():
		var s: Sprite2D = _emitters[id]
		if s == null or not s.visible:
			continue
		var base := Vector2(16, -18) if id == &"disintegrator" else Vector2(-16, -14)
		s.position = base + Vector2(0, sin(_orbit_t * 3.0 + float(id.hash() % 7)) * 2.0)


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
		var fired := false
		for drone in _probe_drones:
			target = _nearest(drone.global_position, st.attack_range)
			if target == null:
				continue
			_fire_bolt(id, st, drone.global_position, target)
			fired = true
		if fired:
			_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
		return
	if id == &"disintegrator":
		origin = (_emitters.get(id) as Node2D).global_position if _emitters.get(id) else global_position
		target = _strongest_or_nearest(origin, st.attack_range)
	else:
		origin = (_emitters.get(id) as Node2D).global_position if _emitters.get(id) else global_position
		target = _nearest(origin, st.attack_range)
	if target == null:
		return
	_cd[id] = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
	_fire_bolt(id, st, origin, target)


func _fire_bolt(id: StringName, st: WeaponRuntime, origin: Vector2, target: Node2D) -> void:
	var data := WeaponCatalog.get_data(id)
	var effect := data.kill_effect_id if data else &"electric"
	var opts := {
		"kind": id,
		"effect": effect,
		"slow": 1.6 if id == &"cryo" else 0.0,
		"pierce": st.pierce,
		"splash": st.splash_radius,
		"scale": 1.35 if id == &"disintegrator" else 1.0,
		"life": 0.7 if id == &"disintegrator" else 0.55,
		"status": _status(id, st),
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
	opts["scale"] = float(opts.get("scale", 1.0)) * maxf(st.bolt_scale, 1.0)
	Bolt.spawn(get_tree(), origin, target, st.damage * Game.buff_damage_mult(), st.projectile_speed, opts)
	if st.double_shot:
		var opts2 := opts.duplicate()
		Bolt.spawn(get_tree(), origin + Vector2(0, 10), target, st.damage * Game.buff_damage_mult() * 0.7, st.projectile_speed, opts2)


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
