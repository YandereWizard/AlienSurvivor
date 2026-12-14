extends Node
## Host + client in one process. Checks catalog, menu, movement, pause, and core HP.


var _errors: PackedStringArray = []
var _host_root: Node
var _client_root: Node
var _host_session: TdSession
var _client_session: TdSession
var _port: int = 24731


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TdNet.suppress_scene_changes = true
	_run()


func _run() -> void:
	_check_menu()
	_check_catalog()
	if not _errors.is_empty():
		_finish()
		return
	if not _boot_net():
		_finish()
		return
	if not await _wait_until(func() -> bool:
		return _host_session.spawned and _client_session.spawned and _host_session.players.size() >= 2 and _client_session.players.size() >= 2
	, 4.0, "players spawned on both peers"):
		_finish()
		return
	var host_id := _host_root.get_multiplayer().get_unique_id()
	var client_id := _client_root.get_multiplayer().get_unique_id()
	_expect(host_id != client_id, "host and client have distinct peer ids (%d / %d)" % [host_id, client_id])
	_expect(not _client_session.multiplayer.is_server(), "client session is not the host")
	var host_start := _host_session.player_pos(host_id)
	var client_start := _host_session.player_pos(client_id)
	_set_input(_host_root, Vector2.RIGHT)
	_set_input(_client_root, Vector2.DOWN)
	await _seconds(0.7)
	_set_input(_host_root, Vector2.ZERO)
	_set_input(_client_root, Vector2.ZERO)
	await _seconds(0.35)
	var host_pos := _host_session.player_pos(host_id)
	var client_on_host := _host_session.player_pos(client_id)
	_expect(host_pos.x > host_start.x + 40.0, "host pawn moved right (%.1f -> %.1f)" % [host_start.x, host_pos.x])
	_expect(client_on_host.y > client_start.y + 40.0, "client pawn moved down on the host (%.1f -> %.1f)" % [client_start.y, client_on_host.y])
	_expect(host_pos.distance_to(_client_session.player_pos(host_id)) < 3.0, "host pawn position agrees")
	_expect(client_on_host.distance_to(_client_session.player_pos(client_id)) < 3.0, "client pawn position agrees")
	_expect(_host_session.enemies.size() >= 1 and _host_session.enemies.size() == _client_session.enemies.size(), "wave enemy count agrees (%d / %d)" % [_host_session.enemies.size(), _client_session.enemies.size()])
	for eid in _host_session.enemies.keys():
		if not _client_session.enemies.has(eid):
			_expect(false, "enemy %s missing on client" % eid)
			continue
		var delta_p := absf(float(_host_session.enemies[eid]["progress"]) - float(_client_session.enemies[eid]["progress"]))
		_expect(delta_p < 0.05, "enemy %s progress agrees (delta %.3f)" % [eid, delta_p])
	_client_session.local_set_pause(true)
	if not await _wait_until(func() -> bool:
		return _host_session.paused and _client_session.paused and _host_session.paused_by == client_id
	, 2.0, "pause replicated from client"):
		_finish()
		return
	var frozen_enemy: float = _first_progress()
	var frozen := _host_session.player_pos(host_id)
	_set_input(_host_root, Vector2.RIGHT)
	await _seconds(0.45)
	_expect(_host_session.player_pos(host_id).distance_to(frozen) < 0.75, "pause froze the host pawn")
	_expect(_client_session.player_pos(host_id).distance_to(frozen) < 3.0, "client sees the frozen pawn")
	_expect(absf(_first_progress() - frozen_enemy) < 0.001, "pause froze enemy progress")
	_set_input(_host_root, Vector2.ZERO)
	_client_session.local_set_pause(false)
	if not await _wait_until(func() -> bool:
		return not _host_session.paused and not _client_session.paused
	, 2.0, "resume replicated"):
		_finish()
		return
	var before := _host_session.core_hp
	_host_session.spawn_enemy(&"farmer", 0, 0.92, 4000.0)
	var damage := TdCatalog.enemy(&"farmer").core_damage
	if not await _wait_until(func() -> bool:
		return is_equal_approx(_host_session.core_hp, before - damage) and is_equal_approx(_client_session.core_hp, _host_session.core_hp)
	, 2.0, "core damage replicated"):
		_finish()
		return
	_expect(not _host_session.defeated, "core still standing after one leak")
	_finish()


