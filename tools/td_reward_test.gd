extends Node
## Host and client agree on the reward draw, the live vote, each personal
## pick, and the stats those rewards change.


var _errors: PackedStringArray = []
var _host_root: Node
var _client_root: Node
var _host_session: TdSession
var _client_session: TdSession
var _port: int = 24781


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TdNet.suppress_scene_changes = true
	_run()


func _run() -> void:
	_check_rules()
	if not _errors.is_empty():
		_finish()
		return
	TdNet.apply_map("one_lane")
	TdNet.reward_seed = 42
	if not _boot_net():
		_finish()
		return
	if not await _wait_until(func() -> bool:
		return _host_session.spawned and _client_session.spawned and _host_session.players.size() >= 2 and _client_session.players.size() >= 2
	, 4.0, "players spawned"):
		_finish()
		return
	_host_session.open_rewards()
	if not await _wait_until(func() -> bool:
		return _host_session.reward_open and _client_session.reward_open and _host_session.team_offer.size() == 3 and _client_session.team_offer.size() == 3
	, 2.0, "reward offer opened on both peers"):
		_finish()
		return
	_expect(_joined(_host_session.team_offer) == _joined(_client_session.team_offer), "team cards match (%s / %s)" % [_joined(_host_session.team_offer), _joined(_client_session.team_offer)])
	var rolled := TdRewards.roll(TdCatalog.rewards(), _host_session.run.seed, _host_session.run.offer_n, _host_session.players.keys())
	_expect(_joined(rolled.team) == _joined(_host_session.team_offer), "host draw matches the seeded roll")
	var host_id := int(_host_root.get_multiplayer().get_unique_id())
	var client_id := int(_client_root.get_multiplayer().get_unique_id())
	for peer in [host_id, client_id]:
		_expect(_client_session.self_offer.has(peer), "client has P%s personal cards" % peer)
		if _host_session.self_offer.has(peer) and _client_session.self_offer.has(peer):
			_expect(_joined(_host_session.self_offer[peer]) == _joined(_client_session.self_offer[peer]), "personal cards for %s match" % peer)
			_expect(_joined(rolled.personal[peer]) == _joined(_host_session.self_offer[peer]), "personal cards for %s match the seed" % peer)
	_host_session.ask_reward_choice(0)
	if not await _wait_until(func() -> bool:
		return int(_host_session.reward_votes.get(host_id, -1)) == 0 and int(_client_session.reward_votes.get(host_id, -1)) == 0 and not _host_session.reward_votes.has(client_id) and _host_session.reward_step == TdSession.REWARD_TEAM
	, 2.0, "the host's vote is live before the client answers"):
		_finish()
		return
	_client_session.ask_reward_choice(1)
	if not await _wait_until(func() -> bool:
		return int(_host_session.reward_votes.get(host_id, -1)) == 0 and int(_host_session.reward_votes.get(client_id, -1)) == 1 and int(_client_session.reward_votes.get(host_id, -1)) == 0 and int(_client_session.reward_votes.get(client_id, -1)) == 1 and _host_session.reward_step == TdSession.REWARD_TEAM and _client_session.reward_step == TdSession.REWARD_TEAM
	, 2.0, "split vote stays on screen for both peers"):
		_finish()
		return
	if not await _wait_until(func() -> bool:
		return _host_session.reward_step == TdSession.REWARD_SELF and _client_session.reward_step == TdSession.REWARD_SELF
	, 3.0, "the reveal applies the host's tie break"):
		_finish()
		return
	_expect(_host_session.reward_winner == String(_host_session.team_offer[0]), "winner is the agreed card")
	_expect(_client_session.reward_winner == _host_session.reward_winner, "client sees the same winner")
	_expect(_joined(_host_session.run.team_ids) == _host_session.reward_winner, "team reward is granted once")
	_expect(_joined(_client_session.run.team_ids) == _joined(_host_session.run.team_ids), "granted team reward matches")
	_host_session.ask_reward_choice(0)
	await _seconds(0.25)
	_expect(_host_session.reward_step == TdSession.REWARD_SELF, "one personal pick does not close the offer")
	_client_session.ask_reward_choice(mini(2, _host_session.self_offer[client_id].size() - 1))
	if not await _wait_until(func() -> bool:
		return _host_session.reward_step == TdSession.REWARD_DONE and _client_session.reward_step == TdSession.REWARD_DONE
	, 3.0, "both personal picks close the offer"):
		_finish()
		return
	_expect(_joined(_host_session.run.self_ids[host_id]) == String(_host_session.self_offer[host_id][0]), "host kept their own card")
	_expect(_joined(_host_session.run.self_ids[client_id]) == _joined(_client_session.run.self_ids[client_id]), "personal grants match")
	_expect(_joined(_host_session.run.self_ids[host_id]) != _joined(_host_session.run.self_ids[client_id]) or _host_session.self_offer[host_id][0] == _host_session.self_offer[client_id][mini(2, _host_session.self_offer[client_id].size() - 1)], "each player can take a different card")
	var gold_bonus := int(round(_host_session.run.team_add(&"next_gold")))
	var core_mul := _host_session.run.team_mul(&"core_hp")
	_host_session.ask_reward_continue()
	if not await _wait_until(func() -> bool:
		return not _host_session.reward_open and not _client_session.reward_open and _client_session.gold == _host_session.gold and is_equal_approx(_client_session.core_max_hp, _host_session.core_max_hp)
	, 2.0, "continue restarts on both peers"):
		_finish()
		return
	_expect(_host_session.gold == _host_session.layout.start_gold + gold_bonus, "next map gold includes the supply bonus (%d)" % _host_session.gold)
	var squad := TdCatalog.balance().core_mul(maxi(_host_session.players.size(), 1))
	_expect(is_equal_approx(_host_session.core_max_hp, TdCatalog.balance().core_max_hp * squad * core_mul), "core max follows the team reward")
	_expect(_host_session.wave_index == 0 and _host_session.towers.is_empty(), "the map restarts from wave 1 with towers packed")
	await _check_timeout(host_id, client_id)
	await _check_effects(host_id)
	_finish()


