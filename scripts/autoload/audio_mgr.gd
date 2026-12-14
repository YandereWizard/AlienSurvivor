extends Node
## Pooled SFX with per-id voice caps, streak pitch, and music ducking.

const SFX := {
	&"zap_shot": "res://audio/sfx/zap_shot.wav",
	&"zap_charge": "res://audio/sfx/zap_charge.wav",
	&"grenade_thump": "res://audio/sfx/grenade_thump.wav",
	&"grenade_boom": "res://audio/sfx/grenade_boom.wav",
	&"disc_throw": "res://audio/sfx/disc_throw.wav",
	&"disc_hit": "res://audio/sfx/disc_hit.wav",
	&"zap_chain": "res://audio/sfx/zap_chain.wav",
	&"zap_shock": "res://audio/sfx/zap_shock.wav",
	&"hit": "res://audio/sfx/hit.wav",
	&"hit_thump": "res://audio/sfx/hit_thump.wav",
	&"hat_pop": "res://audio/sfx/hat_pop.wav",
	&"electric_burst": "res://audio/sfx/electric_burst.wav",
	&"farmer_yelp": "res://audio/sfx/farmer_yelp.wav",
	&"farmer_grunt": "res://audio/sfx/farmer_grunt.wav",
	&"pickaxe_swing": "res://audio/sfx/pitchfork_jab.wav",
	&"pitchfork_jab": "res://audio/sfx/pitchfork_jab.wav",
	&"player_hurt": "res://audio/sfx/player_hurt.wav",
	&"ui_click": "res://audio/sfx/ui_click.wav",
	&"ui_hover": "res://audio/sfx/ui_hover.wav",
	&"menu_open": "res://audio/sfx/menu_open.wav",
	&"kill_pop": "res://audio/sfx/kill_pop.wav",
	&"bubble_pop": "res://audio/sfx/juice_pop.wav",
	&"juice_pop": "res://audio/sfx/juice_pop.wav",
	&"juice_fizz": "res://audio/sfx/juice_fizz.wav",
	&"juice_cluster": "res://audio/sfx/juice_cluster.wav",
	&"title_sting": "res://audio/sfx/title_sting.wav",
	&"glass_crack": "res://audio/sfx/glass_crack.wav",
	&"disintegrate": "res://audio/sfx/disintegrate.wav",
	&"disintegrate_charge": "res://audio/sfx/disintegrate_charge.wav",
	&"disintegrate_crumble": "res://audio/sfx/disintegrate_crumble.wav",
	&"cooked": "res://audio/sfx/cooked.wav",
	&"ice_shatter": "res://audio/sfx/ice_shatter.wav",
	&"freeze": "res://audio/sfx/freeze.wav",
	&"level_up": "res://audio/sfx/level_up.wav",
	&"xp_pickup": "res://audio/sfx/xp_pickup.wav",
	&"meta_fill": "res://audio/sfx/meta_fill.wav",
	&"cryo_shot": "res://audio/sfx/cryo_shot.wav",
	&"probe_shot": "res://audio/sfx/probe_shot.wav",
	&"probe_impact": "res://audio/sfx/probe_impact.wav",
	&"gun_pop": "res://audio/sfx/gun_pop.wav",
	&"gun_boing": "res://audio/sfx/gun_boing.wav",
	&"police_whistle": "res://audio/sfx/police_whistle.wav",
	&"police_radio": "res://audio/sfx/police_radio.wav",
	&"stun": "res://audio/sfx/stun.wav",
	&"cow_moo": "res://audio/sfx/cow_moo.wav",
	&"cow_moo_sad": "res://audio/sfx/cow_moo_sad.wav",
	&"corn_rustle": "res://audio/sfx/corn_rustle.wav",
	&"tractor_rev": "res://audio/sfx/tractor_rev.wav",
	&"tractor_charge": "res://audio/sfx/tractor_charge.wav",
	&"boss_telegraph": "res://audio/sfx/boss_telegraph.wav",
	&"boss_defeat": "res://audio/sfx/boss_defeat.wav",
	&"ufo_hum": "res://audio/sfx/ufo_hum.wav",
	&"chicken_cluck": "res://audio/sfx/chicken_cluck.wav",
	&"chicken_hop": "res://audio/sfx/chicken_hop.wav",
	&"egg_hatch": "res://audio/sfx/egg_hatch.wav",
	&"buff_channel": "res://audio/sfx/buff_channel.wav",
	&"buff_complete": "res://audio/sfx/buff_complete.wav",
	&"victory": "res://audio/sfx/victory.wav",
	&"beam": "res://audio/sfx/beam.wav",
	&"buff_speed": "res://audio/sfx/buff_speed.wav",
	&"buff_damage": "res://audio/sfx/buff_damage.wav",
	&"buff_rapid": "res://audio/sfx/buff_rapid.wav",
	&"buff_shield": "res://audio/sfx/buff_shield.wav",
	&"buff_double_xp": "res://audio/sfx/buff_double_xp.wav",
	&"buff_magnet": "res://audio/sfx/buff_magnet.wav",
	&"magnet_chime": "res://audio/sfx/magnet_chime.wav",
	&"farm_alarm": "res://audio/sfx/farm_alarm.wav",
	&"fence_thunk": "res://audio/sfx/fence_thunk.wav",
	&"boss_shockwave": "res://audio/sfx/grenade_thump.wav",
}

