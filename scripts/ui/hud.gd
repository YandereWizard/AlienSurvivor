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
var _ambient_vignette: ColorRect
var _xp_shine: ColorRect
var _last_pips: int = -1
var _wave_banner: Panel
var _boss_pips: HBoxContainer
var _boss_pip_dots: Array[Panel] = []
var _boss_count: Label
var _boss_under: ColorRect
var _ufo_ring: TextureProgressBar
var _ufo_lab: Label
var _wep_row: HBoxContainer
var _wep_sig: String = ""

const BOSS_BAR_EMPTY := Color("1A2433")
## Distinct stacked-bar hues: red, orange, yellow, green, purple, blue.
const BOSS_BAR_COLORS: Array[Color] = [
	Color("E24B4B"),
	Color("F08A3A"),
	Color("F3C75E"),
	Color("3DBE72"),
	Color("7B6CD9"),
	Color("3A8EE2"),
]


static func boss_bar_color(index: int) -> Color:
	if BOSS_BAR_COLORS.is_empty():
		return Color("E24B4B")
	return BOSS_BAR_COLORS[posmod(index, BOSS_BAR_COLORS.size())]


static func boss_under_color(index: int, bars: int) -> Color:
	if index + 1 >= bars:
		return BOSS_BAR_EMPTY
	return boss_bar_color(index + 1)


func _ready() -> void:
	add_to_group("hud")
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
			if _wave_banner:
				_wave_banner.modulate.a = 0.0
	)
	Game.run_won.connect(func() -> void: hide_boss_chrome())
	Game.player_died.connect(func() -> void: hide_boss_chrome())
	if Game.has_signal("boss_cleared") and not Game.boss_cleared.is_connected(hide_boss_chrome):
		Game.boss_cleared.connect(hide_boss_chrome)
	combo.modulate.a = 0.0
	combo.pivot_offset = Vector2(100, 18)
	_build_pips(int(round(Meta.helmet_pips())))
	_setup_vignette()
	_setup_ambient_vignette()
	_style_bars()
	_style_labels()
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
	_build_boss_stack()
	_layer_boss_bar()
	_build_weapon_row()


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
	_refresh_weapon_row()


func _build_weapon_row() -> void:
	_wep_row = HBoxContainer.new()
	_wep_row.name = "Weapons"
	_wep_row.position = Vector2(360, 48)
	_wep_row.add_theme_constant_override("separation", 6)
	$Root.add_child(_wep_row)
	_refresh_weapon_row()


func _refresh_weapon_row() -> void:
	if _wep_row == null:
		return
	var sig := "%s:%d:%d" % [String(Game.run_main), Game.owned_weapon_count(), Game.extra_weapon_count()]
	for id in Game.run_loadout.keys():
		if Game.owns_weapon(id):
			sig += "|%s:%d:%s" % [String(id), Game.weapon_level(id), str(Game.has_epic(id))]
	if sig == _wep_sig:
		return
	_wep_sig = sig
	for c in _wep_row.get_children():
		c.queue_free()
	var count := Label.new()
	count.text = "%d/3" % Game.extra_weapon_count()
	count.add_theme_font_size_override("font_size", 13)
	count.add_theme_color_override("font_color", Color("AFCEDB"))
	count.add_theme_color_override("font_outline_color", Color("25354C"))
	count.add_theme_constant_override("outline_size", 3)
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wep_row.add_child(count)
	for id in WeaponCatalog.ORDER:
		if not Game.owns_weapon(id):
			continue
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(28, 28)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(24, 24)
		icon.size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var path := Game.upgrade_icon(id, &"", true)
		if ResourceLoader.exists(path):
			icon.texture = load(path) as Texture2D
		cell.add_child(icon)
		if id == Game.run_main:
			var star := Label.new()
			star.text = "★"
			star.add_theme_font_size_override("font_size", 11)
			star.add_theme_color_override("font_color", Color("F3C75E"))
			star.add_theme_color_override("font_outline_color", Color("25354C"))
			star.add_theme_constant_override("outline_size", 3)
			star.position = Vector2(14, -8)
			cell.add_child(star)
		var grid := HBoxContainer.new()
		grid.position = Vector2(0, 26)
		grid.add_theme_constant_override("separation", 2)
		var data := WeaponCatalog.get_data(id)
		if data:
			for p in data.paths:
				var col := VBoxContainer.new()
				col.add_theme_constant_override("separation", 1)
				var r := Game.path_rank(id, p.id)
				for t in 5:
					var d := ColorRect.new()
					d.custom_minimum_size = Vector2(3, 3)
					d.color = p.color if t < r else Color(0.2, 0.25, 0.32, 0.8)
					col.add_child(d)
				grid.add_child(col)
		cell.custom_minimum_size = Vector2(28, 44)
		cell.add_child(grid)
		_wep_row.add_child(cell)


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
		tr.custom_minimum_size = Vector2(30, 30)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.pivot_offset = Vector2(15, 15)
		pips.add_child(tr)
		_pip_icons.append(tr)


