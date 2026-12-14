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
	TdNet.apply_map("farm_test")
	_check_menu()
	_check_catalog()
	_check_rules()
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
	if not await _check_combat():
		_finish()
		return
	_finish()


func _check_combat() -> bool:
	_host_session.clear_field()
	var grape := TdCatalog.enemy(&"juice_grape")
	var before_gold := _host_session.gold
	var gid := _host_session.spawn_enemy(&"juice_grape", 0, 0.4, 0.0)
	var parent_progress := float(_host_session.enemies[gid]["progress"])
	_host_session.kill_enemy(gid)
	var spreads: Array[float] = []
	var lemons := 0
	for id in _host_session.enemies.keys():
		var st: Dictionary = _host_session.enemies[id]
		if st["def_id"] != &"juice_lemon":
			continue
		lemons += 1
		_expect(absf(float(st["progress"]) - parent_progress) < 0.021, "split child keeps path progress")
		spreads.append(float(st["spread"]))
	_expect(lemons == grape.child_count, "grape splits into its child count (%d)" % lemons)
	_expect(spreads.size() == 2 and spreads[0] * spreads[1] < 0.0, "children spread to opposite sides")
	var grape_bounty := int(round(float(grape.gold) * TdCatalog.balance().gold_mul(maxi(_host_session.players.size(), 1))))
	_expect(_host_session.gold == before_gold + grape_bounty, "kill gold is shared")
	if not await _wait_until(func() -> bool:
		return _count_def(_client_session, &"juice_lemon") == grape.child_count and _client_session.gold == _host_session.gold
	, 2.0, "split and gold replicated"):
		return false
	var shot_id := _host_session.spawn_enemy(&"juice_lemon", 2, 0.55, 0.0)
	_host_session.enemies[shot_id]["hp"] = 500.0
	var host_id := _host_root.get_multiplayer().get_unique_id()
	var near: Vector2 = _host_session.enemy_world_pos(shot_id)
	_host_session.players[host_id]["pos"] = near + Vector2(36, 0)
	_host_session.players[host_id]["shot_cd"] = 0.0
	if not await _wait_until(func() -> bool:
		return float(_host_session.enemies[shot_id]["hp"]) < 500.0 and _client_session.enemies.has(shot_id) and float(_client_session.enemies[shot_id]["hp"]) < 500.0
	, 1.5, "player zapper damage replicated"):
		return false
	var valid := TdRules.placement_error(_host_session.layout, _host_session.lane_curves(), _host_session.towers, Vector2(160, 460), 20.0)
	var blocked := TdRules.placement_error(_host_session.layout, _host_session.lane_curves(), _host_session.towers, Vector2(190, 100), 20.0)
	_expect(valid == "", "machine gun pad is a legal build (%s)" % valid)
	_expect(blocked != "", "barn is not a legal build")
	var gold_now := _host_session.gold
	var mg_cost := TdCatalog.tower(&"machine_gun").cost
	_client_session.ask_build(&"machine_gun", Vector2(160, 460))
	if not await _wait_until(func() -> bool:
		return _host_session.towers.size() == 1 and _client_session.towers.size() == 1 and _host_session.gold == gold_now - mg_cost and _client_session.gold == _host_session.gold
	, 2.0, "client build replicated"):
		return false
	var tid := int(_host_session.towers.keys()[0])
	var spent := _host_session.gold
	_client_session.ask_build(&"machine_gun", Vector2(190, 100))
	await _seconds(0.35)
	_expect(_host_session.towers.size() == 1 and _host_session.gold == spent, "invalid build spends nothing")
	_host_session.ask_upgrade(tid)
	var up_cost := TdRules.upgrade_cost(TdCatalog.tower(&"machine_gun"), 0)
	if not await _wait_until(func() -> bool:
		return int(_host_session.towers[tid]["rank"]) == 1 and int(_client_session.towers[tid]["rank"]) == 1 and _host_session.gold == spent - up_cost
	, 2.0, "upgrade rank replicated"):
		return false
	var refund := TdRules.sell_refund(int(_host_session.towers[tid]["invested"]))
	var before_sell := _host_session.gold
	_client_session.ask_sell(tid)
	if not await _wait_until(func() -> bool:
		return _host_session.towers.is_empty() and _client_session.towers.is_empty() and _host_session.gold == before_sell + refund
	, 2.0, "sell refund replicated"):
		return false
	_host_session.ask_priority(0, TdRules.PRIORITY_LAST)
	_host_session.clear_field()
	_host_session.ask_build(&"machine_gun", Vector2(160, 460))
	tid = int(_host_session.towers.keys()[0])
	_host_session.towers[tid]["priority"] = TdRules.PRIORITY_FIRST
	for id in _host_session.players.keys():
		_host_session.players[id]["shot_cd"] = 50.0
	var clear_id := _host_session.spawn_enemy(&"juice_lemon", 0, 0.25, 0.0)
	var block_id := _host_session.spawn_enemy(&"juice_lemon", 0, 0.42, 0.0)
	_host_session.enemies[clear_id]["hp"] = 400.0
	_host_session.enemies[block_id]["hp"] = 400.0
	var origin: Vector2 = _host_session.towers[tid]["pos"]
	var clear_pos := _host_session.enemy_world_pos(clear_id)
	var block_pos := _host_session.enemy_world_pos(block_id)
	_expect(TdRules.los_clear(_host_session.layout, origin, clear_pos), "near lane enemy is visible")
	_expect(not TdRules.los_clear(_host_session.layout, origin, block_pos), "hay blocks the far lane enemy")
	_host_session.towers[tid]["cd"] = 0.0
	if not await _wait_until(func() -> bool:
		return float(_host_session.enemies[clear_id]["hp"]) < 400.0 and is_equal_approx(float(_host_session.enemies[block_id]["hp"]), 400.0) and _client_session.enemies.has(clear_id) and float(_client_session.enemies[clear_id]["hp"]) < 400.0
	, 1.5, "tower respects line of sight"):
		return false
	if not await _check_progress():
		return false
	if not await _check_wallets():
		return false
	if not await _check_elites():
		return false
	_host_session.clear_field()
	_host_session.defeated = false
	_host_session.core_hp = float(TdCatalog.enemy(&"farmer").core_damage)
	for id in _host_session.players.keys():
		var who := TdCatalog.character(_host_session.players[id]["char_id"])
		_host_session.players[id]["hp"] = who.max_hp if who else 5.0
	_host_session.spawn_enemy(&"farmer", 0, 0.92, 4000.0)
	if not await _wait_until(func() -> bool:
		return _host_session.defeated and _client_session.defeated and _host_session.core_hp <= 0.0 and is_equal_approx(_client_session.core_hp, _host_session.core_hp)
	, 2.0, "core zero is a shared defeat"):
		return false
	return true


