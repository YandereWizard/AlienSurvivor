class_name TdLobby
extends Control
## Host or join by IP. ENet today; TdNet.make_transport() is the Steam swap.

var _status: Label
var _address: LineEdit
var _roster: Label
var _count: Label
var _start: Button
var _host_btn: Button
var _join_btn: Button
var _hosting: bool = false
var _shot_lobby: String = ""
var _shot_t: float = 0.0
var _shot_done: bool = false
var _auto_start: bool = false
var _solo: bool = false
var _started: bool = false
var _weapon: String = "zapper"
var _weapon_buttons: Array[Button] = []
var _map_name: Label
var _map_caption: Label
var _map_buttons: Array[Button] = []
var _shot_when: String = ""
var _shot_hold: float = 0.0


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
	var stripe := ColorRect.new()
	stripe.color = Color(0.318, 0.749, 0.706, 0.18)
	stripe.position = Vector2(0, 250)
	stripe.size = Vector2(1280, 220)
	add_child(stripe)
	if ResourceLoader.exists("res://art/characters/pebble9/portrait.png"):
		var portrait := TextureRect.new()
		portrait.texture = load("res://art/characters/pebble9/portrait.png")
		portrait.position = Vector2(64, 188)
		portrait.size = Vector2(230, 230)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(portrait)
	_add_label("PEBBLE-9", Vector2(140, 48), 700, 56, Color("F3C75E"))
	_add_label("TOWER DEFENSE", Vector2(146, 112), 700, 34, Color("F4E8D1"))
	_add_label("Co-op lobby  ·  2–4 players  ·  %s" % TdNet.make_transport().display_name(), Vector2(146, 156), 620, 28, Color("AFCEDB"))
	var panel := Panel.new()
	panel.position = Vector2(720, 150)
	panel.size = Vector2(500, 470)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.16, 0.22, 0.92)
	style.border_color = Color("51BFB4")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	_status = _add_label("Host a game, or join with an IP address.", Vector2(744, 170), 452, 20, Color("F4E8D1"), 68)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_address = LineEdit.new()
	_address.text = "127.0.0.1"
	_address.placeholder_text = "Host IP"
	_address.position = Vector2(744, 246)
	_address.size = Vector2(452, 40)
	_address.add_theme_color_override("font_color", Color("F4E8D1"))
	add_child(_address)
	_host_btn = _button("HOST", Vector2(744, 304), _on_host)
	_join_btn = _button("JOIN", Vector2(744, 360), _on_join)
	_count = _add_label("0 / 4 players", Vector2(48, 556), 640, 20, Color("F3C75E"), 24)
	_roster = _add_label("Everyone plays Pebble-9. Same weapon is fine.", Vector2(48, 582), 640, 16, Color("AFCEDB"), 78)
	_roster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add_weapon_row()
	_start = _button("START RUN", Vector2(744, 484), _on_start)
	_start.disabled = true
	var back := _button("BACK", Vector2(744, 540), _on_back)
	back.modulate = Color(0.85, 0.9, 0.95)
	_add_map_row()
	_add_label("Everyone loads the host's map. Start alone to walk it.", Vector2(48, 668), 640, 16, Color("AFCEDB"), 22)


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
	button.custom_minimum_size = Vector2(452, 48)
	button.size = Vector2(452, 48)
	UiStyle.polish_button(button)
	button.pressed.connect(cb)
	add_child(button)
	return button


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
			_address.text = address
		elif arg.begins_with("--td-address="):
			address = arg.trim_prefix("--td-address=")
			_address.text = address
		elif arg.begins_with("--td-map="):
			TdNet.apply_map(arg.trim_prefix("--td-map="))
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
		i += 1
	_refresh_map_ui()
	if do_host:
		_on_host()
	elif do_join:
		_address.text = address
		_on_join()
	elif TdNet.queue_host:
		TdNet.queue_host = false
		_on_host()
	elif TdNet.queue_join:
		TdNet.queue_join = false
		_address.text = TdNet.join_address
		_on_join()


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
		return
	TdNet.weapon_picks[multiplayer.get_unique_id()] = _chosen_weapon()
	_hosting = true
	_start.disabled = false
	_host_btn.disabled = true
	_join_btn.disabled = true
	_address.text = _local_ip()
	_address.editable = false
	_status.text = "Hosting on port %d. Friends join the address above." % TdNet.port()
	_publish_roster()


