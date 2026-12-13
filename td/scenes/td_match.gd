class_name TdMatch
extends Node
## Fixed-camera battlefield. Host simulates; every peer renders the same state.

var session: TdSession
var battlefield: TdBattlefield

var _core_label: Label
var _role_label: Label
var _hint_label: Label
var _pause_layer: CanvasLayer
var _pause_label: Label
var _defeat_label: Label
var _script_t: float = 0.0
var _shot_saved: bool = false
var _shot_done: bool = false
var _reported: bool = false
var _rushed: bool = false
var _paused_once: bool = false
var _map_shot_t: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	session = $Session as TdSession
	battlefield = $World/Battlefield as TdBattlefield
	_build_hud()
	var layout := TdCatalog.map()
	var cam := $World/Camera as Camera2D
	if layout:
		cam.position = layout.world_size * 0.5
	cam.zoom = Vector2.ONE
	cam.make_current()
	session.setup(battlefield)
	_spawn_core(layout)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_left):
		multiplayer.peer_disconnected.connect(_on_peer_left)


func _spawn_core(layout: TdMapDef) -> void:
	var core := TdCore.new()
	core.name = "Core"
	core.position = layout.core_position if layout else Vector2(640, 360)
	core.setup(session)
	$World/Actors.add_child(core)


func _build_hud() -> void:
	var hud := $HUD as CanvasLayer
	_core_label = _label(hud, Vector2(16, 12), 420, "CORE")
	_core_label.add_theme_font_size_override("font_size", 22)
	_core_label.add_theme_color_override("font_color", Color("F3C75E"))
	_role_label = _label(hud, Vector2(860, 12), 400, "")
	_role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label = _label(hud, Vector2(16, 680), 900, "WASD / stick to move    ·    Esc pauses for everyone")
	_hint_label.add_theme_color_override("font_color", Color("AFCEDB"))
	_defeat_label = _label(hud, Vector2(360, 80), 560, "")
	_defeat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_label.add_theme_font_size_override("font_size", 28)
	_defeat_label.add_theme_color_override("font_color", Color("EF765E"))
	_pause_layer = CanvasLayer.new()
	_pause_layer.name = "PauseLayer"
	_pause_layer.layer = 20
	_pause_layer.visible = false
	add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.12, 0.18, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dim)
	_pause_label = _label(_pause_layer, Vector2(340, 280), 600, "PAUSED")
	_pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_label.add_theme_font_size_override("font_size", 48)
	_pause_label.add_theme_color_override("font_color", Color("F3C75E"))
	var sub := _label(_pause_layer, Vector2(340, 350), 600, "Any player can resume with Esc")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var leave := Button.new()
	leave.text = "LEAVE MATCH"
	leave.position = Vector2(490, 410)
	leave.custom_minimum_size = Vector2(300, 48)
	UiStyle.polish_button(leave)
	leave.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		TdNet.leave_to_title()
	)
	_pause_layer.add_child(leave)


func _label(parent: Node, pos: Vector2, width: float, text: String) -> Label:
	var lab := Label.new()
	lab.position = pos
	lab.size = Vector2(width, 36)
	lab.text = text
	lab.add_theme_color_override("font_color", Color("F4E8D1"))
	lab.add_theme_color_override("font_outline_color", Color("25354C"))
	lab.add_theme_constant_override("outline_size", 6)
	parent.add_child(lab)
	return lab


func _process(delta: float) -> void:
	_sync_actors()
	_refresh_hud()
	_scripted(delta)
	_map_shot(delta)


func _refresh_hud() -> void:
	var hp := int(round(session.core_hp))
	var mx := int(round(session.core_max_hp))
	_core_label.text = "CORE  %d / %d" % [hp, mx]
	var role := "OFFLINE"
	if TdSession.peer_connected(self):
		role = "HOST" if multiplayer.is_server() else "CLIENT"
	_role_label.text = "%s   ·   %d players" % [role, session.players.size()]
	_pause_layer.visible = session.paused and not session.defeated
	if session.paused:
		var who := "P%d" % _slot_of(session.paused_by)
		_pause_label.text = "PAUSED  ·  %s" % who
	_defeat_label.text = "CORE DESTROYED" if session.defeated else ""


