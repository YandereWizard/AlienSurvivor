class_name TdJuice
extends Node2D
## Hit flashes live on the enemies. This layer draws pooled pop bursts and
## impact sparks above the field, and plays the matching SFX from replicated
## fx / snapshot diffs so every peer hears the same events.

const MAX_DROPS := 420
const BIRTH_SHOT := 0.12
const BIRTH_POP := 0.18

const COLOR_OF := {
	&"juice_strawberry": Color(0.945, 0.298, 0.392),
	&"juice_blueberry": Color(0.278, 0.427, 0.878),
	&"juice_lime": Color(0.561, 0.878, 0.290),
	&"juice_lemon": Color(1.0, 0.878, 0.220),
	&"juice_grape": Color(0.596, 0.294, 0.796),
	&"farmer": Color(0.910, 0.533, 0.098),
}

var session: TdSession
var camera: Camera2D

var _latched := false
var _clock := 0.0
var _held: Dictionary = {}
var _prev_enemies: Array = []
var _prev_core := -1.0
var _prev_gold := -1
var _prev_wave := -1
var _prev_players: Dictionary = {}
var _prev_towers: Dictionary = {}
## Expiry times of big pops still on screen. Later ones shrink so a stack
## of grapes cannot cover a tower.
var _big_until: Array[float] = []
var _drops: Array = []
var _flashes: Array = []
var _trauma := 0.0
var _drawing := false


func setup(host: TdSession, cam: Camera2D) -> void:
	session = host
	camera = cam
	z_index = 8
	z_as_relative = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS


func drop_count() -> int:
	return _drops.size()


func mean_drop_y() -> float:
	if _drops.is_empty():
		return 0.0
	var total := 0.0
	for drop in _drops:
		total += (drop["p"] as Vector2).y
	return total / float(_drops.size())


func min_gravity() -> float:
	var low := 9999.0
	for drop in _drops:
		low = minf(low, float(drop["g"]))
	return low if not _drops.is_empty() else 0.0


func debug_spawn_pop(at: Vector2, color: Color, tier: int) -> void:
	var rank := clampi(tier, 0, 3)
	_spawn_pop(at, color, rank, 32.0 + float(rank) * 14.0)


func debug_spawn_impact(at: Vector2, kind: int) -> void:
	_spawn_impact(kind, at, at, 1.0)


func debug_step(delta: float) -> void:
	_sim(delta)
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	_sim(delta)
	_shake(delta)
	if session != null and session.spawned:
		if not _latched:
			_capture()
			_latched = true
			TdAudio.play(&"wave", 0.03, -4.0, 1.0)
		else:
			_events()
			_capture()
	var drawing := not _drops.is_empty() or not _flashes.is_empty()
	if drawing or _drawing:
		queue_redraw()
	_drawing = drawing


func _events() -> void:
	_prune_held()
	var sells := 0
	var placed := 0
	var upgraded := 0
	for id in _prev_towers.keys():
		if not session.towers.has(id):
			sells += 1
	for id in session.towers.keys():
		if not _prev_towers.has(id):
			placed += 1
			continue
		var now: Dictionary = session.towers[id]
		var was: Dictionary = _prev_towers[id]
		var paths: Array = TdProgress.paths_of(now)
		var old: Array = was["paths"]
		if int(now.get("rank", 0)) != int(was["rank"]) or int(now.get("level", 1)) != int(was["level"]) or int(now.get("evo", -1)) != int(was["evo"]) or int(paths[0]) != int(old[0]) or int(paths[1]) != int(old[1]) or int(paths[2]) != int(old[2]):
			upgraded += 1
	if sells > 0:
		TdAudio.play(&"sell", 0.04, -4.0)
	if placed > 0:
		TdAudio.play(&"place", 0.03, -4.0)
	if upgraded > 0:
		TdAudio.play(&"upgrade", 0.03, -3.0)
	if session.gold > _prev_gold and sells == 0 and TdAudio.pop_pressure() < 4:
		TdAudio.play(&"gold", 0.06, -9.0 if TdAudio.pop_pressure() > 0 else -7.0)
	if session.wave_index != _prev_wave:
		TdAudio.play(&"wave", 0.03, -4.0)
	if session.core_hp < _prev_core - 0.25:
		TdAudio.play(&"core", 0.02, -3.0, 1.0)
		_bump(0.7)
		var core := _find_core()
		if core:
			core.punch()
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		var hp := float(st.get("hp", 1.0))
		var scrap := int(st.get("scrap", 0))
		var ability := float(st.get("ability_t", 0.0))
		var pos: Vector2 = st.get("pos", Vector2.ZERO)
		if not _prev_players.has(id):
			continue
		var was: Dictionary = _prev_players[id]
		if float(was["hp"]) > 0.0 and hp <= 0.0:
			TdAudio.play(&"down", 0.03, -3.0)
			_spawn_impact(TdCombat.FX_BLAST, pos, pos, 0.6)
		elif float(was["hp"]) <= 0.0 and hp > 0.0:
			TdAudio.play(&"revive", 0.02, -3.0)
			_flashes.append({"at": pos, "age": 0.0, "life": 0.22, "color": Color("51BFB4"), "r0": 8.0, "r1": 36.0, "core": false})
		if scrap > int(was["scrap"]) and TdAudio.pop_pressure() < 4:
			TdAudio.play(&"scrap", 0.05, -8.0)
		elif scrap < int(was["scrap"]):
			TdAudio.play(&"upgrade", 0.04, -5.0)
		if float(was["ability"]) <= 0.0 and ability > 0.0:
			_play_ability(String(st.get("weapon", "zapper")), pos)
	_hurt_sounds()
	var claimed: Array[int] = []
	for item in session.fx:
		_read_fx(item, claimed)


