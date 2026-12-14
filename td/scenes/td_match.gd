class_name TdMatch
extends Node
## Fixed-camera battlefield. Host simulates; every peer renders the same state.

var session: TdSession
var battlefield: TdBattlefield
var shop: TdShop

var _core_label: Label
var _scrap_label: Label
var _towers_label: Label
var _banner_label: Label
var _role_label: Label
var _seen_wipe: int = 0
var _wipe_left: float = 0.0
var _hint_label: Label
var _pause_layer: CanvasLayer
var _pause_label: Label
var _defeat_label: Label
var _script_t: float = 0.0
var _shot_saved: bool = false
var _upgrade_asked: bool = false
var _upgrade_hold: float = 0.0
var _shot_done: bool = false
var _reported: bool = false
var _rushed: bool = false
var _paused_once: bool = false
var _map_shot_t: float = 0.0
var _defeat_layer: CanvasLayer
var _built_demo: bool = false
var _build_shot_t: float = 0.0
var _lane_arranged: bool = false
var _lane_hold: float = 0.0
var _dc_t: float = 0.0
var _dc_phase: int = 0
var _dc_hold: float = 0.0
var _pc_t: float = 0.0
var _pc_phase: int = 0
var _pc_gap: float = 0.0
var _pc_hold: float = 0.0
var _pc_reset: bool = false
var _pc_queue: Array = []
var _ui_phase: int = 0
var _ui_t: float = 0.0
var _ui_busy: bool = false
var _boss_name: Label
var _boss_track: ColorRect
var _boss_fill: ColorRect
var _boss_note: Label
var _pause_resume: Button
var _pause_settings_btn: Button
var _pause_leave: Button
var _pause_settings: Control
var _defeat_leave: Button
var _pause_was: bool = false
var _defeat_was: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	session = $Session as TdSession
	battlefield = $World/Battlefield as TdBattlefield
	_lift_props()
	_build_hud()
	var layout := TdCatalog.map()
	var cam := $World/Camera as Camera2D
	_fit_camera(cam, layout)
	cam.make_current()
	session.setup(battlefield)
	_spawn_core(layout)
	var fx := TdFxLayer.new()
	fx.name = "Fx"
	fx.setup(session)
	$World.add_child(fx)
	var juice := TdJuice.new()
	juice.name = "Juice"
	$World.add_child(juice)
	juice.setup(session, cam)
	shop = TdShop.new()
	shop.name = "Shop"
	$HUD.add_child(shop)
	shop.setup(session, battlefield, $World)
	var draft := TdDraftPanel.new()
	draft.name = "Draft"
	$HUD.add_child(draft)
	draft.setup(session, shop)
	var weapons := TdWeaponBar.new()
	weapons.name = "Weapons"
	$HUD.add_child(weapons)
	weapons.setup(session)
	var rewards := TdRewardScreen.new()
	rewards.name = "Rewards"
	add_child(rewards)
	rewards.setup(session)
	if TdNet.gallery_dir != "":
		var gallery := TdGallery.new()
		gallery.name = "Gallery"
		add_child(gallery)
		gallery.start(self)
	if TdNet.showcase_dir != "":
		var showcase := preload("res://td/scenes/td_showcase.gd").new()
		showcase.name = "Showcase"
		add_child(showcase)
		showcase.start(self)
	if TdNet.juice_capture != "":
		var script: GDScript = load("res://tools/td_juice_capture.gd") as GDScript
		var cap: Node = script.new() as Node
		cap.name = "JuiceCapture"
		add_child(cap)
	if TdNet.skin_show != "":
		var show_script: GDScript = load("res://tools/td_skin_show.gd") as GDScript
		var show: Node = show_script.new() as Node
		show.name = "SkinShow"
		add_child(show)
	if TdNet.sort_probe != "":
		var probe_script: GDScript = load("res://tools/td_sort_probe.gd") as GDScript
		var probe: Node = probe_script.new() as Node
		probe.name = "SortProbe"
		add_child(probe)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_left):
		multiplayer.peer_disconnected.connect(_on_peer_left)


func _lift_props() -> void:
	# Props share the actor list so a player in front of a barn or tower
	# draws over it, and a player behind draws under it.
	var actors := $World/Actors as Node2D
	# Engine y-sort uses the node origin. Props stay centered on their
	# authored point, so the order is applied by hand from sort_feet.
	actors.y_sort_enabled = false
	var props: Array[Node] = []
	for child in battlefield.get_children():
		if bool(child.get_meta("ysort_prop", false)):
			props.append(child)
	for child in props:
		var sprite := child as Node2D
		var at := sprite.position
		battlefield.remove_child(sprite)
		actors.add_child(sprite)
		sprite.position = at
		sprite.z_index = 0


func _fit_camera(cam: Camera2D, layout: TdMapDef) -> void:
	var screen := get_viewport().get_visible_rect().size
	if screen.x < 32.0:
		screen = Vector2(1280, 720)
	var world := layout.world_size if layout else Vector2(1280, 720)
	var avail_x := maxf(screen.x - TdShop.PANEL_W, 320.0)
	var zoom_v := minf(avail_x / world.x, screen.y / world.y)
	cam.zoom = Vector2(zoom_v, zoom_v)
	var shift := TdShop.PANEL_W / (2.0 * zoom_v)
	cam.position = world * 0.5 + Vector2(shift, 0)