func _check_rules() -> void:
	_expect(TdProgress.can_buy([0, 0, 0], 0) == "", "a fresh tower can open a path")
	_expect(TdProgress.can_buy([2, 2, 0], 2) == "locked", "the third path stays locked")
	_expect(TdProgress.layout_legal([3, 2, 0]) and TdProgress.layout_legal([2, 3, 0]) and TdProgress.layout_legal([2, 2, 0]), "3-2 and 2-2 fit the cap")
	_expect(not TdProgress.layout_legal([3, 3, 0]) and not TdProgress.layout_legal([2, 2, 1]) and not TdProgress.layout_legal([1, 1, 1]), "3-3 and a third path are illegal")
	_expect(TdProgress.can_buy([3, 2, 0], 0) == "max" and TdProgress.can_buy([3, 2, 0], 1) == "locked", "the first T3 fixes the other path at T2")
	_expect(TdProgress.can_buy([2, 2, 0], 0) == "", "either open path can still reach T3")
	_expect(not TdProgress.evo_ready("machine_gun", [3, 0, 0], 7, 0) and TdProgress.evo_ready("machine_gun", [3, 0, 0], 8, 0), "Hailstorm needs Rate of Fire T3 and level 8")
	_expect(TdProgress.evo_ready("machine_gun", [0, 2, 2], 1, 1) and not TdProgress.evo_ready("machine_gun", [3, 2, 0], 8, 1), "Skewer needs Armor Piercing T2 and Recon T2")
	_expect(TdProgress.evo_ready("cannon", [2, 0, 2], 1, 1) and TdProgress.evo_ready("frost", [0, 2, 2], 1, 1), "cross evolutions unlock at T2+T2")
	_expect(TdProgress.evo_ready("tesla", [3, 0, 0], 8, 0) and TdProgress.evo_ready("flamethrower", [0, 3, 0], 8, 0), "Tesla and flame finales follow their T3 path")
	_expect(TdProgress.scrap_cost(0) == 30 and TdProgress.scrap_cost(1) == 70 and TdProgress.scrap_cost(2) == 140, "weapon tiers cost 30, 70, 140 Scrap")
	_expect(TdProgress.evo_gold_cost(TdProgress.evo_spec("cannon", 0)) == 1500, "finale evolution costs 1500 gold")
	_expect(TdProgress.evo_gold_cost(TdProgress.evo_spec("machine_gun", 1)) == 600, "machine gun cross evolution costs 600 gold")
	_expect(TdProgress.evo_gold_cost(TdProgress.evo_spec("flamethrower", 1)) == 900, "flamethrower cross evolution costs 900 gold")
	_expect(TdProgress.ability("zapper")["cd"] == 30.0 and TdProgress.ability("disintegrator")["cd"] == 45.0 and TdProgress.ability("probe")["cd"] == 60.0, "ability cooldowns are 30, 45, and 60")
	var twin := TdProgress.mods_for("tower", "machine_gun", [2, 0, 0])
	_expect(int(twin.get("volley", 1)) == 2 and float(twin.get("rate", 1.0)) > 1.2, "twin feed fires two shots and hot barrels speed the gun up")
	var rail := TdProgress.mods_for("tower", "machine_gun", [0, 3, 0])
	_expect(int(rail.get("pierce", 0)) == 5 and TdProgress.flag(rail, "rail"), "rail coil pierces")
	var swarm := TdProgress.mods_for("weapon", "probe", [3, 0, 0])
	_expect(int(swarm.get("drones", 1)) == 5 and TdProgress.flag(swarm, "ram"), "hive cloud is five ramming drones")