func _read_fx(item: Dictionary, claimed: Array[int]) -> void:
	var kind := int(item.get("kind", 0))
	var age := float(item.get("age", 0.0))
	var at := Vector2(float(item.get("x", 0.0)), float(item.get("y", 0.0)))
	var dest := Vector2(float(item.get("tx", at.x)), float(item.get("ty", at.y)))
	var scale := float(item.get("scale", 1.0))
	var speed := float(item.get("speed", 0.0))
	var key := "%d:%d:%d" % [kind, int(round(dest.x / 8.0)), int(round(dest.y / 8.0))]
	var limit := BIRTH_POP if kind == TdCombat.FX_POP else BIRTH_SHOT
	var fresh := _fresh(key, age, limit)
	if kind == TdCombat.FX_FLAME:
		TdAudio.note_flame(at, scale >= 1.55 or _nearby_rich(at))
		return
	if kind == TdCombat.FX_POP:
		if not fresh:
			return
		var tier := TdAudio.tier_from_scale(scale)
		var color: Color = color_of(&"farmer")
		var data: TdEnemyDef = null
		var best := 72.0
		var pick := -1
		for i in _prev_enemies.size():
			if i in claimed:
				continue
			var rec: Dictionary = _prev_enemies[i]
			var spot: Vector2 = rec["pos"]
			var dist := at.distance_to(spot)
			if dist < best:
				best = dist
				pick = i
		if pick >= 0:
			claimed.append(pick)
			var rec: Dictionary = _prev_enemies[pick]
			data = TdCatalog.enemy(rec["def_id"])
			color = color_of(rec["def_id"])
			tier = TdAudio.pop_tier(data)
		_spawn_pop(at, color, tier, _burst_reach(data, tier))
		var split := speed >= 0.5 and speed < 30.0
		if data != null:
			TdAudio.play_bubble(data, at, split)
		else:
			TdAudio.play_pop(tier, at)
		return
	if not fresh:
		return
	if speed > 40.0:
		_attack_sound(kind, at, scale)
		return
	if kind == TdCombat.FX_SURGE:
		_flashes.append({"at": at, "age": 0.0, "life": 0.2, "color": Color("F3C75E"), "r0": 10.0, "r1": 28.0, "core": false})
		return
	if kind == TdCombat.FX_BEAM and scale >= 1.8:
		_spawn_impact(kind, at, dest, scale)
		return
	_attack_sound(kind, at, scale)
	_spawn_impact(kind, at, dest, scale)