func _setup_vignette() -> void:
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = load("res://shaders/vignette.gdshader") as Shader
	_vignette_mat.set_shader_parameter("intensity", 0.0)
	vignette.material = _vignette_mat
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _setup_ambient_vignette() -> void:
	_ambient_vignette = ColorRect.new()
	_ambient_vignette.name = "AmbientVignette"
	_ambient_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ambient_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vignette.gdshader") as Shader
	mat.set_shader_parameter("intensity", 0.34)
	mat.set_shader_parameter("tint", Color("25354C"))
	_ambient_vignette.material = mat
	$Root.add_child(_ambient_vignette)
	$Root.move_child(_ambient_vignette, 0)


func _style_labels() -> void:
	for lab in [kills, timer, combo, xp_label]:
		if lab == null:
			continue
		lab.add_theme_color_override("font_outline_color", Color("25354C"))
		lab.add_theme_constant_override("outline_size", 6)


func _on_hp(current: float, maximum: float) -> void:
	var max_pips := clampi(int(round(maximum)), 1, 8)
	if max_pips != _pip_count:
		_build_pips(max_pips)
	var filled_n := clampi(int(round(current)), 0, max_pips)
	var empty_tex: Texture2D = load(PIP_EMPTY)
	var full_tex: Texture2D = load(PIP)
	for i in _pip_icons.size():
		var was_full := i < _last_pips if _last_pips >= 0 else i < filled_n
		var now_full := i < filled_n
		_pip_icons[i].texture = full_tex if now_full else empty_tex
		_pip_icons[i].modulate = Color.WHITE if now_full else Color(1, 1, 1, 0.42)
		if was_full != now_full:
			_pip_icons[i].scale = Vector2(1.28, 1.28)
			var tw := _pip_icons[i].create_tween()
			tw.tween_property(_pip_icons[i], "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	_last_pips = filled_n


func _on_xp(current: float, needed: float, run_level: int) -> void:
	xp_bar.max_value = maxf(needed, 1.0)
	if _xp_tw and _xp_tw.is_valid():
		_xp_tw.kill()
	_xp_tw = xp_bar.create_tween()
	_xp_tw.tween_property(xp_bar, "value", current, 0.18).set_trans(Tween.TRANS_SINE)
	xp_label.text = "LV %d" % run_level
	if _xp_shine:
		_xp_shine.position.x = 4.0
		var stw := _xp_shine.create_tween()
		stw.tween_property(_xp_shine, "position:x", 200.0, 0.28)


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
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(32, 32)
		var ring := TextureProgressBar.new()
		ring.name = "Ring"
		ring.min_value = 0
		ring.max_value = 1
		ring.value = 1
		ring.fill_mode = TextureProgressBar.FILL_CLOCKWISE
		if ResourceLoader.exists("res://art/ui/buff_ring.png"):
			var rtex := load("res://art/ui/buff_ring.png") as Texture2D
			ring.texture_progress = rtex
			ring.texture_under = rtex
		ring.modulate = Color("51BFB4")
		ring.tint_under = Color(0.2, 0.25, 0.32, 0.55)
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(ring)
		var icon := TextureRect.new()
		var path := "res://art/vfx/buffs/%s.png" % String(k)
		if ResourceLoader.exists(path):
			icon.texture = load(path) as Texture2D
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(22, 22)
		icon.set_anchors_preset(Control.PRESET_CENTER)
		icon.offset_left = -11
		icon.offset_top = -11
		icon.offset_right = 11
		icon.offset_bottom = 11
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		holder.add_child(icon)
		var lab := Label.new()
		lab.name = "Time"
		lab.add_theme_font_size_override("font_size", 13)
		lab.add_theme_color_override("font_outline_color", Color("25354C"))
		lab.add_theme_constant_override("outline_size", 4)
		chip.add_child(holder)
		chip.add_child(lab)
		chip.set_meta("max", maxf(Game.buff_left(k), 0.01))
		_buff_row.add_child(chip)
		_buff_chips[k] = chip
	_tick_buff_timers()


func _tick_buff_timers() -> void:
	for k in _buff_chips.keys():
		var chip: Control = _buff_chips[k]
		var lab := chip.get_node_or_null("Time") as Label
		if lab:
			lab.text = "%s %0.0fs" % [String(k).replace("_", " ").to_upper(), Game.buff_left(k)]
		var ring := chip.find_child("Ring", true, false) as TextureProgressBar
		if ring:
			var mx := float(chip.get_meta("max", 8.0))
			ring.value = clampf(Game.buff_left(k) / maxf(mx, 0.01), 0.0, 1.0)


func _style_bars() -> void:
	xp_bar.show_percentage = false
	_apply_bar(xp_bar, Color("51BFB4"), Color("1A2433"), 9.0)
	_apply_bar(boss_bar, boss_bar_color(0), Color(0, 0, 0, 0), 10.0)
	if _xp_shine == null:
		_xp_shine = ColorRect.new()
		_xp_shine.color = Color(1, 1, 1, 0.22)
		_xp_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_xp_shine.size = Vector2(18, 10)
		xp_bar.add_child(_xp_shine)
		_xp_shine.position = Vector2(4, 4)


func _apply_bar(bar: ProgressBar, fill: Color, back: Color, radius: float) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = back
	bg.border_color = Color("AFCEDB")
	bg.border_width_left = 2
	bg.border_width_top = 2
	bg.border_width_right = 2
	bg.border_width_bottom = 2
	bg.corner_radius_top_left = int(radius)
	bg.corner_radius_top_right = int(radius)
	bg.corner_radius_bottom_left = int(radius)
	bg.corner_radius_bottom_right = int(radius)
	bg.anti_aliasing = true
	bg.content_margin_left = 3
	bg.content_margin_right = 3
	bg.content_margin_top = 2
	bg.content_margin_bottom = 2
	var fg := bg.duplicate() as StyleBoxFlat
	fg.bg_color = fill
	fg.border_width_left = 0
	fg.border_width_top = 0
	fg.border_width_right = 0
	fg.border_width_bottom = 0
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)


