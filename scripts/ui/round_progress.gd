class_name RoundProgress
extends Control
## End-of-round account XP fill + unlocks. Hosted by death/victory screens.
## Skip (click / ui_accept / ui_cancel / space) jumps to the final state.

signal finished

enum Hold { NONE, FILL, FLOURISH, UNLOCKS, DONE }

const NAVY := Color("1A2433")
const TEAL := Color("51BFB4")
const ICE := Color("8CE8FF")
const SILVER := Color("AFCEDB")
const CREAM := Color("F4E8D1")
const MUSTARD := Color("F3C75E")

const ICONS := {
	"max_health": "res://art/ui/pip_helmet.png",
	"pickup_radius": "res://art/vfx/buffs/magnet.png",
	"xp_value": "res://art/fx/xp_gem_l.png",
	"plasma": "res://art/ui/upgrade_icons/disintegrator.png",
}

## Tally line fade 0.38s; bar fill 1.55s accelerating; flourish 0.72s; unlock stagger 0.28s.
const TALLY_T := 0.38
const FILL_T := 1.55
const FLOURISH_T := 0.72
const UNLOCK_T := 0.28
const POINT_T := 0.45

var hold: Hold = Hold.NONE
var done: bool = false
var _report: Dictionary = {}
var _tw: Tween
var _bar: ProgressBar
var _shine: ColorRect
var _lv_lab: Label
var _xp_lab: Label
var _total_lab: Label
var _banner: Label
var _class_pt: Label
var _flash: ColorRect
var _points_lab: Label
var _unlock_box: VBoxContainer
var _tally: VBoxContainer
var _spark: CPUParticles2D
var _tick_acc: float = 0.0
var _fill_u: float = 0.0
var _segments: Array = []
var _menu: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_top = 118.0
	offset_bottom = -200.0
	_build()
	gui_input.connect(_on_gui)


func bind_menu(menu: Control) -> void:
	_menu = menu
	if _menu:
		_menu.modulate.a = 0.0
		_menu.visible = false


func play(p_hold: Hold = Hold.NONE) -> void:
	hold = p_hold
	done = false
	_report = Game.last_round.duplicate(true)
	if _report.is_empty():
		_report = _fallback_report()
	_kill_tween()
	_build_segments()
	_reset_visuals()
	if hold == Hold.FILL:
		_run_tally_instant()
		_total_lab.text = "META XP  +%d" % int(round(float(_report.get("award", 0.0))))
		_total_lab.modulate.a = 1.0
		_apply_fill(0.42)
		_place_spark()
		_spark.emitting = true
		return
	if hold == Hold.FLOURISH:
		_run_tally_instant()
		_total_lab.text = "META XP  +%d" % int(round(float(_report.get("award", 0.0))))
		_total_lab.modulate.a = 1.0
		var slv := int(_report.get("start_level", 1))
		var need := maxf(Meta.xp_to_next(slv), 1.0)
		_bar.max_value = need
		_bar.value = need
		_lv_lab.text = "ACCOUNT LV %d" % slv
		_xp_lab.text = "%d / %d" % [int(need), int(need)]
		_show_flourish(slv + 1)
		return
	if hold == Hold.UNLOCKS or hold == Hold.DONE:
		_apply_final()
		_reveal_unlocks(true)
		if hold == Hold.DONE:
			_finish()
		return
	_run()


func skip() -> void:
	if done:
		return
	_kill_tween()
	_apply_final()
	_reveal_unlocks(true)
	_finish()


func _fallback_report() -> Dictionary:
	return {
		"kills": Game.kills,
		"time": Game.run_time,
		"gems": Game.run_xp_earned,
		"bosses": Game.bosses_downed,
		"combo": Game.best_combo,
		"start_level": Meta.level,
		"start_xp": Meta.xp,
		"start_points": Meta.points,
		"kill_xp": float(Game.kills) * Meta.catalog.run_xp_per_kill,
		"time_xp": Game.run_time * Meta.catalog.run_xp_per_second,
		"award": Game.last_meta_award,
		"gained": Game.last_meta_gained_levels,
		"end_level": Meta.level,
		"end_xp": Meta.xp,
		"end_points": Meta.points,
		"points_earned": Game.last_meta_gained_levels,
		"unlocks": [],
	}


