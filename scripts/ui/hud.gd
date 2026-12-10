class_name HUD
extends CanvasLayer

const PIP := "res://art/ui/pip_helmet.png"
const PIP_EMPTY := "res://art/ui/pip_helmet_empty.png"

@onready var pips: HBoxContainer = $Root/Pips
@onready var kills: Label = $Root/Kills
@onready var timer: Label = $Root/Timer
@onready var combo: Label = $Root/Combo
@onready var vignette: ColorRect = $Root/Vignette
@onready var xp_bar: ProgressBar = $Root/XpBar
@onready var xp_label: Label = $Root/XpLabel
@onready var boss_root: Control = $Root/BossRoot
@onready var boss_name: Label = $Root/BossRoot/BossName
@onready var boss_bar: ProgressBar = $Root/BossRoot/BossBar

var _pip_icons: Array[TextureRect] = []
var _vignette_mat: ShaderMaterial
var _pip_count: int = 0
var _buff_row: HBoxContainer
var _buff_chips: Dictionary = {}
var _xp_tw: Tween
var _boss_tw: Tween
var _track: Control
var _track_fill: ColorRect
var _track_ticks: Control
var _tractor: TextureRect
var _wave_label: Label
var _wave_vignette: ColorRect
var _wave_vignette_mat: ShaderMaterial
var _wave_arrows: Array[TextureRect] = []
var _wave_pulse: Tween


func _ready() -> void:
	Game.player_hp_changed.connect(_on_hp)
	Game.run_stats_changed.connect(_on_stats)
	Game.kill_registered.connect(_on_kill)
	Game.player_hurt.connect(_on_hurt)
	Game.xp_changed.connect(_on_xp)
	Game.boss_hp_changed.connect(_on_boss)
	Game.boss_spawned.connect(func(_b) -> void:
		if Game.is_run_active and not Game.is_dead and not Game.run_cleared:
			boss_root.visible = true
			if _track:
				_track.visible = false
	)
	Game.run_won.connect(func() -> void: hide_boss_chrome())
	Game.player_died.connect(func() -> void: hide_boss_chrome())
	if Game.has_signal("boss_cleared") and not Game.boss_cleared.is_connected(hide_boss_chrome):
		Game.boss_cleared.connect(hide_boss_chrome)
	combo.modulate.a = 0.0
	combo.pivot_offset = Vector2(100, 18)
	_build_pips(int(round(Meta.helmet_pips())))
	_setup_vignette()
	_style_bars()
	if Game.player:
		_on_hp(Game.player.hp, Game.player.max_hp)
	_on_stats()
	_on_xp(Game.run_xp, Game.xp_to_next(), Game.run_level)
	_buff_row = HBoxContainer.new()
	_buff_row.position = Vector2(20, 100)
	_buff_row.add_theme_constant_override("separation", 8)
	$Root.add_child(_buff_row)
	if not Game.buffs_changed.is_connected(_refresh_buffs):
		Game.buffs_changed.connect(_refresh_buffs)
	if not Game.wave_incoming.is_connected(_on_wave_incoming):
		Game.wave_incoming.connect(_on_wave_incoming)
	_build_progress()
	_build_wave_alert()


func _process(_delta: float) -> void:
	if Game.is_run_active or Game.is_dead or Game.run_cleared:
		timer.text = Game.time_string()
	_update_progress()
	kills.text = "ZAPPED %d" % Game.kills
	if Game.is_dead or Game.run_cleared:
		combo.modulate.a = 0.0
	elif Game.combo > 0:
		combo.text = "x%d" % Game.combo
		combo.modulate.a = 1.0
	_tick_buff_timers()


func _build_pips(count: int) -> void:
	for c in pips.get_children():
		c.queue_free()
	_pip_icons.clear()
	_pip_count = maxi(count, 1)
	var filled: Texture2D = load(PIP)
	for i in _pip_count:
		var tr := TextureRect.new()
		tr.texture = filled
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.custom_minimum_size = Vector2(24, 24)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pips.add_child(tr)
		_pip_icons.append(tr)


