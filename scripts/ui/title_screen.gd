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
	back_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		open_front()
	)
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
	_build_legacy_back()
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
	_build_skin_picker()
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
		UiStyle.arm_hover(b)
		box.add_child(b)
		x += 76.0
		if x > 680.0:
			x = 0.0
			y += 84.0
	_wire_weapon_row(box)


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
	portrait.visible = false
	meta_label.visible = false
	settings.visible = false
	_legacy_back_visible(false)
	_apply_menu_visibility()
	_wire_front_focus()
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
	_legacy_back_visible(true)
	_apply_menu_visibility()
	_wire_legacy_focus()
	l1_btn.grab_focus()


func _apply_menu_visibility() -> void:
	var picker := get_node_or_null("MainWeapon") as Control
	if picker:
		picker.visible = legacy_menu.visible
	var skins := get_node_or_null("SkinPicker") as Control
	if skins:
		skins.visible = front_menu.visible
	portrait.visible = false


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
	UiStyle.paint_choice(button, selected)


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
	var focus := box.duplicate() as StyleBoxFlat
	focus.border_color = Color("F3C75E")
	focus.set_border_width_all(3)
	address.add_theme_stylebox_override("normal", box)
	address.add_theme_stylebox_override("focus", focus)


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
	button.custom_minimum_size = Vector2(maxf(button.custom_minimum_size.x, 300.0), 52)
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
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = Color("F4E8D1")
	focus.set_border_width_all(4)
	focus.shadow_color = Color(0.953, 0.780, 0.369, 0.9)
	focus.shadow_size = 10
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	UiStyle.arm_hover(button)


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


func _build_skin_picker() -> void:
	var old := get_node_or_null("SkinPicker")
	if old:
		old.queue_free()
	var root := Control.new()
	root.name = "SkinPicker"
	root.position = Vector2(28, 340)
	root.size = Vector2(340, 334)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.16, 0.88)
	style.border_color = Color("51BFB4")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	var caption := Label.new()
	caption.text = "ALIEN"
	caption.position = Vector2(16, 8)
	caption.add_theme_font_size_override("font_size", 13)
	caption.add_theme_color_override("font_color", Color("AFCEDB"))
	caption.add_theme_color_override("font_outline_color", Color("25354C"))
	caption.add_theme_constant_override("outline_size", 3)
	root.add_child(caption)
	var holder := SubViewportContainer.new()
	holder.name = "Preview"
	# 1:1 with the 192 canvas. A stretched viewport softens the pixels.
	holder.position = Vector2(74, 18)
	holder.size = Vector2(192, 200)
	holder.stretch = false
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	var vp := SubViewport.new()
	vp.name = "View"
	vp.size = Vector2i(192, 200)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.snap_2d_transforms_to_pixel = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	holder.add_child(vp)
	var actor := Node2D.new()
	actor.name = "Actor"
	actor.position = Vector2(96, 194)
	vp.add_child(actor)
	var body := AnimatedSprite2D.new()
	body.name = "Body"
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.add_child(body)
	var face := Sprite2D.new()
	face.name = "Face"
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.add_child(face)
	var glass := Sprite2D.new()
	glass.name = "Glass"
	glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.add_child(glass)
	var name_lab := Label.new()
	name_lab.name = "SkinName"
	name_lab.position = Vector2(16, 220)
	name_lab.size = Vector2(308, 28)
	name_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lab.add_theme_font_size_override("font_size", 22)
	name_lab.add_theme_color_override("font_color", Color("F3C75E"))
	name_lab.add_theme_color_override("font_outline_color", Color("25354C"))
	name_lab.add_theme_constant_override("outline_size", 4)
	root.add_child(name_lab)
	var blurb := Label.new()
	blurb.name = "SkinBlurb"
	blurb.position = Vector2(16, 246)
	blurb.size = Vector2(308, 32)
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.add_theme_font_size_override("font_size", 12)
	blurb.add_theme_color_override("font_color", Color("AFCEDB"))
	root.add_child(blurb)
	var skins := SkinCatalog.all()
	var x := 16.0
	var card_w := 148.0
	if skins.size() > 1:
		card_w = minf(148.0, (308.0 - 8.0 * float(skins.size() - 1)) / float(skins.size()))
	for data in skins:
		var card := Button.new()
		card.name = "Skin_%s" % String(data.id)
		card.text = data.display_name
		card.position = Vector2(x, 282)
		card.custom_minimum_size = Vector2(card_w, 40)
		card.size = Vector2(card_w, 40)
		card.focus_mode = Control.FOCUS_ALL
		card.add_theme_font_size_override("font_size", 16)
		card.set_meta("skin_id", String(data.id))
		var pick := data.id
		card.pressed.connect(func() -> void:
			_choose_skin(pick, true)
		)
		card.focus_entered.connect(func() -> void:
			_choose_skin(pick, false)
		)
		root.add_child(card)
		x += card_w + 8.0
	_wire_skin_focus(root)
	_refresh_skin_preview()


func _wire_skin_focus(root: Control) -> void:
	var cards: Array[Button] = []
	for child in root.get_children():
		if child is Button:
			cards.append(child)
	if cards.is_empty():
		return
	for i in cards.size():
		if i > 0:
			cards[i].focus_neighbor_left = cards[i - 1].get_path()
		if i + 1 < cards.size():
			cards[i].focus_neighbor_right = cards[i + 1].get_path()
		cards[i].focus_neighbor_top = cards[i].get_path()
		cards[i].focus_neighbor_bottom = host_btn.get_path()
	cards[0].focus_neighbor_left = cards[0].get_path()
	cards[cards.size() - 1].focus_neighbor_right = host_btn.get_path()
	host_btn.focus_neighbor_left = cards[cards.size() - 1].get_path()
	if map_farm_btn:
		map_farm_btn.focus_neighbor_left = cards[0].get_path()