func _build_progress() -> void:
	_track = Control.new()
	_track.name = "LevelTrack"
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_track.offset_left = -110.0
	_track.offset_right = 110.0
	_track.offset_top = 56.0
	_track.offset_bottom = 64.0
	$Root.add_child(_track)
	var bg := Panel.new()
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color("1A2433")
	bg_sb.border_color = Color("AFCEDB")
	bg_sb.border_width_left = 1
	bg_sb.border_width_top = 1
	bg_sb.border_width_right = 1
	bg_sb.border_width_bottom = 1
	bg_sb.corner_radius_top_left = 4
	bg_sb.corner_radius_top_right = 4
	bg_sb.corner_radius_bottom_left = 4
	bg_sb.corner_radius_bottom_right = 4
	bg.add_theme_stylebox_override("panel", bg_sb)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(bg)
	_track_fill = ColorRect.new()
	_track_fill.color = Color("51BFB4")
	_track_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_track_fill.offset_left = 2.0
	_track_fill.offset_top = 1.0
	_track_fill.offset_bottom = -1.0
	_track_fill.offset_right = 4.0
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


func show_boss_banner() -> void:
	if _wave_banner == null:
		return
	var bname := _boss_title()
	if _wave_label:
		_wave_label.text = bname
	_on_wave_incoming(PackedInt32Array(), 1.6)
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_callback(_restore_wave_label)


