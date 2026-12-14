extends Node
## Host picks One-Lane Test. The client loads that same map, and enemies
## walk the single lane until they reach the core.


var _errors: PackedStringArray = []
var _host_root: Node
var _client_root: Node
var _host_session: TdSession
var _client_session: TdSession
var _port: int = 24761


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TdNet.suppress_scene_changes = true
	_run()


func _run() -> void:
	_check_catalog()
	if not _errors.is_empty():
		_finish()
		return
	TdNet.apply_map("one_lane")
	_expect(TdCatalog.map().id == &"one_lane", "travel payload selects One-Lane before the match loads")
	if not _boot_net():
		_finish()
		return
	if not await _wait_until(func() -> bool:
		return _host_session.spawned and _client_session.spawned and _host_session.players.size() >= 2 and _client_session.players.size() >= 2
	, 4.0, "players spawned"):
		_finish()
		return
	_expect(_host_session.layout.id == &"one_lane" and _client_session.layout.id == &"one_lane", "both peers loaded One-Lane")
	_expect(_host_session.layout.paths.size() == 1 and _client_session.layout.paths.size() == 1, "one lane on both peers")
	_expect(_host_session.layout.core_position.distance_to(Vector2(1216, 360)) < 1.0, "core sits at the end of the lane")
	_expect(_lane_count(_host_root) == 1 and _lane_count(_client_root) == 1, "battlefield built a single Path2D")
	_expect(_host_session.gold == _host_session.layout.start_gold and _host_session.gold >= 2000, "test map starts with plenty of gold")
	var host_id := int(_host_root.get_multiplayer().get_unique_id())
	var client_id := int(_client_root.get_multiplayer().get_unique_id())
	_expect(int(_host_session.players[host_id]["scrap"]) == _host_session.layout.start_scrap, "host scrap is the test purse")
	_expect(int(_host_session.players[client_id]["scrap"]) == _host_session.layout.start_scrap, "client scrap is the test purse")
	_expect(_host_session.player_pos(host_id).distance_to(_host_session.player_pos(client_id)) > 40.0, "players spawn apart")
	if not await _wait_until(func() -> bool:
		return _host_session.enemies.size() >= 1 and _client_session.enemies.size() >= 1
	, 3.0, "a bubble spawned"):
		_finish()
		return
	var eid := _first_enemy()
	var start := float(_host_session.enemies[eid]["progress"])
	_expect(int(_host_session.enemies[eid]["path"]) == 0, "bubble is on the only lane")
	await _seconds(0.8)
	if not _host_session.enemies.has(eid):
		_expect(false, "bubble died before it could walk")
		_finish()
		return
	var later := float(_host_session.enemies[eid]["progress"])
	_expect(later > start + 0.01, "bubble moves along the lane (%.3f -> %.3f)" % [start, later])
	var host_at := _host_session.enemy_world_pos(eid)
	var client_at := _client_session.enemy_world_pos(eid)
	_expect(host_at.distance_to(client_at) < 4.0, "client draws the bubble where the host does")
	var curve := _host_session.lane_curves()[0]
	var on_lane := curve.sample_baked(later * curve.get_baked_length())
	_expect(host_at.distance_to(on_lane) < 3.0, "bubble sits on the lane curve")
	for id in _host_session.enemies.keys():
		_expect(int(_host_session.enemies[id]["path"]) == 0, "every enemy uses the single lane")
	var before := _host_session.core_hp
	_host_session.spawn_enemy(&"juice_grape", 0, 0.96, 5000.0)
	if not await _wait_until(func() -> bool:
		return _host_session.core_hp < before - 1.0 and _client_session.core_hp < before - 1.0
	, 2.0, "a bubble that finishes the lane damages the core"):
		_finish()
		return
	var gold_before := _host_session.gold
	_host_session.ask_next_wave()
	_expect(_host_session.wave_index == 1, "N advances to the next wave")
	if not await _wait_until(func() -> bool:
		return _client_session.wave_index == 1 and _host_session.enemies.size() >= 1 and _client_session.enemies.size() >= 1
	, 2.5, "client sees the skipped wave"):
		_finish()
		return
	for id in _host_session.enemies.keys():
		_expect(int(_host_session.enemies[id]["path"]) == 0, "the next wave still uses the one lane")
	_expect(_host_session.gold == gold_before, "skipping a wave does not reset gold")
	var boss_gold := _host_session.gold
	_host_session.ask_spawn_boss()
	if not await _wait_until(func() -> bool:
		return _count_def(_host_session, &"king_cluster") == 1 and _count_def(_client_session, &"king_cluster") == 1
	, 1.6, "B spawns the boss on both peers"):
		_finish()
		return
	for id in _host_session.enemies.keys():
		_expect(int(_host_session.enemies[id]["path"]) == 0, "debug boss stays on the one lane")
	_expect(_host_session.gold == boss_gold, "debug boss does not change gold")
	var boss_id := _boss_id(_host_session)
	var boss_hp := float(_host_session.enemies[boss_id]["hp"])
	TdCombat.hurt(_host_session, boss_id, 120.0, 0, 0, {"role": "splash"})
	if not await _wait_until(func() -> bool:
		return _client_session.enemies.has(boss_id) and float(_client_session.enemies[boss_id]["hp"]) < boss_hp - 40.0 and absf(float(_client_session.enemies[boss_id]["hp"]) - float(_host_session.enemies[boss_id]["hp"])) < 2.0
	, 1.5, "boss hp stays in sync"):
		_finish()
		return
	_finish()