func _check_progress() -> bool:
	_host_session.gold = 8000
	_host_session.clear_field()
	for id in _host_session.towers.keys():
		_host_session.ask_sell(int(id))
	_host_session.ask_build(&"machine_gun", Vector2(170, 510))
	if not await _wait_until(func() -> bool:
		return _host_session.towers.size() == 1 and _client_session.towers.size() == 1
	, 2.0, "progress tower replicated"):
		return false
	var tid := int(_host_session.towers.keys()[0])
	for _i in 3:
		_client_session.ask_upgrade(tid, 0)
	for _i in 2:
		_client_session.ask_upgrade(tid, 1)
	if not await _wait_until(func() -> bool:
		if not _host_session.towers.has(tid) or not _client_session.towers.has(tid):
			return false
		var host_paths: Array = _host_session.towers[tid]["paths"]
		var client_paths: Array = _client_session.towers[tid]["paths"]
		return int(host_paths[0]) == 3 and int(host_paths[1]) == 2 and int(client_paths[0]) == 3 and int(client_paths[1]) == 2
	, 2.0, "path tiers replicated to 3 and 2"):
		return false
	var locked_gold := _host_session.gold
	_client_session.ask_upgrade(tid, 2)
	_client_session.ask_upgrade(tid, 1)
	await _seconds(0.4)
	var after: Array = _host_session.towers[tid]["paths"]
	var seen: Array = _client_session.towers[tid]["paths"]
	_expect(int(after[2]) == 0 and int(after[1]) == 2 and _host_session.gold == locked_gold, "locked path and capped path spend nothing")
	_expect(int(seen[2]) == 0 and int(seen[1]) == 2, "client sees the locked cap")
	_host_session.towers[tid]["level"] = 8
	_client_session.ask_evolve(tid, 0)
	if not await _wait_until(func() -> bool:
		if not _host_session.towers.has(tid) or not _client_session.towers.has(tid):
			return false
		return int(_host_session.towers[tid].get("evo", -1)) == 0 and int(_client_session.towers[tid].get("evo", -1)) == 0 and _host_session.gold == locked_gold - 1500
	, 2.0, "finale evolution replicated"):
		return false
	_host_session.ask_build(&"cannon", Vector2(502, 575))
	if not await _wait_until(func() -> bool:
		return _host_session.towers.size() == 2
	, 2.0, "cannon built"):
		return false
	var cannon := -1
	for id in _host_session.towers.keys():
		if String(_host_session.towers[id]["def_id"]) == "cannon":
			cannon = int(id)
	for _i in 2:
		_client_session.ask_upgrade(cannon, 0)
		_client_session.ask_upgrade(cannon, 2)
	if not await _wait_until(func() -> bool:
		if not _host_session.towers.has(cannon):
			return false
		var paths: Array = _host_session.towers[cannon]["paths"]
		return int(paths[0]) == 2 and int(paths[2]) == 2
	, 2.0, "cannon cross paths"):
		return false
	_client_session.ask_evolve(cannon, 1)
	if not await _wait_until(func() -> bool:
		if not _host_session.towers.has(cannon) or not _client_session.towers.has(cannon):
			return false
		return int(_host_session.towers[cannon].get("evo", -1)) == 1 and int(_client_session.towers[cannon].get("evo", -1)) == 1
	, 2.0, "cross evolution replicated"):
		return false
	var buyer := _client_root.get_multiplayer().get_unique_id()
	_host_session.players[buyer]["scrap"] = 100
	if not await _wait_until(func() -> bool:
		return int(_client_session.players[buyer]["scrap"]) == 100
	, 2.0, "scrap wallet visible to the buyer"):
		return false
	_client_session.ask_weapon_upgrade(0)
	if not await _wait_until(func() -> bool:
		var host_paths: Array = TdProgress.paths_of(_host_session.players[buyer])
		var client_paths: Array = TdProgress.paths_of(_client_session.players[buyer])
		return int(_host_session.players[buyer]["scrap"]) == 70 and int(_client_session.players[buyer]["scrap"]) == 70 and int(host_paths[0]) == 1 and int(client_paths[0]) == 1
	, 2.0, "scrap spend and weapon tier replicated"):
		return false
	var broke: int = int(_host_session.players[buyer]["scrap"])
	_host_session.players[buyer]["scrap"] = 10
	await _seconds(0.25)
	_client_session.ask_weapon_upgrade(0)
	await _seconds(0.4)
	_expect(int(_host_session.players[buyer]["scrap"]) == 10, "a tier the player cannot afford spends nothing")
	_host_session.players[buyer]["scrap"] = broke
	_client_session.ask_ability()
	if not await _wait_until(func() -> bool:
		var host_cd := float(_host_session.players[buyer].get("ability_cd", 0.0))
		var client_cd := float(_client_session.players[buyer].get("ability_cd", 0.0))
		return host_cd > 25.0 and client_cd > 25.0 and absf(host_cd - client_cd) < 1.5 and float(_host_session.players[buyer].get("ability_t", 0.0)) > 0.0
	, 2.0, "ability cooldown synced"):
		return false
	_client_session.ask_ability()
	await _seconds(0.3)
	var cd_after := float(_host_session.players[buyer].get("ability_cd", 0.0))
	_expect(cd_after > 20.0, "a second press does not reset the cooldown")
	_host_session.ask_build(&"frost", Vector2(700, 575))
	if not await _wait_until(func() -> bool:
		return _tower_named(_host_session, "frost") >= 0
	, 2.0, "frost tower placed"):
		return false
	var frost := _tower_named(_host_session, "frost")
	var chilled := _host_session.spawn_enemy(&"juice_lemon", 2, 0.7, 0.0)
	var xp_before := float(_host_session.towers[frost].get("xp_earned", 0.0))
	TdFight.slow(_host_session, chilled, 0.4, 1.2, frost, true, false)
	_expect(float(_host_session.towers[frost].get("xp_earned", 0.0)) > xp_before, "frost gains XP for slowing")
	_expect(float(_host_session.enemies[chilled].get("slow_until", 0.0)) > _host_session.match_time, "the slow is on the enemy")
	var grape := _host_session.spawn_enemy(&"juice_grape", 2, 0.5, 0.0)
	_host_session.enemies[grape]["hp"] = 4.0
	TdCombat.hurt(_host_session, grape, 20.0, buyer, 0, {"no_split": true})
	var kids := 0
	for id in _host_session.enemies.keys():
		if String(_host_session.enemies[id]["def_id"]) == "juice_lemon" and int(id) != chilled:
			kids += 1
	_expect(not _host_session.enemies.has(grape) and kids == 0, "a no-split hit erases a bubble without children")
	return true