func _spawn_core(layout: TdMapDef) -> void:
	var core := TdCore.new()
	core.name = "Core"
	core.position = layout.core_position if layout else Vector2(640, 360)
	core.setup(session)
	$World/Actors.add_child(core)


func _build_hud() -> void:
	var hud := $HUD as CanvasLayer
	_add_letterbox(hud)
	_core_label = _label(hud, Vector2(16, 12), 420, "CORE")
	_core_label.add_theme_font_size_override("font_size", 22)
	_core_label.add_theme_color_override("font_color", Color("F3C75E"))
	_scrap_label = _label(hud, Vector2(16, 40), 200, "SCRAP  0")
	_scrap_label.add_theme_font_size_override("font_size", 18)
	_scrap_label.add_theme_color_override("font_color", Color("AFCEDB"))
	# Left of the ability ring at x=348. Scrap stays on this row and stays short.
	_towers_label = _label(hud, Vector2(168, 40), 160, "Towers: 0/3")
	_towers_label.add_theme_font_size_override("font_size", 18)
	_towers_label.add_theme_color_override("font_color", Color("AFCEDB"))
	_banner_label = _label(hud, Vector2(200, 40), 520, "")
	_banner_label.add_theme_color_override("font_color", Color("F3C75E"))
	_role_label = _label(hud, Vector2(420, 12), 560, "")
	_role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label = _label(hud, Vector2(16, 680), 1000, "WASD / stick  ·  F or RB ability  ·  Esc pauses everyone")
	_hint_label.add_theme_color_override("font_color", Color("AFCEDB"))
	_boss_name = _label(hud, Vector2(300, 2), 680, "")
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_font_size_override("font_size", 18)
	_boss_name.add_theme_color_override("font_color", Color("F3C75E"))
	_boss_name.visible = false
	_boss_track = ColorRect.new()
	_boss_track.position = Vector2(390, 26)
	_boss_track.size = Vector2(500, 16)
	_boss_track.color = Color("1A2636")
	_boss_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_track.visible = false
	hud.add_child(_boss_track)
	_boss_fill = ColorRect.new()
	_boss_fill.position = Vector2(392, 28)
	_boss_fill.size = Vector2(496, 12)
	_boss_fill.color = Color("8879C4")
	_boss_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_fill.visible = false
	hud.add_child(_boss_fill)
	_boss_note = _label(hud, Vector2(300, 44), 680, "")
	_boss_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_note.add_theme_font_size_override("font_size", 16)
	_boss_note.visible = false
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
	var card := Panel.new()
	card.position = Vector2(430, 150)
	card.size = Vector2(420, 420)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.12, 0.16, 0.22, 0.96)
	card_style.border_color = Color("51BFB4")
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(14)
	card.name = "PauseCard"
	card.add_theme_stylebox_override("panel", card_style)
	_pause_layer.add_child(card)
	_pause_label = _label(_pause_layer, Vector2(430, 168), 420, "PAUSED")
	_pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_label.add_theme_font_size_override("font_size", 36)
	_pause_label.add_theme_color_override("font_color", Color("F3C75E"))
	var sub := _label(_pause_layer, Vector2(430, 220), 420, "Esc or B resumes")
	sub.name = "PauseHint"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_resume = _menu_button(_pause_layer, "RESUME", Vector2(490, 270), func() -> void:
		session.local_set_pause(false)
	)
	_pause_settings_btn = _menu_button(_pause_layer, "SETTINGS", Vector2(490, 330), _toggle_match_settings)
	_pause_leave = _menu_button(_pause_layer, "LEAVE MATCH", Vector2(490, 390), func() -> void:
		TdNet.leave_to_title()
	)
	UiStyle.wire_vertical([_pause_resume, _pause_settings_btn, _pause_leave])
	_pause_settings = load("res://scenes/ui/settings_panel.tscn").instantiate()
	_pause_settings.position = Vector2(420, 150)
	_pause_settings.visible = false
	_pause_layer.add_child(_pause_settings)
	_defeat_layer = CanvasLayer.new()
	_defeat_layer.name = "DefeatLayer"
	_defeat_layer.layer = 30
	_defeat_layer.visible = false
	add_child(_defeat_layer)
	var defeat_dim := ColorRect.new()
	defeat_dim.color = Color(0.1, 0.06, 0.08, 0.72)
	defeat_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_defeat_layer.add_child(defeat_dim)
	var defeat_card := Panel.new()
	defeat_card.position = Vector2(390, 200)
	defeat_card.size = Vector2(500, 280)
	defeat_card.add_theme_stylebox_override("panel", card_style)
	_defeat_layer.add_child(defeat_card)
	var defeat_title := _label(_defeat_layer, Vector2(390, 220), 500, "CORE DESTROYED")
	defeat_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	defeat_title.add_theme_font_size_override("font_size", 36)
	defeat_title.add_theme_color_override("font_color", Color("EF765E"))
	var defeat_sub := _label(_defeat_layer, Vector2(390, 280), 500, "The core is gone. Esc or B leaves.")
	defeat_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_leave = _menu_button(_defeat_layer, "LEAVE MATCH", Vector2(490, 360), func() -> void:
		TdNet.leave_to_title()
	)


