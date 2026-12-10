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


func _ready() -> void:
	Game.player_hp_changed.connect(_on_hp)
	Game.run_stats_changed.connect(_on_stats)
	Game.kill_registered.connect(_on_kill)
	Game.player_hurt.connect(_on_hurt)
	Game.xp_changed.connect(_on_xp)
	Game.boss_hp_changed.connect(_on_boss)
	Game.boss_spawned.connect(func(_b) -> void: boss_root.visible = true)
	Game.run_won.connect(func() -> void:
		boss_root.visible = false
		timer.visible = true
	)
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


func _process(_delta: float) -> void:
	if Game.is_run_active or Game.is_dead or Game.run_cleared:
		var lv := Game.current_level
		if lv and Game.is_run_active and not boss_root.visible:
			var left := maxf(lv.duration - Game.run_time, 0.0)
			var t := int(left)
			timer.text = "%02d:%02d" % [t / 60, t % 60]
		else:
			timer.text = Game.time_string()
	kills.text = "ZAPPED %d" % Game.kills
	if Game.combo > 0:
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


func _on_boss(current: float, per_bar: float, bar_index: int, bars: int) -> void:
	boss_root.visible = true
	timer.visible = false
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
