extends Node
## Pooled tower-defense SFX. Clients (and the host) play from snapshot fx,
## never from a second local simulation, so a pop is heard once per peer.
##
## Pops and turret shots sit on their own buses under SFX, so the settings
## SFX slider scales both. A compressor and limiter on Master keep a 50-bubble
## wave from clipping. Files are CC0, synthesized by tools/gen_td_sfx.py.

const PITCH_JITTER := 0.06
const POP_TIER := ["s", "m", "b", "t"]
const POP_CAP_SMALL := 5
const POP_CAP_BIG := 6
const POP_WINDOW_MS := 80
const GUN_BURST := 2
const FLAME_LOOPS := 3
const NO_AT := Vector2(100000, 100000)

const ONE := {
	&"gun": "res://audio/td/tower_gun.wav",
	&"cannon": "res://audio/td/tower_cannon.wav",
	&"frost": "res://audio/td/tower_frost.wav",
	&"tesla": "res://audio/td/tower_tesla.wav",
	&"flame": "res://audio/td/tower_flame.wav",
	&"lance": "res://audio/td/tower_lance.wav",
	&"nova": "res://audio/td/tower_nova.wav",
	&"zap": "res://audio/td/weapon_zap.wav",
	&"beam": "res://audio/td/weapon_beam.wav",
	&"probe": "res://audio/td/weapon_probe.wav",
	&"surge": "res://audio/td/ability_surge.wav",
	&"annihilate": "res://audio/td/ability_beam.wav",
	&"lifeline": "res://audio/td/ability_lifeline.wav",
	&"impact": "res://audio/td/impact.wav",
	&"boom": "res://audio/td/impact_blast.wav",
	&"impact_frost": "res://audio/td/impact_frost.wav",
	&"impact_arc": "res://audio/td/impact_arc.wav",
	&"impact_flame": "res://audio/td/impact_flame.wav",
	&"impact_beam": "res://audio/td/impact_beam.wav",
	&"place": "res://audio/td/place.wav",
	&"upgrade": "res://audio/td/upgrade.wav",
	&"sell": "res://audio/td/sell.wav",
	&"wave": "res://audio/td/wave.wav",
	&"gold": "res://audio/td/gold.wav",
	&"scrap": "res://audio/td/scrap.wav",
	&"core": "res://audio/td/core.wav",
	&"down": "res://audio/td/down.wav",
	&"revive": "res://audio/td/revive.wav",
	&"heal": "res://audio/td/heal.wav",
}

const CAP := {
	&"pop": 6,
	&"gun": 4,
	&"cannon": 3,
	&"frost": 3,
	&"tesla": 3,
	&"flame": 3,
	&"lance": 3,
	&"nova": 2,
	&"zap": 4,
	&"beam": 2,
	&"probe": 3,
	&"surge": 2,
	&"annihilate": 2,
	&"lifeline": 2,
	&"impact": 5,
	&"boom": 3,
	&"impact_frost": 3,
	&"impact_arc": 3,
	&"impact_flame": 3,
	&"impact_beam": 2,
	&"place": 3,
	&"upgrade": 3,
	&"sell": 3,
	&"wave": 1,
	&"gold": 3,
	&"scrap": 3,
	&"core": 2,
	&"down": 2,
	&"revive": 2,
	&"heal": 2,
	&"boss_hit": 2,
	&"elite_hit": 3,
	&"boss": 1,
}

## x = window ms, y = how many starts that window allows. Fast towers
## (machine gun, tesla chain, zapper volley) collapse instead of stacking.
const GATE := {
	&"gun": Vector2(45, GUN_BURST),
	&"cannon": Vector2(70, 2),
	&"frost": Vector2(55, 2),
	&"tesla": Vector2(40, 3),
	&"flame": Vector2(90, 2),
	&"lance": Vector2(55, 2),
	&"nova": Vector2(120, 1),
	&"zap": Vector2(40, 2),
	&"beam": Vector2(80, 2),
	&"probe": Vector2(45, 2),
	&"impact": Vector2(28, 3),
	&"boom": Vector2(50, 2),
	&"boss_hit": Vector2(90, 2),
	&"elite_hit": Vector2(70, 2),
}