func _check_menu() -> void:
	var title := (load("res://scenes/ui/title.tscn") as PackedScene).instantiate()
	add_child(title)
	var front := title.get_node("Menu/TowerDefense") as Button
	var legacy := title.get_node("LegacyMenu") as Control
	_expect(front != null and front.visible and front.text == "TOWER DEFENSE", "front door is Tower Defense")
	_expect(title.get_node_or_null("Menu/Level1") == null, "survivor levels are not on the front menu")
	_expect(not legacy.visible and legacy.get_node("Level1") != null, "classic levels exist but are hidden")
	_expect(not title.get_node("MetaLabel").visible, "survivor meta line hidden on the front menu")
	title.open_legacy()
	_expect(legacy.visible and not title.get_node("Menu").visible, "classic submenu opens")
	_expect(legacy.get_node("Level1").visible and legacy.get_node("Upgrades").visible, "levels and upgrades live in classic")
	var picker := title.get_node_or_null("MainWeapon")
	_expect(picker != null and picker.visible, "classic weapon picker shows in the submenu")
	title.open_front()
	_expect(title.get_node("Menu").visible and not legacy.visible, "back returns to the front menu")
	_expect(picker != null and not picker.visible, "weapon picker hides again")
	title.queue_free()


func _check_catalog() -> void:
	var problems := TdCatalog.validate()
	_expect(problems.is_empty(), "catalog: %s" % ", ".join(problems))
	var layout := TdCatalog.map()
	_expect(layout.paths.size() == 3 and layout.build_areas.size() == 3, "test map has 3 paths and 3 build areas")
	for path in layout.paths:
		var end: Vector2 = path.points[path.points.size() - 1]
		_expect(end.distance_to(layout.core_position) < 2.0, "path ends on the core")


func _boot_net() -> bool:
	var packed := load("res://td/scenes/match.tscn") as PackedScene
	for candidate in range(24731, 24749):
		var host_peer := ENetMultiplayerPeer.new()
		if host_peer.create_server(candidate, 3) != OK:
			host_peer.close()
			continue
		_port = candidate
		_host_root = Node.new()
		_host_root.name = "HostRoot"
		add_child(_host_root)
		var host_api := SceneMultiplayer.new()
		host_api.multiplayer_peer = host_peer
		get_tree().set_multiplayer(host_api, _host_root.get_path())
		var client_peer := ENetMultiplayerPeer.new()
		if client_peer.create_client("127.0.0.1", _port) != OK:
			_expect(false, "client peer failed")
			return false
		_client_root = Node.new()
		_client_root.name = "ClientRoot"
		add_child(_client_root)
		var client_api := SceneMultiplayer.new()
		client_api.multiplayer_peer = client_peer
		get_tree().set_multiplayer(client_api, _client_root.get_path())
		var host_match := packed.instantiate()
		_host_root.add_child(host_match)
		var client_match := packed.instantiate()
		_client_root.add_child(client_match)
		_host_session = host_match.get_node("Session")
		_client_session = client_match.get_node("Session")
		print("TD_SYNC listening on %d" % _port)
		return true
	_expect(false, "no free port")
	return false


func _set_input(root: Node, dir: Vector2) -> void:
	var player := root.find_child("P%d" % root.get_multiplayer().get_unique_id(), true, false) as TdPlayer
	if player == null:
		_expect(false, "missing local pawn under %s" % root.name)
		return
	player.use_scripted = true
	player.scripted_input = dir


func _first_progress() -> float:
	for id in _host_session.enemies.keys():
		return float(_host_session.enemies[id]["progress"])
	return -1.0


func _wait_until(pred: Callable, seconds: float, why: String) -> bool:
	var left := seconds
	while left > 0.0:
		if pred.call():
			return true
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
	_expect(false, "timeout: %s | host spawned=%s players=%s paused=%s hp=%.1f | client spawned=%s players=%s paused=%s hp=%.1f" % [
		why,
		_host_session.spawned if _host_session else false,
		_host_session.players.keys() if _host_session else [],
		_host_session.paused if _host_session else false,
		_host_session.core_hp if _host_session else -1.0,
		_client_session.spawned if _client_session else false,
		_client_session.players.keys() if _client_session else [],
		_client_session.paused if _client_session else false,
		_client_session.core_hp if _client_session else -1.0,
	])
	return false


func _seconds(amount: float) -> void:
	var left := amount
	while left > 0.0:
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_errors.append(message)


func _finish() -> void:
	TdNet.suppress_scene_changes = true
	_drop_peer(_host_root)
	_drop_peer(_client_root)
	if _errors.is_empty():
		print("TD_SYNC PASS")
		get_tree().quit(0)
	else:
		print("TD_SYNC FAIL")
		for err in _errors:
			print(" - ", err)
		get_tree().quit(1)


func _drop_peer(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	var api := root.get_multiplayer()
	if api:
		var peer := api.multiplayer_peer
		api.multiplayer_peer = null
		if peer:
			peer.close()
	root.free()
