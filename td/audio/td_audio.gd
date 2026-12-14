extends Node
## Pooled tower-defense SFX. Pops are layered samples with a short voice
## cap and a descending duck so a whole wave stays punchy instead of clipping.
## Files are CC0, synthesized by tools/gen_td_sfx.py.

const POP_TIER := ["s", "m", "b", "t"]
const POP_CAP_SMALL := 5
const POP_CAP_BIG := 6
const POP_WINDOW_MS := 80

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
	&"flame": 2,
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
}

var pops_played: int = 0
var pops_dropped: int = 0
var first_pop_db: float = 0.0
var last_pop_db: float = 0.0

var _streams: Dictionary = {}
var _pops: Array = [[], [], [], []]
var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _busy: Dictionary = {}
var _pop_ms: PackedInt32Array = PackedInt32Array()
var _pop_big: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX")
	_ensure_bus("UI")
	for id in ONE:
		var stream: AudioStream = load(ONE[id])
		if stream:
			_streams[id] = stream
	for tier in 4:
		var letter: String = POP_TIER[tier]
		for variant in 4:
			var stream: AudioStream = load("res://audio/td/pop_%s_%d.wav" % [letter, variant])
			if stream:
				(_pops[tier] as Array).append(stream)
	for _i in 24:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		player.max_polyphony = 1
		add_child(player)
		_players.append(player)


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
	for player in _players:
		player.stop()
	pops_played = 0
	pops_dropped = 0
	first_pop_db = 0.0
	last_pop_db = 0.0


func pop_pressure() -> int:
	_prune_pops()
	return _pop_ms.size()


func play(id: StringName, pitch_var: float = 0.05, volume_db: float = -6.0, pitch_mul: float = 1.0) -> bool:
	var stream: AudioStream = _streams.get(id)
	if stream == null:
		return false
	return _start(id, stream, pitch_var, volume_db, pitch_mul)


func play_pop(tier: int) -> bool:
	var rank := clampi(tier, 0, 3)
	var variants: Array = _pops[rank]
	if variants.is_empty():
		return false
	_prune_pops()
	var cap := POP_CAP_BIG if rank >= 2 else POP_CAP_SMALL
	if _pop_ms.size() >= cap or _live(&"pop") >= int(CAP[&"pop"]):
		if rank < 2 or _pop_big >= 2:
			pops_dropped += 1
			return false
	var duck := -4.0 * float(_pop_ms.size())
	if _pop_ms.size() >= 3:
		duck -= 4.0
	if _pop_ms.size() >= 4 and AudioMgr:
		AudioMgr.duck(0.78, 0.16)
	var volume := -8.0 + duck + float(rank) * 0.6
	var pitches := PackedFloat32Array([1.08, 1.0, 0.90, 0.78])
	var pitch := pitches[rank]
	var stream: AudioStream = variants[randi() % variants.size()]
	if not _start(&"pop", stream, 0.035, volume, pitch):
		pops_dropped += 1
		return false
	var now := Time.get_ticks_msec()
	_pop_ms.append(now)
	if rank >= 2:
		_pop_big += 1
	pops_played += 1
	last_pop_db = volume
	if pops_played == 1:
		first_pop_db = volume
	return true


func _start(group: StringName, stream: AudioStream, pitch_var: float, volume_db: float, pitch_mul: float) -> bool:
	var cap := int(CAP.get(group, 8))
	if _live(group) >= cap:
		return false
	var player := _take_player()
	if player == null:
		return false
	player.bus = "SFX"
	player.stream = stream
	player.pitch_scale = clampf(randf_range(1.0 - pitch_var, 1.0 + pitch_var) * pitch_mul, 0.68, 1.45)
	player.volume_db = volume_db + randf_range(-0.8, 0.5)
	player.play()
	var until := Time.get_ticks_msec() + int(_duration_ms(stream) / maxf(player.pitch_scale, 0.5))
	var bucket: Array = _busy.get(group, [])
	bucket.append(until)
	_busy[group] = bucket
	return true


func _take_player() -> AudioStreamPlayer:
	if _players.is_empty():
		return null
	for _i in _players.size():
		var player := _players[_cursor]
		_cursor = (_cursor + 1) % _players.size()
		if not player.playing:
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


func _prune_pops() -> void:
	var now := Time.get_ticks_msec()
	var keep := PackedInt32Array()
	var big_left := 0
	for t in _pop_ms:
		if now - t < POP_WINDOW_MS:
			keep.append(t)
	# Big-pop reserve follows the same window. Recount from scratch when the
	# window slides by dropping the reserve if every stamp expired.
	if keep.size() < _pop_ms.size():
		_pop_big = mini(_pop_big, keep.size())
	if keep.is_empty():
		_pop_big = 0
	_pop_ms = keep


func _duration_ms(stream: AudioStream) -> float:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.mix_rate > 0 and wav.data.size() > 0:
			return 1000.0 * float(wav.data.size()) / float(wav.mix_rate * 2)
	return 180.0


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
