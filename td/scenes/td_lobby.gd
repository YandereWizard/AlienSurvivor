class_name TdLobby
extends Control
## Lobby after the title screen. The host already chose the map. Friends
## typed an address on the title screen, so this room does not ask again.

const LEFT := Vector2(36, 24)
const LEFT_SIZE := Vector2(600, 520)
const RIGHT := Vector2(660, 24)
const RIGHT_SIZE := Vector2(584, 520)
const PAD := 24.0

var _status: Label
var _address_caption: Label
var _address_label: Label
var _roster: Label
var _count: Label
var _start: Button
var _back: Button
var _hosting: bool = false
var _shot_lobby: String = ""
var _shot_t: float = 0.0
var _shot_done: bool = false
var _auto_start: bool = false
var _solo: bool = false
var _started: bool = false
var _weapon: String = "zapper"
var _weapon_buttons: Array[Button] = []
var _weapon_caption: Label
var _players_caption: Label
var _map_name: Label
var _map_caption: Label
var _map_buttons: Array[Button] = []
var _map_note: Label
var _shot_when: String = ""
var _shot_hold: float = 0.0
var _join_address: String = "127.0.0.1"
var _left_panel: Panel
var _right_panel: Panel
var _weapon_widths: Array[int] = [148, 216, 136]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	Engine.time_scale = 1.0
	_build()
	_parse_args()
	if not multiplayer.peer_connected.is_connected(_on_peer):
		multiplayer.peer_connected.connect(_on_peer)
	if not multiplayer.peer_disconnected.is_connected(_on_peer):
		multiplayer.peer_disconnected.connect(_on_peer)
	if not multiplayer.connected_to_server.is_connected(_on_joined):
		multiplayer.connected_to_server.connect(_on_joined)
	if not multiplayer.connection_failed.is_connected(_on_failed):
		multiplayer.connection_failed.connect(_on_failed)
	if not multiplayer.server_disconnected.is_connected(_on_lost):
		multiplayer.server_disconnected.connect(_on_lost)
	AudioMgr.start_music(&"title")


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("25354C")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_left_panel = _make_panel(LEFT, LEFT_SIZE)
	_right_panel = _make_panel(RIGHT, RIGHT_SIZE)
	add_child(_left_panel)
	add_child(_right_panel)
	if ResourceLoader.exists("res://art/characters/pebble9/portrait.png"):
		var portrait := TextureRect.new()
		portrait.texture = load("res://art/characters/pebble9/portrait.png")
		portrait.position = Vector2(400, 48)
		portrait.size = Vector2(200, 200)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(portrait)
	_add_label("PEBBLE-9", Vector2(60, 44), 330, 40, Color("F3C75E"), 48)
	_add_label("TOWER DEFENSE", Vector2(60, 96), 330, 22, Color("F4E8D1"), 30)
	_add_label("Co-op lobby  ·  2–4 players  ·  %s" % TdNet.make_transport().display_name(), Vector2(60, 132), 330, 15, Color("AFCEDB"), 44)
	_map_caption = _add_label("MAP", Vector2(60, 196), 520, 13, Color("AFCEDB"), 18)
	_map_name = _add_label("Farm Test", Vector2(60, 216), 520, 28, Color("F3C75E"), 36)
	var x := 60.0
	for data in TdCatalog.maps():
		var button := Button.new()
		button.text = data.display_name.to_upper()
		button.position = Vector2(x, 262)
		button.custom_minimum_size = Vector2(248, 44)
		button.size = Vector2(248, 44)
		UiStyle.polish_button(button)
		button.custom_minimum_size = Vector2(248, 44)
		button.size = Vector2(248, 44)
		button.add_theme_font_size_override("font_size", 14)
		button.set_meta("map_id", String(data.id))
		button.pressed.connect(_on_map.bind(String(data.id)))
		add_child(button)
		_map_buttons.append(button)
		x += 260.0
	_map_note = _add_label("Everyone loads the host's map.", Vector2(60, 320), 520, 15, Color("AFCEDB"), 24)
	_status = _add_label("Opening the lobby…", Vector2(684, 48), 536, 16, Color("F4E8D1"), 56)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_address_caption = _add_label("YOUR ADDRESS", Vector2(684, 112), 536, 13, Color("AFCEDB"), 18)
	_address_label = _add_label("", Vector2(684, 132), 536, 18, Color("F4E8D1"), 72)
	_address_caption.visible = false
	_address_label.visible = false
	_players_caption = _add_label("PLAYERS", Vector2(684, 210), 536, 13, Color("AFCEDB"), 18)
	_count = _add_label("0 / 4 players", Vector2(684, 230), 536, 16, Color("F3C75E"), 22)
	_roster = _add_label("Waiting for players.", Vector2(684, 254), 536, 16, Color("AFCEDB"), 88)
	_roster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_caption = _add_label("WEAPON", Vector2(684, 352), 536, 13, Color("AFCEDB"), 18)
	_add_weapon_row()
	_start = _button("START RUN", Vector2(684, 430), _on_start)
	_start.visible = false
	_back = _button("BACK", Vector2(684, 490), _on_back)
	_layout_columns()
	_refresh_map_ui()
	_back.grab_focus()