func _check_catalog() -> void:
	TdNet.apply_map("farm_test")
	var problems := TdCatalog.validate()
	_expect(problems.is_empty(), "catalog: %s" % ", ".join(problems))
	var farm := TdCatalog.map_by_id(&"farm_test")
	var lane := TdCatalog.map_by_id(&"one_lane")
	_expect(farm != null and farm.paths.size() == 3 and farm.build_areas.size() == 3, "farm map is unchanged")
	_expect(not farm.wave_skip and farm.start_gold < 0, "farm keeps the normal purse and no wave skip")
	_expect(TdCatalog.wave_for(farm).id == &"farm_march", "farm still uses its own march")
	_expect(lane != null and lane.paths.size() == 1 and lane.wave_skip and lane.pads_must_reach, "one-lane is a test map")
	_expect(TdCatalog.wave_for(lane).id == &"one_lane_march", "one-lane has its own wave file")
	_expect(TdCatalog.maps().size() >= 2, "map list is data-driven")
	var pads := TdRules.pad_range_errors(lane)
	_expect(pads.is_empty(), "pads reach the lane: %s" % ", ".join(pads))
	TdNet.apply_map("missing-map")
	_expect(TdNet.map_id == &"farm_test", "unknown map ids fall back to the farm")


func _lane_count(root: Node) -> int:
	var field := root.find_child("Battlefield", true, false)
	if field == null:
		return -1
	var n := 0
	for child in field.get_children():
		if str(child.name).begins_with("Lane"):
			n += 1
	return n


func _count_def(session: TdSession, id: StringName) -> int:
	var n := 0
	for eid in session.enemies.keys():
		if session.enemies[eid]["def_id"] == id:
			n += 1
	return n


func _boss_id(session: TdSession) -> int:
	for eid in session.enemies.keys():
		if session.enemies[eid]["def_id"] == &"king_cluster":
			return int(eid)
	return -1


func _first_enemy() -> int:
	var ids: Array = _host_session.enemies.keys()
	ids.sort()
	return int(ids[0])


func _boot_net() -> bool:
	var packed := load("res://td/scenes/match.tscn") as PackedScene
	for candidate in range(24761, 24780):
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
		print("TD_MAP listening on %d" % _port)
		return true
	_expect(false, "no free port")
	return false


func _wait_until(pred: Callable, seconds: float, why: String) -> bool:
	var left := seconds
	while left > 0.0:
		if pred.call():
			return true
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
	_expect(false, "timeout: %s" % why)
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
	TdNet.apply_map("farm_test")
	_drop_peer(_host_root)
	_drop_peer(_client_root)
	if _errors.is_empty():
		print("TD_MAP PASS")
		get_tree().quit(0)
	else:
		print("TD_MAP FAIL")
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