const CAP := {
	&"hit": 6,
	&"gun_pop": 4,
	&"zap_shot": 5,
	&"zap_charge": 1,
	&"grenade_boom": 4,
	&"disc_throw": 3,
	&"disc_hit": 6,
	&"xp_pickup": 4,
	&"magnet_chime": 6,
	&"corn_rustle": 2,
	&"kill_pop": 4,
	&"bubble_pop": 3,
	&"juice_pop": 4,
	&"juice_fizz": 2,
	&"juice_cluster": 2,
	&"cow_moo": 2,
	&"chicken_cluck": 3,
	&"buff_channel": 1,
}

const MUSIC := {
	&"title": "res://audio/music/dfs_particle_voyager.ogg",
	&"level_1": "res://audio/music/dfs_start_your_engine.ogg",
	&"level_2": "res://audio/music/dfs_laser_gun.ogg",
	&"level_3": "res://audio/music/dfs_faster_stronger_harder.ogg",
	&"farm": "res://audio/music/dfs_run_baby_run.ogg",
	&"police": "res://audio/music/dfs_black_hole.ogg",
	&"boss": "res://audio/music/dfs_demolition_race.ogg",
}

## Quiet layer pop. -17 dB vs default SFX (0 dB on the SFX bus).
const BUBBLE_POP_DB := -17.0
const BUBBLE_POP_WINDOW_MS := 50
const BUBBLE_POP_MAX := 3

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _voices: Dictionary = {}
var _bubble_pop_ms: PackedInt32Array = PackedInt32Array()
var last_juice_ids: PackedStringArray = PackedStringArray()
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music: AudioStreamPlayer
var _duck_left: float = 0.0
var _hover_ms: int = 0
var _duck_to: float = 1.0
var _music_id: StringName = &""
var _xfade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for key in SFX:
		var s: AudioStream = load(SFX[key])
		if s:
			_streams[key] = s
	for i in 20:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.max_polyphony = 1
		add_child(p)
		_players.append(p)
	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	for p in [_music_a, _music_b]:
		p.bus = "Music"
		p.autoplay = false
		add_child(p)
	_music = _music_a


func _process(delta: float) -> void:
	if _duck_left <= 0.0:
		return
	_duck_left -= delta
	var u := clampf(_duck_left / 0.55, 0.0, 1.0)
	var lin := lerpf(Game.music_volume, Game.music_volume * _duck_to, u)
	_set_music_lin(lin)
	if _duck_left <= 0.0:
		_set_music_lin(Game.music_volume)


func play(id: StringName, pitch_var: float = 0.08, volume_db: float = 0.0, pitch_mul: float = 1.0) -> void:
	_play(id, pitch_var, volume_db, pitch_mul)


func play_streak(id: StringName, streak: int, pitch_var: float = 0.04, volume_db: float = 0.0) -> void:
	var climb := 1.0 + minf(float(streak), 12.0) * 0.035
	_play(id, pitch_var, volume_db, climb)


func play_at(id: StringName, at: Vector2, pitch_var: float = 0.08, volume_db: float = 0.0) -> void:
	var extra := 0.0
	if Game.player:
		var d: float = at.distance_to(Game.player.global_position)
		extra = clampf((d - 80.0) / 900.0, 0.0, 1.0) * -12.0
	_play(id, pitch_var, volume_db + extra, 1.0)


func play_bubble_pop(layers_left: int = 1) -> void:
	play_juice_pop(layers_left)


