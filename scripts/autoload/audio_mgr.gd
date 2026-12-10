extends Node
## Autoload `AudioMgr` — pooled one-shot SFX on the SFX bus.

const SFX := {
	&"zap_shot": "res://audio/sfx/zap_shot.wav",
	&"hit": "res://audio/sfx/hit.wav",
	&"hat_pop": "res://audio/sfx/hat_pop.wav",
	&"electric_burst": "res://audio/sfx/electric_burst.wav",
	&"farmer_yelp": "res://audio/sfx/farmer_yelp.wav",
	&"farmer_grunt": "res://audio/sfx/farmer_grunt.wav",
	&"pickaxe_swing": "res://audio/sfx/pitchfork_jab.wav",
	&"pitchfork_jab": "res://audio/sfx/pitchfork_jab.wav",
	&"player_hurt": "res://audio/sfx/player_hurt.wav",
	&"ui_click": "res://audio/sfx/ui_click.wav",
	&"kill_pop": "res://audio/sfx/kill_pop.wav",
	&"title_sting": "res://audio/sfx/title_sting.wav",
	&"glass_crack": "res://audio/sfx/glass_crack.wav",
	&"disintegrate": "res://audio/sfx/disintegrate.wav",
	&"cooked": "res://audio/sfx/cooked.wav",
	&"ice_shatter": "res://audio/sfx/ice_shatter.wav",
	&"freeze": "res://audio/sfx/freeze.wav",
	&"level_up": "res://audio/sfx/level_up.wav",
	&"xp_pickup": "res://audio/sfx/xp_pickup.wav",
	&"meta_fill": "res://audio/sfx/meta_fill.wav",
	&"cryo_shot": "res://audio/sfx/cryo_shot.wav",
	&"probe_shot": "res://audio/sfx/probe_shot.wav",
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for key in SFX:
		var s: AudioStream = load(SFX[key])
		if s:
			_streams[key] = s
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.max_polyphony = 1
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.stream = load("res://audio/music/farm_hum.wav")
	_music.autoplay = false
	add_child(_music)


func play(id: StringName, pitch_var: float = 0.08, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _streams.get(id)
	if stream == null:
		return
	var p := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	p.stop()
	p.stream = stream
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.volume_db = volume_db
	p.play()


func play_ui() -> void:
	play(&"ui_click", 0.02, -4.0)


func start_music() -> void:
	if _music.stream and not _music.playing:
		_music.play()


func stop_music() -> void:
	_music.stop()


func _ensure_buses() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "SFX")
		AudioServer.set_bus_send(i, "Master")
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Music")
		AudioServer.set_bus_send(i, "Master")