const TURRET_BUS := {
	&"gun": true,
	&"cannon": true,
	&"frost": true,
	&"tesla": true,
	&"flame": true,
	&"lance": true,
	&"nova": true,
	&"zap": true,
	&"beam": true,
	&"probe": true,
	&"impact": true,
	&"boom": true,
	&"impact_frost": true,
	&"impact_arc": true,
	&"impact_flame": true,
	&"impact_beam": true,
}

var pops_played: int = 0
var pops_dropped: int = 0
var shots_dropped: int = 0
var first_pop_db: float = 0.0
var last_pop_db: float = 0.0
var last_bank: String = ""
var last_at: Vector2 = Vector2.ZERO
var last_pitch: float = 1.0
var last_spatial_db: float = 0.0

var _streams: Dictionary = {}
var _variants: Dictionary = {}
var _banks: Dictionary = {}
var _pops: Array = [[], [], [], []]
var _players: Array[AudioStreamPlayer2D] = []
var _loops: Array[AudioStreamPlayer2D] = []
var _flames: Array = []
var _flame_loop: AudioStream
var _flame_loop_up: AudioStream
var _flame_stops: Array = []
var _flame_stops_up: Array = []
var _cursor: int = 0
var _busy: Dictionary = {}
var _gate: Dictionary = {}
var _pop_ms: PackedInt32Array = PackedInt32Array()
var _pop_big: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX", "Master")
	_ensure_bus("UI", "Master")
	_ensure_bus("Pops", "SFX")
	_ensure_bus("Turrets", "SFX")
	_ensure_master_fx()
	for id in ONE:
		var stream: AudioStream = load(ONE[id])
		if stream:
			_streams[id] = stream
	_load_family(&"gun", "tower_gun")
	_load_family(&"gun_up", "tower_gun_up")
	_load_family(&"cannon", "tower_cannon")
	_load_family(&"cannon_up", "tower_cannon_up")
	_load_family(&"frost", "tower_frost")
	_load_family(&"frost_up", "tower_frost_up")
	_load_family(&"tesla", "tower_tesla")
	_load_family(&"tesla_up", "tower_tesla_up")
	_load_family(&"flame", "tower_flame")
	_load_family(&"flame_up", "tower_flame_up")
	_load_family(&"lance", "tower_lance")
	_load_family(&"lance_up", "tower_lance_up")
	_load_family(&"nova", "tower_nova")
	_load_family(&"nova_up", "tower_nova_up")
	_load_family(&"zap", "weapon_zap")
	_load_family(&"zap_up", "weapon_zap_up")
	_load_family(&"beam", "weapon_beam")
	_load_family(&"beam_up", "weapon_beam_up")
	_load_family(&"probe", "weapon_probe")
	_load_family(&"probe_up", "weapon_probe_up")
	for tier in 4:
		var letter: String = POP_TIER[tier]
		_load_bank(letter, "pop_%s" % letter)
		for stream in _banks[letter]:
			(_pops[tier] as Array).append(stream)
	for key in ["strawberry", "blueberry", "lime", "lemon", "grape", "elite", "boss"]:
		_load_bank(key, "pop_%s" % key)
	for key in ["blueberry", "lime", "lemon", "grape", "elite"]:
		_load_bank("%s_split" % key, "pop_%s_split" % key)
	_load_bank("elite_hit", "pop_elite_hit")
	_load_bank("boss_hit", "pop_boss_hit")
	_flame_stops = _load_list("tower_flame_stop")
	_flame_stops_up = _load_list("tower_flame_up_stop")
	_flame_loop = _as_loop(load("res://audio/td/tower_flame_loop.wav"))
	_flame_loop_up = _as_loop(load("res://audio/td/tower_flame_up_loop.wav"))
	for _i in 36:
		var player := AudioStreamPlayer2D.new()
		player.bus = "SFX"
		player.max_polyphony = 1
		player.attenuation = 0.0
		player.max_distance = 2400.0
		add_child(player)
		_players.append(player)
	for _i in FLAME_LOOPS:
		var player := AudioStreamPlayer2D.new()
		player.bus = "Turrets"
		player.max_polyphony = 1
		player.attenuation = 0.0
		player.max_distance = 2400.0
		add_child(player)
		_loops.append(player)