## The camera letterboxes the map. These panels are that same navy, kept
## above the grass so the HUD text does not sit on the field.
func _add_letterbox(hud: CanvasLayer) -> void:
	var screen := get_viewport().get_visible_rect().size
	if screen.x < 32.0:
		screen = Vector2(1280, 720)
	var world := Vector2(1280, 720)
	var layout := TdCatalog.map()
	if layout:
		world = layout.world_size
	var avail_x := maxf(screen.x - TdShop.PANEL_W, 320.0)
	var zoom_v := minf(avail_x / world.x, screen.y / world.y)
	var bar_h := ceilf(maxf((screen.y - world.y * zoom_v) * 0.5, 0.0))
	_hud_bar(hud, 0.0, bar_h, screen.x)
	_hud_bar(hud, screen.y - bar_h, bar_h, screen.x)


func _hud_bar(hud: Node, y: float, height: float, width: float) -> void:
	var bar := ColorRect.new()
	bar.color = Color("25354C")
	bar.position = Vector2(0.0, y)
	bar.size = Vector2(width, height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bar)


func _menu_button(parent: Node, text: String, pos: Vector2, cb: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.custom_minimum_size = Vector2(300, 48)
	button.size = Vector2(300, 48)
	UiStyle.polish_button(button)
	button.custom_minimum_size = Vector2(300, 48)
	button.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		cb.call()
	)
	parent.add_child(button)
	return button


func _toggle_match_settings() -> void:
	_set_match_settings(not _pause_settings.visible)


func _set_match_settings(open: bool) -> void:
	if _pause_settings == null:
		return
	_pause_settings.visible = open
	for button in [_pause_resume, _pause_settings_btn, _pause_leave]:
		if button:
			button.visible = not open
	var hint := _pause_layer.get_node_or_null("PauseHint") as CanvasItem
	if hint:
		hint.visible = not open
	var card := _pause_layer.get_node_or_null("PauseCard") as CanvasItem
	if card:
		card.visible = not open
	if open and _pause_settings.has_method("refresh"):
		_pause_settings.refresh()
		var slider := _pause_settings.find_child("Slider", true, false) as Control
		if slider:
			slider.grab_focus()
	elif _pause_resume:
		_pause_resume.grab_focus()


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
	if session.wipe_count != _seen_wipe:
		_seen_wipe = session.wipe_count
		if session.wipe_count > 0:
			_wipe_left = 5.0
	if _wipe_left > 0.0:
		_wipe_left = maxf(_wipe_left - delta, 0.0)
	_sync_actors()
	_sort_actors.call_deferred()
	_refresh_hud()
	_scripted(delta)
	_build_demo(delta)
	_upgrade_demo(delta)
	_lane_demo(delta)
	_draft_cap_demo(delta)
	_pop_chain_demo(delta)
	_ui_shot(delta)
	_reward_demo(delta)
	_map_shot(delta)


func _sort_actors() -> void:
	var actors := $World/Actors as Node2D
	if actors == null:
		return
	var kids: Array[Node] = []
	for child in actors.get_children():
		kids.append(child)
	kids.sort_custom(func(a: Node, b: Node) -> bool:
		return _feet_y(a) < _feet_y(b)
	)
	for i in kids.size():
		if actors.get_child(i) != kids[i]:
			actors.move_child(kids[i], i)


func _feet_y(node: Node) -> float:
	if node.has_meta("sort_feet"):
		return float(node.get_meta("sort_feet"))
	if node is Node2D:
		return (node as Node2D).position.y
	return 0.0


func _refresh_hud() -> void:
	var hp := int(round(session.core_hp))
	var mx := int(round(session.core_max_hp))
	_core_label.text = "CORE  %d / %d" % [hp, mx]
	var scrap := 0
	if TdSession.peer_connected(self) and session.players.has(multiplayer.get_unique_id()):
		scrap = int(session.players[multiplayer.get_unique_id()].get("scrap", 0))
	_scrap_label.text = "SCRAP  %d" % scrap
	_refresh_towers()
	var role := "OFFLINE"
	var phase_name := ""
	if TdSession.peer_connected(self):
		role = "HOST" if multiplayer.is_server() else "CLIENT"
		if session.phase == TdSession.PHASE_PREP and not session.defeated:
			phase_name = "   ·   PREP"
	var total := session.wave_count()
	var wave_name := "   ·   WAVE %d/%d" % [session.wave_index + 1, total]
	var headcount := session.players.size()
	var people := "1 player" if headcount == 1 else "%d players" % headcount
	_role_label.text = "%s   ·   %s%s%s" % [role, people, wave_name, phase_name]
	_refresh_boss()
	_hint_label.text = _hint_text()
	if session.layout and session.layout.wave_skip:
		_hint_label.add_theme_font_size_override("font_size", 15)
	var banner := _banner_text()
	if banner == "" and not session.reward_open:
		banner = _run_text()
	_banner_label.text = banner
	var show_pause := session.paused and not session.defeated and not session.reward_open and not TdNet.lane_demo
	if show_pause and not _pause_was and _pause_resume:
		_pause_resume.grab_focus()
	if not show_pause and _pause_was:
		_set_match_settings(false)
	_pause_was = show_pause
	_pause_layer.visible = show_pause
	$HUD.visible = not session.reward_open
	if session.defeated and not _defeat_was and _defeat_leave:
		_defeat_leave.grab_focus()
	_defeat_was = session.defeated
	_defeat_layer.visible = session.defeated
	if session.paused:
		var who := "P%d" % _slot_of(session.paused_by)
		_pause_label.text = "PAUSED  ·  %s" % who
	_defeat_label.text = ""


