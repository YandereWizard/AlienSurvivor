class_name LevelUp
extends CanvasLayer
## Vampire Survivors-style pause: 3 random weapon / path cards.

signal closed

@onready var flash: ColorRect = $Flash
@onready var headline: Label = $Root/Headline
@onready var cards: HBoxContainer = $Root/Cards


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UiStyle.apply_tree(self)


func offer(choices: Array[Dictionary]) -> void:
	visible = true
	HitStop.cancel()
	Engine.time_scale = 1.0
	get_tree().paused = true
	if cards:
		cards.clip_contents = false
	AudioMgr.play(&"level_up", 0.02, -4.0)
	AudioMgr.duck(0.32, 120.0)
	_flash()
	headline.text = "LEVEL %d" % Game.run_level
	for c in cards.get_children():
		c.queue_free()
	for i in mini(3, choices.size()):
		var card := _make_card(choices[i], i)
		card.modulate.a = 0.0
		card.scale = Vector2(0.86, 0.86)
		card.pivot_offset = Vector2(150, 184)
		cards.add_child(card)
		var tw := card.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(0.05 * float(i))
		tw.tween_property(card, "modulate:a", 1.0, 0.18)
		tw.parallel().tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UiStyle.apply_tree(cards)
	for c in cards.get_children():
		if c is Button:
			(c as Control).custom_minimum_size = Vector2(300, 368)


func _flash() -> void:
	flash.visible = true
	flash.modulate = Color(0.55, 0.9, 1.0, 0.85)
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void: flash.visible = false)


func _make_card(offer: Dictionary, idx: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(300, 368)
	b.clip_contents = false
	b.clip_text = false
	b.pivot_offset = Vector2(150, 184)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 12
	col.offset_top = 10
	col.offset_right = -12
	col.offset_bottom = -10
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tag := Label.new()
	if bool(offer.get("is_epic", false)):
		tag.text = "EPIC  ·  BONUS"
	elif bool(offer.get("is_class_perk", false)):
		tag.text = "COMPANION  ·  %s  %d/%d" % [String(offer.get("weapon_name", "")).to_upper(), int(offer.get("next", 1)), int(offer.get("max_rank", 1))]
	elif bool(offer.get("is_crate", false)):
		tag.text = "WEAPON CRATE  ·  EXTRAS %d/3" % int(offer.get("extras", 0))
	elif bool(offer.get("is_new", false)):
		tag.text = "NEW WEAPON"
	elif StringName(offer.get("id", &"")) == &"heal" or bool(offer.get("is_snack", false)):
		tag.text = "SNACK BREAK"
	else:
		var wlv := int(offer.get("weapon_level", offer.get("from", 0)))
		var cap := int(offer.get("weapon_cap", 6))
		var letter := String(offer.get("path_letter", ""))
		if letter != "":
			tag.text = "%s  %s%d  %d/%d" % [String(offer.get("weapon_name", "")).to_upper(), letter, int(offer.get("next", 1)), wlv, cap]
		else:
			tag.text = "%s  %d/%d" % [String(offer.get("weapon_name", "")).to_upper(), wlv, cap]
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 13)
	col.add_child(tag)

	var accent: Color = offer.get("accent", Game.upgrade_accent(offer.get("id", &"")))
	var badge := _icon_badge(offer, accent)
	col.add_child(badge)

	if bool(offer.get("is_epic", false)):
		col.add_child(_epic_banner())
	elif not bool(offer.get("is_new", false)) and StringName(offer.get("id", &"")) != &"heal":
		col.add_child(_tier_pips(offer, accent))
		var eh := String(offer.get("epic_hint", ""))
		if eh != "":
			var hint := Label.new()
			hint.text = eh
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.add_theme_font_size_override("font_size", 11)
			hint.add_theme_color_override("font_color", Color("C9A0FF"))
			col.add_child(hint)

	var title := Label.new()
	title.text = String(offer.get("tree_name", offer.get("title", "??")))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	col.add_child(title)

	var body := Label.new()
	body.text = String(offer.get("body", ""))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	col.add_child(body)
	if StringName(offer.get("id", &"")) == &"zapper" and StringName(offer.get("path_id", &"")) == &"c":
		col.add_child(_charge_chip(offer, accent))

	b.add_child(col)
	if bool(offer.get("is_epic", false)):
		_paint_epic_card(b)
	elif bool(offer.get("keystone", false)):
		_paint_keystone(b)
	b.pressed.connect(_pick.bind(offer))
	b.mouse_entered.connect(func() -> void:
		if not is_instance_valid(b):
			return
		var htw := b.create_tween()
		htw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		htw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.12)
		var frame := b.find_child("IconBadge", true, false) as Control
		if frame:
			var glow := frame.get_node_or_null("HoverGlow") as ColorRect
			if glow:
				glow.modulate.a = 1.0
			frame.scale = Vector2(1.06, 1.06)
	)
	b.mouse_exited.connect(func() -> void:
		if not is_instance_valid(b):
			return
		var htw := b.create_tween()
		htw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		htw.tween_property(b, "scale", Vector2.ONE, 0.12)
		var frame := b.find_child("IconBadge", true, false) as Control
		if frame:
			var glow := frame.get_node_or_null("HoverGlow") as ColorRect
			if glow:
				glow.modulate.a = 0.0
			frame.scale = Vector2.ONE
	)
	if idx == 0:
		b.focus_mode = Control.FOCUS_ALL
		b.call_deferred("grab_focus")
	return b


