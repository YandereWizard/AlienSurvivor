class_name TdDraftPanel
extends Control
## Local draft. The match keeps running for everyone else. A chip in the
## corner opens the three cards when the player is ready.


var session: TdSession
var shop: TdShop

var _panel: PanelContainer
var _box: VBoxContainer
var _chip: Button
var _open: bool = false
var _key: String = ""
var _seen: String = ""


func setup(host: TdSession, tower_shop: TdShop) -> void:
	session = host
	shop = tower_shop
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_chip = Button.new()
	_chip.text = "Draft ready"
	_chip.focus_mode = Control.FOCUS_ALL
	UiStyle.polish_button(_chip)
	_chip.custom_minimum_size = Vector2(168, 36)
	_chip.add_theme_font_size_override("font_size", 15)
	_chip.pressed.connect(_toggle)
	add_child(_chip)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.14, 0.2, 0.96)
	style.border_color = Color("F3C75E")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	_panel.add_child(_box)
	_layout()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x < 32.0:
		view = Vector2(1280, 720)
	# Open grass left of the shop. The left side is the barn and the first tower.
	var right := view.x - TdShop.PANEL_W - 12.0
	var width := minf(400.0, maxf(right - 560.0, 300.0))
	var x := right - width
	_chip.position = Vector2(x, 78)
	_chip.size = Vector2(168, 36)
	_panel.position = Vector2(x, 78)
	_panel.custom_minimum_size = Vector2(width, 0)
	_panel.size.x = width


func _process(_delta: float) -> void:
	if session == null:
		return
	_layout()
	var me := _me()
	var queue: Array = []
	var free := 0
	if me > 0 and session.players.has(me):
		var st: Dictionary = session.players[me]
		var raw: Variant = st.get("draft_queue", [])
		if raw is Array:
			queue = raw
		free = int(st.get("free_tiers", 0))
	var show := not queue.is_empty() or free > 0
	if not queue.is_empty():
		var sig := str(queue)
		if sig != _seen:
			_seen = sig
			_open = true
	else:
		_seen = ""
	_chip.visible = show and not _open
	if not queue.is_empty():
		_chip.text = "Draft ready"
	elif free > 0:
		_chip.text = "Free tier"
	_panel.visible = show and _open and not session.reward_open
	if not _panel.visible:
		return
	_panel.size.y = maxf(_box.get_combined_minimum_size().y + 28.0, 160.0)
	var key := "%s|%d|%s" % [queue, free, _owned_key(me)]
	if key == _key:
		return
	_key = key
	_fill(queue, free, me)


func _toggle() -> void:
	_open = not _open
	_key = ""
	AudioMgr.play_ui()


func _fill(queue: Array, free: int, me: int) -> void:
	for child in _box.get_children():
		child.queue_free()
	var head := HBoxContainer.new()
	var title := _label("LEVEL DRAFT" if not queue.is_empty() else "FREE TIER", 18, Color("F3C75E"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var hide := Button.new()
	hide.text = "Later"
	UiStyle.polish_button(hide)
	hide.custom_minimum_size = Vector2(88, 32)
	hide.pressed.connect(func() -> void:
		_open = false
		_key = ""
		AudioMgr.play_ui()
	)
	head.add_child(hide)
	_box.add_child(head)
	if not queue.is_empty():
		var waiting := queue.size()
		var note := "Pick 1 of 3. The wave keeps moving."
		if waiting > 1:
			note = "Pick 1 of 3. %d more after this." % (waiting - 1)
		_box.add_child(_label(note, 13, Color("AFCEDB")))
		var offer: Variant = queue[0]
		if offer is Array:
			var i := 0
			for card in offer:
				if card is Dictionary:
					_box.add_child(_card(card, i))
				i += 1
		return
	_box.add_child(_label("Choose one of your towers, then a free path. The usual path cap still applies.", 13, Color("AFCEDB")))
	for id in session.towers.keys():
		var tower: Dictionary = session.towers[id]
		if int(tower.get("owner", 0)) != me:
			continue
		var data := TdCatalog.tower(tower["def_id"])
		var button := Button.new()
		var name := data.display_name if data else String(tower["def_id"])
		button.text = "%s   Lv %d" % [name, int(tower.get("level", 1))]
		UiStyle.polish_button(button)
		button.custom_minimum_size = Vector2(0, 34)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var tid := int(id)
		button.pressed.connect(func() -> void:
			if shop:
				shop.selected = tid
				shop.placing = &""
			AudioMgr.play_ui()
		)
		_box.add_child(button)


func _card(card: Dictionary, index: int) -> Button:
	var button := Button.new()
	var title := String(card.get("title", "Card"))
	var text := String(card.get("text", ""))
	button.text = "%s\n%s" % [title, text]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiStyle.polish_button(button)
	button.custom_minimum_size = Vector2(0, 72)
	button.add_theme_font_size_override("font_size", 14)
	var kind := String(card.get("kind", ""))
	var tint := Color("51BFB4")
	if kind == TdDraft.UPGRADE:
		tint = Color("F3C75E")
	elif kind == TdDraft.PERK:
		tint = Color("8879C4")
	button.add_theme_color_override("font_color", Color("F4E8D1"))
	button.modulate = Color.WHITE
	var style := button.get_theme_stylebox("normal")
	if style is StyleBoxFlat:
		var copy := (style as StyleBoxFlat).duplicate() as StyleBoxFlat
		copy.border_color = tint
		copy.set_border_width_all(3)
		button.add_theme_stylebox_override("normal", copy)
		button.add_theme_stylebox_override("hover", copy)
		button.add_theme_stylebox_override("pressed", copy)
	button.pressed.connect(func() -> void:
		if session:
			session.ask_draft_pick(index)
		_key = ""
		AudioMgr.play_ui()
	)
	return button


func present() -> void:
	_open = true
	_key = ""


func hide_panel() -> void:
	_open = false
	_key = ""


func _me() -> int:
	if session == null or not TdSession.peer_connected(session):
		return 0
	return multiplayer.get_unique_id()


func _owned_key(me: int) -> String:
	var bits: PackedStringArray = []
	for id in session.towers.keys():
		if int(session.towers[id].get("owner", 0)) == me:
			bits.append(str(int(id)))
	return ",".join(bits)


func _label(text: String, size: int, color: Color) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", size)
	lab.add_theme_color_override("font_color", color)
	lab.add_theme_color_override("font_outline_color", Color("25354C"))
	lab.add_theme_constant_override("outline_size", 4)
	return lab