func _restore_wave_label() -> void:
	if is_instance_valid(_wave_label):
		_wave_label.text = "WAVE INCOMING!"


func _boss_title() -> String:
	if Game.active_boss_name != "":
		return Game.active_boss_name
	if Game.current_level:
		return Game.current_level.boss_name
	return "OL' BETSY"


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
	_wave_banner = Panel.new()
	_wave_banner.name = "WaveBanner"
	_wave_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave_banner.offset_left = -240.0
	_wave_banner.offset_right = 240.0
	_wave_banner.offset_top = 72.0
	_wave_banner.offset_bottom = 118.0
	_wave_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner.modulate.a = 0.0
	_wave_banner.pivot_offset = Vector2(240, 23)
	var banner_sb := StyleBoxFlat.new()
	banner_sb.bg_color = Color(0.145, 0.208, 0.298, 0.86)
	banner_sb.border_color = Color("EF765E")
	banner_sb.border_width_left = 3
	banner_sb.border_width_top = 3
	banner_sb.border_width_right = 3
	banner_sb.border_width_bottom = 3
	banner_sb.corner_radius_top_left = 10
	banner_sb.corner_radius_top_right = 10
	banner_sb.corner_radius_bottom_left = 10
	banner_sb.corner_radius_bottom_right = 10
	_wave_banner.add_theme_stylebox_override("panel", banner_sb)
	$Root.add_child(_wave_banner)
	_wave_label = Label.new()
	_wave_label.name = "WaveIncoming"
	_wave_label.text = "WAVE INCOMING!"
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wave_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wave_label.add_theme_font_size_override("font_size", 30)
	_wave_label.add_theme_color_override("font_color", Color("EF765E"))
	_wave_label.add_theme_color_override("font_outline_color", Color("F4E8D1"))
	_wave_label.add_theme_constant_override("outline_size", 6)
	_wave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner.add_child(_wave_label)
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
	var banner: Control = _wave_banner if _wave_banner else _wave_label
	banner.modulate.a = 1.0
	var rest_top := 88.0 if boss_root and boss_root.visible else 72.0
	var rest_bot := rest_top + 46.0
	banner.offset_top = rest_top - 44.0
	banner.offset_bottom = rest_bot - 44.0
	banner.scale = Vector2(1.18, 1.18)
	var tw := banner.create_tween()
	tw.set_parallel(true)
	tw.tween_property(banner, "offset_top", rest_top, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "offset_bottom", rest_bot, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.24)
	var pulse := banner.create_tween()
	pulse.set_loops(maxi(int(eta / 0.45), 3))
	pulse.tween_property(banner, "modulate:a", 0.55, 0.22)
	pulse.tween_property(banner, "modulate:a", 1.0, 0.22)
	pulse.finished.connect(func() -> void:
		if is_instance_valid(banner):
			var fade := banner.create_tween()
			fade.tween_property(banner, "modulate:a", 0.0, 0.25)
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


func _layer_boss_bar() -> void:
	if _boss_under != null or boss_bar == null:
		return
	var parent := boss_bar.get_parent()
	if parent == null:
		return
	var wrap := Control.new()
	wrap.name = "BossBarWrap"
	wrap.custom_minimum_size = Vector2(560, 18)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var idx := boss_bar.get_index()
	parent.add_child(wrap)
	parent.move_child(wrap, idx)
	boss_bar.reparent(wrap)
	boss_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boss_bar.offset_left = 0.0
	boss_bar.offset_top = 0.0
	boss_bar.offset_right = 0.0
	boss_bar.offset_bottom = 0.0
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_under = ColorRect.new()
	_boss_under.name = "BossUnder"
	_boss_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_under.color = BOSS_BAR_EMPTY
	wrap.add_child(_boss_under)
	wrap.move_child(_boss_under, 0)


func _build_boss_stack() -> void:
	if _boss_pips != null:
		return
	_boss_pips = HBoxContainer.new()
	_boss_pips.name = "BossPips"
	_boss_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_pips.add_theme_constant_override("separation", 5)
	_boss_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_root.add_child(_boss_pips)
	boss_root.move_child(_boss_pips, 1)
	_boss_count = Label.new()
	_boss_count.name = "BossCount"
	_boss_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_count.add_theme_font_size_override("font_size", 13)
	_boss_count.add_theme_color_override("font_color", Color("AFCEDB"))
	_boss_count.add_theme_color_override("font_outline_color", Color("1A2433"))
	_boss_count.add_theme_constant_override("outline_size", 3)
	_boss_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_root.add_child(_boss_count)
	boss_root.move_child(_boss_count, 2)


func _ensure_boss_pips(n: int) -> void:
	_build_boss_stack()
	while _boss_pip_dots.size() < n:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(18, 10)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_pips.add_child(p)
		_boss_pip_dots.append(p)
	for i in _boss_pip_dots.size():
		_boss_pip_dots[i].visible = i < n


func _boss_pip_style(fill: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.anti_aliasing = true
	return sb


func _on_boss(current: float, per_bar: float, bar_index: int, bars: int) -> void:
	if Game.run_cleared or Game.is_dead or not Game.is_run_active:
		hide_boss_chrome()
		return
	_layer_boss_bar()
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
	boss_name.text = _boss_title()
	if _boss_count:
		_boss_count.text = "BAR %d / %d" % [bar_index + 1, bars]
	var col: Color = boss_bar_color(bar_index)
	var under: Color = boss_under_color(bar_index, bars)
	if _boss_under:
		_boss_under.color = under
	_apply_bar(boss_bar, col, Color(0, 0, 0, 0), 10.0)
	boss_bar.modulate = Color.WHITE
	_ensure_boss_pips(bars)
	for i in bars:
		var pip := _boss_pip_dots[i]
		var spent := i < bar_index
		var cur := i == bar_index
		var pc: Color = boss_bar_color(i)
		if spent:
			pip.add_theme_stylebox_override("panel", _boss_pip_style(Color("1A2433"), Color("6A7A88")))
		elif cur:
			pip.add_theme_stylebox_override("panel", _boss_pip_style(col, Color("F4E8D1")))
		else:
			pip.add_theme_stylebox_override("panel", _boss_pip_style(pc.darkened(0.15), pc))
	_boss_pips.visible = bars > 1


func show_ufo_timer(left: float, total: float) -> void:
	if _ufo_ring == null:
		_ufo_ring = TextureProgressBar.new()
		_ufo_ring.name = "UfoTimer"
		_ufo_ring.min_value = 0
		_ufo_ring.max_value = 1
		_ufo_ring.fill_mode = TextureProgressBar.FILL_CLOCKWISE
		if ResourceLoader.exists("res://art/ui/buff_ring.png"):
			var tex := load("res://art/ui/buff_ring.png") as Texture2D
			_ufo_ring.texture_progress = tex
			_ufo_ring.texture_under = tex
		_ufo_ring.modulate = Color("8CE8FF")
		_ufo_ring.tint_under = Color(0.15, 0.22, 0.32, 0.5)
		_ufo_ring.custom_minimum_size = Vector2(56, 56)
		_ufo_ring.size = Vector2(56, 56)
		_ufo_ring.position = Vector2(610, 86)
		_ufo_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Root.add_child(_ufo_ring)
		_ufo_lab = Label.new()
		_ufo_lab.position = Vector2(608, 144)
		_ufo_lab.size = Vector2(60, 20)
		_ufo_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ufo_lab.add_theme_font_size_override("font_size", 13)
		_ufo_lab.add_theme_color_override("font_color", Color("8CE8FF"))
		_ufo_lab.add_theme_color_override("font_outline_color", Color("1A2433"))
		_ufo_lab.add_theme_constant_override("outline_size", 3)
		$Root.add_child(_ufo_lab)
	_ufo_ring.visible = true
	if _ufo_lab:
		_ufo_lab.visible = true
		_ufo_lab.text = "%0.1fs" % maxf(left, 0.0)
	_ufo_ring.value = clampf(left / maxf(total, 0.01), 0.0, 1.0)


func hide_ufo_timer() -> void:
	if _ufo_ring:
		_ufo_ring.visible = false
	if _ufo_lab:
		_ufo_lab.visible = false