func _refresh_towers() -> void:
	if _towers_label == null:
		return
	var me := 0
	if TdSession.peer_connected(self):
		me = multiplayer.get_unique_id()
	var owned := 0
	var cap := 3
	if session.balance:
		cap = session.balance.max_towers_per_player
	if me > 0:
		owned = session.towers_owned(me)
		cap = session.tower_cap(me)
	var full := owned >= cap
	_towers_label.text = "Towers: %d/%d" % [owned, cap]
	var alert := full or (session.build_note != "" and session.build_note_peer == me)
	_towers_label.add_theme_color_override("font_color", Color("EF765E") if alert else Color("AFCEDB"))


func _hint_text() -> String:
	if session.layout and session.layout.wave_skip:
		return "TEST MAP  ·  N next wave  ·  R rewards  ·  B boss  ·  gold and scrap topped up  ·  WASD / stick  ·  F ability  ·  Esc pauses"
	return "WASD / stick  ·  F or RB ability  ·  Esc pauses everyone"


func _refresh_boss() -> void:
	var found := false
	var ratio := 1.0
	var title := ""
	var phase := 1
	for id in session.enemies.keys():
		var data := TdCatalog.enemy(session.enemies[id]["def_id"])
		if data == null or data.ability != &"boss":
			continue
		found = true
		var hp := float(session.enemies[id].get("hp", data.max_hp))
		ratio = clampf(hp / session.enemy_hp_cap(session.enemies[id]), 0.0, 1.0)
		phase = int(session.enemies[id].get("phase", 0)) + 1
		title = "%s   ·   PHASE %d" % [data.display_name.to_upper(), phase]
		break
	_boss_name.visible = found
	_boss_track.visible = found
	_boss_fill.visible = found
	_boss_note.visible = found
	_scrap_label.visible = not found
	# Keep the banner in the bottom letterbox so it does not cover the crown.
	_banner_label.position.y = 654.0 if found else 40.0
	_hint_label.position.y = 690.0 if found else 680.0
	_core_label.size.x = 270.0 if found else 420.0
	_boss_name.position = Vector2(400, 2)
	_boss_name.size = Vector2(280, 28)
	_boss_name.clip_text = true
	# The ability ring is drawn at x=348. Keep the bar and the shell line clear of it.
	_boss_track.position = Vector2(410, 32)
	_boss_track.size = Vector2(260, 14)
	_boss_fill.position = Vector2(412, 34)
	_boss_fill.size.y = 10
	_boss_note.position = Vector2(400, 50)
	_boss_note.size = Vector2(280, 22)
	_boss_note.clip_text = true
	_role_label.position = Vector2(700, 4) if found else Vector2(420, 12)
	_role_label.size = Vector2(310, 28) if found else Vector2(560, 28)
	_role_label.clip_text = true
	_role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if not found:
		return
	_boss_name.text = title
	_boss_fill.size.x = 256.0 * ratio
	_boss_fill.color = Color("EF765E") if ratio < 0.35 else Color("8879C4")
	if session.telegraph_left > 0.05:
		_boss_note.text = "PULSE  ·  TOWERS LOCK IN %.1f" % session.telegraph_left
		_boss_note.add_theme_color_override("font_color", Color("EF765E"))
	elif session.lock_left > 0.05:
		_boss_note.text = "TOWERS LOCKED"
		_boss_note.add_theme_color_override("font_color", Color("EF765E"))
	else:
		_boss_note.text = "SHELL  ·  CANNONS AND TESLA"
		_boss_note.add_theme_color_override("font_color", Color("F4E8D1"))


func _banner_text() -> String:
	if session.defeated:
		return ""
	if session.announce_left > 0.15:
		var line := _announce_line()
		if line != "":
			return line
	if _wipe_left > 0.0:
		return "Everyone was down. Back up at 40% health. The core lost 10%."
	var standing := false
	for id in session.players.keys():
		if float(session.players[id].get("hp", 1.0)) > 0.0:
			standing = true
			break
	if not standing and session.players.size() > 0 and session.phase == TdSession.PHASE_COMBAT:
		return "Everyone is down. You get back up at the next prep."
	return ""


func _announce_line() -> String:
	match session.announce_kind:
		1:
			return "KING CLUSTER IS ON THE LANE"
		2:
			return "PHASE CHANGE  ·  MINIONS"
		5:
			return "KING CLUSTER DOWN"
		6:
			return "LANE CLEAR"
		7:
			return ""
		8:
			return "BOSS WAVE"
		_:
			return ""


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
	for id in session.towers.keys():
		var node_name := "T%d" % int(id)
		var tower := actors.get_node_or_null(node_name) as TdTowerView
		if tower == null:
			tower = TdTowerView.new()
			tower.name = node_name
			actors.add_child(tower)
			tower.setup(int(id), session)
	for child in actors.get_children():
		if child is TdTowerView and not session.towers.has((child as TdTowerView).tower_id):
			child.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if session.reward_open:
		return
	if event.is_action_pressed("td_reward"):
		session.ask_debug_reward()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("td_next_wave"):
		if not session.defeated:
			session.ask_next_wave()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("td_spawn_boss"):
		if not session.defeated:
			session.ask_spawn_boss()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("td_ability"):
		if not session.defeated and not session.paused:
			session.ask_ability()
		get_viewport().set_input_as_handled()
		return
	var backing := event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")
	if _pause_settings and _pause_settings.visible and backing:
		_set_match_settings(false)
		get_viewport().set_input_as_handled()
		return
	if session.defeated and backing:
		TdNet.leave_to_title()
		get_viewport().set_input_as_handled()
		return
	if session.paused and backing:
		session.local_set_pause(false)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		session.local_set_pause(true)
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