func _setup_vignette() -> void:
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = load("res://shaders/vignette.gdshader") as Shader
	_vignette_mat.set_shader_parameter("intensity", 0.0)
	vignette.material = _vignette_mat
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_hp(current: float, maximum: float) -> void:
	var max_pips := clampi(int(round(maximum)), 1, 8)
	if max_pips != _pip_count:
		_build_pips(max_pips)
	var filled_n := clampi(int(round(current)), 0, max_pips)
	var empty_tex: Texture2D = load(PIP_EMPTY)
	var full_tex: Texture2D = load(PIP)
	for i in _pip_icons.size():
		_pip_icons[i].texture = full_tex if i < filled_n else empty_tex
		_pip_icons[i].modulate = Color.WHITE if i < filled_n else Color(1, 1, 1, 0.45)


func _on_xp(current: float, needed: float, run_level: int) -> void:
	xp_bar.max_value = maxf(needed, 1.0)
	if _xp_tw and _xp_tw.is_valid():
		_xp_tw.kill()
	_xp_tw = xp_bar.create_tween()
	_xp_tw.tween_property(xp_bar, "value", current, 0.12).set_trans(Tween.TRANS_SINE)
	xp_label.text = "LV %d" % run_level


func _on_stats() -> void:
	kills.text = "ZAPPED %d" % Game.kills
	if Game.combo <= 0:
		combo.modulate.a = 0.0
	else:
		combo.text = "x%d" % Game.combo
		combo.modulate.a = 1.0


func _on_kill(c: int) -> void:
	combo.text = "x%d" % c
	combo.modulate.a = 1.0
	combo.scale = Vector2(1.45, 1.45)
	var tw := combo.create_tween()
	tw.tween_property(combo, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_hurt() -> void:
	if _vignette_mat == null:
		return
	_vignette_mat.set_shader_parameter("intensity", 1.0)
	var tw := create_tween()
	tw.tween_method(_set_vignette, 1.0, 0.0, 0.28)


func _set_vignette(v: float) -> void:
	if _vignette_mat:
		_vignette_mat.set_shader_parameter("intensity", v)


func _refresh_buffs() -> void:
	var gone: Array = []
	for k in _buff_chips.keys():
		if not Game.has_buff(k):
			gone.append(k)
	for k in gone:
		var n: Control = _buff_chips[k]
		n.queue_free()
		_buff_chips.erase(k)
	for k in Game.active_buffs.keys():
		if _buff_chips.has(k):
			continue
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 4)
		var icon := TextureRect.new()
		var path := "res://art/vfx/buffs/%s.png" % String(k)
		if ResourceLoader.exists(path):
			icon.texture = load(path) as Texture2D
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(28, 28)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var lab := Label.new()
		lab.name = "Time"
		lab.add_theme_font_size_override("font_size", 14)
		lab.add_theme_color_override("font_outline_color", Color("25354C"))
		lab.add_theme_constant_override("outline_size", 4)
		chip.add_child(icon)
		chip.add_child(lab)
		_buff_row.add_child(chip)
		_buff_chips[k] = chip
	_tick_buff_timers()


func _tick_buff_timers() -> void:
	for k in _buff_chips.keys():
		var chip: Control = _buff_chips[k]
		var lab := chip.get_node_or_null("Time") as Label
		if lab:
			lab.text = "%s %0.0fs" % [String(k).replace("_", " ").to_upper(), Game.buff_left(k)]


func _style_bars() -> void:
	xp_bar.show_percentage = false
	_apply_bar(xp_bar, Color("51BFB4"), Color("1A2433"), 8.0)
	_apply_bar(boss_bar, Color("EF765E"), Color("1A2433"), 10.0)


func _apply_bar(bar: ProgressBar, fill: Color, back: Color, radius: float) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = back
	bg.corner_radius_top_left = int(radius)
	bg.corner_radius_top_right = int(radius)
	bg.corner_radius_bottom_left = int(radius)
	bg.corner_radius_bottom_right = int(radius)
	bg.anti_aliasing = true
	bg.content_margin_left = 2
	bg.content_margin_right = 2
	bg.content_margin_top = 2
	bg.content_margin_bottom = 2
	var fg := bg.duplicate() as StyleBoxFlat
	fg.bg_color = fill
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)


