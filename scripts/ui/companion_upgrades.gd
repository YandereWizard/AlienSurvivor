class_name CompanionUpgrades
extends Control
## Account Class Point shop. Three columns, five perks each.

@onready var status: Label = $Panel/Status
@onready var columns: HBoxContainer = $Panel/Columns
@onready var respec_btn: Button = $Panel/Buttons/Respec
@onready var back_btn: Button = $Panel/Buttons/Back


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	Engine.time_scale = 1.0
	respec_btn.pressed.connect(_on_respec)
	back_btn.pressed.connect(_on_back)
	if not Meta.changed.is_connected(_rebuild):
		Meta.changed.connect(_rebuild)
	_rebuild()
	back_btn.grab_focus()
	UiStyle.apply_tree(self)


func _rebuild() -> void:
	status.text = "ACCOUNT LV %d    CLASS POINTS %d    SPENT %d / 54" % [
		Meta.level,
		Meta.class_points,
		Meta.class_perk_points_spent(),
	]
	for c in columns.get_children():
		c.queue_free()
	for cid in CompanionCatalog.ORDER:
		columns.add_child(_column(cid))
	UiStyle.apply_tree(columns)
	for b in columns.find_children("*", "Button", true, false):
		if b is Button:
			(b as Button).custom_minimum_size = Vector2(92, 28)
			(b as Button).add_theme_font_size_override("font_size", 13)


func _column(cid: StringName) -> VBoxContainer:
	var cc := CompanionCatalog.div_class(cid)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var port := TextureRect.new()
	port.custom_minimum_size = Vector2(48, 48)
	port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ppath := "res://art/characters/companion/%s.png" % String(cid)
	if ResourceLoader.exists(ppath):
		port.texture = load(ppath) as Texture2D
	head.add_child(port)
	var title := Label.new()
	title.text = cc.display_name.to_upper() if cc else String(cid).to_upper()
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", cc.accent if cc else Color("F3C75E"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	col.add_child(head)
	if cc:
		for perk in cc.perks:
			if perk:
				col.add_child(_perk_row(cid, perk, cc.accent))
	return col


func _perk_row(cid: StringName, perk: CompanionPerk, accent: Color) -> Panel:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(0, 86)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1A2433")
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(box)
	var name_row := HBoxContainer.new()
	var nm := Label.new()
	nm.text = perk.display_name
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.add_theme_font_size_override("font_size", 14)
	nm.add_theme_color_override("font_color", Color("F4E8D1"))
	name_row.add_child(nm)
	var rank := Meta.class_perk_meta_rank(cid, perk.id)
	var pips := Label.new()
	pips.text = _pips(rank, perk.max_rank)
	pips.add_theme_font_size_override("font_size", 14)
	pips.add_theme_color_override("font_color", Color("F3C75E"))
	name_row.add_child(pips)
	box.add_child(name_row)
	var desc := Label.new()
	desc.text = perk.description
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color("AFCEDB"))
	box.add_child(desc)
	var buy_row := HBoxContainer.new()
	var cost_l := Label.new()
	cost_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_l.add_theme_font_size_override("font_size", 12)
	var gated := Meta.class_perk_gated(cid, perk.id)
	if rank >= perk.max_rank:
		cost_l.text = "MAX"
		cost_l.add_theme_color_override("font_color", Color("51BFB4"))
	elif gated:
		cost_l.text = "NEEDS RANK 1"
		cost_l.add_theme_color_override("font_color", Color("EF765E"))
	else:
		cost_l.text = "COST %d" % Meta.class_perk_cost(cid, perk.id)
		cost_l.add_theme_color_override("font_color", Color("F3C75E"))
	buy_row.add_child(cost_l)
	var b := Button.new()
	if rank >= perk.max_rank:
		b.text = "OWNED"
		b.disabled = true
	elif gated:
		b.text = "LOCKED"
		b.disabled = true
	else:
		b.text = "BUY"
		b.disabled = not Meta.can_buy_class_perk(cid, perk.id)
		var perk_id := perk.id
		b.pressed.connect(func() -> void:
			AudioMgr.play_ui()
			Meta.buy_class_perk(cid, perk_id)
		)
	buy_row.add_child(b)
	box.add_child(buy_row)
	return panel


func _pips(rank: int, mx: int) -> String:
	var s := ""
	for i in mx:
		s += "●" if i < rank else "○"
	return s


func _on_respec() -> void:
	AudioMgr.play_ui()
	Meta.respec_class_perks()


func _on_back() -> void:
	AudioMgr.play_ui()
	Game.go_title()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_on_back()
		get_viewport().set_input_as_handled()