func _build_demo(delta: float) -> void:
	if not TdNet.build_demo or not session.spawned:
		return
	var host := TdSession.peer_connected(self) and multiplayer.is_server()
	if host and not _built_demo:
		_built_demo = true
		session.ask_build(&"machine_gun", Vector2(160, 460))
	# Freeze once two grapes are on the field so both windows shoot the same
	# paused frame. The host used to wait longer than the client, so its
	# picture had enemies the client's earlier picture had not spawned yet.
	if host and not _paused_once and session.towers.size() >= 1 and session.enemies.size() >= 2:
		_paused_once = true
		session.local_set_pause(true)
	if not session.paused or session.towers.is_empty() or session.enemies.size() < 2:
		return
	if _shot_saved:
		return
	_build_shot_t += delta
	# Client saves once the pause snapshot has arrived. Host stays up longer
	# so that save finishes before the listen socket closes.
	var hold := 1.15 if host else 0.3
	if _build_shot_t < hold:
		return
	_shot_saved = true
	if TdNet.shot_path != "":
		_save_viewport(TdNet.shot_path)
	_reported = true
	_write_report()
	_maybe_quit()


func _upgrade_demo(delta: float) -> void:
	if not TdNet.upgrade_demo or not session.spawned or _shot_saved:
		return
	var host := TdSession.peer_connected(self) and multiplayer.is_server()
	if host and session.gold < 5000:
		session.gold = 8000
	if host and session.towers.is_empty():
		session.clear_field()
		session.ask_build(&"machine_gun", Vector2(170, 510))
		return
	if session.towers.is_empty():
		return
	var tid := int(session.towers.keys()[0])
	if shop:
		shop.selected = tid
	if not host and not _upgrade_asked:
		_upgrade_asked = true
		for _i in 3:
			session.ask_upgrade(tid, 0)
		for _i in 2:
			session.ask_upgrade(tid, 1)
	var paths := TdProgress.paths_of(session.towers[tid])
	if int(paths[0]) != 3 or int(paths[1]) != 2:
		return
	_upgrade_hold += delta
	var hold := 0.85 if host else 0.4
	if _upgrade_hold < hold:
		return
	_shot_saved = true
	if TdNet.shot_path != "":
		_save_viewport(TdNet.shot_path)
	_reported = true
	_write_report()
	_maybe_quit()


func _lane_demo(delta: float) -> void:
	if not TdNet.lane_demo or not session.spawned or _shot_saved:
		return
	var host := TdSession.peer_connected(self) and multiplayer.is_server()
	if host and not _lane_arranged and session.enemies.size() >= 4:
		_lane_arranged = true
		var ids: Array = session.enemies.keys()
		ids.sort()
		# Sit the bubbles on the lane, a short walk ahead of the towers, so the guns have a target.
		var marks: Array[float] = [0.22, 0.44, 0.66, 0.88]
		for i in mini(4, ids.size()):
			session.enemies[ids[i]]["progress"] = marks[i]
		var kinds: Array[StringName] = [&"machine_gun", &"cannon", &"frost", &"tesla", &"flamethrower"]
		var pad_order: Array[int] = [0, 2, 4, 5, 7]
		var areas := session.layout.build_areas if session.layout else []
		for i in kinds.size():
			var pad := pad_order[i]
			if pad >= areas.size():
				continue
			var points: PackedVector2Array = areas[pad].points
			if points.is_empty():
				continue
			var center := Vector2.ZERO
			for point in points:
				center += point
			center /= float(points.size())
			session.ask_build(kinds[i], center)
	if not _lane_arranged:
		return
	_lane_hold += delta
	var firing := session.fx.size() >= 2 and session.towers.size() >= 5
	if _lane_hold < 0.35 or (not firing and _lane_hold < 2.4):
		return
	_shot_saved = true
	if TdNet.shot_path != "":
		_save_viewport(TdNet.shot_path)
	_reported = true
	_write_report()
	_maybe_quit()