func _build() -> void:
	var glass := PanelContainer.new()
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.16, 0.92)
	sb.border_color = SILVER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.anti_aliasing = true
	glass.add_theme_stylebox_override("panel", sb)
	add_child(glass)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	glass.add_child(col)
	_tally = VBoxContainer.new()
	_tally.add_theme_constant_override("separation", 3)
	col.add_child(_tally)
	_total_lab = _label(22, TEAL)
	_total_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_total_lab)
	_lv_lab = _label(16, SILVER)
	_lv_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_lv_lab)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 22)
	_style_bar()
	col.add_child(_bar)
	_shine = ColorRect.new()
	_shine.color = Color(1, 1, 1, 0.28)
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.size = Vector2(16, 14)
	_bar.add_child(_shine)
	_xp_lab = _label(14, CREAM)
	_xp_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_xp_lab)
	_points_lab = _label(18, MUSTARD)
	_points_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_points_lab)
	var ulab := _label(14, SILVER)
	ulab.text = "UNLOCKS"
	ulab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ulab)
	_unlock_box = VBoxContainer.new()
	_unlock_box.add_theme_constant_override("separation", 6)
	col.add_child(_unlock_box)
	_banner = _label(34, ICE)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.anchor_top = 0.28
	_banner.anchor_bottom = 0.42
	_banner.offset_left = 12.0
	_banner.offset_right = -12.0
	_banner.offset_top = 0.0
	_banner.offset_bottom = 0.0
	_banner.z_index = -1
	add_child(_banner)
	_class_pt = _label(16, MUSTARD)
	_class_pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_class_pt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_class_pt.modulate.a = 0.0
	_class_pt.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_class_pt.anchor_top = 0.40
	_class_pt.anchor_bottom = 0.48
	_class_pt.offset_left = 12.0
	_class_pt.offset_right = -12.0
	_class_pt.z_index = -1
	_class_pt.text = "Class Point earned"
	add_child(_class_pt)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.55, 0.91, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.z_index = 6
	add_child(_flash)
	_spark = CPUParticles2D.new()
	_spark.emitting = false
	_spark.amount = 18
	_spark.lifetime = 0.45
	_spark.one_shot = false
	_spark.explosiveness = 0.05
	_spark.direction = Vector2(0, -1)
	_spark.spread = 50.0
	_spark.gravity = Vector2(0, 40)
	_spark.initial_velocity_min = 20.0
	_spark.initial_velocity_max = 70.0
	_spark.scale_amount_min = 1.2
	_spark.scale_amount_max = 2.4
	_spark.color = ICE
	if ResourceLoader.exists("res://art/vfx/pollen.png"):
		_spark.texture = load("res://art/vfx/pollen.png") as Texture2D
	_spark.z_index = 4
	_bar.add_child(_spark)


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", NAVY)
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _style_bar() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = NAVY
	bg.border_color = SILVER
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(8)
	bg.anti_aliasing = true
	var fg := bg.duplicate() as StyleBoxFlat
	fg.bg_color = TEAL
	fg.set_border_width_all(0)
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fg)


func _kill_tween() -> void:
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = null
	_spark.emitting = false


func _reset_visuals() -> void:
	for c in _tally.get_children():
		c.queue_free()
	for c in _unlock_box.get_children():
		c.queue_free()
	_total_lab.text = "META XP  +0"
	_total_lab.modulate.a = 0.0
	_points_lab.text = ""
	_points_lab.modulate.a = 0.0
	_banner.modulate.a = 0.0
	if _class_pt:
		_class_pt.modulate.a = 0.0
	_flash.color.a = 0.0
	_apply_fill(0.0)
	if _menu:
		_menu.visible = false
		_menu.modulate.a = 0.0


func _build_segments() -> void:
	_segments.clear()
	var lv := int(_report.get("start_level", 1))
	var xp := float(_report.get("start_xp", 0.0))
	var left := float(_report.get("award", 0.0))
	var cap := Meta.catalog.max_level
	while left > 0.001 and lv < cap:
		var need := Meta.xp_to_next(lv)
		if need <= 0.0:
			break
		var room := need - xp
		var take := minf(left, room)
		_segments.append({"level": lv, "from": xp, "to": xp + take, "need": need})
		left -= take
		if xp + take >= need - 0.001:
			lv += 1
			xp = 0.0
		else:
			xp += take
			break


