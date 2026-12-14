class_name TdShop
extends Control
## Permanent tower sidebar. Any player can buy, aim, upgrade, or sell any tower.
## Gold is the shared pool on the session.

const PANEL_W := 248.0

var session: TdSession
var placing: StringName = &""
var selected: int = -1
var preview: Vector2 = Vector2.ZERO
var preview_valid: bool = false
var freeze_preview: bool = false

var _gold: Label
var _you: Label
var _rows: VBoxContainer
var _detail: VBoxContainer
var _scroll: ScrollContainer
var _hint: Label
var _panel: Panel
var _box: VBoxContainer
var _buttons: Dictionary = {}
var _detail_key: String = ""
var battlefield: TdBattlefield


func setup(host: TdSession, field: TdBattlefield, world: Node2D) -> void:
	session = host
	battlefield = field
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_layout()
	call_deferred("_layout")
	var overlay := TdOverlay.new()
	overlay.shop = self
	overlay.name = "RangeOverlay"
	world.add_child(overlay)


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x < 32.0:
		view = Vector2(1280, 720)
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 0.0
	anchor_bottom = 0.0
	position = Vector2.ZERO
	size = view
	if _panel == null or _box == null:
		return
	var strip := TdWeaponBar.STRIP_H
	_panel.position = Vector2(view.x - PANEL_W, 0)
	_panel.size = Vector2(PANEL_W, maxf(view.y - strip, 320.0))
	_box.position = Vector2(12, 12)
	_box.size = Vector2(PANEL_W - 24, maxf(view.y - strip - 24.0, 280.0))


func _build() -> void:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.clip_contents = true
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.16, 0.22, 0.94)
	style.border_color = Color("51BFB4")
	style.border_width_left = 3
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	_panel = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	_box = box
	_gold = _label("GOLD  0", 22, Color("F3C75E"))
	box.add_child(_gold)
	_you = _label("You  Lv 1", 13, Color("AFCEDB"))
	box.add_child(_you)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	box.add_child(_rows)
	for data in TdCatalog.towers():
		_rows.add_child(_row(data))
	_hint = _label("Click a pad. Right click cancels.", 13, Color("AFCEDB"))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_hint)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(PANEL_W - 28, 160)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 2)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_detail)


func _row(data: TdTowerDef) -> Button:
	var button := Button.new()
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.expand_icon = true
	UiStyle.polish_button(button)
	button.custom_minimum_size = Vector2(PANEL_W - 28, 28)
	button.add_theme_font_size_override("font_size", 13)
	_disabled_style(button)
	if data.visual_path != "" and ResourceLoader.exists(data.visual_path):
		button.icon = load(data.visual_path)
		button.add_theme_constant_override("icon_max_width", 28)
	button.set_meta("tower_id", data.id)
	button.pressed.connect(_on_row.bind(data.id))
	_buttons[data.id] = button
	return button