func _draft_cap_demo(delta: float) -> void:
	if not TdNet.draft_cap or not session.spawned or not TdSession.peer_connected(self):
		return
	_dc_t += delta
	var host := multiplayer.is_server()
	var me := multiplayer.get_unique_id()
	if host and _dc_phase == 0 and _dc_t >= 0.45:
		session.gold = 8000
		session.clear_field()
		session.ask_build(&"machine_gun", Vector2(160, 500))
		session.ask_build(&"cannon", Vector2(500, 560))
		session.ask_build(&"frost", Vector2(740, 560))
		var before := session.towers.size()
		session.ask_build(&"tesla", Vector2(1040, 190))
		if session.towers.size() != before:
			print("TD_DRAFT_CAP host fourth tower was accepted")
		for id in session.players.keys():
			var guard := 0
			while guard < 8:
				var queued: Variant = session.players[id].get("draft_queue", [])
				if queued is Array and not (queued as Array).is_empty():
					break
				var level := int(session.players[id].get("plevel", 1))
				session.grant_player_xp(int(id), float(TdProgress.player_xp_to_next(level)) + 1.0)
				guard += 1
		_dc_phase = 1
	if not host and _dc_phase == 0:
		var queue: Array = []
		if session.players.has(me):
			var raw: Variant = session.players[me].get("draft_queue", [])
			if raw is Array:
				queue = raw
		if session.towers.size() >= 3 and not queue.is_empty():
			session.ask_build(&"machine_gun", Vector2(200, 450))
			session.ask_build(&"cannon", Vector2(640, 620))
			session.ask_build(&"frost", Vector2(1000, 190))
			session.ask_build(&"tesla", Vector2(800, 620))
			session.ask_draft_pick(0)
			_dc_phase = 1
	var ready := false
	if host and _dc_phase == 1:
		var other := -1
		for id in session.players.keys():
			if int(id) != me:
				other = int(id)
		if other > 0 and session.towers_owned(me) == 3 and session.towers_owned(other) == 3:
			var oq: Array = session.players[other].get("draft_queue", [])
			if oq.is_empty():
				ready = true
	elif not host and _dc_phase == 1 and session.towers_owned(me) == 3:
		var mine: Array = session.players[me].get("draft_queue", [])
		if mine.is_empty():
			ready = true
	if ready:
		_dc_hold += delta
	if _dc_t > 14.0 and not _reported:
		print("TD_DRAFT_CAP TIMEOUT phase=%d towers=%d" % [_dc_phase, session.towers.size()])
		get_tree().quit(1)
		return
	var hold := 0.7 if host else 0.15
	if ready and _dc_hold >= hold and not _reported:
		_reported = true
		_write_report()
		_maybe_quit()


## Pop one grape all the way down to strawberries. Each bubble is heard once.
func _pop_chain_demo(delta: float) -> void:
	if not TdNet.pop_chain or not session.spawned or not TdSession.peer_connected(self):
		return
	_pc_t += delta
	if not _pc_reset:
		TdAudio.reset_limits()
		_pc_reset = true
	var host := multiplayer.is_server()
	if host and _pc_phase == 0:
		if _pc_t < 0.45:
			return
		session.local_set_pause(true)
		session.clear_field()
		var born := session.spawn_enemy(&"juice_grape", 0, 0.4, -1.0)
		if born < 0:
			print("TD_POP_CHAIN spawn failed")
			get_tree().quit(1)
			return
		_pc_queue.append(born)
		_pc_phase = 1
		_pc_gap = 0.0
		return
	if not host and _pc_phase == 0:
		_pc_phase = 1
	if host and session.paused:
		# Combat is not ticking, so age the pops here and keep the snapshot small.
		TdCombat._rebuild_fx(session, delta)
	if host and _pc_phase == 1:
		_pc_gap += delta
		if _pc_gap >= 0.12 and not _pc_queue.is_empty():
			_pc_gap = 0.0
			var victim := int(_pc_queue.pop_front())
			var before := {}
			for id in session.enemies.keys():
				before[int(id)] = true
			session.kill_enemy(victim)
			for id in session.enemies.keys():
				if not before.has(int(id)):
					_pc_queue.append(int(id))
			TdCombat._rebuild_fx(session, 0.0)
		if _pc_queue.is_empty():
			_pc_phase = 2
			_pc_hold = 0.0
	if _pc_phase == 2:
		_pc_hold += delta
	var heard := TdAudio.heard_ids().size()
	if not host and _pc_phase == 1 and heard >= 31:
		_pc_phase = 2
		_pc_hold = 0.0
	if _pc_t > 16.0 and not _reported:
		print("TD_POP_CHAIN TIMEOUT heard=%d queue=%d" % [heard, _pc_queue.size()])
		get_tree().quit(1)
		return
	var hold := 1.15 if host else 0.4
	if _pc_phase == 2 and _pc_hold >= hold and not _reported:
		_reported = true
		_write_pop_report()
		_maybe_quit()


func _write_pop_report() -> void:
	if TdNet.report_path == "":
		return
	var ids: Array = TdAudio.heard_ids()
	ids.sort()
	var lines: PackedStringArray = []
	for id in ids:
		var bubble := int(id)
		lines.append("pop=%d %s %d %s" % [bubble, TdAudio.heard_def(bubble), TdAudio.heard_count(bubble), TdAudio.heard_style(bubble)])
	lines.append("pops=%d" % ids.size())
	var file := FileAccess.open(TdNet.report_path, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(lines) + "\n")
		file.close()
	print("TD_POP_CHAIN %s" % TdNet.report_path)
	for line in lines:
		print(line)