func _attack_sound(kind: int, origin: Vector2, scale: float) -> void:
	var rich := scale >= 1.55 or _nearby_rich(origin)
	var suffix := "_up" if rich else ""
	match kind:
		TdCombat.FX_ZAP:
			TdAudio.play(StringName(str(_zap_id(origin)) + suffix), TdAudio.PITCH_JITTER, -6.0, 1.0, origin)
		TdCombat.FX_BOLT:
			TdAudio.play(StringName("gun" + suffix), TdAudio.PITCH_JITTER, -6.5, 1.0, origin)
		TdCombat.FX_GOLD:
			TdAudio.play(StringName("gun" + suffix), TdAudio.PITCH_JITTER, -6.0, 1.14, origin)
		TdCombat.FX_SHELL:
			TdAudio.play(StringName("cannon" + suffix), TdAudio.PITCH_JITTER, -5.0, 1.0, origin)
		TdCombat.FX_LANCE:
			TdAudio.play(StringName("lance" + suffix), TdAudio.PITCH_JITTER, -6.0, 1.0, origin)
		TdCombat.FX_FROST:
			TdAudio.play(StringName("frost" + suffix), TdAudio.PITCH_JITTER, -6.0, 1.0, origin)
		TdCombat.FX_ARC:
			TdAudio.play(StringName("tesla" + suffix), TdAudio.PITCH_JITTER, -6.0, 1.0, origin)
		TdCombat.FX_NOVA:
			TdAudio.play(StringName("nova" + suffix), TdAudio.PITCH_JITTER, -5.0, 1.0, origin)
		TdCombat.FX_BEAM:
			TdAudio.play(StringName("beam" + suffix), TdAudio.PITCH_JITTER, -7.0, 1.0, origin)
		TdCombat.FX_HEAL:
			TdAudio.play(&"heal", 0.04, -12.0, 1.0, origin)
		TdCombat.FX_BLAST:
			TdAudio.play(&"boom", 0.05, -6.0, 0.9 + clampf(scale, 0.6, 1.8) * 0.08, origin)
		TdCombat.FX_HIT_ZAP, TdCombat.FX_HIT_BOLT, TdCombat.FX_HIT_LANCE, TdCombat.FX_HIT_GOLD:
			var pitch := 1.0
			if kind == TdCombat.FX_HIT_ZAP:
				pitch = 1.14
			elif kind == TdCombat.FX_HIT_LANCE:
				pitch = 1.22
			elif kind == TdCombat.FX_HIT_GOLD:
				pitch = 1.18
			TdAudio.play(&"impact", TdAudio.PITCH_JITTER, -9.0, pitch, origin)
		_:
			pass


func _nearby_rich(origin: Vector2) -> bool:
	if session == null:
		return false
	var best := 200.0
	var found := false
	var rich := false
	for id in session.towers.keys():
		var st: Dictionary = session.towers[id]
		var pos: Vector2 = st.get("pos", Vector2.ZERO)
		var dist := minf(origin.distance_to(pos), origin.distance_to(pos + Vector2(0.0, -110.0)))
		if dist >= best:
			continue
		best = dist
		found = true
		rich = int(st.get("rank", 0)) >= 2 or int(st.get("evo", -1)) >= 0
	if found:
		return rich
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		var pos: Vector2 = st.get("pos", Vector2.ZERO)
		if origin.distance_to(pos) > 220.0:
			continue
		var paths: Array = st.get("wpath", [0, 0, 0])
		if paths.size() >= 3 and int(paths[0]) + int(paths[1]) + int(paths[2]) >= 2:
			return true
	return false


func _hurt_sounds() -> void:
	if session == null:
		return
	for rec in _prev_enemies:
		var id := int(rec.get("id", -1))
		if id < 0 or not session.enemies.has(id):
			continue
		var hp := float(session.enemies[id].get("hp", 0.0))
		if hp < float(rec.get("hp", hp)) - 0.35:
			TdAudio.play_hurt(TdCatalog.enemy(rec["def_id"]), rec["pos"])


func _play_ability(weapon: String, at: Vector2) -> void:
	match weapon:
		"disintegrator":
			TdAudio.play(&"annihilate", 0.02, -3.0)
		"probe":
			TdAudio.play(&"lifeline", 0.02, -3.0)
		_:
			TdAudio.play(&"surge", 0.02, -3.0)
	_flashes.append({"at": at, "age": 0.0, "life": 0.28, "color": Color("F3C75E"), "r0": 12.0, "r1": 48.0, "core": false})