func _run() -> void:
	_tw = create_tween()
	_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var lines: Array = [
		["ZAPPED", "%d" % int(_report.get("kills", 0)), "+%d XP" % int(round(float(_report.get("kill_xp", 0.0)))), TEAL],
		["SURVIVED", _time_str(float(_report.get("time", 0.0))), "+%d XP" % int(round(float(_report.get("time_xp", 0.0)))), SILVER],
		["GEMS", "%d" % int(round(float(_report.get("gems", 0.0)))), "in-run", ICE],
		["BOSSES", "%d" % int(_report.get("bosses", 0)), "cleared", MUSTARD],
	]
	for i in lines.size():
		var row := _tally_row(lines[i])
		row.modulate.a = 0.0
		_tally.add_child(row)
		_tw.tween_callback(_tick_sfx.bind(i))
		_tw.tween_property(row, "modulate:a", 1.0, TALLY_T).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func() -> void:
		_total_lab.text = "META XP  +%d" % int(round(float(_report.get("award", 0.0))))
		_total_lab.modulate.a = 1.0
		AudioMgr.play(&"meta_fill", 0.02, -4.0)
	)
	_tw.tween_interval(0.12)
	_tw.tween_callback(_begin_fill)


var _seg_i: int = 0
var _seg_total: float = 1.0


