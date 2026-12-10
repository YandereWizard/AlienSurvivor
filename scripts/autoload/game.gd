extends Node
## Autoload `Game` — run state, settings, scene flow.

signal run_stats_changed
signal player_hp_changed(current: float, maximum: float)
signal player_died
signal player_hurt
signal kill_registered(combo: int)

const TITLE_SCENE := "res://scenes/ui/title.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"
const SETTINGS_PATH := "user://settings.cfg"

var master_volume: float = 0.85
var sfx_volume: float = 0.9
var music_volume: float = 0.45
var god_mode: bool = false
var damage_numbers: bool = true

var run_time: float = 0.0
var kills: int = 0
var best_combo: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var player: Node2D
var arena: Node2D
var is_run_active: bool = false
var is_dead: bool = false
var _run_clock_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_volumes()


func _process(delta: float) -> void:
	if not is_run_active or is_dead or _run_clock_paused:
		return
	if get_tree().paused:
		return
	var ts: float = Engine.time_scale
	if ts <= 0.001:
		return
	run_time += delta / maxf(ts, 0.001)
	var real_dt := delta / maxf(ts, 0.001)
	if combo > 0:
		combo_timer -= real_dt
		if combo_timer <= 0.0:
			combo = maxi(combo - 1, 0)
			combo_timer = Tuning.data.combo_decay_interval if combo > 0 else 0.0
			run_stats_changed.emit()


func start_run() -> void:
	run_time = 0.0
	kills = 0
	best_combo = 0
	combo = 0
	combo_timer = 0.0
	is_dead = false
	is_run_active = true
	god_mode = false
	player = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(GAME_SCENE)


func go_title() -> void:
	is_run_active = false
	is_dead = false
	player = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(TITLE_SCENE)


func register_kill() -> void:
	kills += 1
	combo += 1
	combo_timer = Tuning.data.combo_window
	if combo > best_combo:
		best_combo = combo
	kill_registered.emit(combo)
	run_stats_changed.emit()


func notify_hp(current: float, maximum: float) -> void:
	player_hp_changed.emit(current, maximum)


func notify_hurt() -> void:
	player_hurt.emit()


func combo_mood() -> StringName:
	var t := Tuning.data
	if combo >= t.combo_evil:
		return &"evil"
	if combo >= t.combo_smug:
		return &"smug"
	if combo >= t.combo_mischief:
		return &"mischief"
	return &"cute"


func notify_death() -> void:
	if is_dead:
		return
	is_dead = true
	is_run_active = false
	player_died.emit()


func time_string() -> String:
	var t := int(run_time)
	return "%02d:%02d" % [t / 60, t % 60]


func apply_volumes() -> void:
	_set_bus("Master", master_volume)
	_set_bus("SFX", sfx_volume)
	_set_bus("Music", music_volume)


func _set_bus(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	var v := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(v) if v > 0.001 else -80.0)
	AudioServer.set_bus_mute(idx, v <= 0.001)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master", master_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	damage_numbers = bool(cfg.get_value("game", "damage_numbers", true))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("game", "damage_numbers", damage_numbers)
	cfg.save(SETTINGS_PATH)
