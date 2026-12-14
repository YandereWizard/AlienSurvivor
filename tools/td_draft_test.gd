extends Node
## Draft interval, per-player tower cap, and evolution prices.


var _errors: PackedStringArray = []


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	_gaps()
	_prices()
	_reasons()
	_preview()
	_session()
	if _errors.is_empty():
		print("TD_DRAFT PASS")
		get_tree().quit(0)
	else:
		print("TD_DRAFT FAIL")
		for e in _errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _gaps() -> void:
	var seen := {}
	var rng := RandomNumberGenerator.new()
	for seed in 400:
		rng.seed = seed + 1
		var n := TdDraft.roll_gap(rng)
		if not TdDraft.gap_ok(n):
			_fail("gap %d outside 2-6 (seed %d)" % [n, seed])
			return
		seen[n] = true
	_expect(seen.has(2) and seen.has(6), "draft gap reaches both 2 and 6")
	for n in range(2, 7):
		_expect(seen.has(n), "draft gap can roll %d" % n)


func _prices() -> void:
	var finale := TdProgress.evo_gold_cost(TdProgress.evo_spec("machine_gun", 0))
	_expect(finale == 1500, "finale evolution is 1500g (%d)" % finale)
	_expect(TdProgress.evo_gold_cost(TdProgress.evo_spec("cannon", 0)) == 1500, "every finale uses the balance override")
	var want := [600, 675, 750, 825, 900]
	var ids: PackedStringArray = ["machine_gun", "cannon", "frost", "tesla", "flamethrower"]
	for i in ids.size():
		var cost := TdProgress.evo_gold_cost(TdProgress.evo_spec(ids[i], 1))
		_expect(cost == want[i], "%s cross evolution is %dg (got %d)" % [ids[i], want[i], cost])
		_expect(cost >= 600 and cost <= 900, "%s cross price stays in 600-900" % ids[i])
	_expect(is_equal_approx(TdRules.level_damage_mul(1), 1.0), "level 1 damage is the base")
	_expect(is_equal_approx(TdRules.level_damage_mul(2), 1.03), "level 2 is +3% damage")
	_expect(is_equal_approx(TdRules.level_damage_mul(8), 1.21), "level 8 is +21% damage")


func _reasons() -> void:
	_expect(TdProgress.block_reason([3, 2, 0], 1) == "Only one path can reach T3", "T3 lock reason")
	_expect(TdProgress.block_reason([3, 2, 0], 2) == "Only two paths can be opened", "third path lock reason")
	_expect(TdProgress.block_reason([3, 2, 0], 0) == "Path is at T3", "max path reason")
	_expect(TdProgress.block_reason([2, 2, 0], 0) == "", "an open path can still reach T3")
	var checks: Array = TdProgress.evo_checks("machine_gun", [3, 2, 0], 5, 800, 0)
	_expect(checks.size() == 3, "finale progress has path, level, and gold")
	_expect(bool(checks[0]["met"]) and not bool(checks[1]["met"]), "T3 is met and level 5 is not level 8")
	_expect(not bool(checks[2]["met"]), "800g does not cover a 1500g finale")
	var cross: Array = TdProgress.evo_checks("machine_gun", [0, 2, 1], 3, 500, 1)
	_expect(bool(cross[0]["met"]) and not bool(cross[1]["met"]), "cross progress shows the missing T2")
	_expect(not bool(cross[2]["met"]), "500g does not cover the cross evolution")


func _preview() -> void:
	var gun := TdCatalog.tower(&"machine_gun")
	var lines := TdProgress.upgrade_lines(gun, [0, 0, 0], 1, 1)
	var joined := " ".join(lines)
	_expect(joined.find("->") >= 0, "upgrade preview shows before -> after (%s)" % joined)
	_expect(joined.find("Damage") >= 0, "slug rounds preview damage")