func _tower_named(session: TdSession, id: String) -> int:
	for tid in session.towers.keys():
		if String(session.towers[tid]["def_id"]) == id:
			return int(tid)
	return -1


func _check_wallets() -> bool:
	_host_session.clear_field()
	for id in _host_session.towers.keys():
		_host_session.towers[id]["cd"] = 50.0
	var killer := _host_root.get_multiplayer().get_unique_id()
	var other := _client_root.get_multiplayer().get_unique_id()
	var berry := _host_session.spawn_enemy(&"juice_strawberry", 2, 0.7, 0.0)
	_host_session.enemies[berry]["hp"] = 1.0
	_host_session.players[killer]["hp"] = 40.0
	_host_session.players[killer]["pos"] = _host_session.enemy_world_pos(berry) + Vector2(40, 0)
	_host_session.players[killer]["shot_cd"] = 0.0
	var scrap_before := int(_host_session.players[killer]["scrap"])
	var other_before := int(_host_session.players[other]["scrap"])
	var gain := TdCatalog.balance().scrap_per_kill
	if not await _wait_until(func() -> bool:
		return int(_host_session.players[killer]["scrap"]) == scrap_before + gain and int(_client_session.players[killer]["scrap"]) == scrap_before + gain and int(_host_session.players[other]["scrap"]) == other_before
	, 2.0, "killer scrap replicated, teammate scrap unchanged"):
		return false
	_host_session.clear_field()
	_host_session.defeated = false
	_host_session.core_hp = _host_session.core_max_hp
	for id in _host_session.players.keys():
		_host_session.players[id]["hp"] = 0.0
	var pebble := TdCatalog.character(&"pebble")
	var revive := pebble.max_hp * TdCatalog.balance().wipe_revive_hp_fraction
	var left := _host_session.core_max_hp * (1.0 - TdCatalog.balance().wipe_core_fraction)
	var points := _host_session.layout.spawn_points
	if not await _wait_until(func() -> bool:
		if not is_equal_approx(_host_session.core_hp, left) or not is_equal_approx(_client_session.core_hp, _host_session.core_hp):
			return false
		if _host_session.phase != TdSession.PHASE_PREP or _client_session.phase != TdSession.PHASE_PREP:
			return false
		for id in _host_session.players.keys():
			if not is_equal_approx(float(_host_session.players[id]["hp"]), revive):
				return false
			if not _client_session.players.has(id) or not is_equal_approx(float(_client_session.players[id]["hp"]), revive):
				return false
			var slot := int(_host_session.players[id]["slot"])
			if _host_session.players[id]["pos"].distance_to(points[slot]) > 1.0:
				return false
		return _host_session.wipe_count == _client_session.wipe_count and _host_session.wipe_count > 0
	, 2.0, "prep revive and core chip replicated"):
		return false
	_host_session.clear_field()
	_host_session.defeated = false
	_host_session.core_hp = 4.0
	for id in _host_session.players.keys():
		_host_session.players[id]["hp"] = 0.0
	if not await _wait_until(func() -> bool:
		if not _host_session.defeated or not _client_session.defeated:
			return false
		for id in _host_session.players.keys():
			if float(_host_session.players[id]["hp"]) > 0.0:
				return false
		return _host_session.core_hp <= 0.0 and is_equal_approx(_client_session.core_hp, _host_session.core_hp)
	, 2.0, "a wipe that finishes the core is a defeat"):
		return false
	return true