func _slot_of(peer_id: int) -> int:
	if session.players.has(peer_id):
		return int(session.players[peer_id]["slot"]) + 1
	return peer_id


func _sync_actors() -> void:
	var actors := $World/Actors
	for id in session.players.keys():
		var node_name := "P%d" % int(id)
		var player := actors.get_node_or_null(node_name) as TdPlayer
		if player == null:
			player = TdPlayer.new()
			player.name = node_name
			actors.add_child(player)
			player.setup(int(id), int(session.players[id]["slot"]), session)
	for child in actors.get_children():
		if child is TdPlayer and not session.players.has((child as TdPlayer).peer_id):
			child.queue_free()
	for id in session.enemies.keys():
		var node_name := "E%d" % int(id)
		var enemy := actors.get_node_or_null(node_name) as TdEnemyView
		if enemy == null:
			enemy = TdEnemyView.new()
			enemy.name = node_name
			actors.add_child(enemy)
			enemy.setup(int(id), session)
	for child in actors.get_children():
		if child is TdEnemyView and not session.enemies.has((child as TdEnemyView).enemy_id):
			child.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if session.defeated:
		return
	session.local_set_pause(not session.paused)
	get_viewport().set_input_as_handled()


func _on_peer_left(_id: int) -> void:
	if TdSession.peer_connected(self) and multiplayer.is_server() and session.spawned and not session.players.is_empty():
		pass


func _scripted(delta: float) -> void:
	if not TdNet.scripted or not session.spawned:
		return
	_script_t += delta
	var me := _local_player()
	if me:
		me.use_scripted = true
		me.scripted_input = Vector2.RIGHT if _script_t < 0.9 else Vector2.ZERO
	var host := TdSession.peer_connected(self) and multiplayer.is_server()
	if host and _script_t >= 1.15:
		session.shot_ready = true
	if session.shot_ready and not _shot_saved and TdNet.shot_path != "":
		_shot_saved = true
		_save_viewport(TdNet.shot_path)
	if host and _script_t >= 1.28 and not _rushed:
		_rushed = true
		session.spawn_enemy(&"farmer", 0, 0.92, 4000.0)
	if host and _script_t >= 1.55 and not _paused_once:
		_paused_once = true
		session.local_set_pause(true)
	var report_due := false
	if host:
		report_due = _script_t >= 2.2 and session.paused and session.core_hp < session.core_max_hp
	else:
		report_due = session.paused and session.core_hp < session.core_max_hp
	if report_due and not _reported:
		_reported = true
		_write_report()
		_maybe_quit()


func _map_shot(delta: float) -> void:
	if TdNet.scripted or TdNet.shot_path == "" or _shot_saved:
		return
	if not session.spawned:
		return
	_map_shot_t += delta
	if _map_shot_t < 1.55:
		return
	_shot_saved = true
	_save_viewport(TdNet.shot_path)


func _local_player() -> TdPlayer:
	if not TdSession.peer_connected(self):
		return null
	return $World/Actors.get_node_or_null("P%d" % multiplayer.get_unique_id()) as TdPlayer


func _write_report() -> void:
	if TdNet.report_path == "":
		return
	var lines: PackedStringArray = []
	lines.append("core=%.2f" % session.core_hp)
	lines.append("paused=%d" % (1 if session.paused else 0))
	lines.append("paused_by=%d" % session.paused_by)
	lines.append("defeated=%d" % (1 if session.defeated else 0))
	var ids: Array = session.players.keys()
	ids.sort()
	lines.append("players=%d" % ids.size())
	for id in ids:
		var pos: Vector2 = session.players[id]["pos"]
		lines.append("id=%d x=%.2f y=%.2f" % [int(id), pos.x, pos.y])
	var file := FileAccess.open(TdNet.report_path, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(lines) + "\n")
		file.close()
	print("TD_REPORT %s" % TdNet.report_path)
	for line in lines:
		print(line)


func _save_viewport(path: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	print("TD_SHOT %s" % path)
	_shot_done = true
	_maybe_quit()


func _maybe_quit() -> void:
	if not TdNet.quit_after_report:
		return
	if TdNet.scripted and not _reported:
		return
	if TdNet.shot_path != "" and not _shot_done:
		return
	get_tree().quit(0)