func _icon_badge(offer: Dictionary, accent: Color) -> Control:
	var wrap := Control.new()
	wrap.name = "IconBadge"
	wrap.custom_minimum_size = Vector2(152, 152)
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.pivot_offset = Vector2(76, 76)
	var glow := ColorRect.new()
	glow.name = "HoverGlow"
	glow.color = Color(accent.r, accent.g, accent.b, 0.28)
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.offset_left = -10
	glow.offset_top = -10
	glow.offset_right = 10
	glow.offset_bottom = 10
	glow.modulate.a = 0.0
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(glow)
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1A2433")
	sb.border_color = accent
	sb.border_width_left = 4
	sb.border_width_top = 4
	sb.border_width_right = 4
	sb.border_width_bottom = 4
	sb.corner_radius_top_left = 22
	sb.corner_radius_top_right = 22
	sb.corner_radius_bottom_left = 22
	sb.corner_radius_bottom_right = 22
	sb.anti_aliasing = true
	panel.add_theme_stylebox_override("panel", sb)
	wrap.add_child(panel)
	var shine := Panel.new()
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shine.offset_left = 8
	shine.offset_top = 6
	shine.offset_right = -8
	shine.offset_bottom = 22
	var shine_sb := StyleBoxFlat.new()
	shine_sb.bg_color = Color(1, 1, 1, 0.16)
	shine_sb.corner_radius_top_left = 14
	shine_sb.corner_radius_top_right = 14
	shine.add_theme_stylebox_override("panel", shine_sb)
	wrap.add_child(shine)
	var icon_path := String(offer.get("icon", ""))
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var tex := TextureRect.new()
		tex.name = "Icon"
		tex.texture = load(icon_path) as Texture2D
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tex.custom_minimum_size = Vector2(120, 120)
		tex.set_anchors_preset(Control.PRESET_CENTER)
		tex.offset_left = -60
		tex.offset_top = -60
		tex.offset_right = 60
		tex.offset_bottom = 60
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(tex)
	return wrap


func _charge_chip(offer: Dictionary, accent: Color) -> Panel:
	var wrap := Panel.new()
	wrap.custom_minimum_size = Vector2(220, 28)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1A2433")
	sb.border_color = accent
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	wrap.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.set_anchors_preset(Control.PRESET_FULL_RECT)
	lab.add_theme_font_size_override("font_size", 12)
	var from_r := int(offer.get("from", 0))
	var to_r := int(offer.get("next", from_r + 1))
	lab.text = "CHARGE  %s → %s" % [WeaponPath.charge_label(from_r), WeaponPath.charge_label(to_r)]
	wrap.add_child(lab)
	return wrap


func _epic_banner() -> Panel:
	var wrap := Panel.new()
	wrap.custom_minimum_size = Vector2(220, 26)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3A2060")
	sb.border_color = Color("F3C75E")
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	wrap.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = "DOES NOT SPEND A PICK"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.set_anchors_preset(Control.PRESET_FULL_RECT)
	lab.add_theme_font_size_override("font_size", 11)
	lab.add_theme_color_override("font_color", Color("F3C75E"))
	wrap.add_child(lab)
	return wrap


func _paint_keystone(b: Button) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color("25354C")
	n.border_color = Color("F3C75E")
	n.border_width_left = 3
	n.border_width_top = 3
	n.border_width_right = 3
	n.border_width_bottom = 3
	n.corner_radius_top_left = 12
	n.corner_radius_top_right = 12
	n.corner_radius_bottom_left = 12
	n.corner_radius_bottom_right = 12
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color("314560")
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", h)


func _paint_epic_card(b: Button) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color("2A1848")
	n.border_color = Color("F3C75E")
	n.border_width_left = 3
	n.border_width_top = 3
	n.border_width_right = 3
	n.border_width_bottom = 3
	n.corner_radius_top_left = 12
	n.corner_radius_top_right = 12
	n.corner_radius_bottom_left = 12
	n.corner_radius_bottom_right = 12
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color("3A2060")
	h.border_color = Color("C9A0FF")
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", h)


func _tier_pips(offer: Dictionary, accent: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var next_r := int(offer.get("next", 1))
	var max_r := int(offer.get("max_rank", 5))
	for i in max_r:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(13, 13)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		if i < next_r:
			sb.bg_color = Color("F4E8D1")
			sb.border_color = accent
		else:
			sb.bg_color = Color("1A2433")
			sb.border_color = Color("AFCEDB")
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.corner_radius_top_left = 7
		sb.corner_radius_top_right = 7
		sb.corner_radius_bottom_left = 7
		sb.corner_radius_bottom_right = 7
		dot.add_theme_stylebox_override("panel", sb)
		row.add_child(dot)
	return row


func _pick(offer: Dictionary) -> void:
	AudioMgr.play_ui()
	Game.apply_offer(offer)
	Game.pending_level_ups = maxi(Game.pending_level_ups - 1, 0)
	if Game.pending_level_ups > 0:
		offer_next()
		return
	visible = false
	get_tree().paused = false
	AudioMgr.unduck()
	Game.grant_player_iframes(0.5)
	closed.emit()


func offer_next() -> void:
	offer(Game.build_offers())


func _pips(filled: int, total: int) -> String:
	var s := ""
	for i in total:
		s += "●" if i < filled else "○"
	return s