func _session() -> void:
	TdNet.apply_map("farm_test")
	TdNet.suppress_scene_changes = true
	var field := TdBattlefield.new()
	field.name = "Field"
	add_child(field)
	field.build(TdCatalog.map())
	var session := TdSession.new()
	session.name = "Session"
	add_child(session)
	session.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session.setup(field)
	session.set_physics_process(false)
	session.set_process(false)
	session.spawn_players([1, 2])
	session.gold = 8000
	for id in session.players.keys():
		_expect(TdDraft.gap_ok(int(session.players[id]["draft_gap"])), "spawn rolls a 2-6 gap for player %s" % str(id))
	var st: Dictionary = session.players[1]
	st["draft_gap"] = 2
	st["draft_toward"] = 0
	st["plevel"] = 1
	st["pxp"] = 0.0
	st["draft_queue"] = []
	st["drafts_done"] = 0
	session.grant_player_xp(1, float(TdProgress.player_xp_to_next(1)))
	_expect((st["draft_queue"] as Array).is_empty(), "one level does not draft when the gap is 2")
	session.grant_player_xp(1, float(TdProgress.player_xp_to_next(int(st["plevel"]))))
	_expect((st["draft_queue"] as Array).size() == 1, "the second level opens a draft")
	_expect(int(st["draft_toward"]) == 0, "the draft counter resets")
	var gap := int(st["draft_gap"])
	_expect(TdDraft.gap_ok(gap), "a fresh gap is rolled after the draft (%d)" % gap)
	_expect(int(st["drafts_done"]) == 1, "the draft was counted")
	var offer: Array = st["draft_queue"][0]
	_expect(offer.size() == 3, "the draft offers 3 cards")
	st["draft_toward"] = gap - 1
	session.grant_player_xp(1, float(TdProgress.player_xp_to_next(int(st["plevel"]))))
	_expect((st["draft_queue"] as Array).size() == 2, "the new interval, not the old one, gates the next draft")
	_expect(TdDraft.gap_ok(int(st["draft_gap"])), "the second draft rolls another 2-6 gap")
	var spots: Array[Vector2] = [Vector2(160, 500), Vector2(500, 560), Vector2(740, 560)]
	for spot in spots:
		session._accept_build(TdCatalog.tower_index(&"machine_gun"), spot, 1)
	_expect(session.towers_owned(1) == 3, "player 1 placed 3 towers")
	var gold := session.gold
	var note := session.place_block(1, "tesla")
	_expect(note.find("Tower cap") >= 0, "the cap message names the cap (%s)" % note)
	session._accept_build(TdCatalog.tower_index(&"tesla"), Vector2(1000, 160), 1)
	_expect(session.towers_owned(1) == 3 and session.gold == gold, "the fourth tower is refused and gold stays")
	_expect(session.build_note.find("Tower cap") >= 0, "the host records the cap message")
	session._accept_build(TdCatalog.tower_index(&"cannon"), Vector2(1000, 190), 2)
	_expect(session.towers_owned(2) == 1 and session.towers.size() == 4, "the other player can still place")
	var lic: Array = st["licenses"]
	lic.erase("flamethrower")
	st["licenses"] = lic
	_expect(not session.licensed(1, "flamethrower"), "a removed license blocks the tower")
	var before := session.towers.size()
	session._accept_build(TdCatalog.tower_index(&"flamethrower"), Vector2(200, 450), 2)
	# Player 2 still has the license. Player 1 does not, and is also at cap.
	session._accept_build(TdCatalog.tower_index(&"flamethrower"), Vector2(640, 620), 1)
	_expect(session.towers.size() == before + 1, "only the licensed player places the flamethrower")
	st["draft_queue"] = [[
		{"kind": "place", "id": "unlock", "tower": "flamethrower", "title": "Unlock", "text": "Place it.", "amount": 1},
		{"kind": "upgrade", "id": "tier", "title": "Free Tier", "text": "One tier.", "amount": 1},
		{"kind": "perk", "id": "frost_slow", "tower": "frost", "title": "Deeper Frost", "text": "Slow harder.", "amount": 0.1},
	]]
	session._accept_draft(1, 0)
	_expect(session.licensed(1, "flamethrower"), "the draft unlocks the tower")
	_expect(is_equal_approx(session.perk_amount(1, "frost_slow", "frost"), 0.0), "picking unlock does not grant the perk")
	st["free_tiers"] = 1
	var tid := -1
	for id in session.towers.keys():
		if int(session.towers[id].get("owner", 0)) == 1:
			tid = int(id)
			break
	session.towers[tid]["paths"] = [3, 2, 0]
	session.towers[tid]["rank"] = 5
	session._accept_free_upgrade(1, tid, 2)
	var stuck: Array = session.towers[tid]["paths"]
	_expect(int(stuck[2]) == 0 and int(st["free_tiers"]) == 1, "a free tier still respects the path cap")
	session.towers[tid]["paths"] = [1, 0, 0]
	session._accept_free_upgrade(1, tid, 1)
	var opened: Array = session.towers[tid]["paths"]
	_expect(int(opened[1]) == 1 and int(st["free_tiers"]) == 0, "a legal free tier is applied without gold")
	var lvl := _tower_named(session, "cannon")
	for id in session.towers.keys():
		session.towers[id]["cd"] = 50.0
	for id in session.players.keys():
		session.players[id]["shot_cd"] = 50.0
	var foe := session.spawn_enemy(&"juice_lemon", 1, 0.55, 0.0)
	session.enemies[foe]["pin"] = Vector2(1000, 220)
	var low := _one_shot(session, lvl, foe, 1)
	var high := _one_shot(session, lvl, foe, 11)
	_expect(low > 1.0 and high > low * 1.2, "level 11 hits harder than level 1 (%.1f vs %.1f)" % [high, low])


func _one_shot(session: TdSession, tid: int, foe: int, level: int) -> float:
	session.bolts.clear()
	session.towers[tid]["level"] = level
	session.towers[tid]["cd"] = 0.0
	session.enemies[foe]["hp"] = 800.0
	var start := 800.0
	for _i in 16:
		TdCombat.tick(session, 0.1)
		var left := float(session.enemies[foe]["hp"])
		if left < start - 0.5:
			return start - left
	return 0.0


func _tower_named(session: TdSession, id: String) -> int:
	for tid in session.towers.keys():
		if String(session.towers[tid]["def_id"]) == id:
			return int(tid)
	return -1


func _expect(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		_errors.append(msg)


func _fail(msg: String) -> void:
	_expect(false, msg)