func _on_join() -> void:
	AudioMgr.play_ui()
	var ip := _address.text.strip_edges()
	if ip == "":
		_status.text = "Enter the host IP address."
		return
	var err := TdNet.join(ip)
	if err != OK:
		_status.text = "Could not reach %s:%d." % [ip, TdNet.port()]
		return
	_status.text = "Connecting to %s:%d…" % [ip, TdNet.port()]
	_host_btn.disabled = true
	_join_btn.disabled = true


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
	_start.disabled = true
	pick_weapon.rpc_id(1, _chosen_weapon())


func _on_failed() -> void:
	_status.text = "Connection failed. Check the IP and that the host is up."
	_host_btn.disabled = false
	_join_btn.disabled = false


func _on_lost() -> void:
	_status.text = "The host closed the lobby."
	TdNet.leave_to_title()


func _publish_roster() -> void:
	if not multiplayer.is_server():
		return
	var lines: PackedStringArray = []
	lines.append("Pebble-9   ·   %s   ·   host" % _weapon_label(TdNet.weapon_for(multiplayer.get_unique_id())))
	for peer in multiplayer.get_peers():
		lines.append("Pebble-9   ·   %s" % _weapon_label(TdNet.weapon_for(int(peer))))
	show_roster.rpc(lines, String(TdNet.map_id))


func _add_weapon_row() -> void:
	var ids := ["zapper", "disintegrator", "probe"]
	var labels := ["ZAPPER", "DISINTEGRATOR", "PROBE"]
	var widths: Array[int] = [128, 196, 120]
	var x := 744.0
	for i in ids.size():
		var button := Button.new()
		button.text = labels[i]
		button.position = Vector2(x, 424)
		button.custom_minimum_size = Vector2(widths[i], 44)
		button.size = Vector2(widths[i], 44)
		UiStyle.polish_button(button)
		button.custom_minimum_size = Vector2(widths[i], 44)
		button.size = Vector2(widths[i], 44)
		button.add_theme_font_size_override("font_size", 12)
		button.set_meta("weapon_id", ids[i])
		button.pressed.connect(_on_weapon.bind(ids[i]))
		add_child(button)
		_weapon_buttons.append(button)
		x += float(widths[i]) + 6.0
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


func _add_map_row() -> void:
	_map_caption = _add_label("MAP", Vector2(48, 432), 640, 14, Color("AFCEDB"), 18)
	_map_name = _add_label("Farm Test", Vector2(48, 452), 660, 28, Color("F3C75E"), 36)
	var x := 48.0
	for data in TdCatalog.maps():
		var button := Button.new()
		button.text = data.display_name.to_upper()
		button.position = Vector2(x, 500)
		button.custom_minimum_size = Vector2(300, 44)
		button.size = Vector2(300, 44)
		UiStyle.polish_button(button)
		button.add_theme_font_size_override("font_size", 14)
		button.set_meta("map_id", String(data.id))
		var pick := String(data.id)
		button.pressed.connect(_on_map.bind(pick))
		add_child(button)
		_map_buttons.append(button)
		x += 312.0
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
	button.modulate = Color.WHITE
	var box := StyleBoxFlat.new()
	box.bg_color = Color("F3C75E") if selected else Color("51BFB4")
	box.border_color = Color("25354C")
	box.set_border_width_all(3)
	box.set_corner_radius_all(8)
	box.content_margin_left = 8
	box.content_margin_right = 8
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", box)
	button.add_theme_stylebox_override("pressed", box)
	button.add_theme_stylebox_override("disabled", box)
	button.add_theme_stylebox_override("focus", box)
	button.add_theme_color_override("font_color", Color("25354C"))
	button.add_theme_color_override("font_disabled_color", Color("25354C"))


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
		_paint_choice(button, on)


func _local_ip() -> String:
	var list := IP.get_local_addresses()
	for ip in list:
		if ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		return ip
	return "127.0.0.1"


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
