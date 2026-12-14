class_name TitleScreen
extends Control

@onready var settings: Control = $SettingsLayer/SettingsPanel
@onready var portrait: TextureRect = $Portrait
@onready var front_menu: Control = $Menu
@onready var front_panel: Panel = $FrontPanel
@onready var legacy_menu: Control = $LegacyMenu
@onready var front_pitch: Control = $FrontPitch
@onready var host_btn: Button = $Menu/Host
@onready var join_btn: Button = $Menu/Join
@onready var address: LineEdit = $Menu/Address
@onready var map_farm_btn: Button = $Menu/MapFarm
@onready var map_lane_btn: Button = $Menu/MapLane
@onready var map_blurb: Label = $Menu/MapBlurb
@onready var legacy_btn: Button = $Menu/Legacy
@onready var back_btn: Button = $LegacyMenu/Back
@onready var l1_btn: Button = $LegacyMenu/Level1
@onready var l2_btn: Button = $LegacyMenu/Level2
@onready var l3_btn: Button = $LegacyMenu/Level3
@onready var test_farmers_btn: Button = $LegacyMenu/TestFarmers
@onready var test_chickens_btn: Button = $LegacyMenu/TestChickens
@onready var test_orbs_btn: Button = $LegacyMenu/TestOrbs
@onready var upgrades_btn: Button = $LegacyMenu/Upgrades
@onready var companions_btn: Button = $LegacyMenu/Companions
@onready var settings_btn: Button = $Menu/Settings
@onready var quit_btn: Button = $Menu/Quit
@onready var meta_label: Label = $MetaLabel
@onready var debug_meta: HBoxContainer = $DebugMeta

var _map_id: StringName = &"farm_test"
var _backdrop: TdBattlefield
var _backdrop_id: StringName = &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	get_tree().paused = false
	Engine.time_scale = 1.0
	settings.visible = false
	_style_panel()
	_style_address()
	host_btn.pressed.connect(_on_host)
	join_btn.pressed.connect(_on_join)
	map_farm_btn.pressed.connect(func() -> void: _select_map(&"farm_test"))
	map_lane_btn.pressed.connect(func() -> void: _select_map(&"one_lane"))
	legacy_btn.pressed.connect(open_legacy)
	back_btn.pressed.connect(open_front)
	l1_btn.pressed.connect(func() -> void: _start(&"level_1"))
	l2_btn.pressed.connect(func() -> void: _start(&"level_2"))
	l3_btn.pressed.connect(func() -> void: _start(&"level_3"))
	test_farmers_btn.pressed.connect(func() -> void: _start(&"test_farmers"))
	test_chickens_btn.pressed.connect(func() -> void: _start(&"test_chickens"))
	test_orbs_btn.pressed.connect(func() -> void: _start(&"test_orbs"))
	upgrades_btn.pressed.connect(_on_upgrades)
	companions_btn.pressed.connect(_on_companions)
	settings_btn.pressed.connect(_on_settings)
	quit_btn.pressed.connect(_on_quit)
	_style_primary(host_btn)
	_build_backdrop()
	_select_map(TdNet.map_id if TdNet.map_id != &"" else &"farm_test", false)
	open_front()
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
	_apply_menu_visibility()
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
	if row:
		row.visible = false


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
	box.visible = legacy_menu.visible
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
		&"telekinesis":
			return "Telekinesis"
		&"disintegrator":
			return "Plasma"
		_:
			return String(id)


func open_front() -> void:
	legacy_menu.visible = false
	front_menu.visible = true
	if front_panel:
		front_panel.visible = true
	front_pitch.visible = true
	portrait.visible = true
	meta_label.visible = false
	settings.visible = false
	_apply_menu_visibility()
	host_btn.grab_focus()


func open_legacy() -> void:
	AudioMgr.play_ui()
	front_menu.visible = false
	if front_panel:
		front_panel.visible = false
	legacy_menu.visible = true
	front_pitch.visible = false
	portrait.visible = false
	meta_label.visible = true
	settings.visible = false
	_apply_menu_visibility()
	l1_btn.grab_focus()


func _apply_menu_visibility() -> void:
	var picker := get_node_or_null("MainWeapon") as Control
	if picker:
		picker.visible = legacy_menu.visible