func _tally_row(spec: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var a := _label(16, spec[3])
	a.text = String(spec[0])
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := _label(16, CREAM)
	b.text = String(spec[1])
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(90, 0)
	var c := _label(16, TEAL)
	c.text = String(spec[2])
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.custom_minimum_size = Vector2(110, 0)
	row.add_child(a)
	row.add_child(b)
	row.add_child(c)
	return row


func _time_str(t: float) -> String:
	var s := int(t)
	return "%02d:%02d" % [s / 60, s % 60]


func _tick_sfx(i: int) -> void:
	AudioMgr.play_streak(&"magnet_chime", i, 0.02, -8.0)


func _begin_fill() -> void:
	_spark.emitting = true
	_fill_u = 0.0
	_tick_acc = 0.0
	_seg_i = 0
	_seg_total = 0.0
	for s in _segments:
		_seg_total += float(s.to) - float(s.from)
	_seg_total = maxf(_seg_total, 0.001)
	if _segments.is_empty():
		_apply_final()
		_after_flourish()
		return
	_fill_segment()


func _fill_segment() -> void:
	if done:
		return
	if _seg_i >= _segments.size():
		_spark.emitting = false
		_after_flourish()
		return
	var s: Dictionary = _segments[_seg_i]
	var span: float = maxf(float(s.to) - float(s.from), 0.001)
	var dur := clampf(FILL_T * (span / _seg_total), 0.28, FILL_T)
	_bar.max_value = maxf(float(s.need), 1.0)
	_bar.value = float(s.from)
	_lv_lab.text = "ACCOUNT LV %d" % int(s.level)
	_tw = create_tween()
	_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tw.tween_method(func(u: float) -> void: _on_seg_fill(u, s), 0.0, 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_end_segment.bind(s))


func _on_seg_fill(u: float, s: Dictionary) -> void:
	var xp: float = lerpf(float(s.from), float(s.to), u)
	_bar.max_value = maxf(float(s.need), 1.0)
	_bar.value = xp
	_lv_lab.text = "ACCOUNT LV %d" % int(s.level)
	_xp_lab.text = "%d / %d" % [int(xp), int(s.need)]
	_tick_acc += (0.4 + u * 1.6) * 14.0 * get_process_delta_time()
	if _tick_acc >= 1.0:
		_tick_acc = 0.0
		AudioMgr.play_streak(&"meta_fill", _seg_i * 4 + int(u * 8.0), 0.04, -10.0)
	_place_spark()


func _end_segment(s: Dictionary) -> void:
	var leveled := float(s.to) >= float(s.need) - 0.05
	_seg_i += 1
	if leveled and int(_report.get("gained", 0)) > 0:
		var nxt := int(s.level) + 1
		_show_flourish(nxt)
		_tw = create_tween()
		_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_tw.tween_interval(FLOURISH_T)
		_tw.tween_callback(_fill_segment)
		return
	_fill_segment()


func _apply_fill(u: float) -> int:
	if _segments.is_empty():
		var lv := int(_report.get("end_level", Meta.level))
		var xp := float(_report.get("end_xp", Meta.xp))
		var need := Meta.xp_to_next(lv)
		_bar.max_value = maxf(need, 1.0)
		_bar.value = xp
		_lv_lab.text = "ACCOUNT LV %d" % lv
		_xp_lab.text = "%d / %d" % [int(xp), int(need)]
		_shine.position = Vector2(clampf(u * (_bar.size.x - 16.0), 4.0, maxf(_bar.size.x - 20.0, 4.0)), 4.0)
		return 0
	var total := 0.0
	for s in _segments:
		total += float(s.to) - float(s.from)
	var along := u * maxf(total, 0.001)
	var walked := 0.0
	var last: Dictionary = _segments[0]
	var levels_hit := 0
	for s in _segments:
		var span: float = float(s.to) - float(s.from)
		if walked + span >= along or s == _segments[_segments.size() - 1]:
			var local := clampf(along - walked, 0.0, span)
			var xp: float = float(s.from) + local
			_bar.max_value = maxf(float(s.need), 1.0)
			_bar.value = xp
			_lv_lab.text = "ACCOUNT LV %d" % int(s.level)
			_xp_lab.text = "%d / %d" % [int(xp), int(s.need)]
			if local >= span - 0.02 and float(s.to) >= float(s.need) - 0.05:
				levels_hit += 1
			last = s
			break
		if float(s.to) >= float(s.need) - 0.05:
			levels_hit += 1
		walked += span
	var bw := maxf(_bar.size.x, 40.0)
	_shine.position = Vector2(4.0 + (_bar.value / maxf(_bar.max_value, 1.0)) * (bw - 24.0), 4.0)
	return levels_hit


func _place_spark() -> void:
	var bw := maxf(_bar.size.x, 40.0)
	var x := (_bar.value / maxf(_bar.max_value, 1.0)) * (bw - 8.0)
	_spark.position = Vector2(x, 11.0)


func _after_fill() -> void:
	_spark.emitting = false
	var gained := int(_report.get("gained", 0))
	if gained <= 0:
		_after_flourish()
		return
	_play_flourishes(int(_report.get("start_level", 1)) + 1, int(_report.get("end_level", Meta.level)))


func _play_flourishes(first: int, last: int) -> void:
	var lv := first
	_tw = create_tween()
	_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	while lv <= last:
		var n := lv
		_tw.tween_callback(_show_flourish.bind(n))
		_tw.tween_interval(FLOURISH_T)
		lv += 1
	_tw.tween_callback(_after_flourish)


func _show_flourish(lv: int) -> void:
	_banner.text = "ACCOUNT LEVEL %d" % lv
	_banner.modulate.a = 1.0
	_banner.scale = Vector2.ONE
	_class_pt.text = "Class Point earned"
	_class_pt.modulate.a = 1.0
	_flash.color.a = 0.45
	AudioMgr.play(&"level_up", 0.0, -2.0)
	AudioMgr.play(&"title_sting", 0.04, -8.0)
	_spark.emitting = true
	_spark.explosiveness = 0.85
	_spark.restart()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_flash, "color:a", 0.0, 0.4)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.28).set_delay(0.55)
	tw.parallel().tween_property(_class_pt, "modulate:a", 0.0, 0.28).set_delay(0.55)
	_lv_lab.text = "ACCOUNT LV %d" % lv


func _after_flourish() -> void:
	_spark.emitting = false
	_spark.explosiveness = 0.05
	_apply_final()
	_reveal_unlocks(false)


func _apply_final() -> void:
	var lv := int(_report.get("end_level", Meta.level))
	var xp := float(_report.get("end_xp", Meta.xp))
	var need := Meta.xp_to_next(lv)
	_bar.max_value = maxf(need, 1.0)
	_bar.value = xp
	_lv_lab.text = "ACCOUNT LV %d" % lv
	_xp_lab.text = "%d / %d" % [int(xp), int(need)]
	_total_lab.text = "META XP  +%d" % int(round(float(_report.get("award", 0.0))))
	_total_lab.modulate.a = 1.0
	_banner.modulate.a = 0.0
	if _class_pt:
		_class_pt.modulate.a = 0.0
	_flash.color.a = 0.0
	_place_spark()
	if _tally.get_child_count() == 0:
		_run_tally_instant()


