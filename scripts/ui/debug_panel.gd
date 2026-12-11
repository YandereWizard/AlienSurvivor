class_name DebugPanel
extends CanvasLayer
## F1 live tuning. Sliders write straight into GameTuning.

const SLIDERS := [
	["Player Speed", "player_speed", 40.0, 360.0, 1.0],
	["Player Accel", "player_accel", 400.0, 6000.0, 50.0],
	["Player Friction", "player_friction", 400.0, 6000.0, 50.0],
	["Player HP pips", "player_max_hp", 1.0, 8.0, 1.0],
	["Zapper Damage", "zapper_damage", 1.0, 80.0, 0.5],
	["Zapper Fire Rate", "zapper_fire_rate", 0.4, 12.0, 0.1],
	["Zapper Range", "zapper_range", 80.0, 700.0, 5.0],
	["Chain Targets", "zapper_chain_targets", 1.0, 5.0, 1.0],
	["Chain Range", "zapper_chain_range", 40.0, 400.0, 5.0],
	["Farmer HP", "farmer_max_hp", 8.0, 300.0, 1.0],
	["Farmer Speed", "farmer_speed", 20.0, 220.0, 1.0],
	["Farmer Limp Speed", "farmer_limp_speed", 10.0, 180.0, 1.0],
	["Farmer Damage", "farmer_damage", 0.0, 5.0, 1.0],
	["Jab reach", "farmer_jab_reach", 8.0, 40.0, 1.0],
	["Farmer XP", "farmer_xp", 1.0, 20.0, 1.0],
	["Bubble spawn weight", "bubble_spawn_weight", 0.0, 5.0, 0.05],
	["Bubble size", "bubble_size_mult", 0.25, 1.2, 0.01],
	["Bubble speed x", "bubble_speed_mult", 0.8, 2.0, 0.01],
	["Farmer intro s", "farmer_intro_seconds", 10.0, 90.0, 1.0],
	["Director max x", "director_max_boost", 1.0, 1.8, 0.01],
	["Director hold x", "director_hit_hold", 0.4, 1.0, 0.01],
	["XP base", "xp_base", 4.0, 40.0, 1.0],
	["XP exponent", "xp_exponent", 1.0, 2.0, 0.05],
	["Pickup radius", "pickup_radius", 20.0, 200.0, 1.0],
	["Stage 2 HP %", "stage2_hp_ratio", 0.2, 0.9, 0.01],
	["Hit-stop Kill ms", "hitstop_kill_ms", 0.0, 160.0, 1.0],
	["Hit-stop Big ms", "hitstop_big_hit_ms", 0.0, 160.0, 1.0],
	["Knockback Hit", "knockback_hit", 0.0, 400.0, 1.0],
	["Knockback Kill", "knockback_kill", 0.0, 500.0, 1.0],
	["Shake Hit", "shake_hit", 0.0, 12.0, 0.1],
	["Shake Kill", "shake_kill", 0.0, 12.0, 0.1],
	["Shake Max", "shake_max", 0.0, 16.0, 0.1],
	["Stage1 Sparks", "stage1_sparks", 0.0, 30.0, 1.0],
	["Stage2 Smoke", "stage2_smoke", 0.0, 20.0, 1.0],
	["Stage3 Burst", "stage3_burst_particles", 0.0, 60.0, 1.0],
	["Skeleton Time", "stage3_skeleton_time", 0.1, 1.2, 0.01],
	["Cooked time", "cooked_time", 0.2, 1.4, 0.05],
	["Disintegrate flickers", "disintegrate_flickers", 2.0, 10.0, 1.0],
	["Combo window s", "combo_window", 0.4, 5.0, 0.05],
	["Combo decay s", "combo_decay_interval", 0.1, 1.5, 0.05],
	["Mood Mischief at", "combo_mischief", 2.0, 40.0, 1.0],
	["Mood Smug at", "combo_smug", 5.0, 80.0, 1.0],
	["Mood Evil at", "combo_evil", 10.0, 120.0, 1.0],
	["Max Alive", "max_alive", 1.0, 80.0, 1.0],
	["Level timer s", "wave_ramp_seconds", 20.0, 800.0, 1.0],
	["Boss HP / bar", "boss_hp_per_bar", 80.0, 1200.0, 10.0],
	["Boss telegraph", "boss_telegraph", 0.3, 1.6, 0.05],
	["Main dmg x", "main_weapon_damage_mult", 0.5, 2.5, 0.05],
	["Extra dmg x", "extra_weapon_damage_mult", 0.3, 2.0, 0.02],
	["Main tier scale", "main_tier_scale", 0.2, 1.5, 0.05],
	["Extra tier scale", "extra_tier_scale", 0.5, 2.5, 0.02],
]