func _make_panel(pos: Vector2, size: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.14, 0.2, 0.96)
	style.border_color = Color("51BFB4")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _add_label(text: String, pos: Vector2, width: float, font_size: int, color: Color, height: float = -1.0) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.position = pos
	var box_h := height if height > 0.0 else float(font_size + 10)
	lab.size = Vector2(width, box_h)
	lab.add_theme_font_size_override("font_size", font_size)
	lab.add_theme_color_override("font_color", color)
	lab.add_theme_color_override("font_outline_color", Color("25354C"))
	lab.add_theme_constant_override("outline_size", 4)
	add_child(lab)
	return lab


func _button(text: String, pos: Vector2, cb: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.custom_minimum_size = Vector2(536, 48)
	button.size = Vector2(536, 48)
	UiStyle.polish_button(button)
	button.custom_minimum_size = Vector2(536, 48)
	button.size = Vector2(536, 48)
	button.pressed.connect(cb)
	add_child(button)
	return button


func _layout_columns() -> void:
	var map_y := 262.0
	var buttons_on := false
	for button in _map_buttons:
		button.visible = not _client_locked()
		if button.visible:
			buttons_on = true
			button.position.y = map_y
	var note_y := map_y + (52.0 if buttons_on else 0.0)
	if _map_note:
		_map_note.position.y = note_y
	var left_bottom := note_y + 36.0
	if _left_panel:
		_left_panel.size.y = maxf(left_bottom - LEFT.y + PAD, 360.0)
	var y := RIGHT.y + PAD
	var x := RIGHT.x + PAD
	var w := RIGHT_SIZE.x - PAD * 2.0
	_status.position = Vector2(x, y)
	_status.size = Vector2(w, 52)
	y += 60.0
	if _address_caption.visible:
		_address_caption.position = Vector2(x, y)
		y += 20.0
		_address_label.position = Vector2(x, y)
		_address_label.size.x = w
		y += 64.0
	y += 8.0
	_players_caption.position = Vector2(x, y)
	y += 20.0
	_count.position = Vector2(x, y)
	y += 24.0
	_roster.position = Vector2(x, y)
	_roster.size = Vector2(w, 88)
	y += 96.0
	_weapon_caption.position = Vector2(x, y)
	y += 24.0
	var bx := x
	for i in _weapon_buttons.size():
		var button := _weapon_buttons[i]
		button.position = Vector2(bx, y)
		button.size = Vector2(_weapon_widths[i], 44)
		bx += float(_weapon_widths[i]) + 8.0
	y += 56.0
	if _start.visible:
		_start.position = Vector2(x, y)
		_start.size = Vector2(w, 48)
		y += 58.0
	_back.position = Vector2(x, y)
	_back.size = Vector2(w, 48)
	y += 48.0
	if _right_panel:
		_right_panel.size.y = y + PAD - RIGHT.y
	_wire_focus()


func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	var address := "127.0.0.1"
	var do_host := false
	var do_join := false
	var i := 0
	while i < args.size():
		var arg := String(args[i])
		if arg == "--td-host":
			do_host = true
		elif arg == "--td-join":
			do_join = true
		elif arg == "--td-address" and i + 1 < args.size():
			i += 1
			address = String(args[i])
		elif arg.begins_with("--td-address="):
			address = arg.trim_prefix("--td-address=")
		elif arg.begins_with("--td-map="):
			TdNet.apply_map(arg.trim_prefix("--td-map="))
		elif arg.begins_with("--td-skin="):
			TdNet.skin_override = arg.trim_prefix("--td-skin=")
		elif arg.begins_with("--td-skin-show="):
			TdNet.skin_show = arg.trim_prefix("--td-skin-show=")
		elif arg == "--td-solo":
			_solo = true
		elif arg == "--td-autostart":
			_auto_start = true
		elif arg == "--td-scripted":
			TdNet.scripted = true
		elif arg == "--td-quit":
			TdNet.quit_after_report = true
		elif arg.begins_with("--td-shot="):
			TdNet.shot_path = arg.trim_prefix("--td-shot=")
		elif arg.begins_with("--td-shot-lobby="):
			_shot_lobby = arg.trim_prefix("--td-shot-lobby=")
		elif arg.begins_with("--td-shot-when="):
			_shot_when = arg.trim_prefix("--td-shot-when=")
		elif arg.begins_with("--td-report="):
			TdNet.report_path = arg.trim_prefix("--td-report=")
		elif arg == "--td-build":
			TdNet.build_demo = true
		elif arg.begins_with("--td-gallery="):
			TdNet.gallery_dir = arg.trim_prefix("--td-gallery=")
		elif arg.begins_with("--td-showcase="):
			TdNet.showcase_dir = arg.trim_prefix("--td-showcase=")
		elif arg == "--td-upgrade-demo":
			TdNet.upgrade_demo = true
		elif arg == "--td-lane-demo":
			TdNet.lane_demo = true
		elif arg == "--td-draft-cap":
			TdNet.draft_cap = true
		elif arg == "--td-pop-chain":
			TdNet.pop_chain = true
		elif arg.begins_with("--td-ui-shot="):
			TdNet.ui_shot_dir = arg.trim_prefix("--td-ui-shot=")
		elif arg == "--td-reward-demo":
			TdNet.reward_demo = true
		elif arg.begins_with("--td-reward-dir="):
			TdNet.reward_shot_dir = arg.trim_prefix("--td-reward-dir=")
		elif arg.begins_with("--td-reward-seed="):
			TdNet.reward_seed = int(arg.trim_prefix("--td-reward-seed="))
		i += 1
	_join_address = address
	_refresh_map_ui()
	if do_host:
		_on_host()
	elif do_join:
		_on_join()
	elif TdNet.queue_host:
		TdNet.queue_host = false
		_on_host()
	elif TdNet.queue_join:
		TdNet.queue_join = false
		_join_address = TdNet.join_address
		_on_join()
	else:
		_status.text = "Use Host or Join on the title screen."
		_layout_columns()


func _process(delta: float) -> void:
	if _shot_lobby != "" and not _shot_done:
		_shot_t += delta
		var ready := _shot_t > 0.45
		if _shot_when != "":
			var named := _map_name != null and _map_name.text.findn(_shot_when) >= 0
			var host_has_peer := multiplayer.has_multiplayer_peer() and multiplayer.is_server() and multiplayer.get_peers().size() >= 1
			var client_in := multiplayer.has_multiplayer_peer() and not multiplayer.is_server()
			ready = named and (host_has_peer or client_in)
			if _shot_t > 8.0:
				ready = true
		if ready:
			_shot_hold += delta
			var hold := 1.5 if multiplayer.has_multiplayer_peer() and multiplayer.is_server() else 0.35
			if _shot_when == "":
				hold = 0.0
			if _shot_hold >= hold:
				_shot_done = true
				_save_lobby()
		else:
			_shot_hold = 0.0
	if _hosting and TdSession.peer_connected(self) and multiplayer.is_server() and not _started and (_solo or _auto_start):
		var peers := multiplayer.get_peers().size()
		if _solo or peers >= 1:
			_on_start()


func _on_host() -> void:
	AudioMgr.play_ui()
	var err := TdNet.host()
	if err != OK:
		_status.text = "Could not host on port %d." % TdNet.port()
		_layout_columns()
		return
	TdNet.weapon_picks[multiplayer.get_unique_id()] = _chosen_weapon()
	TdNet.skin_picks[multiplayer.get_unique_id()] = _chosen_skin()
	_hosting = true
	_start.visible = true
	_start.disabled = false
	_show_addresses()
	_publish_roster()


func _show_addresses() -> void:
	var ips := _lan_addresses()
	_address_caption.visible = true
	_address_label.visible = true
	_address_caption.text = "YOUR ADDRESS" if ips.size() == 1 else "YOUR ADDRESSES"
	_address_label.text = "\n".join(ips)
	_status.text = "Friends join from the title screen. Port %d." % TdNet.port()
	_layout_columns()


func _on_join() -> void:
	AudioMgr.play_ui()
	var ip := _join_address.strip_edges()
	if ip == "":
		_status.text = "No host address. Go back and enter one."
		_layout_columns()
		return
	var err := TdNet.join(ip)
	if err != OK:
		_status.text = "Could not reach %s:%d." % [ip, TdNet.port()]
		_layout_columns()
		return
	_status.text = "Connecting to %s:%d…" % [ip, TdNet.port()]
	_start.visible = false
	_address_caption.visible = false
	_address_label.visible = false
	_layout_columns()


func _on_start() -> void:
	if _started or not multiplayer.is_server():
		return
	var count := multiplayer.get_peers().size() + 1
	if count > TdNet.max_players():
		_status.text = "This build holds %d players." % TdNet.max_players()
		return
	_started = true
	AudioMgr.play_ui()
	TdNet.travel_to_match.rpc(String(TdNet.map_id))


func _on_back() -> void:
	AudioMgr.play_ui()
	TdNet.leave_to_title()


func _on_peer(_id: int) -> void:
	if multiplayer.is_server():
		var count := multiplayer.get_peers().size() + 1
		if count > TdNet.max_players():
			multiplayer.multiplayer_peer.disconnect_peer(_id)
			return
		_publish_roster()


func _on_joined() -> void:
	_status.text = "Connected. Waiting for the host to start."
	_start.visible = false
	_address_caption.visible = false
	_address_label.visible = false
	_layout_columns()
	pick_weapon.rpc_id(1, _chosen_weapon())
	submit_skin.rpc_id(1, _chosen_skin())


func _on_failed() -> void:
	_status.text = "Connection failed. Go back and check the address."
	_layout_columns()


func _on_lost() -> void:
	_status.text = "The host closed the lobby."
	TdNet.leave_to_title()


func _publish_roster() -> void:
	if not multiplayer.is_server():
		return
	var lines: PackedStringArray = []
	lines.append("%s   ·   %s   ·   host" % [_skin_label(TdNet.skin_for(multiplayer.get_unique_id())), _weapon_label(TdNet.weapon_for(multiplayer.get_unique_id()))])
	for peer in multiplayer.get_peers():
		lines.append("%s   ·   %s" % [_skin_label(TdNet.skin_for(int(peer))), _weapon_label(TdNet.weapon_for(int(peer)))])
	show_roster.rpc(lines, String(TdNet.map_id))


func _add_weapon_row() -> void:
	var ids := ["zapper", "disintegrator", "probe"]
	var labels := ["ZAPPER", "DISINTEGRATOR", "PROBE"]
	for i in ids.size():
		var button := Button.new()
		button.text = labels[i]
		button.custom_minimum_size = Vector2(_weapon_widths[i], 44)
		button.size = Vector2(_weapon_widths[i], 44)
		UiStyle.polish_button(button)
		button.custom_minimum_size = Vector2(_weapon_widths[i], 44)
		button.size = Vector2(_weapon_widths[i], 44)
		button.add_theme_font_size_override("font_size", 13)
		button.set_meta("weapon_id", ids[i])
		button.pressed.connect(_on_weapon.bind(ids[i]))
		add_child(button)
		_weapon_buttons.append(button)
	_tint_weapons()


func _on_weapon(id: String) -> void:
	_weapon = id
	_tint_weapons()
	AudioMgr.play_ui()
	if not TdSession.peer_connected(self):
		return
	if multiplayer.is_server():
		TdNet.weapon_picks[multiplayer.get_unique_id()] = id
		_publish_roster()
	else:
		pick_weapon.rpc_id(1, id)


func _chosen_weapon() -> String:
	return _weapon if _weapon != "" else "zapper"


func _chosen_skin() -> String:
	return String(TdNet.local_skin())


func _skin_label(id: StringName) -> String:
	var data := SkinCatalog.get_skin(id)
	return data.display_name if data else "Pebble-9"


func _weapon_label(id: StringName) -> String:
	match String(id):
		"disintegrator":
			return "Disintegrator"
		"probe":
			return "Probe Launcher"
		_:
			return "Zapper"


func _tint_weapons() -> void:
	for button in _weapon_buttons:
		_paint_choice(button, String(button.get_meta("weapon_id", "")) == _weapon)


@rpc("any_peer", "reliable")
func submit_skin(id: String) -> void:
	if not multiplayer.is_server():
		return
	TdNet.note_skin(multiplayer.get_remote_sender_id(), id)


@rpc("any_peer", "reliable")
func pick_weapon(id: String) -> void:
	if not multiplayer.is_server():
		return
	if not TdProgress.has_weapon(id):
		id = "zapper"
	TdNet.weapon_picks[multiplayer.get_remote_sender_id()] = id
	_publish_roster()


@rpc("authority", "call_local", "reliable")
func show_roster(lines: PackedStringArray, chosen_map: String = "") -> void:
	if chosen_map != "":
		TdNet.apply_map(chosen_map)
	_roster.text = "\n".join(lines)
	_count.text = "%d / %d players" % [lines.size(), TdNet.max_players()]
	_refresh_map_ui()


func _on_map(id: String) -> void:
	if _client_locked():
		return
	AudioMgr.play_ui()
	TdNet.apply_map(id)
	_refresh_map_ui()
	if _hosting and multiplayer.is_server():
		_publish_roster()


func _paint_choice(button: Button, selected: bool) -> void:
	UiStyle.paint_choice(button, selected)


func _wire_focus() -> void:
	if _back == null:
		return
	var maps: Array[Button] = []
	for button in _map_buttons:
		if button.visible:
			maps.append(button)
	for i in maps.size():
		if i > 0:
			maps[i].focus_neighbor_left = maps[i - 1].get_path()
		if i + 1 < maps.size():
			maps[i].focus_neighbor_right = maps[i + 1].get_path()
	for i in _weapon_buttons.size():
		if i > 0:
			_weapon_buttons[i].focus_neighbor_left = _weapon_buttons[i - 1].get_path()
		if i + 1 < _weapon_buttons.size():
			_weapon_buttons[i].focus_neighbor_right = _weapon_buttons[i + 1].get_path()
	var below: Control = _start if _start != null and _start.visible else _back
	if not maps.is_empty():
		for button in maps:
			button.focus_neighbor_bottom = _weapon_buttons[0].get_path() if not _weapon_buttons.is_empty() else below.get_path()
	if not _weapon_buttons.is_empty():
		var above: Control = maps[0] if not maps.is_empty() else below
		_weapon_buttons[0].focus_neighbor_top = above.get_path()
		for button in _weapon_buttons:
			button.focus_neighbor_bottom = below.get_path()
		below.focus_neighbor_top = _weapon_buttons[0].get_path()
	elif not maps.is_empty():
		below.focus_neighbor_top = maps[0].get_path()
	if _start != null and _start.visible:
		_start.focus_neighbor_bottom = _back.get_path()
		_back.focus_neighbor_top = _start.get_path()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_on_back()
		get_viewport().set_input_as_handled()


func _client_locked() -> bool:
	return TdSession.peer_connected(self) and not multiplayer.is_server()


func _refresh_map_ui() -> void:
	var layout := TdCatalog.map()
	var locked := _client_locked()
	if _map_caption:
		_map_caption.text = "HOST'S MAP" if locked else "MAP"
	if _map_name and layout:
		_map_name.text = layout.display_name
	for button in _map_buttons:
		var id := String(button.get_meta("map_id", ""))
		var on := layout != null and id == String(layout.id)
		button.disabled = locked
		button.visible = not locked
		_paint_choice(button, on)
	_layout_columns()


func _lan_addresses() -> PackedStringArray:
	var preferred: PackedStringArray = []
	var lan_other: PackedStringArray = []
	var docker: PackedStringArray = []
	var rest: PackedStringArray = []
	for raw in IP.get_local_addresses():
		var ip := String(raw)
		if ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			preferred.append(ip)
		elif _docker_bridge(ip):
			docker.append(ip)
		elif _private_172(ip):
			lan_other.append(ip)
		else:
			rest.append(ip)
	var out: PackedStringArray = []
	out.append_array(preferred)
	out.append_array(lan_other)
	out.append_array(rest)
	out.append_array(docker)
	if out.is_empty():
		out.append("127.0.0.1")
	return out


func _private_172(ip: String) -> bool:
	if not ip.begins_with("172."):
		return false
	var parts := ip.split(".")
	if parts.size() < 2:
		return false
	var second := int(parts[1])
	return second >= 16 and second <= 31


func _docker_bridge(ip: String) -> bool:
	# docker0 is 172.17.0.1. Other 172.17–172.31 gateways are usually bridges too.
	return ip == "172.17.0.1" or ip.begins_with("172.17.") or ip.begins_with("172.18.")


func _save_lobby() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute(_shot_lobby.get_base_dir())
	img.save_png(_shot_lobby)
	print("TD_SHOT %s" % _shot_lobby)
	get_tree().quit(0)