func _process(_delta: float) -> void:
	if session == null:
		return
	_gold.text = "GOLD  %d" % session.gold
	_you.text = _you_text()
	var broke := session.defeated or session.paused or session.reward_open
	var me := _local_peer()
	var cap_msg := ""
	if me > 0 and session.towers_owned(me) >= session.tower_cap(me):
		cap_msg = "Tower cap reached (%d/%d)." % [session.towers_owned(me), session.tower_cap(me)]
		placing = &""
		freeze_preview = false
	for id in _buttons.keys():
		var data := TdCatalog.tower(id)
		var button: Button = _buttons[id]
		var known := me <= 0 or session.licensed(me, String(id))
		var afford := data != null and known and session.gold >= data.cost and not broke and cap_msg == ""
		button.disabled = cap_msg != "" or (not afford and placing != id) or not known
		if not known:
			button.text = "%s  Draft" % (data.display_name if data else id)
		else:
			button.text = "%s  %dg" % [data.display_name if data else id, data.cost if data else 0]
		if cap_msg != "":
			button.modulate = Color(0.55, 0.58, 0.62)
		elif placing == id:
			button.modulate = Color("F3C75E")
		elif afford:
			button.modulate = Color.WHITE
		else:
			button.modulate = Color(0.72, 0.74, 0.78)
	var inspecting := selected >= 0 and session.towers.has(selected)
	_rows.visible = not inspecting
	if placing != &"" and not freeze_preview and battlefield:
		preview = battlefield.get_global_mouse_position()
	if cap_msg != "":
		_hint.visible = true
		_hint.text = cap_msg
	elif placing != &"":
		var data := TdCatalog.tower(placing)
		var radius := data.footprint if data else 20.0
		var legal := data != null and session.gold >= data.cost and not broke and TdRules.placement_error(session.layout, session.lane_curves(), session.towers, preview, radius) == ""
		var blocked := ""
		if me > 0 and data:
			blocked = session.place_block(me, String(data.id))
		preview_valid = legal and blocked == ""
		_hint.visible = true
		if blocked != "":
			_hint.text = blocked
		elif preview_valid:
			_hint.text = "Teal pad, clear of the lane."
		else:
			_hint.text = "Can't build there."
	elif inspecting:
		_hint.visible = false
	else:
		_hint.visible = true
		if session.build_note != "" and session.build_note_peer == me:
			_hint.text = session.build_note
		else:
			_hint.text = "Pick a tower, then click a teal pad."
	_refresh_detail(broke)


func _refresh_detail(broke: bool) -> void:
	var me := _local_peer()
	var key := "%s|%s|%s|%s|%s" % [selected, session.gold, session.paused, session.defeated, session.build_note]
	if me > 0 and session.players.has(me):
		var who: Dictionary = session.players[me]
		key += "|f%d|%s" % [int(who.get("free_tiers", 0)), who.get("licenses", [])]
	if selected >= 0 and session.towers.has(selected):
		var picked: Dictionary = session.towers[selected]
		var tiers := TdProgress.paths_of(picked)
		key += "|%s|%s|%s|%s|%s|%s|%s" % [tiers, picked.get("level", 1), picked.get("evo", -1), picked["priority"], picked.get("xp", 0), picked.get("owner", 0), session.team_xp]
	if key == _detail_key:
		return
	_detail_key = key
	for child in _detail.get_children():
		child.queue_free()
	if selected < 0 or not session.towers.has(selected):
		_detail.add_child(_label("Click a placed tower to aim, upgrade, or sell.", 13, Color("AFCEDB")))
		return
	var st: Dictionary = session.towers[selected]
	var data := TdCatalog.tower(st["def_id"])
	if data == null:
		return
	var back := Button.new()
	back.text = "BACK TO SHOP"
	_style_small(back)
	back.pressed.connect(func() -> void:
		selected = -1
		AudioMgr.play_ui()
	)
	_detail.add_child(back)
	var tiers := TdProgress.paths_of(st)
	var level := int(st.get("level", 1))
	var title := _label(data.display_name, 16, Color("F4E8D1"))
	_detail.add_child(title)
	var bonus := _level_bonus(level)
	var need := TdProgress.xp_to_next(level)
	_detail.add_child(_label("Lv %d   %s   %d/%d XP" % [level, bonus, int(st.get("xp", 0.0)), need], 12, Color("AFCEDB")))
	var evo := int(st.get("evo", -1))
	if evo >= 0:
		var spec := TdProgress.evo_spec(String(data.id), evo)
		_detail.add_child(_label(String(spec.get("name", "Evolved")), 13, Color("F3C75E")))
	_detail.add_child(_label("One path to T3, one other to T2.", 12, Color("8879C4")))
	var mine := me > 0 and int(st.get("owner", 0)) == me
	var free := mine and me > 0 and session.players.has(me) and int(session.players[me].get("free_tiers", 0)) > 0
	for path in 3:
		var have := int(tiers[path])
		_detail.add_child(_label("%s  %s" % [TdProgress.path_name("tower", String(data.id), path), _pips(have)], 13, Color("F4E8D1")))
		var reason := TdProgress.block_reason(tiers, path)
		var buy := Button.new()
		if reason != "":
			_detail.add_child(_label(reason, 12, Color("EF765E")))
			buy.text = "LOCKED" if reason != "Path is at T3" else "MAX"
			buy.disabled = true
		else:
			for line in TdProgress.upgrade_lines(data, tiers, path, level):
				_detail.add_child(_label(line, 12, Color("F3C75E")))
			var nm := TdProgress.tier_name("tower", String(data.id), path, have + 1)
			if free:
				buy.text = "FREE  %s" % nm
				buy.disabled = broke
				buy.pressed.connect(_free_path.bind(path))
			else:
				var cost := TdRules.upgrade_cost(data, have)
				buy.text = "%s  %dg" % [nm, cost]
				buy.disabled = broke or session.gold < cost
				buy.pressed.connect(_buy_path.bind(path))
		_style_small(buy)
		if not free or reason != "":
			if reason != "" and not buy.pressed.is_connected(_buy_path):
				pass
		_detail.add_child(buy)
	if evo < 0:
		for which in 2:
			var spec := TdProgress.evo_spec(String(data.id), which)
			if spec.is_empty():
				continue
			_detail.add_child(_label(String(spec.get("name", "Evolve")), 13, Color("F4E8D1")))
			var ready := true
			for row in TdProgress.evo_checks(String(data.id), tiers, level, session.gold, which):
				var met := bool(row.get("met", false))
				if not met:
					ready = false
				var mark := "Met" if met else "Need"
				var col := Color("AFCEDB") if met else Color("EF765E")
				_detail.add_child(_label("%s  %s" % [mark, String(row.get("text", ""))], 12, col))
			var evolve := Button.new()
			var cost := TdProgress.evo_gold_cost(spec)
			if ready:
				evolve.text = "EVOLVE  %dg" % cost if cost > 0 else "EVOLVE"
				evolve.disabled = broke or session.gold < cost
			else:
				evolve.text = "NOT YET"
				evolve.disabled = true
			_style_small(evolve)
			evolve.pressed.connect(_evolve.bind(which))
			_detail.add_child(evolve)
	var aim := Button.new()
	var pname: String = TdRules.PRIORITY_NAMES[int(st["priority"]) % TdRules.PRIORITY_NAMES.size()]
	aim.text = "TARGET  %s" % pname
	_style_small(aim)
	aim.disabled = broke
	aim.pressed.connect(_cycle_target)
	_detail.add_child(aim)
	var sell := Button.new()
	sell.text = "SELL  +%dg" % TdRules.sell_refund(int(st["invested"]))
	_style_small(sell)
	sell.disabled = broke
	sell.pressed.connect(_sell)
	_detail.add_child(sell)


