class_name TitleScreen
extends Control

@onready var settings: Control = $SettingsLayer/SettingsPanel
@onready var portrait: TextureRect = $Portrait
@onready var l1_btn: Button = $Menu/Level1
@onready var l2_btn: Button = $Menu/Level2
@onready var l3_btn: Button = $Menu/Level3
@onready var test_farmers_btn: Button = $Menu/TestFarmers
@onready var test_chickens_btn: Button = $Menu/TestChickens
@onready var test_orbs_btn: Button = $Menu/TestOrbs
@onready var upgrades_btn: Button = $Menu/Upgrades
@onready var settings_btn: Button = $Menu/Settings
@onready var quit_btn: Button = $Menu/Quit
@onready var meta_label: Label = $MetaLabel
@onready var debug_meta: HBoxContainer = $DebugMeta


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	get_tree().paused = false
	Engine.time_scale = 1.0
	settings.visible = false
	l1_btn.pressed.connect(func() -> void: _start(&"level_1"))
	l2_btn.pressed.connect(func() -> void: _start(&"level_2"))
	l3_btn.pressed.connect(func() -> void: _start(&"level_3"))
	test_farmers_btn.pressed.connect(func() -> void: _start(&"test_farmers"))
	test_chickens_btn.pressed.connect(func() -> void: _start(&"test_chickens"))
	test_orbs_btn.pressed.connect(func() -> void: _start(&"test_orbs"))
	upgrades_btn.pressed.connect(_on_upgrades)
	settings_btn.pressed.connect(_on_settings)
	quit_btn.pressed.connect(_on_quit)
	l1_btn.grab_focus()
	debug_meta.get_node("Grant").pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.grant_xp(80.0)
	)
	debug_meta.get_node("Reset").pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.reset_all()
	)
	AudioMgr.play(&"menu_open", 0.0, -8.0)
	AudioMgr.start_music(&"title")
	_refresh_meta()
	if not Meta.changed.is_connected(_refresh_meta):
		Meta.changed.connect(_refresh_meta)
	_build_main_picker()
	var tw := portrait.create_tween().set_loops()
	tw.tween_property(portrait, "position:y", portrait.position.y - 8.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(portrait, "position:y", portrait.position.y, 0.9).set_trans(Tween.TRANS_SINE)


func _refresh_meta() -> void:
	meta_label.text = "PLAYER LV %d   ·   %d UPGRADE POINT%s" % [
		Meta.level,
		Meta.points,
		"" if Meta.points == 1 else "S",
	]
	_lock(l2_btn, 2, "LEVEL 2  ·  ARMED FARM")
	_lock(l3_btn, 3, "LEVEL 3  ·  POLICE")
	_sync_heavy_toggle()
	_refresh_main_picker()


func _lock(btn: Button, idx: int, label: String) -> void:
	var open := Meta.is_level_unlocked(idx)
	btn.disabled = not open
	btn.text = label if open else "%s  (LOCKED)" % label


func _sync_heavy_toggle() -> void:
	var row := get_node_or_null("HeavyToggle") as HBoxContainer
	if not Meta.plasma_unlocked:
		if row:
			row.visible = false
		return
	if row == null:
		row = HBoxContainer.new()
		row.name = "HeavyToggle"
		row.position = Vector2(780, 144)
		row.add_theme_constant_override("separation", 8)
		add_child(row)
		var lab := Label.new()
		lab.name = "Lab"
		lab.add_theme_font_size_override("font_size", 13)
		row.add_child(lab)
		var g := Button.new()
		g.name = "Grenade"
		g.text = "GRENADE"
		g.custom_minimum_size = Vector2(110, 28)
		g.pressed.connect(func() -> void:
			AudioMgr.play_ui()
			Meta.set_heavy_slot(&"grenade")
		)
		row.add_child(g)
		var p := Button.new()
		p.name = "Plasma"
		p.text = "PLASMA"
		p.custom_minimum_size = Vector2(110, 28)
		p.pressed.connect(func() -> void:
			AudioMgr.play_ui()
			Meta.set_heavy_slot(&"disintegrator")
		)
		row.add_child(p)
	row.visible = true
	var lab2 := row.get_node_or_null("Lab") as Label
	if lab2:
		lab2.text = "HEAVY"
	UiStyle.apply_tree(row)


func _build_main_picker() -> void:
	var box := get_node_or_null("MainWeapon") as Control
	if box:
		box.queue_free()
	box = Control.new()
	box.name = "MainWeapon"
	box.position = Vector2(40, 478)
	box.size = Vector2(700, 196)
	add_child(box)
	var lab := Label.new()
	lab.name = "Lab"
	lab.text = "MAIN WEAPON"
	lab.add_theme_font_size_override("font_size", 13)
	lab.add_theme_color_override("font_color", Color("AFCEDB"))
	lab.add_theme_color_override("font_outline_color", Color("25354C"))
	lab.add_theme_constant_override("outline_size", 3)
	lab.position = Vector2(0, 0)
	box.add_child(lab)
	_refresh_main_picker()


func _refresh_main_picker() -> void:
	var box := get_node_or_null("MainWeapon") as Control
	if box == null:
		return
	for c in box.get_children():
		if c.name != "Lab":
			c.queue_free()
	var ids := WeaponCatalog.picker_ids()
	var current := Meta.main_weapon_id()
	var x := 0.0
	var y := 22.0
	for id in ids:
		var data := WeaponCatalog.get_data(id)
		if data == null:
			continue
		var b := Button.new()
		b.name = String(id)
		b.custom_minimum_size = Vector2(72, 78)
		b.size = Vector2(72, 78)
		b.toggle_mode = true
		b.button_pressed = id == current
		b.tooltip_text = data.display_name
		b.position = Vector2(x, y)
		b.focus_mode = Control.FOCUS_NONE
		var n := StyleBoxFlat.new()
		n.bg_color = Color("25354C")
		n.border_color = Color("51BFB4") if id == current else Color("3A4E66")
		n.border_width_left = 2
		n.border_width_top = 2
		n.border_width_right = 2
		n.border_width_bottom = 2
		n.corner_radius_top_left = 8
		n.corner_radius_top_right = 8
		n.corner_radius_bottom_left = 8
		n.corner_radius_bottom_right = 8
		n.content_margin_left = 4
		n.content_margin_right = 4
		n.content_margin_top = 4
		n.content_margin_bottom = 4
		var h := n.duplicate() as StyleBoxFlat
		h.bg_color = Color("2F4660")
		h.border_color = Color("F3C75E")
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", h)
		b.add_theme_stylebox_override("focus", h)
		b.add_theme_color_override("font_color", Color("F4E8D1"))
		b.add_theme_font_size_override("font_size", 10)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 2)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(36, 36)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ipath := Game.upgrade_icon(id, &"", true)
		if ResourceLoader.exists(ipath):
			icon.texture = load(ipath) as Texture2D
		col.add_child(icon)
		var nm := Label.new()
		nm.text = _short_name(id)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", 10)
		nm.add_theme_color_override("font_color", Color("F3C75E") if id == current else Color("F4E8D1"))
		nm.add_theme_color_override("font_outline_color", Color("25354C"))
		nm.add_theme_constant_override("outline_size", 3)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(nm)
		b.add_child(col)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var pick := id
		b.pressed.connect(func() -> void:
			AudioMgr.play_ui()
			Meta.set_main_weapon(pick)
		)
		box.add_child(b)
		x += 76.0
		if x > 680.0:
			x = 0.0
			y += 84.0


func _short_name(id: StringName) -> String:
	match id:
		&"zapper":
			return "Zapper"
		&"grenade":
			return "Grenade"
		&"disc":
			return "Disc"
		&"probe":
			return "Probe"
		&"cryo":
			return "Cryo"
		&"goo":
			return "Goo"
		&"probe_rain":
			return "Rain"
		&"saucer":
			return "Saucer"
		&"disintegrator":
			return "Plasma"
		_:
			return String(id)


func _start(id: StringName) -> void:
	AudioMgr.play_ui()
	Game.start_run(id)


func _on_upgrades() -> void:
	AudioMgr.play_ui()
	Game.go_upgrades()


func _on_settings() -> void:
	AudioMgr.play_ui()
	settings.visible = not settings.visible
	if settings.visible and settings.has_method("refresh"):
		settings.refresh()
		var sl := settings.find_child("Slider", true, false)
		if sl is Control:
			(sl as Control).grab_focus()


func _on_quit() -> void:
	AudioMgr.play_ui()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and settings.visible:
		settings.visible = false
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("debug_toggle"):
		debug_meta.visible = not debug_meta.visible
		get_viewport().set_input_as_handled()