func _zap_id(origin: Vector2) -> StringName:
	var best_zap := 9999.0
	var best_probe := 9999.0
	if session == null:
		return &"zap"
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		var pos: Vector2 = st.get("pos", Vector2.ZERO)
		var dist := origin.distance_to(pos)
		var weapon := String(st.get("weapon", "zapper"))
		if weapon == "zapper":
			best_zap = minf(best_zap, dist)
		elif weapon == "probe":
			best_probe = minf(best_probe, absf(dist - 96.0))
	if best_probe < 42.0 and best_probe + 8.0 < best_zap:
		return &"probe"
	return &"zap"


func _fresh(key: String, age: float, limit: float) -> bool:
	var known := _held.has(key)
	_held[key] = _clock + 0.28
	if known:
		return false
	return age <= limit


func _prune_held() -> void:
	var dead: Array = []
	for key in _held.keys():
		if float(_held[key]) < _clock:
			dead.append(key)
	for key in dead:
		_held.erase(key)


## Outer ring radius. Diameter stays between 1.5× and just under 2× the sprite.
func _burst_reach(data: TdEnemyDef, tier: int) -> float:
	var height := 44.0
	if data != null:
		height = maxf(data.canvas.y * data.art_scale, 28.0)
	return height * (0.75 + float(clampi(tier, 0, 3)) * 0.08)


func _big_live() -> int:
	var now := _clock
	var keep: Array[float] = []
	for stamp in _big_until:
		if stamp > now:
			keep.append(stamp)
	_big_until = keep
	return keep.size()


func _spawn_pop(at: Vector2, color: Color, tier: int, reach: float) -> void:
	var rank := clampi(tier, 0, 3)
	var span := maxf(reach, 18.0)
	var crowd := 1.0
	if rank >= 2:
		var already := _big_live()
		if already >= 2:
			crowd = 0.4
		elif already >= 1:
			crowd = 0.65
		_big_until.append(_clock + 0.32)
	var droplets := maxi(int(round(float(8 + rank * 2) * crowd)), 4)
	var speed := span * 2.6
	var life_lo := 0.26
	var life_hi := minf(0.30 + float(rank) * 0.02, 0.38)
	var drop_r := maxf(lerpf(3.0, 5.6, float(rank) / 3.0) * crowd, 2.4)
	for i in droplets:
		var ang := TAU * float(i) / float(droplets) + randf_range(-0.1, 0.1)
		var vel := Vector2.from_angle(ang) * randf_range(speed * 0.65, speed)
		vel.y -= randf_range(0.0, 28.0)
		_add_drop(at, vel, color, randf_range(drop_r * 0.75, drop_r), 3, 720.0, randf_range(life_lo, life_hi))
	_flashes.append({
		"at": at,
		"age": 0.0,
		"life": 0.09,
		"color": Color.WHITE,
		"r0": span * 0.72,
		"r1": span,
		"core": false,
		"thick": 3.2 + float(rank) * 0.35,
	})


func _spawn_impact(kind: int, a: Vector2, b: Vector2, scale: float) -> void:
	var color := Color("F3C75E")
	var count := 6
	var grav := 1500.0
	var life := 0.18
	var up := 16.0
	var shape := 2
	match kind:
		TdCombat.FX_HIT_ZAP:
			color = Color("FFE38A")
			count = 6
		TdCombat.FX_HIT_BOLT:
			color = Color("F3C75E")
			count = 5
		TdCombat.FX_HIT_LANCE:
			color = Color("7EE7FF")
			count = 5
			shape = 1
		TdCombat.FX_HIT_GOLD:
			color = Color("FFE38A")
			count = 6
		TdCombat.FX_BLAST:
			color = Color("EF765E")
			count = 10
			life = 0.22
			up = 30.0
			shape = 0
		TdCombat.FX_FROST:
			color = Color("D5FFFB")
			count = 8
			grav = 900.0
			shape = 1
			life = 0.22
		TdCombat.FX_ARC:
			color = Color("C9B7FF")
			count = 7
		TdCombat.FX_FLAME:
			color = Color("FFB089")
			count = 8
			up = 48.0
			grav = 1600.0
			shape = 0
		TdCombat.FX_BEAM:
			color = Color("B6F27A")
			count = 7
			shape = 2
		TdCombat.FX_HEAL:
			color = Color("7EE7D8")
			count = 6
			up = 24.0
		TdCombat.FX_NOVA:
			color = Color("F3C75E")
			count = 12
		_:
			count = 4
	var span := a.distance_to(b)
	for i in count:
		var at := a
		if span > 12.0:
			at = a.lerp(b, float(i) / float(maxi(count - 1, 1)))
		var vel := Vector2.from_angle(randf() * TAU) * randf_range(80.0, 170.0) * clampf(scale, 0.6, 1.6)
		vel.y -= randf_range(0.0, up)
		_add_drop(at, vel, color, randf_range(2.0, 3.4), shape, grav, randf_range(life * 0.75, life))