func _on_row(id: StringName) -> void:
	if session == null or session.defeated or session.reward_open:
		return
	var me := _local_peer()
	if me > 0 and session.towers_owned(me) >= session.tower_cap(me):
		AudioMgr.play_ui()
		return
	if me > 0 and not session.licensed(me, String(id)):
		AudioMgr.play_ui()
		return
	AudioMgr.play_ui()
	selected = -1
	if placing == id:
		placing = &""
		return
	placing = id
	freeze_preview = false


func _unhandled_input(event: InputEvent) -> void:
	if session == null or session.defeated or session.reward_open:
		return
	if event is InputEventMouseButton and event.pressed:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			placing = &""
			freeze_preview = false
			get_viewport().set_input_as_handled()
			return
		if mouse.button_index != MOUSE_BUTTON_LEFT or battlefield == null:
			return
		var at := preview if freeze_preview else battlefield.get_global_mouse_position()
		if placing != &"":
			if preview_valid:
				session.ask_build(placing, at)
				AudioMgr.play_ui()
			get_viewport().set_input_as_handled()
			return
		var hit := _tower_at(at)
		if hit >= 0:
			selected = hit
			AudioMgr.play_ui()
			get_viewport().set_input_as_handled()
		elif selected >= 0:
			selected = -1


func _tower_at(at: Vector2) -> int:
	var best := -1
	var best_d := 28.0
	for id in session.towers.keys():
		var pos: Vector2 = session.towers[id]["pos"]
		var dist := at.distance_to(pos)
		if dist <= best_d:
			best_d = dist
			best = int(id)
	return best