func play_juice_pop(layer: int = 1) -> void:
	var now := Time.get_ticks_msec()
	var keep := PackedInt32Array()
	for t in _bubble_pop_ms:
		if now - t < BUBBLE_POP_WINDOW_MS:
			keep.append(t)
	_bubble_pop_ms = keep
	if _bubble_pop_ms.size() >= BUBBLE_POP_MAX:
		return
	_bubble_pop_ms.append(now)
	var n := clampi(layer, 1, 5)
	# Inner fruit sits higher. ±8% via pitch_var.
	var mul := 1.18
	if n >= 5:
		mul = 0.90
	elif n == 4:
		mul = 0.98
	elif n == 3:
		mul = 1.06
	elif n == 2:
		mul = 1.12
	last_juice_ids = PackedStringArray()
	last_juice_ids.append(&"juice_pop")
	_play(&"juice_pop", 0.08, BUBBLE_POP_DB, mul)
	# Lemon (+grapes) add a citrus squirt; grapes also add a cluster multi-pop.
	if n >= 4:
		last_juice_ids.append(&"juice_fizz")
		_play(&"juice_fizz", 0.06, BUBBLE_POP_DB + 1.5, 1.04)
	if n >= 5:
		last_juice_ids.append(&"juice_cluster")
		_play(&"juice_cluster", 0.05, BUBBLE_POP_DB - 1.0, 0.94)


func _play(id: StringName, pitch_var: float, volume_db: float, pitch_mul: float, bus_name: String = "SFX") -> void:
	var stream: AudioStream = _streams.get(id)
	if stream == null:
		return
	var cap := int(CAP.get(id, 8))
	var live := int(_voices.get(id, 0))
	if live >= cap:
		return
	var p := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	p.stop()
	p.bus = bus_name
	p.stream = stream
	p.pitch_scale = clampf((randf_range(1.0 - pitch_var, 1.0 + pitch_var)) * pitch_mul, 0.7, 1.55)
	p.volume_db = volume_db + randf_range(-1.2, 0.6)
	p.play()
	_voices[id] = live + 1
	var dur := 0.2
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.mix_rate > 0:
			var ch := 2 if wav.stereo else 1
			dur = maxf(0.08, float(wav.data.size()) / float(wav.mix_rate * ch * 2))
	get_tree().create_timer(0.22).timeout.connect(func() -> void:
		_voices[id] = maxi(int(_voices.get(id, 1)) - 1, 0)
	, CONNECT_ONE_SHOT)


func play_ui() -> void:
	_ensure_buses()
	_play(&"ui_click", 0.02, -4.0, 1.0, "UI")


func play_ui_hover() -> void:
	var now := Time.get_ticks_msec()
	if now - _hover_ms < 90:
		return
	_hover_ms = now
	_ensure_buses()
	_play(&"ui_hover", 0.04, -10.0, 1.0, "UI")


func start_music(kind: StringName = &"") -> void:
	if kind == &"":
		if get_tree().current_scene and String(get_tree().current_scene.scene_file_path).find("title") >= 0:
			kind = &"title"
		elif Game.current_level:
			kind = Game.current_level.music_id
		else:
			kind = &"level_1"
	if kind == _music_id and _music.playing:
		return
	var path: String = MUSIC.get(kind, MUSIC[&"level_1"])
	if not ResourceLoader.exists(path):
		path = "res://audio/music/farm_hum.wav"
	var incoming := _music_b if _music == _music_a else _music_a
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	incoming.stream = stream
	incoming.volume_db = -40.0
	incoming.play()
	if _xfade and _xfade.is_valid():
		_xfade.kill()
	_xfade = create_tween().set_parallel(true)
	_xfade.tween_property(incoming, "volume_db", 0.0, 0.85)
	if _music.playing:
		_xfade.tween_property(_music, "volume_db", -48.0, 0.85)
		_xfade.chain().tween_callback(_music.stop)
	_music = incoming
	_music_id = kind
	_set_music_lin(Game.music_volume)


func stop_music() -> void:
	_music_a.stop()
	_music_b.stop()
	_music_id = &""


func duck(to_linear: float = 0.45, seconds: float = 0.55) -> void:
	_duck_to = clampf(to_linear, 0.15, 1.0)
	_duck_left = maxf(_duck_left, seconds)


func unduck() -> void:
	_duck_left = minf(_duck_left, 0.28)


func _set_music_lin(lin: float) -> void:
	var idx := AudioServer.get_bus_index("Music")
	if idx < 0:
		return
	var v := clampf(lin, 0.0, 1.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(v) if v > 0.001 else -80.0)


func _ensure_buses() -> void:
	for bus in ["SFX", "Music", "UI"]:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus)
		AudioServer.set_bus_send(i, "Master")
