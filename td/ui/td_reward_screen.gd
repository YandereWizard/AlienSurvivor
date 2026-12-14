class_name TdRewardScreen
extends CanvasLayer
## Map-clear rewards. Team cards are a live vote. Personal cards are private.
## Keyboard 1/2/3 and the D-pad / A button both work. The host owns the result.

const CARD_W := 348.0
const CARD_H := 376.0

var session: TdSession

var _title: Label
var _sub: Label
var _timer: Label
var _status: Label
var _hint: Label
var _row: HBoxContainer
var _continue: Button
var _cards: Array[Button] = []
var _built_sig := ""


func setup(match_session: TdSession) -> void:
	session = match_session


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	visible = false
	_build_chrome()


func _process(_delta: float) -> void:
	if session == null:
		return
	var open := session.reward_open
	visible = open
	if not open:
		if _built_sig != "":
			_built_sig = ""
			_clear_cards()
		return
	var sig := _signature()
	if sig != _built_sig:
		_built_sig = sig
		_rebuild()
	_timer.text = "TIME  %ds" % ceili(maxf(session.reward_left, 0.0))
	_refresh_copy()
	_refresh_votes()


func _signature() -> String:
	var me := _me()
	var mine := ""
	if session.self_offer.has(me):
		mine = " ".join(session.self_offer[me])
	return "%d|%s|%s|%s" % [
		session.reward_step,
		" ".join(session.team_offer),
		mine,
		session.reward_winner,
	]


func _build_chrome() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.145, 0.208, 0.298, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	# Solid navy behind the header and the footer so the type never sits on grass.
	var top := ColorRect.new()
	top.color = Color("25354C")
	top.position = Vector2.ZERO
	top.size = Vector2(1280, 122)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var bottom := ColorRect.new()
	bottom.color = Color("25354C")
	bottom.position = Vector2(0, 504)
	bottom.size = Vector2(1280, 216)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)

	var kicker := _label(Vector2(36, 26), Vector2(240, 36), "STAGE CLEAR", 16, Color("AFCEDB"))
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title = _label(Vector2(240, 18), Vector2(800, 44), "TEAM REWARD", 32, Color("F3C75E"))
	_timer = _label(Vector2(1000, 26), Vector2(244, 36), "TIME  20s", 22, Color("F3C75E"))
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sub = _label(Vector2(80, 68), Vector2(1120, 52), "", 16, Color("F4E8D1"))
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_row = HBoxContainer.new()
	_row.position = Vector2(0, 124)
	_row.size = Vector2(1280, CARD_H)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 22)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)

	_status = _label(Vector2(80, 512), Vector2(1120, 32), "", 18, Color("F4E8D1"))
	_hint = _label(Vector2(80, 546), Vector2(1120, 28), "", 15, Color("AFCEDB"))

	_continue = Button.new()
	_continue.text = "CONTINUE"
	_continue.position = Vector2(470, 588)
	_continue.custom_minimum_size = Vector2(340, 52)
	_continue.visible = false
	_continue.focus_mode = Control.FOCUS_ALL
	UiStyle.polish_button(_continue)
	_continue.custom_minimum_size = Vector2(340, 52)
	_continue.pressed.connect(_on_continue)
	add_child(_continue)


func _rebuild() -> void:
	_clear_cards()
	var done := session.reward_step == TdSession.REWARD_DONE
	_row.visible = not done
	_continue.visible = done
	if done:
		_rebuild_summary()
		_continue.call_deferred("grab_focus")
		return
	var ids := _offer_ids()
	for i in ids.size():
		var card := _make_card(ids[i], i)
		_row.add_child(card)
		_cards.append(card)
	for i in _cards.size():
		var prev: Button = _cards[(i + _cards.size() - 1) % _cards.size()]
		var nxt: Button = _cards[(i + 1) % _cards.size()]
		_cards[i].focus_neighbor_left = prev.get_path()
		_cards[i].focus_neighbor_right = nxt.get_path()
		_cards[i].focus_neighbor_top = _cards[i].get_path()
		_cards[i].focus_neighbor_bottom = _cards[i].get_path()
	if not _cards.is_empty():
		_cards[0].call_deferred("grab_focus")