func _on_host() -> void:
	AudioMgr.play_ui()
	TdNet.apply_map(String(_map_id))
	TdNet.queue_host = true
	TdNet.queue_join = false
	get_tree().change_scene_to_file("res://td/scenes/lobby.tscn")


func _on_join() -> void:
	var ip := address.text.strip_edges()
	if ip == "":
		address.grab_focus()
		return
	AudioMgr.play_ui()
	TdNet.join_address = ip
	TdNet.queue_join = true
	TdNet.queue_host = false
	get_tree().change_scene_to_file("res://td/scenes/lobby.tscn")


func _select_map(id: StringName, play_sound: bool = true) -> void:
	if TdCatalog.map_by_id(id) == null:
		id = &"farm_test"
	_map_id = id
	TdNet.apply_map(String(id))
	if play_sound:
		AudioMgr.play_ui()
	var layout := TdCatalog.map()
	map_blurb.text = TdCatalog.blurb_for(layout)
	_paint_map_button(map_farm_btn, id == &"farm_test")
	_paint_map_button(map_lane_btn, id == &"one_lane")
	_refresh_backdrop()


func _paint_map_button(button: Button, selected: bool) -> void:
	if button == null:
		return
	button.modulate = Color.WHITE
	var box := StyleBoxFlat.new()
	box.bg_color = Color("F3C75E") if selected else Color("51BFB4")
	box.border_color = Color("25354C")
	box.set_border_width_all(3)
	box.set_corner_radius_all(8)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", box)
	button.add_theme_stylebox_override("pressed", box)
	button.add_theme_stylebox_override("focus", box)
	button.add_theme_color_override("font_color", Color("25354C"))


func _style_panel() -> void:
	if front_panel == null:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.16, 0.22, 0.94)
	style.border_color = Color("51BFB4")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	front_panel.add_theme_stylebox_override("panel", style)
	var card := get_node_or_null("TitleCard") as Panel
	if card:
		var quiet := style.duplicate() as StyleBoxFlat
		quiet.bg_color = Color(0.1, 0.14, 0.2, 0.82)
		quiet.shadow_size = 0
		card.add_theme_stylebox_override("panel", quiet)


func _style_address() -> void:
	address.add_theme_color_override("font_color", Color("F4E8D1"))
	address.add_theme_color_override("font_placeholder_color", Color("AFCEDB"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("25354C")
	box.border_color = Color("51BFB4")
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.content_margin_left = 10
	box.content_margin_right = 10
	address.add_theme_stylebox_override("normal", box)
	address.add_theme_stylebox_override("focus", box)


func _build_backdrop() -> void:
	var bg := get_node_or_null("Bg") as CanvasItem
	if bg:
		bg.visible = false
	var field := TdBattlefield.new()
	field.name = "MapBackdrop"
	field.show_pads = false
	field.z_index = -20
	field.modulate = Color(0.7, 0.74, 0.68)
	add_child(field)
	move_child(field, 1)
	_backdrop = field
	var built := TdCatalog.map()
	if built:
		_backdrop_id = built.id
	var dim := ColorRect.new()
	dim.name = "MapDim"
	dim.z_index = -10
	dim.color = Color(0.06, 0.09, 0.14, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	move_child(dim, 2)


func _refresh_backdrop() -> void:
	if _backdrop == null:
		return
	var layout := TdCatalog.map()
	if layout == null or layout.id == _backdrop_id:
		return
	_backdrop_id = layout.id
	_backdrop.build(layout)


func _style_primary(button: Button) -> void:
	button.custom_minimum_size = Vector2(300, 52)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color("25354C"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("F3C75E")
	normal.border_color = Color("25354C")
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("FFE08A")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("EF765E")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)


func _start(id: StringName) -> void:
	AudioMgr.play_ui()
	Game.start_run(id)


func _on_upgrades() -> void:
	AudioMgr.play_ui()
	Game.go_upgrades()


func _on_companions() -> void:
	AudioMgr.play_ui()
	Game.go_companions()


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
	if event.is_action_pressed("pause"):
		if settings.visible:
			settings.visible = false
			get_viewport().set_input_as_handled()
		elif legacy_menu.visible:
			open_front()
			get_viewport().set_input_as_handled()
	if event.is_action_pressed("debug_toggle"):
		debug_meta.visible = not debug_meta.visible
		get_viewport().set_input_as_handled()
