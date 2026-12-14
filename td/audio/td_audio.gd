extends Node
## Pooled tower-defense SFX. Turret one-shots are the original files and
## play() path. Bubble pops are one cartoon family (see POP_STYLE) with a
## short voice cap so a wave fizzes instead of stacking into a clip.
## Pop files are trimmed CC0 recordings; see audio/td/CREDITS.md.

const POP_STYLE := "a"  # "a" bright plip, "b" round bloop, "c" snappy click
const POP_CAP := 10
const POP_CAP_SMALL := POP_CAP
const POP_WINDOW_MS := 80
const PITCH_JITTER := 0.06
const POP_DB := -14.0
const POP_DUCK := -1.5
const SPLIT_DB := -3.0
const SPLIT_PITCH := 1.08
const TIER_0 := 1.04
const TIER_1 := 1.00
const TIER_2 := 0.96
const TIER_3 := 0.92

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
	&"pop": 10,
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
var last_pitch: float = 1.0
var last_pitch_mul: float = 1.0

var _streams: Dictionary = {}
var _variants: Array[AudioStream] = []
var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _busy: Dictionary = {}
var _pop_ms: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX")
	_ensure_bus("UI")
	for id in ONE:
		var stream: AudioStream = load(ONE[id])
		if stream:
			_streams[id] = stream
	for variant in 4:
		var stream: AudioStream = load("res://audio/td/pop_%s_%d.wav" % [POP_STYLE, variant])
		if stream:
			_variants.append(stream)
	# Ten pops plus turret shots. The extra players keep the pop cap from
	# stealing every voice a tower was already allowed to use.
	for _i in 32:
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
	_busy.clear()
	for player in _players:
		player.stop()
	pops_played = 0
	pops_dropped = 0
	first_pop_db = 0.0
	last_pop_db = 0.0
	last_pitch = 1.0
	last_pitch_mul = 1.0


func pop_pressure() -> int:
	_prune_pops()
	return _pop_ms.size()


func active_pop_voices() -> int:
	return _live(&"pop")


func _tier_pitch(rank: int) -> float:
	match rank:
		0:
			return TIER_0
		1:
			return TIER_1
		2:
			return TIER_2
		_:
			return TIER_3


func play(id: StringName, pitch_var: float = 0.05, volume_db: float = -6.0, pitch_mul: float = 1.0) -> bool:
	var stream: AudioStream = _streams.get(id)
	if stream == null:
		return false
	return _start(id, stream, pitch_var, volume_db, pitch_mul)


func play_pop(tier: int, split: bool = false) -> bool:
	var rank := clampi(tier, 0, 3)
	if _variants.is_empty():
		return false
	_prune_pops()
	if _pop_ms.size() >= POP_CAP or _live(&"pop") >= int(CAP[&"pop"]):
		pops_dropped += 1
		return false
	var volume := POP_DB + POP_DUCK * float(_pop_ms.size())
	if split:
		volume += SPLIT_DB
	var pitch := _tier_pitch(rank) * (SPLIT_PITCH if split else 1.0)
	var stream: AudioStream = _variants[randi() % _variants.size()]
	last_pitch_mul = pitch
	if not _start(&"pop", stream, PITCH_JITTER, volume, pitch):
		pops_dropped += 1
		return false
	_pop_ms.append(Time.get_ticks_msec())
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
	last_pitch = player.pitch_scale
	player.volume_db = volume_db + randf_range(-0.6, 0.35)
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
	for t in _pop_ms:
		if now - t < POP_WINDOW_MS:
			keep.append(t)
	_pop_ms = keep


func _duration_ms(stream: AudioStream) -> float:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.mix_rate > 0 and wav.data.size() > 0:
			return 1000.0 * float(wav.data.size()) / float(wav.mix_rate * 2)
	return 80.0


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