func _process(_delta: float) -> void:
	if _flames.is_empty():
		return
	var now := Time.get_ticks_msec()
	var keep: Array = []
	for item in _flames:
		var player: AudioStreamPlayer2D = item["player"]
		if bool(item.get("dying", false)):
			var u := clampf(float(now - int(item["die_at"])) / 80.0, 0.0, 1.0)
			player.volume_db = float(item["base_db"]) + linear_to_db(maxf(1.0 - u, 0.001))
			if u >= 1.0:
				player.stop()
				continue
			keep.append(item)
			continue
		if now <= int(item["until"]):
			keep.append(item)
			continue
		item["dying"] = true
		item["die_at"] = now
		var stops: Array = _flame_stops_up if bool(item["up"]) else _flame_stops
		if not stops.is_empty():
			_start(&"flame", stops[randi() % stops.size()], 0.05, -7.0, 1.0, item["at"])
		keep.append(item)
	_flames = keep


static func pop_tier(data: TdEnemyDef) -> int:
	if data == null:
		return 1
	if data.elite or data.max_hp >= 160.0 or data.armor >= 0.35:
		return 3
	if data.max_hp >= 36.0:
		return 2
	if data.max_hp >= 16.0:
		return 1
	return 0


static func pop_scale(data: TdEnemyDef) -> float:
	var scales := PackedFloat32Array([0.65, 0.9, 1.15, 1.45])
	return scales[pop_tier(data)]


static func tier_from_scale(scale: float) -> int:
	if scale < 0.78:
		return 0
	if scale < 1.02:
		return 1
	if scale < 1.3:
		return 2
	return 3


func reset_limits() -> void:
	_pop_ms = PackedInt32Array()
	_pop_big = 0
	_busy.clear()
	_gate.clear()
	for player in _players:
		player.stop()
	for item in _flames:
		(item["player"] as AudioStreamPlayer2D).stop()
	_flames.clear()
	pops_played = 0
	pops_dropped = 0
	shots_dropped = 0
	first_pop_db = 0.0
	last_pop_db = 0.0
	last_bank = ""
	last_pitch = 1.0
	last_spatial_db = 0.0


func pop_pressure() -> int:
	_prune_pops()
	return _pop_ms.size()


func active_pop_voices() -> int:
	return _live(&"pop")


func flame_loops() -> int:
	var live := 0
	for item in _flames:
		if not bool(item.get("dying", false)):
			live += 1
	return live


func play(id: StringName, pitch_var: float = 0.06, volume_db: float = -6.0, pitch_mul: float = 1.0, at: Vector2 = NO_AT) -> bool:
	var group := _cap_group(id)
	if not _gated(group):
		shots_dropped += 1
		return false
	var stream := _pick(id)
	if stream == null and str(id).ends_with("_up"):
		stream = _pick(_cap_group(id))
	if stream == null:
		return false
	last_bank = str(id)
	return _start(group, stream, pitch_var, volume_db, pitch_mul, at)


func play_pop(tier: int, at: Vector2 = NO_AT) -> bool:
	var rank := clampi(tier, 0, 3)
	return _emit_pop(rank, POP_TIER[rank], at, false, 0.0)


func play_bubble(data: TdEnemyDef, at: Vector2, split: bool) -> bool:
	var bank := _bubble_bank(data, split)
	var rank := pop_tier(data)
	var priority := data != null and data.ability == &"boss" and not split
	var bias := 1.4 if priority else 0.0
	return _emit_pop(rank, bank, at, priority, bias)


