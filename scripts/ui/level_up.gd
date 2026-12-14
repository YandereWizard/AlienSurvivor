class_name LevelUp
extends CanvasLayer
## Vampire Survivors-style pause: 3 random weapon / path cards.

signal closed

@onready var flash: ColorRect = $Flash
@onready var headline: Label = $Root/VBox/Headline
@onready var cards: HBoxContainer = $Root/VBox/Cards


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
		card.scale = Vector2(0.92, 0.92)
		cards.add_child(card)
		card.pivot_offset = Vector2(card.custom_minimum_size.x * 0.5, card.custom_minimum_size.y * 0.5)
		var tw := card.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(0.05 * float(i))
		tw.tween_property(card, "modulate:a", 1.0, 0.18)
		tw.parallel().tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for c in cards.get_children():
		if c is Button:
			(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(c as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL


func _flash() -> void:
	flash.visible = true
	flash.modulate = Color(0.55, 0.9, 1.0, 0.85)
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void: flash.visible = false)


func _kind(offer: Dictionary) -> StringName:
	if bool(offer.get("is_epic", false)):
		return &"epic"
	if bool(offer.get("is_crate", false)) or bool(offer.get("is_new", false)):
		return &"weapon"
	if bool(offer.get("is_class_perk", false)):
		return &"companion"
	if StringName(offer.get("id", &"")) == &"heal" or bool(offer.get("is_snack", false)):
		return &"snack"
	return &"upgrade"


func _make_card(offer: Dictionary, idx: int) -> Button:
	var kind := _kind(offer)
	var b := Button.new()
	b.set_meta("skip_style", true)
	b.custom_minimum_size = Vector2(280, 420)
	b.clip_contents = true
	b.clip_text = false
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_paint_card(b, offer, kind)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	col.add_child(_kind_badge(offer, kind))
	if kind == &"upgrade":
		col.add_child(_upgrade_meta(offer))
	elif kind == &"weapon":
		col.add_child(_weapon_meta(offer))
	elif kind == &"companion":
		var sub := Label.new()
		sub.text = "%s  %d → %d" % [String(offer.get("weapon_name", "")).to_upper(), int(offer.get("from", 0)), int(offer.get("next", 1))]
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 13)
		sub.add_theme_color_override("font_color", Color("AFCEDB"))
		col.add_child(sub)

	var accent: Color = offer.get("accent", Game.upgrade_accent(offer.get("id", &"")))
	var badge := _icon_badge(offer, accent, kind)
	col.add_child(badge)

	if kind == &"epic":
		col.add_child(_epic_banner())
	elif kind == &"upgrade":
		col.add_child(_tier_pips(offer, accent))
		var eh := String(offer.get("epic_hint", ""))
		if eh != "":
			var hint := Label.new()
			hint.text = eh
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.add_theme_font_size_override("font_size", 12)
			hint.add_theme_color_override("font_color", Color("C9A0FF"))
			col.add_child(hint)

	var title := Label.new()
	title.text = String(offer.get("tree_name", offer.get("title", "??")))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("F4E8D1"))
	col.add_child(title)

	var body := Label.new()
	body.text = String(offer.get("body", ""))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color("AFCEDB"))
	col.add_child(body)
	if StringName(offer.get("id", &"")) == &"zapper" and StringName(offer.get("path_id", &"")) == &"c":
		col.add_child(_charge_chip(offer, accent))

	b.pressed.connect(_pick.bind(offer))
	b.mouse_entered.connect(func() -> void:
		if not is_instance_valid(b):
			return
		var htw := b.create_tween()
		htw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		htw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.12)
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


func _kind_badge(offer: Dictionary, kind: StringName) -> PanelContainer:
	var wrap := PanelContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	var lab := Label.new()
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 13)
	match kind:
		&"weapon":
			lab.text = "NEW WEAPON"
			lab.add_theme_color_override("font_color", Color("1A2433"))
			sb.bg_color = Color("F3C75E")
		&"upgrade":
			lab.text = "UPGRADE"
			lab.add_theme_color_override("font_color", Color("1A2433"))
			sb.bg_color = Color("51BFB4")
		&"epic":
			lab.text = "EPIC  ·  BONUS"
			lab.add_theme_color_override("font_color", Color("F3C75E"))
			sb.bg_color = Color("3A2060")
		&"companion":
			lab.text = "COMPANION"
			lab.add_theme_color_override("font_color", Color("1A2433"))
			sb.bg_color = Color("C9A0FF")
		_:
			lab.text = "SNACK BREAK"
			lab.add_theme_color_override("font_color", Color("1A2433"))
			sb.bg_color = Color("AFCEDB")
	wrap.add_theme_stylebox_override("panel", sb)
	wrap.add_child(lab)
	return wrap