func _ui_shot(delta: float) -> void:
	if TdNet.ui_shot_dir == "" or not session.spawned or not TdSession.peer_connected(self) or not multiplayer.is_server():
		return
	if _ui_busy:
		return
	session.enemies.clear()
	session._spawn_queue.clear()
	_ui_t += delta
	var me := multiplayer.get_unique_id()
	if _ui_phase == 0:
		if _ui_t < 0.35:
			return
		session.gold = 8000
		session.clear_field()
		session.ask_build(&"machine_gun", Vector2(170, 510))
		session.ask_build(&"cannon", Vector2(520, 575))
		session.ask_build(&"frost", Vector2(760, 575))
		_ui_phase = 1
		_ui_t = 0.0
		return
	if session.towers.size() < 3:
		return
	if _ui_busy:
		return
	if _ui_phase == 1:
		var mg := _tower_named("machine_gun")
		if session.towers.has(mg):
			session.towers[mg]["paths"] = [3, 1, 0]
			session.towers[mg]["rank"] = 4
			session.towers[mg]["level"] = 5
		var cannon := _tower_named("cannon")
		if session.towers.has(cannon):
			session.towers[cannon]["level"] = 4
		var frost := _tower_named("frost")
		if session.towers.has(frost):
			session.towers[frost]["level"] = 2
			session.towers[frost]["rank"] = 1
			session.towers[frost]["paths"] = [1, 0, 0]
		if session.players.has(me):
			var lic: Array = session.players[me].get("licenses", [])
			lic.erase("flamethrower")
			session.players[me]["licenses"] = lic
			session.players[me]["draft_queue"] = [[
				{"kind": "place", "id": "unlock", "tower": "flamethrower", "title": "Unlock Flamethrower", "text": "You may place Flamethrowers for the rest of this run. Gold still buys the pad.", "amount": 1},
				{"kind": "upgrade", "id": "tier", "tower": "", "title": "Free Tier", "text": "Add one upgrade tier to a tower you own. The path cap still applies.", "amount": 1},
				{"kind": "perk", "id": "frost_slow", "tower": "frost", "title": "Deeper Frost", "text": "Your Frost towers slow 10% harder for the rest of the run.", "amount": 0.1},
			]]
			session.players[me]["plevel"] = 4
			session.players[me]["pxp"] = 40
		var draft := $HUD.get_node_or_null("Draft") as TdDraftPanel
		if draft:
			draft.present()
		if shop:
			shop.selected = -1
			shop.placing = &""
		_ui_phase = 2
		_ui_t = 0.0
		return
	if _ui_busy:
		return
	if _ui_phase == 2 and _ui_t >= 0.5:
		_ui_busy = true
		await _save_viewport(TdNet.ui_shot_dir.path_join("draft_panel.png"))
		_ui_busy = false
		_ui_phase = 3
		_ui_t = 0.0
		return
	if _ui_phase == 3:
		var draft := $HUD.get_node_or_null("Draft") as TdDraftPanel
		if draft:
			draft.hide_panel()
		if shop:
			shop.selected = _tower_named("machine_gun")
			shop.placing = &""
		if _ui_t >= 0.45:
			_ui_busy = true
			await _save_viewport(TdNet.ui_shot_dir.path_join("upgrade_panel.png"))
			_ui_busy = false
			_ui_phase = 4
			_ui_t = 0.0
		return
	if _ui_phase == 4:
		if shop:
			shop.selected = -1
			shop.placing = &""
		if _ui_t >= 0.4:
			_ui_busy = true
			await _save_viewport(TdNet.ui_shot_dir.path_join("rank_badges.png"))
			_ui_busy = false
			_ui_phase = 5
			_ui_t = 0.0
		return
	if _ui_phase == 5:
		if shop:
			shop.selected = -1
			shop.placing = &""
			shop.freeze_preview = false
		if _ui_t >= 0.45:
			_ui_busy = true
			await _save_viewport(TdNet.ui_shot_dir.path_join("tower_cap.png"))
			_ui_busy = false
			_ui_phase = 6
			_ui_t = 0.0
		return
	if _ui_phase == 6 and _ui_t >= 0.2:
		get_tree().quit(0)


func _tower_named(id: String) -> int:
	for tid in session.towers.keys():
		if String(session.towers[tid]["def_id"]) == id:
			return int(tid)
	return -1


func _run_text() -> String:
	var parts: PackedStringArray = []
	for id in session.run.team_ids:
		var data := TdCatalog.reward(StringName(id))
		if data:
			parts.append(data.display_name)
	if TdSession.peer_connected(self):
		var me := multiplayer.get_unique_id()
		if session.run.self_ids.has(me):
			var row: Variant = session.run.self_ids[me]
			if row is PackedStringArray:
				for id in row:
					var data := TdCatalog.reward(StringName(id))
					if data:
						parts.append(data.display_name)
	if parts.is_empty():
		return ""
	return "RUN   " + "   ·   ".join(parts)


var _reward_t: float = 0.0
var _reward_stage: int = 0
var _reward_team_shot: bool = false
var _reward_self_shot: bool = false