func _rebuild_summary() -> void:
	var team_id := session.reward_winner
	var mine := ""
	var me := _me()
	if session.self_offer.has(me) and session.reward_picks.has(me):
		var offer: PackedStringArray = session.self_offer[me]
		var pick := int(session.reward_picks[me])
		if pick >= 0 and pick < offer.size():
			mine = String(offer[pick])
	_row.visible = true
	if team_id != "":
		var team_card := _make_card(team_id, -1)
		team_card.focus_mode = Control.FOCUS_NONE
		_row.add_child(team_card)
		_cards.append(team_card)
		_tag(team_card, "TEAM TOOK")
	if mine != "":
		var self_card := _make_card(mine, -1)
		self_card.focus_mode = Control.FOCUS_NONE
		_row.add_child(self_card)
		_cards.append(self_card)
		_tag(self_card, "YOU TOOK")


func _make_card(id: String, index: int) -> Button:
	var data := TdCatalog.reward(StringName(id))
	var button := Button.new()
	button.text = ""
	button.clip_text = true
	button.clip_contents = true
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(CARD_W, CARD_H)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var accent := data.accent if data else Color("51BFB4")
	_paint(button, accent, false, false)
	button.set_meta("accent", accent)
	button.set_meta("index", index)
	button.set_meta("reward_id", id)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 16
	box.offset_top = 12
	box.offset_right = -16
	box.offset_bottom = -12
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)

	var tag := Label.new()
	tag.name = "Tag"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", Color("F3C75E"))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if index >= 0:
		var kind := "TEAM" if session.reward_step == TdSession.REWARD_TEAM else "FOR YOU"
		tag.text = "%d    %s" % [index + 1, kind]
	else:
		tag.text = "REWARD"
	box.add_child(tag)

	var badge := Control.new()
	badge.custom_minimum_size = Vector2(CARD_W - 32, 118)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := ColorRect.new()
	plate.color = Color(accent.r, accent.g, accent.b, 0.22)
	plate.position = Vector2((CARD_W - 32 - 112) * 0.5, 3)
	plate.size = Vector2(112, 112)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(plate)
	var icon := TextureRect.new()
	icon.position = plate.position + Vector2(8, 8)
	icon.size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if data and data.icon_path != "" and ResourceLoader.exists(data.icon_path):
		icon.texture = load(data.icon_path)
	badge.add_child(icon)
	box.add_child(badge)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(CARD_W - 32, 48)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("F4E8D1"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text = data.display_name if data else id
	box.add_child(title)

	var body := Label.new()
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(CARD_W - 32, 72)
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", Color("AFCEDB"))
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.text = data.blurb if data else ""
	box.add_child(body)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)

	var votes := RichTextLabel.new()
	votes.name = "VoteLine"
	votes.bbcode_enabled = true
	votes.scroll_active = false
	votes.fit_content = true
	votes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	votes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	votes.custom_minimum_size = Vector2(CARD_W - 32, 36)
	votes.add_theme_font_size_override("normal_font_size", 18)
	votes.add_theme_color_override("default_color", Color("F4E8D1"))
	votes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	votes.text = " "
	box.add_child(votes)

	if index >= 0:
		button.pressed.connect(_choose.bind(index))
	return button


func _tag(card: Button, text: String) -> void:
	var tag := card.find_child("Tag", true, false) as Label
	if tag:
		tag.text = text


func _refresh_copy() -> void:
	var winner := _reward_name(session.reward_winner)
	match session.reward_step:
		TdSession.REWARD_TEAM:
			_title.text = "TEAM REWARD"
			_sub.text = "Vote for one. Everyone shares the winner. A tie follows the host's vote, then the left card."
			_hint.text = "1   2   3      or      D-pad / arrows, then A or Enter"
			_status.text = _waiting(session.reward_votes, "voted")
		TdSession.REWARD_SELF:
			_title.text = "YOUR REWARD"
			_sub.text = "Team took %s. This one is only yours. A timeout takes the left card." % winner
			_hint.text = "1   2   3      or      D-pad / arrows, then A or Enter"
			_status.text = _waiting(session.reward_picks, "chosen")
		_:
			_title.text = "REWARDS LOCKED"
			_sub.text = "These last the rest of the run. Continue restarts the map so you can see them."
			_hint.text = "Enter, Space, or A continues"
			_status.text = _locked_line()