func _upgrade_meta(offer: Dictionary) -> Label:
	var lab := Label.new()
	var wlv := int(offer.get("weapon_level", offer.get("from", 0)))
	var cap := int(offer.get("weapon_cap", 6))
	var letter := String(offer.get("path_letter", ""))
	var from_r := int(offer.get("from", 0))
	var to_r := int(offer.get("next", from_r + 1))
	var wname := String(offer.get("weapon_name", "")).to_upper()
	if letter != "":
		lab.text = "%s  %s%d    %d → %d    %d/%d" % [wname, letter, to_r, from_r, to_r, wlv, cap]
	else:
		lab.text = "%s    %d → %d    %d/%d" % [wname, from_r, to_r, wlv, cap]
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color("F4E8D1"))
	return lab


func _weapon_meta(offer: Dictionary) -> Label:
	var lab := Label.new()
	lab.text = "EXTRA  %d / 3" % int(offer.get("extras", 0))
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color("F3C75E"))
	return lab


func _icon_badge(offer: Dictionary, accent: Color, kind: StringName) -> Control:
	var wrap := Control.new()
	wrap.name = "IconBadge"
	wrap.custom_minimum_size = Vector2(128, 128)
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.pivot_offset = Vector2(64, 64)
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
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(22)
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
	shine_sb.set_corner_radius_all(14)
	shine.add_theme_stylebox_override("panel", shine_sb)
	wrap.add_child(shine)

	var glyph := TextureRect.new()
	glyph.texture = PickIcon.texture_for(_icon_id(offer, kind))
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph.offset_left = 10
	glyph.offset_top = 10
	glyph.offset_right = -10
	glyph.offset_bottom = -10
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(glyph)

	var icon_path := _png_path(offer, kind)
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var tex := TextureRect.new()
		tex.name = "Icon"
		tex.texture = load(icon_path) as Texture2D
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tex.custom_minimum_size = Vector2(96, 96)
		tex.set_anchors_preset(Control.PRESET_CENTER)
		tex.offset_left = -48
		tex.offset_top = -48
		tex.offset_right = 48
		tex.offset_bottom = 48
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(tex)
		glyph.visible = false
	return wrap


func _icon_id(offer: Dictionary, kind: StringName) -> StringName:
	if kind == &"snack":
		return &"heal"
	if kind == &"weapon":
		var wid: StringName = offer.get("id", &"crate")
		if wid == &"" or wid == &"crate":
			return &"crate"
		return wid
	return offer.get("id", &"zapper")


func _png_path(offer: Dictionary, kind: StringName) -> String:
	if kind == &"weapon" or kind == &"upgrade" or kind == &"epic":
		var wid: StringName = offer.get("id", &"")
		if wid != &"" and wid != &"crate" and wid != &"heal":
			return Game.upgrade_icon(wid, &"", true)
	return String(offer.get("icon", ""))


func _charge_chip(offer: Dictionary, accent: Color) -> Panel:
	var wrap := Panel.new()
	wrap.custom_minimum_size = Vector2(220, 28)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1A2433")
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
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
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	wrap.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = "DOES NOT SPEND A PICK"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.set_anchors_preset(Control.PRESET_FULL_RECT)
	lab.add_theme_font_size_override("font_size", 11)
	lab.add_theme_color_override("font_color", Color("F3C75E"))
	wrap.add_child(lab)
	return wrap


func _paint_card(b: Button, offer: Dictionary, kind: StringName) -> void:
	var n := StyleBoxFlat.new()
	n.set_corner_radius_all(14)
	n.set_border_width_all(3)
	n.content_margin_left = 4
	n.content_margin_right = 4
	n.content_margin_top = 4
	n.content_margin_bottom = 4
	match kind:
		&"weapon":
			n.bg_color = Color("3A3220")
			n.border_color = Color("F3C75E")
		&"upgrade":
			n.bg_color = Color("1A2433")
			n.border_color = offer.get("accent", Color("51BFB4"))
		&"epic":
			n.bg_color = Color("2A1848")
			n.border_color = Color("F3C75E")
		&"companion":
			n.bg_color = Color("241A33")
			n.border_color = Color("C9A0FF")
		_:
			n.bg_color = Color("25354C")
			n.border_color = Color("AFCEDB")
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = n.bg_color.lightened(0.08)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", h)


func _paint_keystone(b: Button) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color("25354C")
	n.border_color = Color("F3C75E")
	n.set_border_width_all(3)
	n.set_corner_radius_all(12)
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
	n.set_border_width_all(3)
	n.set_corner_radius_all(12)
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
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(7)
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