func choose_skin(id: StringName) -> void:
	_choose_skin(id, true)


func _choose_skin(id: StringName, play_sound: bool) -> void:
	var next := SkinCatalog.normalize(String(id))
	if next != Game.skin_id:
		Game.set_skin(next)
		_refresh_skin_preview()
	else:
		_paint_skin_cards()
	if play_sound:
		AudioMgr.play_ui()


func _refresh_skin_preview() -> void:
	var root := get_node_or_null("SkinPicker")
	if root == null:
		return
	var data := SkinCatalog.selected()
	if data == null:
		return
	var name_lab := root.get_node_or_null("SkinName") as Label
	if name_lab:
		name_lab.text = data.display_name
	var blurb := root.get_node_or_null("SkinBlurb") as Label
	if blurb:
		blurb.text = data.blurb
	var actor := root.get_node_or_null("Preview/View/Actor") as Node2D
	if actor:
		var body := actor.get_node_or_null("Body") as AnimatedSprite2D
		var face := actor.get_node_or_null("Face") as Sprite2D
		var glass := actor.get_node_or_null("Glass") as Sprite2D
		if body:
			body.sprite_frames = FrameSheets.from_folder(data.frames_folder, {
				"idle": [data.body_idle_frames, 6.0, data.body_idle_stem],
			})
			body.play("idle")
			FrameSheets.apply_feet(body, data.canvas, data.anchor)
		if face and data.face_cute != "" and ResourceLoader.exists(data.face_cute):
			face.texture = load(data.face_cute)
			FrameSheets.apply_feet(face, data.canvas, data.anchor)
		if glass and data.glass_texture != "" and ResourceLoader.exists(data.glass_texture):
			glass.texture = load(data.glass_texture)
			FrameSheets.apply_feet(glass, data.canvas, data.anchor)
	_paint_skin_cards()


func _paint_skin_cards() -> void:
	var root := get_node_or_null("SkinPicker")
	if root == null:
		return
	var current := String(Game.skin_id)
	for child in root.get_children():
		var card := child as Button
		if card == null:
			continue
		var on := String(card.get_meta("skin_id", "")) == current
		var box := StyleBoxFlat.new()
		box.bg_color = Color("F3C75E") if on else Color("51BFB4")
		box.border_color = Color("25354C")
		box.set_border_width_all(3)
		box.set_corner_radius_all(8)
		var hover := box.duplicate() as StyleBoxFlat
		hover.bg_color = Color("FFE08A") if on else Color("7ED9D0")
		card.add_theme_stylebox_override("normal", box)
		card.add_theme_stylebox_override("hover", hover)
		card.add_theme_stylebox_override("pressed", hover)
		card.add_theme_stylebox_override("focus", hover)
		card.add_theme_color_override("font_color", Color("25354C"))
		card.add_theme_color_override("font_focus_color", Color("25354C"))
		card.add_theme_color_override("font_hover_color", Color("25354C"))


func _build_legacy_back() -> void:
	var back := Panel.new()
	back.name = "LegacyBack"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.position = Vector2(756, 140)
	back.size = Vector2(400, 548)
	back.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.14, 0.2, 0.94)
	style.border_color = Color("51BFB4")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	back.add_theme_stylebox_override("panel", style)
	add_child(back)
	move_child(back, legacy_menu.get_index())


func _legacy_back_visible(show: bool) -> void:
	var back := get_node_or_null("LegacyBack") as CanvasItem
	if back:
		back.visible = show


func _wire_front_focus() -> void:
	UiStyle.wire_vertical([
		map_farm_btn, map_lane_btn, host_btn, join_btn, address, settings_btn, quit_btn, legacy_btn,
	])
	var skins := get_node_or_null("SkinPicker") as Control
	if skins:
		_wire_skin_focus(skins)


func _wire_legacy_focus() -> void:
	UiStyle.wire_vertical([
		back_btn, l1_btn, l2_btn, l3_btn, test_farmers_btn, test_chickens_btn, test_orbs_btn, upgrades_btn, companions_btn,
	])
	_wire_weapon_row(get_node_or_null("MainWeapon"))


func _wire_weapon_row(box: Node) -> void:
	if box == null:
		return
	var row: Array[Button] = []
	for child in box.get_children():
		if child is Button and not child.is_queued_for_deletion():
			row.append(child)
	if row.is_empty():
		return
	for i in row.size():
		row[i].focus_mode = Control.FOCUS_ALL if legacy_menu.visible else Control.FOCUS_NONE
		if i > 0:
			row[i].focus_neighbor_left = row[i - 1].get_path()
		if i + 1 < row.size():
			row[i].focus_neighbor_right = row[i + 1].get_path()
		row[i].focus_neighbor_top = companions_btn.get_path()
	if legacy_menu.visible:
		companions_btn.focus_neighbor_bottom = row[0].get_path()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if settings.visible:
			settings.visible = false
			settings_btn.grab_focus()
			get_viewport().set_input_as_handled()
		elif legacy_menu.visible:
			open_front()
			get_viewport().set_input_as_handled()
		elif address.has_focus():
			join_btn.grab_focus()
			get_viewport().set_input_as_handled()
	if event.is_action_pressed("debug_toggle"):
		debug_meta.visible = not debug_meta.visible
		get_viewport().set_input_as_handled()