func _check_elites() -> bool:
	# The wallet check ends on a core wipe. Elites need a live host sim.
	_host_session.defeated = false
	_host_session.core_hp = _host_session.core_max_hp
	for pid in _host_session.players.keys():
		var who := TdCatalog.character(_host_session.players[pid]["char_id"])
		_host_session.players[pid]["hp"] = who.max_hp if who else 100.0
	_expect(_host_session.run_seed != 0 and _host_session.run_seed == _client_session.run_seed, "run seed matches (%d / %d)" % [_host_session.run_seed, _client_session.run_seed])
	var before_n := _host_session.enemies.size()
	_host_session.ask_spawn_boss()
	_expect(_host_session.enemies.size() == before_n, "farm ignores the boss key")
	var tower_ids: Array = _host_session.towers.keys()
	for tid in tower_ids:
		_host_session._accept_sell(int(tid))
	_host_session.clear_field()
	for pid in _host_session.players.keys():
		_host_session.players[pid]["pos"] = Vector2(1100, 640)
		_host_session.players[pid]["shot_cd"] = 80.0
	var shield_def := TdCatalog.enemy(&"elite_shield")
	var sid := _host_session.spawn_enemy(&"elite_shield", 0, 0.3, 0.0)
	_host_session.enemies[sid]["pin"] = Vector2(80, 90)
	var shield0 := float(_host_session.enemies[sid]["shield"])
	var shield_hp := shield_def.max_hp * TdCatalog.balance().hp_mul(maxi(_host_session.players.size(), 1))
	_expect(shield0 >= shield_def.ability_a - 0.1, "shield elite starts with a full shield")
	TdCombat.hurt(_host_session, sid, 30.0)
	var shield1 := float(_host_session.enemies[sid]["shield"])
	_expect(shield1 < shield0 - 15.0, "shield absorbs the hit (%.1f -> %.1f)" % [shield0, shield1])
	_expect(is_equal_approx(float(_host_session.enemies[sid]["hp"]), shield_hp), "hp stays full while the shield holds")
	if not await _wait_until(func() -> bool:
		return _client_session.enemies.has(sid) and float(_client_session.enemies[sid]["shield"]) < shield0 - 10.0 and is_equal_approx(float(_client_session.enemies[sid]["hp"]), shield_hp)
	, 1.5, "shield hp replicated"):
		return false
	var bid := _host_session.spawn_enemy(&"elite_burst", 1, 0.35, 0.0)
	_host_session.enemies[bid]["pin"] = Vector2(140, 90)
	_host_session.enemies[bid]["burst_cd"] = 0.01
	_host_session.enemies[bid]["burst_until"] = 0.0
	if not await _wait_until(func() -> bool:
		return float(_host_session.enemies[bid]["burst_until"]) > _host_session.match_time and _client_session.enemies.has(bid) and bool(_client_session.enemies[bid].get("bursting", false))
	, 1.2, "speed burst replicated"):
		return false
	var aid := _host_session.spawn_enemy(&"elite_aura", 0, 0.4, 0.0)
	var fid := _host_session.spawn_enemy(&"farmer", 0, 0.42, 0.0)
	_host_session.enemies[aid]["pin"] = Vector2(400, 400)
	_host_session.enemies[fid]["pin"] = Vector2(440, 400)
	_host_session.enemies[fid]["hp"] = 10.0
	if not await _wait_until(func() -> bool:
		if not _host_session.enemies.has(fid) or not _client_session.enemies.has(fid):
			return false
		var host_hp := float(_host_session.enemies[fid]["hp"])
		var client_hp := float(_client_session.enemies[fid]["hp"])
		var cap := _host_session.enemy_hp_cap(_host_session.enemies[fid])
		return host_hp > 18.0 and client_hp < cap - 4.0 and absf(client_hp - host_hp) < 8.0
	, 1.6, "aura heal replicated"):
		return false
	var split_def := TdCatalog.enemy(&"elite_split")
	var gold0 := _host_session.gold
	var pid := _host_session.spawn_enemy(&"elite_split", 2, 0.3, 0.0)
	_host_session.kill_enemy(pid)
	_expect(_count_def(_host_session, &"pip") == split_def.child_count, "split crown drops its pips")
	var bounty := int(round(float(split_def.gold) * TdCatalog.balance().gold_mul(maxi(_host_session.players.size(), 1))))
	_expect(_host_session.gold == gold0 + bounty, "elite kill pays the bigger bounty")
	if not await _wait_until(func() -> bool:
		return _count_def(_client_session, &"pip") == split_def.child_count and _client_session.gold == _host_session.gold
	, 1.5, "split pips and gold replicated"):
		return false
	_host_session.clear_field()
	var boss_def := TdCatalog.enemy(&"king_cluster")
	# Far enough along the lane that the crown is below the HUD. Speed 0 keeps it there.
	var kid := _host_session.spawn_enemy(&"king_cluster", 0, 0.5, 0.0)
	_host_session.enemies[kid]["hp"] = boss_def.max_hp * 0.5
	_host_session.enemies[kid]["phase"] = 0
	_host_session.enemies[kid]["pulse_cd"] = 50.0
	if not await _wait_until(func() -> bool:
		return int(_host_session.enemies[kid]["phase"]) >= 1 and _host_session.enemies.size() >= 5 and _client_session.enemies.has(kid) and int(_client_session.enemies[kid].get("phase", 0)) >= 1 and _client_session.enemies.size() == _host_session.enemies.size()
	, 1.6, "boss phase and minions replicated"):
		return false
	var hp_now := float(_host_session.enemies[kid]["hp"])
	TdCombat.hurt(_host_session, kid, 200.0, 0, 0, {"role": "single"})
	var single := hp_now - float(_host_session.enemies[kid]["hp"])
	hp_now = float(_host_session.enemies[kid]["hp"])
	TdCombat.hurt(_host_session, kid, 200.0, 0, 0, {"role": "splash"})
	var splash := hp_now - float(_host_session.enemies[kid]["hp"])
	_expect(splash > single * 1.7, "cannon shells punch the shell (%.1f vs %.1f)" % [splash, single])
	_host_session.enemies[kid]["pulse_cd"] = 0.01
	if not await _wait_until(func() -> bool:
		return _host_session.telegraph_left > 0.2 and _client_session.telegraph_left > 0.05 and _client_session.enemies.has(kid) and absf(float(_client_session.enemies[kid]["hp"]) - float(_host_session.enemies[kid]["hp"])) < 2.0
	, 1.4, "boss telegraph and hp replicated"):
		return false
	return true