func play_hurt(data: TdEnemyDef, at: Vector2) -> bool:
	if data == null:
		return false
	if data.ability == &"boss":
		return _play_hit("boss_hit", at, -4.5, 0.94)
	if data.elite or pop_tier(data) >= 3:
		var pitch := 0.88 if not data.elite else 1.0
		return _play_hit("elite_hit", at, -6.5, pitch)
	return false


func note_flame(at: Vector2, upgraded: bool) -> void:
	var key := "%d:%d" % [int(round(at.x / 24.0)), int(round(at.y / 24.0))]
	var now := Time.get_ticks_msec()
	for item in _flames:
		if str(item["key"]) != key:
			continue
		item["until"] = now + 260
		if bool(item.get("dying", false)):
			item["dying"] = false
			var player: AudioStreamPlayer2D = item["player"]
			player.volume_db = float(item["base_db"])
			if not player.playing:
				player.play()
		return
	if _flames.size() >= FLAME_LOOPS:
		return
	var loop: AudioStream = _flame_loop_up if upgraded and _flame_loop_up != null else _flame_loop
	if loop == null:
		play(&"flame_up" if upgraded else &"flame", PITCH_JITTER, -7.0, 1.0, at)
		return
	var player := _take_loop()
	if player == null:
		return
	player.stream = loop
	player.bus = "Turrets"
	player.pitch_scale = randf_range(1.0 - 0.03, 1.0 + 0.03)
	var spatial := _apply_space(player, at, -11.0)
	var base := player.volume_db
	player.play()
	_flames.append({
		"key": key,
		"player": player,
		"until": now + 260,
		"up": upgraded,
		"at": at,
		"base_db": base,
		"dying": false,
	})
	play(&"flame_up" if upgraded else &"flame", 0.05, -6.0, 1.0, at)
	last_spatial_db = spatial


func _play_hit(bank: String, at: Vector2, volume_db: float, pitch_mul: float) -> bool:
	var streams: Array = _banks.get(bank, [])
	if streams.is_empty():
		return false
	var group := StringName(bank)
	if not _gated(group):
		shots_dropped += 1
		return false
	last_bank = bank
	return _start(group, streams[randi() % streams.size()], PITCH_JITTER, volume_db, pitch_mul, at)


func _bubble_bank(data: TdEnemyDef, split: bool) -> String:
	if data == null:
		return "t"
	if data.ability == &"boss":
		return "boss"
	if data.elite:
		return "elite_split" if split else "elite"
	match data.id:
		&"juice_strawberry":
			return "strawberry"
		&"juice_blueberry":
			return "blueberry_split" if split else "blueberry"
		&"juice_lime":
			return "lime_split" if split else "lime"
		&"juice_lemon":
			return "lemon_split" if split else "lemon"
		&"juice_grape":
			return "grape_split" if split else "grape"
	return POP_TIER[pop_tier(data)]


func _emit_pop(rank: int, bank: String, at: Vector2, priority: bool, vol_bias: float) -> bool:
	var streams: Array = _banks.get(bank, [])
	if streams.is_empty():
		streams = _pops[rank]
	if streams.is_empty():
		return false
	_prune_pops()
	var cap := POP_CAP_BIG if rank >= 2 else POP_CAP_SMALL
	var over := _pop_ms.size() >= cap or _live(&"pop") >= int(CAP[&"pop"])
	if over:
		# Big pops keep a small reserve so a grape can still speak over berry noise.
		# A boss death punches through once even when that reserve is spent.
		var reserve := rank >= 2 and _pop_big < 2
		var boss_reserve := priority and _live(&"boss") < 1
		if not reserve and not boss_reserve:
			pops_dropped += 1
			return false
	var duck := -4.0 * float(_pop_ms.size())
	if _pop_ms.size() >= 3:
		duck -= 4.0
	if _pop_ms.size() >= 4 and AudioMgr:
		AudioMgr.duck(0.78, 0.16)
	var volume := -8.0 + duck + float(rank) * 0.6 + vol_bias
	var stream: AudioStream = streams[randi() % streams.size()]
	last_bank = bank
	var group: StringName = &"boss" if priority else &"pop"
	if not _start(&"pop", stream, PITCH_JITTER, volume, 1.0, at):
		pops_dropped += 1
		return false
	if priority:
		var until := Time.get_ticks_msec() + 200
		var bucket: Array = _busy.get(group, [])
		bucket.append(until)
		_busy[group] = bucket
	var now := Time.get_ticks_msec()
	_pop_ms.append(now)
	if rank >= 2:
		_pop_big += 1
	pops_played += 1
	last_pop_db = volume
	if pops_played == 1:
		first_pop_db = volume
	return true


