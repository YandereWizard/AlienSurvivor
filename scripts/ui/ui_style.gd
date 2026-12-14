class_name UiStyle
extends RefCounted

const NAVY := Color("25354C")
const CREAM := Color("F4E8D1")
const TEAL := Color("51BFB4")
const MUSTARD := Color("F3C75E")
const CORAL := Color("EF765E")
const SILVER := Color("AFCEDB")
const PURPLE := Color("8879C4")


static func apply_tree(n: Node) -> void:
	for c in n.find_children("*", "Button", true, false):
		if c is CheckButton:
			continue
		polish_button(c as Button)
	for c in n.find_children("*", "Label", true, false):
		var lab := c as Label
		if lab.get_theme_color("font_color") == Color.WHITE:
			lab.add_theme_color_override("font_color", CREAM)
		lab.add_theme_color_override("font_outline_color", NAVY)
		lab.add_theme_constant_override("outline_size", 4)


static func polish_button(b: Button) -> void:
	if b.get_meta("skip_style", false):
		return
	# Card-sized buttons (level-up picks) keep their own chrome and min size.
	if b.custom_minimum_size.y > 48.0:
		return
	if b.get_meta("compact", false):
		b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, 96), 28)
		b.add_theme_font_size_override("font_size", 13)
	else:
		b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, 220), 40)
		b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", NAVY)
	b.add_theme_color_override("font_hover_color", NAVY)
	b.add_theme_color_override("font_pressed_color", CREAM)
	b.add_theme_color_override("font_focus_color", NAVY)
	var n := StyleBoxFlat.new()
	n.bg_color = TEAL
	n.border_color = NAVY
	n.border_width_left = 3
	n.border_width_top = 3
	n.border_width_right = 3
	n.border_width_bottom = 3
	n.corner_radius_top_left = 8
	n.corner_radius_top_right = 8
	n.corner_radius_bottom_left = 8
	n.corner_radius_bottom_right = 8
	n.content_margin_left = 12
	n.content_margin_right = 12
	n.content_margin_top = 6
	n.content_margin_bottom = 6
	n.anti_aliasing = true
	n.anti_aliasing_size = 0.6
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = MUSTARD
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = CORAL
	var f := n.duplicate() as StyleBoxFlat
	f.border_color = CREAM
	f.set_border_width_all(4)
	f.shadow_color = Color(0.953, 0.780, 0.369, 0.9)
	f.shadow_size = 8
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("focus", f)
	arm_hover(b)


static func paint_choice(button: Button, selected: bool) -> void:
	button.modulate = Color.WHITE
	var base := MUSTARD if selected else TEAL
	var hover_c := Color("FFE08A") if selected else MUSTARD
	var normal := _box(base, NAVY, 3)
	var hover := _box(hover_c, NAVY, 3)
	var pressed := _box(CORAL, NAVY, 3)
	var focus := _box(base, CREAM, 4)
	focus.shadow_color = Color(0.953, 0.780, 0.369, 0.9)
	focus.shadow_size = 8
	var disabled := _box(Color("3A4A5C"), NAVY, 3)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", NAVY)
	button.add_theme_color_override("font_hover_color", NAVY)
	button.add_theme_color_override("font_pressed_color", CREAM)
	button.add_theme_color_override("font_focus_color", NAVY)
	button.add_theme_color_override("font_disabled_color", SILVER)
	arm_hover(button)


static func arm_hover(button: BaseButton) -> void:
	if button.has_meta("ui_hover"):
		return
	button.set_meta("ui_hover", true)
	button.mouse_entered.connect(func() -> void:
		if button.disabled:
			return
		AudioMgr.play_ui_hover()
	)


static func wire_vertical(controls: Array) -> void:
	var live: Array[Control] = []
	for item in controls:
		if item is Control:
			live.append(item)
	for i in live.size():
		var current := live[i]
		current.focus_mode = Control.FOCUS_ALL
		if i > 0:
			current.focus_neighbor_top = live[i - 1].get_path()
		if i + 1 < live.size():
			current.focus_neighbor_bottom = live[i + 1].get_path()


static func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(8)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	box.anti_aliasing = true
	box.anti_aliasing_size = 0.6
	return box