@onready var list: VBoxContainer = $Root/Scroll/List

var _spawner: WaveSpawner
var _dir_lab: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	_build()


func _build() -> void:
	for c in list.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "F1 DEBUG  —  live tuning"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("F3C75E"))
	list.add_child(title)

	_add_check("God Mode", Game.god_mode, func(v: bool) -> void: Game.god_mode = v)
	_add_check("Spawn director", Tuning.data.director_enabled, func(v: bool) -> void: Tuning.data.director_enabled = v)
	_dir_lab = Label.new()
	_dir_lab.name = "DirectorStatus"
	_dir_lab.add_theme_font_size_override("font_size", 14)
	_dir_lab.add_theme_color_override("font_color", Color("8CE8FF"))
	_dir_lab.text = "Director  score --  x1.00"
	list.add_child(_dir_lab)
	_add_check("Force chain lightning", Tuning.data.zapper_chain_enabled, func(v: bool) -> void: Tuning.data.zapper_chain_enabled = v)
	_add_check("Damage Numbers", Tuning.data.damage_numbers, func(v: bool) -> void:
		Tuning.data.damage_numbers = v
		Game.damage_numbers = v
	)
	_add_finisher_row()

	var row := HBoxContainer.new()
	row.add_child(_btn("Spawn 1 Farmer", func() -> void: _spawn(1)))
	row.add_child(_btn("Spawn Wave", func() -> void: _spawn(8)))
	list.add_child(row)
	var bub_row := HBoxContainer.new()
	bub_row.add_child(_btn("Juice Straw", func() -> void: _spawn_bubble(&"juice_strawberry")))
	bub_row.add_child(_btn("Juice Blue", func() -> void: _spawn_bubble(&"juice_blueberry")))
	bub_row.add_child(_btn("Juice Lime", func() -> void: _spawn_bubble(&"juice_lime")))
	list.add_child(bub_row)
	var bub_row2 := HBoxContainer.new()
	bub_row2.add_child(_btn("Juice Lemon", func() -> void: _spawn_bubble(&"juice_lemon")))
	bub_row2.add_child(_btn("Juice Grapes", func() -> void: _spawn_bubble(&"juice_grape")))
	list.add_child(bub_row2)
	list.add_child(_btn("Spawn UFO", func() -> void: _spawn_ufo()))
	list.add_child(_btn("Spawn Chicks", func() -> void:
		if _spawner:
			for i in 6:
				_spawner.spawn_named(&"chick")
	))
	var row2 := HBoxContainer.new()
	row2.add_child(_btn("Reset Tuning", func() -> void:
		Tuning.reset_to_defaults()
		for child in list.get_children():
			child.queue_free()
		_build()
	))
	list.add_child(row2)

	var meta_row := HBoxContainer.new()
	meta_row.add_child(_btn("Grant meta XP", func() -> void:
		Meta.grant_xp(80.0)
	))
	meta_row.add_child(_btn("Reset meta", func() -> void:
		Meta.reset_all()
	))
	meta_row.add_child(_btn("Unlock levels", func() -> void:
		Meta.unlock_all()
	))
	list.add_child(meta_row)
	var boss_row := HBoxContainer.new()
	boss_row.add_child(_btn("Summon Betsy", func() -> void:
		if _spawner:
			_spawner.spawn_boss()
	))
	boss_row.add_child(_btn("Summon Chicken", func() -> void:
		if _spawner:
			_spawner.spawn_chicken_boss()
	))
	boss_row.add_child(_btn("Skip to boss", func() -> void:
		if Game.current_level:
			Game.run_time = Game.current_level.duration
	))
	list.add_child(boss_row)

	for spec in SLIDERS:
		_add_slider(String(spec[0]), String(spec[1]), float(spec[2]), float(spec[3]), float(spec[4]))