func _start(group: StringName, stream: AudioStream, pitch_var: float, volume_db: float, pitch_mul: float, at: Vector2) -> bool:
	var cap_group := _cap_group(group)
	var cap := int(CAP.get(cap_group, 8))
	if _live(cap_group) >= cap:
		return false
	var player := _take_player()
	if player == null:
		return false
	player.bus = _bus_for(cap_group)
	player.stream = stream
	var pitch := clampf(randf_range(1.0 - pitch_var, 1.0 + pitch_var) * pitch_mul, 0.62, 1.5)
	player.pitch_scale = pitch
	last_pitch = pitch
	last_at = at
	last_spatial_db = _apply_space(player, at, volume_db)
	player.play()
	var until := Time.get_ticks_msec() + int(_duration_ms(stream) / maxf(player.pitch_scale, 0.5))
	var bucket: Array = _busy.get(cap_group, [])
	bucket.append(until)
	_busy[cap_group] = bucket
	return true


func _apply_space(player: AudioStreamPlayer2D, at: Vector2, volume_db: float) -> float:
	var spatial := 0.0
	# Attenuation stays 0 so the engine does not also fall off from a 10 px unit.
	# Stereo pan still follows the listener. Volume uses the camera distance below.
	player.attenuation = 0.0
	player.max_distance = 2400.0
	player.panning_strength = 0.0 if at.x >= 90000.0 else 0.58
	if at.x >= 90000.0:
		player.global_position = Vector2.ZERO
	else:
		player.global_position = at
		spatial = _distance_db(at)
	player.volume_db = volume_db + spatial + randf_range(-0.55, 0.35)
	return spatial


func _distance_db(at: Vector2) -> float:
	if not is_inside_tree():
		return 0.0
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return 0.0
	var dist := at.distance_to(cam.global_position)
	var near := 200.0
	var far := 780.0
	if dist <= near:
		return 0.0
	var t := clampf((dist - near) / (far - near), 0.0, 1.0)
	return -lerpf(0.0, 8.0, t)


func _take_player() -> AudioStreamPlayer2D:
	if _players.is_empty():
		return null
	for _i in _players.size():
		var player := _players[_cursor]
		_cursor = (_cursor + 1) % _players.size()
		if not player.playing:
			return player
	return null


func _take_loop() -> AudioStreamPlayer2D:
	for player in _loops:
		var used := false
		for item in _flames:
			if item["player"] == player:
				used = true
				break
		if not used:
			return player
	return null


func _live(group: StringName) -> int:
	var now := Time.get_ticks_msec()
	var raw: Array = _busy.get(group, [])
	var keep: Array = []
	for item in raw:
		if int(item) > now:
			keep.append(int(item))
	_busy[group] = keep
	return keep.size()


func _gated(group: StringName) -> bool:
	if not GATE.has(group):
		return true
	var rule: Vector2 = GATE[group]
	var window := int(rule.x)
	var burst := int(rule.y)
	var now := Time.get_ticks_msec()
	var raw: Array = _gate.get(group, [])
	var keep: Array = []
	for item in raw:
		if now - int(item) < window:
			keep.append(int(item))
	if keep.size() >= burst:
		_gate[group] = keep
		return false
	keep.append(now)
	_gate[group] = keep
	return true


