class_name TdWeaponBar
extends Control
## Personal weapon paths, paid in Scrap, docked under the shop.
## The ability ring stays beside the scrap counter.

const STRIP_H := 150.0

var session: TdSession
var _panel: Panel
var _rows: VBoxContainer
var _title: Label
var _key: String = ""


func setup(host: TdSession) -> void:
	session = host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.position = Vector2(1032, 570)
	panel.size = Vector2(TdShop.PANEL_W, STRIP_H)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.14, 0.2, 0.88)
	style.border_color = Color("51BFB4")
	style.border_width_left = 3
	style.set_corner_radius_all(8)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	box.position = Vector2(8, 4)
	box.size = Vector2(TdShop.PANEL_W - 16, STRIP_H - 8)
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override("font_size", 13)
	_title.add_theme_color_override("font_color", Color("F4E8D1"))
	box.add_child(_title)
	_panel = panel
	_place()
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 2)
	box.add_child(_rows)


func _process(_delta: float) -> void:
	if session == null or not TdSession.peer_connected(self):
		return
	var me := multiplayer.get_unique_id()
	if not session.players.has(me):
		return
	var st: Dictionary = session.players[me]
	var weapon := String(st.get("weapon", "zapper"))
	var book: Dictionary = TdProgress.WEAPONS.get(weapon, {})
	var ab := TdProgress.ability(weapon)
	_title.text = "%s   ·   %s  [F]" % [book.get("name", weapon), ab.get("name", "")]
	var tiers := TdProgress.paths_of(st)
	var broke := session.paused or session.defeated or float(st.get("hp", 0.0)) <= 0.0
	var want := "%s|%s|%s" % [weapon, tiers, st.get("scrap", 0)]
	if want != _key:
		_key = want
		for child in _rows.get_children():
			child.queue_free()
		for path in 3:
			var have := int(tiers[path])
			var button := Button.new()
			UiStyle.polish_button(button)
			button.custom_minimum_size = Vector2(TdShop.PANEL_W - 28, 26)
			button.add_theme_font_size_override("font_size", 12)
			var block := TdProgress.can_buy(tiers, path)
			var pips := ""
			for i in 3:
				pips += "●" if i < have else "○"
			var pname := TdProgress.path_name("weapon", weapon, path)
			if block == "max":
				button.text = "%s  %s  MAX" % [pname, pips]
				button.disabled = true
			elif block == "locked":
				button.text = "%s  %s  LOCKED" % [pname, pips]
				button.disabled = true
			else:
				var cost := TdProgress.scrap_cost(have)
				var nm := TdProgress.tier_name("weapon", weapon, path, have + 1)
				button.text = "%s  %s  %s  %d" % [pname, pips, nm, cost]
				button.disabled = broke or int(st.get("scrap", 0)) < cost
			if button.disabled:
				button.modulate = Color(0.62, 0.64, 0.68)
			button.pressed.connect(_buy.bind(path))
			_rows.add_child(button)
	_place()
	queue_redraw()


func _place() -> void:
	if _panel == null:
		return
	var view := get_viewport().get_visible_rect().size
	if view.x < 32.0:
		view = Vector2(1280, 720)
	_panel.position = Vector2(view.x - TdShop.PANEL_W, view.y - STRIP_H)
	_panel.size = Vector2(TdShop.PANEL_W, STRIP_H)


func _buy(path: int) -> void:
	if session == null:
		return
	session.ask_weapon_upgrade(path)
	_key = ""
	AudioMgr.play_ui()


func _draw() -> void:
	if session == null or not TdSession.peer_connected(self):
		return
	var me := multiplayer.get_unique_id()
	if not session.players.has(me):
		return
	var st: Dictionary = session.players[me]
	# Right of "CORE 100/100" so the ring does not sit on that label.
	var center := Vector2(348, 50)
	var radius := 18.0
	var downed := float(st.get("hp", 1.0)) <= 0.0
	var weapon := String(st.get("weapon", "zapper"))
	var ab := TdProgress.ability(weapon)
	var mods := TdProgress.mods_for("weapon", weapon, TdProgress.paths_of(st))
	var cd_max := float(ab["cd"]) * float(mods.get("cd", 1.0))
	var dur := float(ab["dur"])
	if weapon == "zapper":
		dur += float(mods.get("surge", 0.0))
	elif weapon == "disintegrator":
		dur += float(mods.get("beam_dur", 0.0))
	var cd := float(st.get("ability_cd", 0.0))
	var active := float(st.get("ability_t", 0.0))
	var base := Color("25354C") if not downed else Color(0.35, 0.38, 0.42)
	draw_arc(center, radius, 0, TAU, 28, base, 4.0, true)
	var col := Color(0.45, 0.48, 0.52) if downed else Color("F3C75E")
	if active > 0.0 and dur > 0.0:
		var span := TAU * clampf(active / dur, 0.0, 1.0)
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + span, 28, Color("EF765E"), 5.0, true)
	elif cd > 0.0 and cd_max > 0.0:
		var span := TAU * clampf(1.0 - cd / cd_max, 0.0, 1.0)
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + span, 28, col, 5.0, true)
	else:
		draw_arc(center, radius, 0, TAU, 28, col, 5.0, true)
		draw_string(ThemeDB.fallback_font, center + Vector2(-6, 5), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("F4E8D1"))