func _count_def(session: TdSession, id: StringName) -> int:
	var n := 0
	for eid in session.enemies.keys():
		if session.enemies[eid]["def_id"] == id:
			n += 1
	return n


func _check_menu() -> void:
	var title := (load("res://scenes/ui/title.tscn") as PackedScene).instantiate()
	add_child(title)
	var host := title.get_node("Menu/Host") as Button
	var legacy := title.get_node("LegacyMenu") as Control
	_expect(host != null and host.visible and host.text == "HOST", "front door hosts a lobby")
	_expect((title.get_node("Menu/Join") as Button).text == "JOIN", "front door joins a lobby")
	_expect((title.get_node("Menu/Settings") as Button).visible, "settings stays on the front menu")
	_expect((title.get_node("Menu/Quit") as Button).text == "QUIT", "quit stays on the front menu")
	_expect(title.get_node_or_null("Menu/MapFarm") != null and title.get_node_or_null("Menu/MapLane") != null, "map choices are on the front menu")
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
	var skins := title.get_node_or_null("SkinPicker") as Control
	_expect(skins != null and skins.visible, "skin picker is on the front menu")
	var pebble_card := skins.get_node_or_null("Skin_pebble") as Button
	var quill_card := skins.get_node_or_null("Skin_quill") as Button
	_expect(pebble_card != null and quill_card != null, "both skins are cards")
	_expect(host.focus_neighbor_left == quill_card.get_path(), "gamepad left from host reaches the skins")
	_expect(quill_card.focus_neighbor_left == pebble_card.get_path(), "left and right move between skins")
	_expect(pebble_card.focus_neighbor_right == quill_card.get_path(), "right moves to the next skin")
	Game.set_skin(&"pebble")
	quill_card.grab_focus()
	_expect(Game.skin_id == &"quill", "focusing a skin card selects it")
	pebble_card.grab_focus()
	_expect(Game.skin_id == &"pebble", "focus moves back to Pebble")
	title.choose_skin(&"quill")
	_expect(Game.skin_id == &"quill", "clicking a skin card selects it")
	_expect((skins.get_node("SkinName") as Label).text == "Quill", "picker shows the skin name")
	title.open_legacy()
	_expect(not skins.visible, "skin picker hides in classic modes")
	title.open_front()
	Game.set_skin(&"pebble")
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
