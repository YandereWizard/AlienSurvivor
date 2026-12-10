extends Node
## Autoload `Game` — run state, settings, scene flow, in-run XP / loadout.

signal run_stats_changed
signal player_hp_changed(current: float, maximum: float)
signal player_died
signal player_hurt
signal kill_registered(combo: int)
signal xp_changed(current: float, needed: float, run_level: int)
signal level_up_queued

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

var run_loadout: Dictionary = {}
var run_xp: float = 0.0
var run_level: int = 1
var pending_level_ups: int = 0
var last_meta_award: float = 0.0
var last_meta_gained_levels: int = 0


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
	run_loadout = {&"zapper": 1}
	run_xp = 0.0
	run_level = 1
	pending_level_ups = 0
	last_meta_award = 0.0
	last_meta_gained_levels = 0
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


func add_run_xp(amount: float) -> void:
	if amount <= 0.0 or is_dead:
		return
	run_xp += amount * Meta.xp_value_mult()
	var need := xp_to_next()
	var ding := false
	while need > 0.0 and run_xp >= need:
		run_xp -= need
		run_level += 1
		pending_level_ups += 1
		ding = true
		need = xp_to_next()
	xp_changed.emit(run_xp, xp_to_next(), run_level)
	if ding:
		level_up_queued.emit()


func xp_to_next() -> float:
	return Tuning.data.xp_base * pow(float(run_level), Tuning.data.xp_exponent)


func weapon_level(id: StringName) -> int:
	return int(run_loadout.get(id, 0))


func apply_offer(offer: Dictionary) -> void:
	var id: StringName = offer.get("id", &"")
	if id == &"heal":
		if player and player.has_method("heal"):
			player.heal(1.0)
		return
	var nxt: int = int(offer.get("next", 1))
	run_loadout[id] = nxt
	if player and player.has_method("rebuild_arsenal"):
		player.rebuild_arsenal()


func build_offers() -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for id in WeaponCatalog.ORDER:
		var lv := weapon_level(id)
		var data := WeaponCatalog.get_data(id)
		if data == null:
			continue
		if lv <= 0:
			var st := data.stats_at(1)
			pool.append({
				"id": id,
				"next": 1,
				"is_new": true,
				"title": st.card_title,
				"body": st.card_body,
			})
		elif lv < data.max_level:
			var st2 := data.stats_at(lv + 1)
			pool.append({
				"id": id,
				"next": lv + 1,
				"is_new": false,
				"title": st2.card_title,
				"body": st2.card_body,
			})
	pool.shuffle()
	var out: Array[Dictionary] = []
	for o in pool:
		out.append(o)
		if out.size() >= 3:
			break
	while out.size() < 3:
		out.append({
			"id": &"heal",
			"next": 0,
			"is_new": false,
			"title": "Emergency Patch",
			"body": "Restore 1 helmet pip. Always useful.",
		})
	return out


func award_meta_from_run() -> void:
	last_meta_award = Meta.run_meta_xp(kills, run_time)
	last_meta_gained_levels = Meta.grant_xp(last_meta_award)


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
	award_meta_from_run()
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