func _prune_pops() -> void:
	var now := Time.get_ticks_msec()
	var keep := PackedInt32Array()
	for t in _pop_ms:
		if now - t < POP_WINDOW_MS:
			keep.append(t)
	if keep.size() < _pop_ms.size():
		_pop_big = mini(_pop_big, keep.size())
	if keep.is_empty():
		_pop_big = 0
	_pop_ms = keep


func _cap_group(id: StringName) -> StringName:
	var text := str(id)
	if text.ends_with("_up"):
		return StringName(text.trim_suffix("_up"))
	return id


func _bus_for(group: StringName) -> String:
	if group == &"pop" or group == &"boss" or group == &"boss_hit" or group == &"elite_hit":
		return "Pops"
	if TURRET_BUS.has(group):
		return "Turrets"
	return "SFX"


func _pick(id: StringName) -> AudioStream:
	if _variants.has(id):
		var found: Array = _variants[id]
		if not found.is_empty():
			return found[randi() % found.size()]
	return _streams.get(id)


func _load_family(id: StringName, prefix: String) -> void:
	var found: Array = []
	var head := "res://audio/td/%s.wav" % prefix
	if ResourceLoader.exists(head):
		var stream: AudioStream = load(head)
		if stream:
			found.append(stream)
			_streams[id] = stream
	for i in range(1, 6):
		var path := "res://audio/td/%s_%d.wav" % [prefix, i]
		if not ResourceLoader.exists(path):
			continue
		var stream: AudioStream = load(path)
		if stream:
			found.append(stream)
	if not found.is_empty():
		_variants[id] = found


func _load_bank(key: String, prefix: String) -> void:
	_banks[key] = _load_numbered(prefix)


func _load_list(prefix: String) -> Array:
	var found: Array = []
	var head := "res://audio/td/%s.wav" % prefix
	if ResourceLoader.exists(head):
		var stream: AudioStream = load(head)
		if stream:
			found.append(stream)
	found.append_array(_load_numbered(prefix))
	return found


func _load_numbered(prefix: String) -> Array:
	var found: Array = []
	for i in range(0, 6):
		var path := "res://audio/td/%s_%d.wav" % [prefix, i]
		if not ResourceLoader.exists(path):
			continue
		var stream: AudioStream = load(path)
		if stream:
			found.append(stream)
	return found


func _as_loop(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = -1
		return wav
	return stream


func _duration_ms(stream: AudioStream) -> float:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.mix_rate > 0 and wav.data.size() > 0:
			var channels := 2 if wav.stereo else 1
			return 1000.0 * float(wav.data.size()) / float(wav.mix_rate * channels * 2)
	return 180.0


func _ensure_bus(bus_name: String, send_to: String) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
	if bus_name == "Pops" or bus_name == "Turrets" or AudioServer.get_bus_send(idx) == "":
		AudioServer.set_bus_send(idx, send_to)


func _ensure_master_fx() -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx < 0:
		return
	var have_comp := false
	var have_lim := false
	for i in AudioServer.get_bus_effect_count(idx):
		var fx := AudioServer.get_bus_effect(idx, i)
		if fx is AudioEffectCompressor:
			have_comp = true
		elif fx is AudioEffectLimiter:
			have_lim = true
	if not have_comp:
		var comp := AudioEffectCompressor.new()
		comp.threshold = -12.0
		comp.ratio = 2.8
		comp.gain = 0.0
		comp.attack_us = 6000.0
		comp.release_ms = 160.0
		comp.mix = 1.0
		AudioServer.add_bus_effect(idx, comp)
	if not have_lim:
		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -1.0
		lim.threshold_db = -5.0
		lim.soft_clip_db = 2.0
		lim.soft_clip_ratio = 8.0
		AudioServer.add_bus_effect(idx, lim)