func _check_rules() -> void:
	var problems := TdCatalog.validate()
	_expect(problems.is_empty(), "catalog: %s" % ", ".join(problems))
	var book := TdCatalog.rewards()
	_expect(book != null and book.team.size() >= 5 and book.personal.size() >= 5, "reward book has both pools")
	var peers: Array = [4, 9]
	var a := TdRewards.roll(book, 42, 1, peers)
	var b := TdRewards.roll(book, 42, 1, [9, 4])
	_expect(_joined(a.team) == _joined(b.team) and _joined(a.personal[4]) == _joined(b.personal[4]), "the same seed and peers always draw the same cards")
	_expect(TdRewards.tally({1: 0, 2: 1}, 3, 1) == 0, "a tie breaks toward the host's vote")
	_expect(TdRewards.tally({1: 1, 2: 0}, 3, 1) == 1, "the host's card wins when the counts are even")
	_expect(TdRewards.tally({1: 2, 2: 2}, 3, 1) == 2, "a unanimous vote wins")
	_expect(TdRewards.tally({}, 3, 1) == 0, "no votes fall through to the left card")
	_expect(TdRewards.tally({2: 1}, 3, 1) == 1, "a single voter wins when the host abstains")


func _check_timeout(host_id: int, client_id: int) -> void:
	_host_session.open_rewards()
	_host_session.reward_left = 0.08
	if not await _wait_until(func() -> bool:
		return _host_session.reward_step == TdSession.REWARD_SELF and _client_session.reward_step == TdSession.REWARD_SELF
	, 2.0, "team vote times out"):
		return
	_expect(_host_session.reward_winner == String(_host_session.team_offer[0]), "timeout awards the left team card")
	_expect(_client_session.reward_winner == _host_session.reward_winner, "client sees the timeout winner")
	_host_session.reward_left = 0.08
	if not await _wait_until(func() -> bool:
		return _host_session.reward_step == TdSession.REWARD_DONE and _client_session.reward_step == TdSession.REWARD_DONE
	, 2.0, "personal pick times out"):
		return
	_expect(_joined(_host_session.run.self_ids[host_id]).contains(String(_host_session.self_offer[host_id][0])), "timeout gives the host the left personal card")
	_expect(_joined(_client_session.run.self_ids[client_id]) == _joined(_host_session.run.self_ids[client_id]), "timeout personal grants match")
	_host_session.ask_reward_continue()
	if not await _wait_until(func() -> bool:
		return not _host_session.reward_open and not _client_session.reward_open
	, 2.0, "timeout flow continues"):
		return