func _add_drop(at: Vector2, vel: Vector2, color: Color, size: float, shape: int, grav: float, life: float) -> void:
	while _drops.size() >= MAX_DROPS:
		_drops.pop_front()
	_drops.append({
		"p": at,
		"v": vel,
		"c": color,
		"s": size,
		"k": shape,
		"g": grav,
		"life": life,
		"max": life,
		"ang": randf() * TAU,
		"spin": randf_range(-8.0, 8.0),
	})


func _sim(delta: float) -> void:
	var keep: Array = []
	for drop in _drops:
		var life := float(drop["life"]) - delta
		if life <= 0.0:
			continue
		var vel: Vector2 = drop["v"]
		vel.y += float(drop["g"]) * delta
		var pos: Vector2 = drop["p"]
		pos += vel * delta
		drop["v"] = vel
		drop["p"] = pos
		drop["life"] = life
		drop["ang"] = float(drop["ang"]) + float(drop["spin"]) * delta
		keep.append(drop)
	_drops = keep
	var rings: Array = []
	for ring in _flashes:
		ring["age"] = float(ring["age"]) + delta
		if float(ring["age"]) < float(ring["life"]):
			rings.append(ring)
	_flashes = rings


func _shake(delta: float) -> void:
	if camera == null:
		return
	if not Game.screen_shake:
		_trauma = 0.0
		camera.offset = Vector2.ZERO
		return
	if _trauma <= 0.0:
		camera.offset = Vector2.ZERO
		return
	_trauma = maxf(_trauma - delta * 4.2, 0.0)
	var mag := _trauma * 3.6
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * mag


func _bump(amount: float) -> void:
	if not Game.screen_shake:
		return
	_trauma = minf(_trauma + amount, 1.0)


func _capture() -> void:
	_prev_enemies.clear()
	for id in session.enemies.keys():
		var st: Dictionary = session.enemies[id]
		_prev_enemies.append({
			"id": int(id),
			"pos": session.enemy_world_pos(int(id)),
			"def_id": st.get("def_id", &"farmer"),
			"hp": float(st.get("hp", 0.0)),
			"progress": float(st.get("progress", 0.0)),
		})
	_prev_core = session.core_hp
	_prev_gold = session.gold
	_prev_wave = session.wave_index
	_prev_players.clear()
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		_prev_players[int(id)] = {
			"hp": float(st.get("hp", 1.0)),
			"scrap": int(st.get("scrap", 0)),
			"ability": float(st.get("ability_t", 0.0)),
			"pos": st.get("pos", Vector2.ZERO),
		}
	_prev_towers.clear()
	for id in session.towers.keys():
		var st: Dictionary = session.towers[id]
		var paths: Array = TdProgress.paths_of(st)
		_prev_towers[int(id)] = {
			"rank": int(st.get("rank", 0)),
			"level": int(st.get("level", 1)),
			"evo": int(st.get("evo", -1)),
			"paths": [int(paths[0]), int(paths[1]), int(paths[2])],
		}


func _find_core() -> TdCore:
	var world := get_parent()
	if world == null:
		return null
	var actors := world.get_node_or_null("Actors")
	if actors == null:
		return null
	return actors.get_node_or_null("Core") as TdCore