func _build_progress() -> void:
	_track = Control.new()
	_track.name = "LevelTrack"
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_track.offset_left = -110.0
	_track.offset_right = 110.0
	_track.offset_top = 50.0
	_track.offset_bottom = 56.0
	$Root.add_child(_track)
	var bg := ColorRect.new()
	bg.color = Color("1A2433")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(bg)
	_track_fill = ColorRect.new()
	_track_fill.color = Color("51BFB4")
	_track_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_track_fill.offset_right = 2.0
	_track.add_child(_track_fill)
	_track_ticks = Control.new()
	_track_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track_ticks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_track.add_child(_track_ticks)
	_track.clip_contents = false
	_tractor = TextureRect.new()
	_tractor.texture = load("res://art/world/tractor_prop.png") as Texture2D
	_tractor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tractor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tractor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tractor.custom_minimum_size = Vector2(22, 18)
	_tractor.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_tractor.anchor_right = 0.0
	_tractor.anchor_bottom = 0.0
	_tractor.offset_left = 0.0
	_tractor.offset_top = -7.0
	_tractor.offset_right = 22.0
	_tractor.offset_bottom = 11.0
	_tractor.size = Vector2(22, 18)
	_tractor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(_tractor)
	_rebuild_ticks()


func _rebuild_ticks() -> void:
	if _track_ticks == null:
		return
	for c in _track_ticks.get_children():
		c.queue_free()
	var lv := Game.current_level
	if lv == null:
		return
	var dur := maxf(lv.duration, 1.0)
	for t in lv.wave_times():
		var u := clampf(float(t) / dur, 0.0, 1.0)
		var tick := ColorRect.new()
		tick.color = Color("AFCEDB")
		tick.size = Vector2(2, 8)
		tick.position = Vector2(u * 220.0 - 1.0, -1.0)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_track_ticks.add_child(tick)


func hide_boss_chrome() -> void:
	if boss_root:
		boss_root.visible = false
	if _tractor:
		_tractor.visible = Game.is_run_active and not Game.is_dead and not Game.run_cleared
	if _track:
		_track.visible = Game.is_run_active and not Game.is_dead and not Game.run_cleared
	timer.visible = true
	if Game.is_dead or Game.run_cleared:
		combo.modulate.a = 0.0


func _exit_tree() -> void:
	if _xp_tw and _xp_tw.is_valid():
		_xp_tw.kill()
	if _boss_tw and _boss_tw.is_valid():
		_boss_tw.kill()
	if _wave_pulse and _wave_pulse.is_valid():
		_wave_pulse.kill()


func _update_progress() -> void:
	if _track == null:
		return
	var fight := boss_root.visible or Game.run_cleared or Game.is_dead or not Game.is_run_active
	_track.visible = not fight
	if _tractor:
		_tractor.visible = not fight
	timer.visible = fight or Game.is_run_active
	var lv := Game.current_level
	if lv == null or _track_fill == null:
		return
	var u := clampf(Game.run_time / maxf(lv.duration, 1.0), 0.0, 1.0)
	_track_fill.offset_right = 2.0 + u * 218.0
	if _tractor:
		_tractor.size = Vector2(22, 18)
		_tractor.position = Vector2(clampf(u * 220.0 - 11.0, 0.0, 198.0), -7.0)


func _build_wave_alert() -> void:
	_wave_vignette = ColorRect.new()
	_wave_vignette.name = "WaveVignette"
	_wave_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wave_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_vignette.color = Color(1, 1, 1, 0)
	_wave_vignette_mat = ShaderMaterial.new()
	_wave_vignette_mat.shader = load("res://shaders/vignette.gdshader") as Shader
	_wave_vignette_mat.set_shader_parameter("intensity", 0.0)
	_wave_vignette_mat.set_shader_parameter("tint", Color(0.86, 0.18, 0.14, 1.0))
	_wave_vignette.material = _wave_vignette_mat
	$Root.add_child(_wave_vignette)
	$Root.move_child(_wave_vignette, 1)
	_wave_label = Label.new()
	_wave_label.name = "WaveIncoming"
	_wave_label.text = "WAVE INCOMING!"
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave_label.offset_left = -220.0
	_wave_label.offset_right = 220.0
	_wave_label.offset_top = 62.0
	_wave_label.offset_bottom = 102.0
	_wave_label.add_theme_font_size_override("font_size", 32)
	_wave_label.add_theme_color_override("font_color", Color("EF765E"))
	_wave_label.add_theme_color_override("font_outline_color", Color("25354C"))
	_wave_label.add_theme_constant_override("outline_size", 8)
	_wave_label.modulate.a = 0.0
	_wave_label.pivot_offset = Vector2(220, 20)
	_wave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Root.add_child(_wave_label)
	var arrow_tex: Texture2D = load("res://art/vfx/charge_arrow.png") as Texture2D if ResourceLoader.exists("res://art/vfx/charge_arrow.png") else null
	var specs := [
		[Vector2(18, 320), 0.0],
		[Vector2(1210, 320), PI],
		[Vector2(620, 18), PI * 0.5],
		[Vector2(620, 660), -PI * 0.5],
	]
	for s in specs:
		var ar := TextureRect.new()
		ar.texture = arrow_tex
		ar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ar.custom_minimum_size = Vector2(56, 40)
		ar.size = Vector2(56, 40)
		ar.position = s[0]
		ar.pivot_offset = Vector2(28, 20)
		ar.rotation = s[1]
		ar.modulate = Color("EF765E")
		ar.modulate.a = 0.0
		ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Root.add_child(ar)
		_wave_arrows.append(ar)