func _check_effects(peer: int) -> void:
	_host_session.clear_field()
	_host_session.run.self_ids[peer] = PackedStringArray(["swift_boots"])
	_host_session.apply_run_stats(true)
	_host_session._bump_reward()
	var player := _host_root.find_child("P%d" % peer, true, false) as TdPlayer
	_expect(player != null, "host pawn exists for the speed check")
	if player == null:
		return
	_host_session.players[peer]["pos"] = Vector2(640, 300)
	player.use_scripted = true
	player.scripted_input = Vector2.RIGHT
	await _seconds(0.4)
	player.scripted_input = Vector2.ZERO
	await _seconds(0.15)
	var moved: float = _host_session.player_pos(peer).x - 640.0
	var expect := 168.0 * 1.15 * 0.4
	_expect(moved > expect * 0.75 and moved < expect * 1.25, "swift boots move speed (dx %.1f, expected ~%.1f)" % [moved, expect])
	_expect(_host_session.player_pos(peer).distance_to(_client_session.player_pos(peer)) < 4.0, "client sees the sped-up pawn")
	_host_session.run.team_ids = PackedStringArray(["wide_lenses", "quick_calcs", "field_notes"])
	_host_session.apply_run_stats(true)
	_host_session._bump_reward()
	if not await _wait_until(func() -> bool:
		return is_equal_approx(_client_session.run.team_mul(&"attack_speed"), 1.15) and is_equal_approx(_client_session.core_max_hp, _host_session.core_max_hp)
	, 2.0, "client received the tower rewards"):
		return
	_host_session.clear_field()
	for id in _host_session.players.keys():
		_host_session.players[id]["shot_cd"] = 999.0
		_host_session.players[id]["ability_t"] = 0.0
	var tid := 77
	_host_session.towers[tid] = {
		"pos": Vector2(640, 360),
		"def_id": &"machine_gun",
		"priority": 0,
		"rank": 0,
		"paths": [0, 0, 0],
		"level": 1,
		"xp": 0.0,
		"xp_earned": 0.0,
		"evo": -1,
		"focus": 0,
		"invested": 100,
		"radius": 20.0,
		"cd": 0.0,
		"shots": 0,
		"special": 10.0,
	}
	var eid := _host_session.spawn_enemy(&"juice_lemon", 0, 0.2, 0.0)
	_expect(eid >= 0 and _host_session.enemies.has(eid), "pinned lemon spawned")
	if eid < 0:
		return
	_host_session.enemies[eid]["hp"] = 500.0
	_host_session.enemies[eid]["speed"] = 0.0
	_host_session.enemies[eid]["pin"] = Vector2(920, 360)
	_host_session.towers[tid]["cd"] = 0.0
	_host_session.towers[tid]["shots"] = 0
	_host_session.run.team_ids = PackedStringArray(["field_notes"])
	await _physics_frame()
	await _physics_frame()
	_expect(int(_host_session.towers[tid]["shots"]) == 0, "base range does not reach an enemy 280px away")
	_host_session.run.team_ids = PackedStringArray(["wide_lenses", "quick_calcs", "field_notes"])
	_host_session.towers[tid]["cd"] = 0.0
	_host_session.towers[tid]["shots"] = 0
	await _physics_frame()
	var shots := int(_host_session.towers[tid]["shots"])
	var cd := float(_host_session.towers[tid]["cd"])
	_expect(shots == 1, "wide lenses let the tower shoot (shots %d)" % shots)
	_expect(cd > 0.15 and cd < 0.19, "quick calcs shortens the machine-gun cooldown (%.3f)" % cd)
	var earned_before := float(_host_session.towers[tid]["xp_earned"])
	_host_session.grant_tower_xp(tid, 10.0)
	_expect(is_equal_approx(float(_host_session.towers[tid]["xp_earned"]), earned_before + 12.5), "field notes add 25% tower XP")
	_host_session.run.self_ids[peer] = PackedStringArray(["hot_barrel"])
	_host_session.enemies[eid]["hp"] = 100.0
	TdCombat.hurt(_host_session, eid, 10.0, peer, 0, {})
	_expect(is_equal_approx(float(_host_session.enemies[eid]["hp"]), 88.0), "hot barrel adds 20% weapon damage")
	_host_session.run.self_ids[peer] = PackedStringArray(["charged_coils"])
	_host_session.enemies[eid]["hp"] = 100.0
	TdCombat.hurt(_host_session, eid, 10.0, peer, 0, {})
	_expect(is_equal_approx(float(_host_session.enemies[eid]["hp"]), 87.5), "charged coils add 25% zapper lightning")
	_host_session.players[peer]["weapon"] = &"disintegrator"
	_host_session.enemies[eid]["hp"] = 100.0
	TdCombat.hurt(_host_session, eid, 10.0, peer, 0, {})
	_expect(is_equal_approx(float(_host_session.enemies[eid]["hp"]), 87.5), "lightning still adds damage on a non-zapper")
	_host_session.players[peer]["weapon"] = &"zapper"
	_host_session.run.self_ids[peer] = PackedStringArray(["coolant_loop"])
	_host_session.players[peer]["ability_cd"] = 0.0
	_host_session.players[peer]["ability_t"] = 0.0
	_expect(TdFight.try_cast(_host_session, peer), "ability casts")
	var ability := float(_host_session.players[peer]["ability_cd"])
	_expect(ability > 23.0 and ability < 25.0, "coolant loop cuts the cooldown to 24s (%.2f)" % ability)
	_host_session.run.self_ids[peer] = PackedStringArray(["thick_suit"])
	_host_session.apply_run_stats(true)
	_expect(is_equal_approx(TdRewards.player_max_hp(_host_session.players[peer]), 7.0), "thick suit adds 2 max health")
	_expect(float(_host_session.players[peer]["hp"]) > 5.0, "the extra health is healed in")


func _joined(ids: PackedStringArray) -> String:
	return ",".join(ids)


func _boot_net() -> bool:
	var packed := load("res://td/scenes/match.tscn") as PackedScene
	for candidate in range(24781, 24799):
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
		print("TD_REWARD listening on %d" % _port)
		return true
	_expect(false, "no free port")
	return false


func _physics_frame() -> void:
	await get_tree().physics_frame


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
		print("TD_REWARD FAIL ", message)


func _finish() -> void:
	TdNet.suppress_scene_changes = true
	_drop_peer(_host_root)
	_drop_peer(_client_root)
	if _errors.is_empty():
		print("TD_REWARD PASS")
		get_tree().quit(0)
	else:
		print("TD_REWARD FAIL")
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