func _cycle_target() -> void:
	if not session.towers.has(selected):
		return
	AudioMgr.play_ui()
	var current := int(session.towers[selected]["priority"])
	session.ask_priority(selected, (current + 1) % TdRules.PRIORITY_NAMES.size())


func _buy_path(path: int) -> void:
	if not session.towers.has(selected):
		return
	session.ask_upgrade(selected, path)
	AudioMgr.play_ui()


func _free_path(path: int) -> void:
	if not session.towers.has(selected):
		return
	session.ask_free_upgrade(selected, path)
	AudioMgr.play_ui()


func _local_peer() -> int:
	if session == null or not TdSession.peer_connected(session):
		return 0
	return multiplayer.get_unique_id()


func _you_text() -> String:
	var me := _local_peer()
	if me <= 0 or not session.players.has(me):
		return "Shared gold"
	var st: Dictionary = session.players[me]
	var level := int(st.get("plevel", 1))
	var xp := int(st.get("pxp", 0.0))
	var need := TdProgress.player_xp_to_next(level)
	var owned := session.towers_owned(me)
	var cap := session.tower_cap(me)
	var queue: Array = st.get("draft_queue", [])
	var extra := ""
	if not queue.is_empty():
		extra = " · Draft"
	elif int(st.get("free_tiers", 0)) > 0:
		extra = " · Free tier"
	else:
		var left := maxi(int(st.get("draft_gap", 0)) - int(st.get("draft_toward", 0)), 0)
		if left > 0:
			extra = " · in %d" % left
	return "Lv %d  %d/%d · %d/%d%s" % [level, xp, need, owned, cap, extra]


func _level_bonus(level: int) -> String:
	var dmg := int(round((TdRules.level_damage_mul(level) - 1.0) * 100.0))
	var rate := int(round((TdRules.level_rate_mul(level) - 1.0) * 100.0))
	if dmg != 0 and rate != 0:
		return "+%d%% dmg  +%d%% rate" % [dmg, rate]
	if rate != 0:
		return "+%d%% fire rate" % rate
	return "+%d%% damage" % dmg


func _evolve(which: int) -> void:
	if not session.towers.has(selected):
		return
	session.ask_evolve(selected, which)
	AudioMgr.play_ui()


func _pips(have: int) -> String:
	var text := ""
	for i in 3:
		text += "●" if i < have else "○"
	return text


func _sell() -> void:
	AudioMgr.play_ui()
	session.ask_sell(selected)
	selected = -1


func _max_rank() -> int:
	var balance := TdCatalog.balance()
	if balance == null:
		return 3
	return balance.max_tower_rank


func _style_small(button: Button) -> void:
	UiStyle.polish_button(button)
	button.custom_minimum_size = Vector2(PANEL_W - 28, 22)
	button.add_theme_font_size_override("font_size", 12)
	_disabled_style(button)


func _disabled_style(button: Button) -> void:
	var faded := StyleBoxFlat.new()
	faded.bg_color = Color(0.28, 0.31, 0.36, 1)
	faded.border_color = Color(0.45, 0.48, 0.52)
	faded.border_width_left = 3
	faded.border_width_top = 3
	faded.border_width_right = 3
	faded.border_width_bottom = 3
	faded.corner_radius_top_left = 8
	faded.corner_radius_top_right = 8
	faded.corner_radius_bottom_left = 8
	faded.corner_radius_bottom_right = 8
	button.add_theme_stylebox_override("disabled", faded)
	button.add_theme_color_override("font_disabled_color", Color(0.72, 0.74, 0.78))
	button.modulate = Color(0.72, 0.74, 0.78) if button.disabled else Color.WHITE


func _label(text: String, size: int, color: Color) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", size)
	lab.add_theme_color_override("font_color", color)
	lab.add_theme_color_override("font_outline_color", Color("25354C"))
	lab.add_theme_constant_override("outline_size", 4)
	return lab