func _draw() -> void:
	for drop in _drops:
		var u := clampf(float(drop["life"]) / maxf(float(drop["max"]), 0.01), 0.0, 1.0)
		var shown := clampf(u / 0.55, 0.0, 1.0)
		var radius := float(drop["s"]) * shown
		if radius < 1.6:
			continue
		var at: Vector2 = drop["p"]
		var color: Color = drop["c"]
		color.a = 1.0
		match int(drop["k"]):
			1:
				_confetti(at, radius, float(drop["ang"]), color)
			2:
				_diamond(at, radius, color)
			3:
				_disc(at, radius, color)
			_:
				_oct(at, radius, color)
				if radius >= 3.2:
					_oct(at + Vector2(-radius * 0.22, -radius * 0.24).round(), radius * 0.38, color.lightened(0.35))
	for ring in _flashes:
		var age := float(ring["age"])
		var life := maxf(float(ring["life"]), 0.01)
		var u := clampf(age / life, 0.0, 1.0)
		var radius := lerpf(float(ring["r0"]), float(ring["r1"]), u)
		var color: Color = ring["color"]
		if float(ring.get("thick", 0.0)) > 0.0:
			_ring(ring["at"], radius, float(ring["thick"]), color)
		elif bool(ring.get("core", false)):
			_oct(ring["at"], maxf(radius * (1.0 - u), 1.0), color)
		else:
			_ticks(ring["at"], radius, maxf(2.2 * (1.0 - u), 1.0), color)


func _oct(at: Vector2, radius: float, color: Color) -> void:
	var center := at.round()
	var rad := maxf(roundf(radius), 1.0)
	var pts := PackedVector2Array()
	for i in 8:
		var ang := float(i) * TAU / 8.0 + 0.2
		pts.append(center + Vector2(roundf(cos(ang) * rad), roundf(sin(ang) * rad)))
	draw_colored_polygon(pts, color)


func _diamond(at: Vector2, radius: float, color: Color) -> void:
	var center := at.round()
	var rad := maxf(roundf(radius), 1.0)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -rad),
		center + Vector2(rad, 0),
		center + Vector2(0, rad),
		center + Vector2(-rad, 0),
	]), color)


func _confetti(at: Vector2, radius: float, ang: float, color: Color) -> void:
	var center := at.round()
	var w := maxf(roundf(radius * 0.7), 1.0)
	var h := maxf(roundf(radius * 1.5), 2.0)
	var dir := Vector2(cos(ang), sin(ang))
	var side := Vector2(-dir.y, dir.x)
	var long := Vector2(roundf(dir.x * h), roundf(dir.y * h))
	var wide := Vector2(roundf(side.x * w), roundf(side.y * w))
	draw_colored_polygon(PackedVector2Array([
		center - long - wide,
		center + long - wide,
		center + long + wide,
		center - long + wide,
	]), color)


func _disc(at: Vector2, radius: float, color: Color) -> void:
	var center := at.round()
	var rad := maxf(roundf(radius), 2.0)
	var pts := PackedVector2Array()
	for i in 14:
		var ang := float(i) * TAU / 14.0
		pts.append(center + Vector2(roundf(cos(ang) * rad), roundf(sin(ang) * rad)))
	draw_colored_polygon(pts, color)


func _ring(at: Vector2, radius: float, thick: float, color: Color) -> void:
	var center := at.round()
	var rad := maxf(radius, thick + 2.0)
	var half := maxf(thick * 0.5, 1.5)
	var steps := 16
	for i in steps:
		var ang := float(i) * TAU / float(steps)
		var dir := Vector2(cos(ang), sin(ang))
		var side := Vector2(-dir.y, dir.x)
		var span := rad * sin(PI / float(steps)) + 0.6
		var inner := dir * (rad - half)
		var outer := dir * (rad + half)
		draw_colored_polygon(PackedVector2Array([
			(center + inner - side * span).round(),
			(center + inner + side * span).round(),
			(center + outer + side * span).round(),
			(center + outer - side * span).round(),
		]), color)


func _ticks(at: Vector2, radius: float, thick: float, color: Color) -> void:
	var center := at.round()
	var rad := maxf(roundf(radius), 2.0)
	var half := maxf(roundf(thick), 1.0)
	for i in 12:
		var ang := float(i) * TAU / 12.0
		var dir := Vector2(cos(ang), sin(ang))
		var inner := Vector2(roundf(dir.x * (rad - half)), roundf(dir.y * (rad - half)))
		var outer := Vector2(roundf(dir.x * (rad + half)), roundf(dir.y * (rad + half)))
		var side := Vector2(roundf(-dir.y), roundf(dir.x))
		draw_colored_polygon(PackedVector2Array([
			center + inner - side,
			center + inner + side,
			center + outer + side,
			center + outer - side,
		]), color)


static func color_of(def_id: StringName) -> Color:
	if COLOR_OF.has(def_id):
		return COLOR_OF[def_id] as Color
	return Color("F4E8D1")