func _refresh_votes() -> void:
	if session.reward_step != TdSession.REWARD_TEAM:
		for card in _cards:
			var line := card.find_child("VoteLine", true, false) as RichTextLabel
			if line:
				line.text = " "
		return
	var me := _me()
	for card in _cards:
		var index := int(card.get_meta("index", -1))
		var line := card.find_child("VoteLine", true, false) as RichTextLabel
		if line == null:
			continue
		var mine := false
		var bits: PackedStringArray = []
		var ids: Array = session.reward_votes.keys()
		ids.sort_custom(func(a: Variant, b: Variant) -> bool:
			return _slot(int(a)) < _slot(int(b))
		)
		for id in ids:
			if int(session.reward_votes[id]) != index:
				continue
			var slot := _slot(int(id))
			var col: Color = TdSession.SLOT_COLORS[slot % TdSession.SLOT_COLORS.size()]
			var who := "P%d" % (slot + 1)
			if int(id) == me:
				mine = true
				who = "YOU"
			bits.append("[color=#%s]%s[/color]" % [col.to_html(false), who])
		line.text = "  ".join(bits) if not bits.is_empty() else " "
		var accent: Color = card.get_meta("accent", Color("51BFB4"))
		_paint(card, accent, card.has_focus(), mine)


func _waiting(done: Dictionary, word: String) -> String:
	var pending: PackedStringArray = []
	var ids: Array = session.players.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		return _slot(int(a)) < _slot(int(b))
	)
	for id in ids:
		if done.has(id):
			continue
		if int(id) == _me():
			pending.append("you")
		else:
			pending.append("P%d" % (_slot(int(id)) + 1))
	if pending.is_empty():
		return "Everyone has %s." % word
	if pending.size() == 1:
		return "Waiting on %s." % pending[0]
	var last := String(pending[pending.size() - 1])
	var head := ", ".join(pending.slice(0, pending.size() - 1))
	return "Waiting on %s and %s." % [head, last]


func _locked_line() -> String:
	var waiting: PackedStringArray = []
	for id in session.players.keys():
		if int(id) == _me():
			continue
		if session.reward_picks.has(id):
			waiting.append("P%d locked a reward" % (_slot(int(id)) + 1))
		else:
			waiting.append("P%d has not picked" % (_slot(int(id)) + 1))
	if waiting.is_empty():
		return "Ready when you are."
	return "  ·  ".join(waiting)


func _offer_ids() -> PackedStringArray:
	if session.reward_step == TdSession.REWARD_SELF:
		var me := _me()
		if session.self_offer.has(me):
			return session.self_offer[me]
		return PackedStringArray()
	return session.team_offer


func _clear_cards() -> void:
	_cards.clear()
	for child in _row.get_children():
		_row.remove_child(child)
		child.free()


func _choose(index: int) -> void:
	if session == null or not session.reward_open:
		return
	if session.reward_step == TdSession.REWARD_DONE:
		return
	if index >= 0 and index < _cards.size():
		_cards[index].grab_focus()
	AudioMgr.play_ui()
	session.ask_reward_choice(index)


func _on_continue() -> void:
	if session == null:
		return
	AudioMgr.play_ui()
	session.ask_reward_continue()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or session == null or not session.reward_open or event.is_echo():
		return
	if session.reward_step == TdSession.REWARD_DONE:
		return
	var index := -1
	if event is InputEventKey and event.pressed:
		match (event as InputEventKey).keycode:
			KEY_1, KEY_KP_1:
				index = 0
			KEY_2, KEY_KP_2:
				index = 1
			KEY_3, KEY_KP_3:
				index = 2
	if index < 0 or index >= _cards.size():
		return
	_choose(index)
	get_viewport().set_input_as_handled()


func _paint(button: Button, accent: Color, focused: bool, voted: bool) -> void:
	var fill := Color("1A2740")
	var border := accent
	var width := 3
	if voted:
		border = Color("F3C75E")
		width = 4
	if focused:
		border = Color("F3C75E")
		fill = Color("24344C")
		width = 4
	var normal := _box(fill, border, width)
	var hover := _box(Color("24344C"), Color("F3C75E"), 4)
	var pressed := _box(Color("1A2740"), Color("EF765E"), 4)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("disabled", normal)


func _box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(12)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


func _label(pos: Vector2, size: Vector2, text: String, font_size: int, color: Color) -> Label:
	var lab := Label.new()
	lab.position = pos
	lab.size = size
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", font_size)
	lab.add_theme_color_override("font_color", color)
	lab.add_theme_color_override("font_outline_color", Color("1A2740"))
	lab.add_theme_constant_override("outline_size", 4)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lab)
	return lab


func _reward_name(id: String) -> String:
	var data := TdCatalog.reward(StringName(id))
	if data == null:
		return "the left card" if id == "" else id
	return data.display_name


func _me() -> int:
	if session == null or not TdSession.peer_connected(session):
		return 0
	return session.multiplayer.get_unique_id()


func _slot(peer_id: int) -> int:
	if session.players.has(peer_id):
		return int(session.players[peer_id].get("slot", 0))
	return peer_id