func _reward_demo(delta: float) -> void:
	if not TdNet.reward_demo or not session.spawned or not TdSession.peer_connected(self):
		return
	_reward_t += delta
	var host := multiplayer.is_server()
	if _reward_stage == 0 and _reward_t >= 0.45 and (host or session.reward_open):
		if host:
			session.open_rewards()
		if session.reward_open:
			_reward_stage = 1
	if session.reward_open and session.reward_step == TdSession.REWARD_TEAM and _reward_stage == 1 and _reward_t >= 0.85:
		session.ask_reward_choice(0 if host else 1)
		_reward_stage = 2
	if session.reward_step == TdSession.REWARD_TEAM and session.reward_votes.size() >= 2 and not _reward_team_shot and _reward_t >= 1.3:
		_reward_team_shot = true
		_save_reward_png("team")
	if host and _reward_stage == 2 and _reward_t >= 2.6:
		if session.reward_step == TdSession.REWARD_TEAM:
			session.debug_resolve_reward()
		_reward_stage = 3
	if session.reward_step == TdSession.REWARD_SELF and not _reward_self_shot and _reward_t >= 3.1:
		_reward_self_shot = true
		_save_reward_png("self")
	if session.reward_step == TdSession.REWARD_SELF and _reward_stage < 4 and _reward_t >= 3.8:
		session.ask_reward_choice(0 if host else min(2, _self_offer_size() - 1))
		_reward_stage = 4
	if host and session.reward_step == TdSession.REWARD_DONE and _reward_stage == 4 and _reward_t >= 4.6:
		session.ask_reward_continue()
		_reward_stage = 5
	if not session.reward_open and _reward_team_shot and _reward_self_shot and _reward_t >= 5.3 and not _reported:
		_reported = true
		_write_reward_report()
		if TdNet.quit_after_report:
			get_tree().quit(0)
	if _reward_t > 12.0 and not _reported:
		print("TD_REWARD_DEMO TIMEOUT step=%d open=%s votes=%d" % [session.reward_step, session.reward_open, session.reward_votes.size()])
		get_tree().quit(1)


func _self_offer_size() -> int:
	var me := multiplayer.get_unique_id()
	if session.self_offer.has(me):
		return session.self_offer[me].size()
	return 1


func _save_reward_png(which: String) -> void:
	if TdNet.reward_shot_dir == "":
		return
	var path := "%s/%s.png" % [TdNet.reward_shot_dir, which]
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
	print("TD_REWARD_SHOT %s" % path)


func _write_reward_report() -> void:
	if TdNet.report_path == "":
		return
	var lines: PackedStringArray = []
	lines.append("team=%s" % ",".join(session.run.team_ids))
	lines.append("winner=%s" % session.reward_winner)
	lines.append("core_max=%.2f" % session.core_max_hp)
	lines.append("gold=%d" % session.gold)
	lines.append("seed=%d" % session.run.seed)
	lines.append("offer_n=%d" % session.run.offer_n)
	var ids: Array = session.players.keys()
	ids.sort()
	for id in ids:
		var row := ""
		if session.run.self_ids.has(id):
			row = ",".join(session.run.self_ids[id])
		lines.append("self=%d %s" % [int(id), row])
		lines.append("speed=%.3f" % session.run.self_mul(int(id), &"move_speed"))
	var file := FileAccess.open(TdNet.report_path, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(lines) + "\n")
		file.close()
	print("TD_REWARD_REPORT %s" % TdNet.report_path)
	for line in lines:
		print(line)


func _map_shot(delta: float) -> void:
	if TdNet.gallery_dir != "" or TdNet.showcase_dir != "" or TdNet.build_demo or TdNet.upgrade_demo or TdNet.lane_demo or TdNet.juice_capture != "":
		return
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
	lines.append("core_max=%.2f" % session.core_max_hp)
	lines.append("paused=%d" % (1 if session.paused else 0))
	lines.append("paused_by=%d" % session.paused_by)
	lines.append("defeated=%d" % (1 if session.defeated else 0))
	var ids: Array = session.players.keys()
	ids.sort()
	lines.append("players=%d" % ids.size())
	for id in ids:
		var pos: Vector2 = session.players[id]["pos"]
		var skin := String(session.players[id].get("skin", "pebble"))
		lines.append("id=%d x=%.2f y=%.2f skin=%s" % [int(id), pos.x, pos.y, skin])
	lines.append("gold=%d" % session.gold)
	lines.append("map=%s" % String(session.layout.id if session.layout else ""))
	lines.append("wave=%d" % session.wave_index)
	lines.append("towers=%d" % session.towers.size())
	var tower_ids: Array = session.towers.keys()
	tower_ids.sort()
	for id in tower_ids:
		var tower: Dictionary = session.towers[id]
		var tpos: Vector2 = tower["pos"]
		var tiers := TdProgress.paths_of(tower)
		lines.append("tower=%s x=%.2f y=%.2f" % [String(tower["def_id"]), tpos.x, tpos.y])
		lines.append("tpath=%d %d,%d,%d evo=%d" % [int(id), int(tiers[0]), int(tiers[1]), int(tiers[2]), int(tower.get("evo", -1))])
		lines.append("owner=%d %d" % [int(id), int(tower.get("owner", 0))])
	for id in ids:
		var st: Dictionary = session.players[id]
		var queue: Array = st.get("draft_queue", [])
		lines.append("draft=%d gap=%d toward=%d queue=%d bonus=%d free=%d lv=%d" % [
			int(id), int(st.get("draft_gap", 0)), int(st.get("draft_toward", 0)), queue.size(),
			int(st.get("cap_bonus", 0)), int(st.get("free_tiers", 0)), int(st.get("plevel", 1)),
		])
		lines.append("owned=%d %d cap=%d" % [int(id), session.towers_owned(int(id)), session.tower_cap(int(id))])
	var foe_ids: Array = session.enemies.keys()
	foe_ids.sort()
	lines.append("foes=%d" % foe_ids.size())
	for id in foe_ids:
		var foe: Dictionary = session.enemies[id]
		lines.append("foe=%d %s %.3f" % [int(id), String(foe["def_id"]), float(foe["progress"])])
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