func _run_tally_instant() -> void:
	var lines: Array = [
		["ZAPPED", "%d" % int(_report.get("kills", 0)), "+%d XP" % int(round(float(_report.get("kill_xp", 0.0)))), TEAL],
		["SURVIVED", _time_str(float(_report.get("time", 0.0))), "+%d XP" % int(round(float(_report.get("time_xp", 0.0)))), SILVER],
		["GEMS", "%d" % int(round(float(_report.get("gems", 0.0)))), "in-run", ICE],
		["BOSSES", "%d" % int(_report.get("bosses", 0)), "cleared", MUSTARD],
	]
	for spec in lines:
		var row := _tally_row(spec)
		row.modulate.a = 1.0
		_tally.add_child(row)


func _reveal_unlocks(instant: bool) -> void:
	var pts := int(_report.get("points_earned", 0))
	_points_lab.text = "UPGRADE POINTS  +%d" % pts
	_points_lab.modulate.a = 1.0
	for c in _unlock_box.get_children():
		c.queue_free()
	var cards: Array = _report.get("unlocks", [])
	if instant:
		if pts > 0:
			AudioMgr.play(&"buff_complete", 0.02, -8.0)
		for card in cards:
			var row := _unlock_row(card)
			row.modulate.a = 1.0
			_unlock_box.add_child(row)
		if cards.is_empty():
			var none := _label(14, SILVER)
			none.text = "NO NEW UNLOCKS" if pts <= 0 else "POINTS BANKED — visit Upgrades"
			none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_unlock_box.add_child(none)
		if hold != Hold.UNLOCKS:
			_finish()
		return
	_tw = create_tween()
	_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_points_lab.modulate.a = 0.0
	_tw.tween_property(_points_lab, "modulate:a", 1.0, POINT_T).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_callback(func() -> void:
		for i in maxi(pts, 1):
			AudioMgr.play_streak(&"meta_fill", i, 0.03, -8.0)
	)
	if cards.is_empty():
		var none := _label(14, SILVER)
		none.text = "NO NEW UNLOCKS" if pts <= 0 else "POINTS BANKED — visit Upgrades"
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.modulate.a = 0.0
		_unlock_box.add_child(none)
		_tw.tween_property(none, "modulate:a", 1.0, UNLOCK_T)
	else:
		for card in cards:
			var row := _unlock_row(card)
			row.modulate.a = 0.0
			row.scale = Vector2(0.92, 0.92)
			_unlock_box.add_child(row)
			_tw.tween_callback(func() -> void:
				AudioMgr.play(&"buff_complete", 0.04, -6.0)
				AudioMgr.play(&"magnet_chime", 0.02, -8.0)
			)
			_tw.tween_property(row, "modulate:a", 1.0, UNLOCK_T).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tw.parallel().tween_property(row, "scale", Vector2.ONE, UNLOCK_T)
	_tw.tween_callback(_finish)


func _unlock_row(card: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.20, 0.28, 0.95)
	sb.border_color = ICE
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.anti_aliasing = true
	panel.add_theme_stylebox_override("panel", sb)
	panel.pivot_offset = Vector2(240, 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var icon := TextureRect.new()
	var path: String = ICONS.get(String(card.get("id", "")), "")
	if path != "" and ResourceLoader.exists(path):
		icon.texture = load(path) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(28, 28)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var name_l := _label(16, CREAM)
	name_l.text = String(card.get("name", "UPGRADE"))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_l)
	var rank_l := _label(16, TEAL)
	rank_l.text = "LV %d→%d" % [int(card.get("from", 0)), int(card.get("to", 1))]
	row.add_child(rank_l)
	var tag := _label(13, MUSTARD)
	tag.text = String(card.get("tag", "NOW AFFORDABLE"))
	row.add_child(tag)
	return panel


func _finish() -> void:
	if done:
		return
	done = true
	_spark.emitting = false
	if _menu:
		_menu.visible = true
		_menu.modulate.a = 0.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_menu, "modulate:a", 1.0, 0.22)
		var retry := _menu.find_child("Retry", true, false)
		if retry is Button:
			(retry as Button).call_deferred("grab_focus")
	finished.emit()


func _on_gui(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventMouseButton and event.pressed:
		skip()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if done or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		skip()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			skip()
			get_viewport().set_input_as_handled()