func _on_wave_incoming(sides: PackedInt32Array, eta: float) -> void:
	if _wave_label == null:
		return
	_wave_label.modulate.a = 1.0
	_wave_label.offset_top = 18.0
	_wave_label.offset_bottom = 58.0
	_wave_label.scale = Vector2(1.28, 1.28)
	var tw := _wave_label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(_wave_label, "offset_top", 62.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_wave_label, "offset_bottom", 102.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_wave_label, "scale", Vector2.ONE, 0.24)
	var pulse := _wave_label.create_tween()
	pulse.set_loops(maxi(int(eta / 0.45), 3))
	pulse.tween_property(_wave_label, "modulate:a", 0.45, 0.22)
	pulse.tween_property(_wave_label, "modulate:a", 1.0, 0.22)
	pulse.finished.connect(func() -> void:
		if is_instance_valid(_wave_label):
			var fade := _wave_label.create_tween()
			fade.tween_property(_wave_label, "modulate:a", 0.0, 0.25)
	)
	for i in _wave_arrows.size():
		var ar := _wave_arrows[i]
		var on := false
		for s in sides:
			if int(s) == i:
				on = true
				break
		ar.modulate.a = 0.95 if on else 0.0
		if on:
			var atw := ar.create_tween()
			atw.set_loops(maxi(int(eta / 0.4), 3))
			atw.tween_property(ar, "modulate:a", 0.25, 0.2)
			atw.tween_property(ar, "modulate:a", 0.95, 0.2)
			atw.finished.connect(func() -> void:
				if is_instance_valid(ar):
					ar.modulate.a = 0.0
			)
	_pulse_wave_vignette(eta)


func _pulse_wave_vignette(eta: float) -> void:
	if _wave_vignette_mat == null:
		return
	if _wave_pulse and _wave_pulse.is_valid():
		_wave_pulse.kill()
	_wave_pulse = create_tween()
	_wave_pulse.set_loops(maxi(int(eta / 0.5), 3))
	_wave_pulse.tween_method(_set_wave_vignette, 0.15, 0.95, 0.22)
	_wave_pulse.tween_method(_set_wave_vignette, 0.95, 0.2, 0.28)
	_wave_pulse.finished.connect(func() -> void:
		_set_wave_vignette(0.0)
	)


func _set_wave_vignette(v: float) -> void:
	if _wave_vignette_mat:
		_wave_vignette_mat.set_shader_parameter("intensity", v)


func _on_boss(current: float, per_bar: float, bar_index: int, bars: int) -> void:
	if Game.run_cleared or Game.is_dead or not Game.is_run_active:
		hide_boss_chrome()
		return
	boss_root.visible = true
	timer.visible = false
	if _track:
		_track.visible = false
	if _tractor:
		_tractor.visible = false
	boss_bar.max_value = maxf(per_bar, 1.0)
	if _boss_tw and _boss_tw.is_valid():
		_boss_tw.kill()
	_boss_tw = boss_bar.create_tween()
	_boss_tw.tween_property(boss_bar, "value", current, 0.12).set_trans(Tween.TRANS_SINE)
	var tag := "" if bars <= 1 else "   x%d" % bars
	var bname := "OL' BETSY"
	if Game.current_level:
		bname = Game.current_level.boss_name
	boss_name.text = "%s%s" % [bname, tag]
	var u := float(bar_index) / maxf(float(bars), 1.0)
	boss_bar.modulate = Color(1.0, 0.82 - u * 0.25, 0.45 - u * 0.2, 1)