func _add_finisher_row() -> void:
	var box := VBoxContainer.new()
	var lab := Label.new()
	lab.text = "Kill finisher override"
	lab.add_theme_color_override("font_color", Color("AFCEDB"))
	var opt := OptionButton.new()
	opt.add_item("Weapon default", 0)
	opt.add_item("Zapper cooked (blue x-ray)", 1)
	opt.add_item("Disintegrator green shock", 2)
	opt.add_item("Cryo ice shatter", 3)
	opt.add_item("Simple electric", 4)
	match Tuning.data.kill_finisher:
		"cooked":
			opt.select(1)
		"disintegrate":
			opt.select(2)
		"ice":
			opt.select(3)
		"electric":
			opt.select(4)
		_:
			opt.select(0)
	opt.item_selected.connect(func(idx: int) -> void:
		match idx:
			1:
				Tuning.data.kill_finisher = "cooked"
			2:
				Tuning.data.kill_finisher = "disintegrate"
			3:
				Tuning.data.kill_finisher = "ice"
			4:
				Tuning.data.kill_finisher = "electric"
			_:
				Tuning.data.kill_finisher = "weapon"
	)
	box.add_child(lab)
	box.add_child(opt)
	list.add_child(box)


func _process(_delta: float) -> void:
	if _dir_lab == null or not is_instance_valid(_dir_lab):
		return
	if _spawner == null:
		_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	var on := Tuning.data.director_enabled
	var score := 0.5
	var mult := 1.0
	if _spawner and _spawner.director:
		score = _spawner.director.score
		mult = _spawner.director.multiplier
	_dir_lab.text = "Director  score %.2f  x%.2f  %s" % [score, mult, "ON" if on else "OFF"]


func _add_check(text: String, start: bool, cb: Callable) -> void:
	var b := CheckButton.new()
	b.text = text
	b.button_pressed = start
	b.toggled.connect(cb)
	list.add_child(b)


func _add_slider(label: String, prop: String, mn: float, mx: float, step: float) -> void:
	var box := VBoxContainer.new()
	var head := Label.new()
	var val: float = Tuning.data.get(prop)
	head.text = "%s  %.2f" % [label, val]
	head.add_theme_font_size_override("font_size", 13)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step
	sl.value = val
	sl.custom_minimum_size = Vector2(280, 16)
	sl.value_changed.connect(func(v: float) -> void:
		Tuning.data.set(prop, v)
		head.text = "%s  %.2f" % [label, v]
	)
	box.add_child(head)
	box.add_child(sl)
	list.add_child(box)


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		cb.call()
	)
	return b


func _spawn(n: int) -> void:
	if _spawner == null:
		_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	if _spawner:
		if n == 1:
			_spawner.spawn_named(&"farmer")
		else:
			_spawner.spawn_wave(n)


func _spawn_bubble(id: StringName) -> void:
	if _spawner == null:
		_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	if _spawner:
		_spawner.spawn_named(id)


func _spawn_ufo() -> void:
	var us := get_tree().get_first_node_in_group("ufo_spawner") as UfoSpawner
	if us == null:
		us = get_tree().root.find_child("UfoSpawner", true, false) as UfoSpawner
	if us:
		us.spawn_near_player()
	else:
		var p := Game.player.global_position if Game.player else Vector2.ZERO
		UfoPad.spawn(get_tree(), p + Vector2(70, 16))
