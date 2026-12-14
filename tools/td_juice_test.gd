extends Node
## Headless: pop voice limit, replicated pop VFX, hit flash, core feedback, gravity.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	_files(errors)
	_voices(errors)
	_burst(errors)
	_tiers(errors)
	_chain(errors)
	await _replicated_pop(errors)
	await _motion(errors)
	await _flash_and_core(errors)
	_buses(errors)
	if errors.is_empty():
		print("TD_JUICE PASS")
		get_tree().quit(0)
	else:
		print("TD_JUICE FAIL")
		for err in errors:
			printerr(" - ", err)
		get_tree().quit(1)


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		errors.append(msg)
		print("  FAIL  ", msg)


func _files(errors: PackedStringArray) -> void:
	for style in ["a", "b", "c"]:
		for variant in 4:
			var path := "res://audio/td/pop_%s_%d.wav" % [style, variant]
			_ok(errors, ResourceLoader.exists(path), path)
	_ok(errors, TdAudio.pop_style(TdCatalog.enemy(&"juice_strawberry")) == "a", "strawberry uses the plip")
	_ok(errors, TdAudio.pop_style(TdCatalog.enemy(&"juice_blueberry")) == "a", "blueberry uses the plip")
	_ok(errors, TdAudio.pop_style(TdCatalog.enemy(&"juice_lime")) == "a", "lime uses the plip")
	_ok(errors, TdAudio.pop_style(TdCatalog.enemy(&"juice_lemon")) == "c", "lemon uses the click")
	_ok(errors, TdAudio.pop_style(TdCatalog.enemy(&"juice_grape")) == "c", "grape uses the click")
	_ok(errors, TdAudio.pop_style(TdCatalog.enemy(&"farmer")) == "c", "farmer uses the click")
	_ok(errors, TdAudio.pop_style(TdCatalog.enemy(&"elite_shield")) == "c", "elites use the click")
	_ok(errors, TdAudio.pop_style(TdCatalog.enemy(&"king_cluster")) == "c", "the boss uses the click")
	_ok(errors, not ResourceLoader.exists("res://audio/td/tower_gun_1.wav"), "no extra turret variants")
	_ok(errors, not ResourceLoader.exists("res://audio/td/pop_s_0.wav"), "old tiered pops are gone")
	for id in ["tower_gun", "tower_cannon", "tower_frost", "tower_tesla", "tower_flame", "weapon_zap", "weapon_beam", "weapon_probe", "ability_surge", "ability_beam", "ability_lifeline", "place", "upgrade", "sell", "wave", "gold", "scrap", "core", "down", "revive"]:
		_ok(errors, ResourceLoader.exists("res://audio/td/%s.wav" % id), id)
	_ok(errors, TdAudio.pop_tier(TdCatalog.enemy(&"juice_strawberry")) == 0, "strawberry is a small pop")
	_ok(errors, TdAudio.pop_tier(TdCatalog.enemy(&"juice_lemon")) == 1, "lemon is a mid pop")
	_ok(errors, TdAudio.pop_tier(TdCatalog.enemy(&"juice_grape")) == 2, "grape is a big pop")
	_ok(errors, TdAudio.pop_tier(TdCatalog.enemy(&"farmer")) == 2, "farmer is a big pop")


func _voices(errors: PackedStringArray) -> void:
	TdAudio.reset_limits()
	var played := 0
	for _i in 12:
		if TdAudio.play_pop(0):
			played += 1
	_ok(errors, played == TdAudio.POP_CAP and played >= 1, "small pops cap at %d (played %d)" % [TdAudio.POP_CAP, played])
	_ok(errors, TdAudio.pops_dropped >= 12 - TdAudio.POP_CAP, "extra pops are dropped")
	_ok(errors, TdAudio.last_pop_db < TdAudio.first_pop_db - 2.0, "later pops duck (%.1f -> %.1f)" % [TdAudio.first_pop_db, TdAudio.last_pop_db])


func _burst(errors: PackedStringArray) -> void:
	TdAudio.reset_limits()
	var started := Time.get_ticks_usec()
	var played := 0
	for _i in 55:
		if TdAudio.play_pop(0):
			played += 1
	var elapsed := Time.get_ticks_usec() - started
	_ok(errors, played <= TdAudio.POP_CAP_SMALL and played >= 1, "55-pop burst stays inside the voice cap (played %d)" % played)
	_ok(errors, TdAudio.pops_dropped >= 55 - TdAudio.POP_CAP_SMALL, "burst drops the rest (%d)" % TdAudio.pops_dropped)
	_ok(errors, TdAudio.active_pop_voices() <= TdAudio.POP_CAP_SMALL, "live pop voices %d" % TdAudio.active_pop_voices())
	_ok(errors, elapsed < 25000, "55-pop burst took %d us" % elapsed)
	# A 20-pop ask still stops at the cap.
	TdAudio.reset_limits()
	var twenty := 0
	for _i in 20:
		if TdAudio.play_pop(1):
			twenty += 1
	_ok(errors, twenty == TdAudio.POP_CAP, "20-pop burst plays the cap (%d)" % twenty)


func _tiers(errors: PackedStringArray) -> void:
	TdAudio.reset_limits()
	_ok(errors, TdAudio.play_pop(0), "small pop plays")
	var small := TdAudio.last_pitch_mul
	_ok(errors, absf(TdAudio.last_pitch / small - 1.0) <= TdAudio.PITCH_JITTER + 0.001, "pitch jitter ±6%% (%.3f)" % TdAudio.last_pitch)
	TdAudio.reset_limits()
	_ok(errors, TdAudio.play_pop(3), "big pop plays")
	_ok(errors, TdAudio.last_pitch_mul < small - 0.08, "heavier bubbles sit a little lower (%.3f vs %.3f)" % [TdAudio.last_pitch_mul, small])
	var berry := TdCatalog.enemy(&"juice_strawberry")
	var blue := TdCatalog.enemy(&"juice_blueberry")
	var lime := TdCatalog.enemy(&"juice_lime")
	var lemon := TdCatalog.enemy(&"juice_lemon")
	var grape := TdCatalog.enemy(&"juice_grape")
	TdAudio.reset_limits()
	_ok(errors, TdAudio.play_for(berry, 11), "strawberry pop plays")
	var p_berry := TdAudio.last_pitch_mul
	_ok(errors, TdAudio.last_style == "a", "strawberry style is A")
	_ok(errors, TdAudio.play_for(blue, 12), "blueberry pop plays")
	var p_blue := TdAudio.last_pitch_mul
	_ok(errors, TdAudio.play_for(lime, 13), "lime pop plays")
	var p_lime := TdAudio.last_pitch_mul
	_ok(errors, TdAudio.play_for(lemon, 14), "lemon pop plays")
	var p_lemon := TdAudio.last_pitch_mul
	_ok(errors, TdAudio.last_style == "c", "lemon style is C")
	_ok(errors, TdAudio.play_for(grape, 15), "grape pop plays")
	var p_grape := TdAudio.last_pitch_mul
	_ok(errors, p_berry > p_blue and p_blue > p_lime and p_lime > p_lemon and p_lemon > p_grape, "fruit pitch steps down the chain (%.3f %.3f %.3f %.3f %.3f)" % [p_berry, p_blue, p_lime, p_lemon, p_grape])
	var played := TdAudio.pops_played
	_ok(errors, not TdAudio.play_for(grape, 15), "the same bubble does not pop twice")
	_ok(errors, TdAudio.pops_played == played and TdAudio.heard_count(15) == 1, "grape was heard once")


## Walks the real child tree and asks for each bubble twice.
func _chain(errors: PackedStringArray) -> void:
	TdAudio.reset_limits()
	var next_id := 1
	var queue: Array = [[&"juice_grape", next_id]]
	next_id += 1
	var counts := {"juice_grape": 0, "juice_lemon": 0, "juice_lime": 0, "juice_blueberry": 0, "juice_strawberry": 0}
	while not queue.is_empty():
		var item: Array = queue.pop_front()
		var data := TdCatalog.enemy(item[0])
		var bubble := int(item[1])
		TdAudio.clear_pop_window()
		var played := TdAudio.play_for(data, bubble)
		var again := TdAudio.play_for(data, bubble)
		_ok(errors, played and not again and TdAudio.heard_count(bubble) == 1, "bubble %d plays once" % bubble)
		var def_id := String(data.id)
		counts[def_id] = int(counts.get(def_id, 0)) + 1
		var want := "a" if def_id in ["juice_strawberry", "juice_blueberry", "juice_lime"] else "c"
		_ok(errors, TdAudio.heard_style(bubble) == want, "%s style %s" % [def_id, TdAudio.heard_style(bubble)])
		for _i in data.child_count:
			queue.append([data.child_id, next_id])
			next_id += 1
	_ok(errors, counts["juice_grape"] == 1 and counts["juice_lemon"] == 2 and counts["juice_lime"] == 4 and counts["juice_blueberry"] == 8 and counts["juice_strawberry"] == 16, "grape chain is 31 bubbles %s" % str(counts))
	_ok(errors, TdAudio.pops_played == 31 and TdAudio.heard_ids().size() == 31, "chain heard %d" % TdAudio.pops_played)


func _replicated_pop(errors: PackedStringArray) -> int:
	var host := TdSession.new()
	host.name = "HostSession"
	host.paused = true
	add_child(host)
	var client := TdSession.new()
	client.name = "ClientSession"
	client.paused = true
	add_child(client)
	host.spawned = true
	client.spawned = true
	host.core_hp = 100.0
	client.core_hp = 100.0
	var berry := TdCatalog.enemy(&"juice_strawberry")
	host.enemies[1] = {
		"path": 0,
		"progress": 0.4,
		"def_id": berry.id,
		"speed": berry.speed,
		"hp": berry.max_hp,
		"spread": 0.0,
	}
	client.enemies[1] = host.enemies[1].duplicate()
	var juice := TdJuice.new()
	juice.name = "Juice"
	add_child(juice)
	juice.setup(client, null)
	await get_tree().process_frame
	await get_tree().process_frame
	TdAudio.reset_limits()
	var before := TdAudio.pops_played
	host.kill_enemy(1)
	TdCombat._rebuild_fx(host, 0.016)
	var kind := int(host.fx[0]["kind"]) if host.fx.size() else -1
	_ok(errors, kind == TdCombat.FX_POP, "death replicates as a pop fx")
	client._unpack_snapshot(host._pack_snapshot())
	_ok(errors, client.fx.size() >= 1 and int(client.fx[0]["kind"]) == TdCombat.FX_POP, "client snapshot carries the pop")
	await get_tree().process_frame
	_ok(errors, juice.drop_count() >= 8, "client spawns a pop burst (%d)" % juice.drop_count())
	_ok(errors, TdAudio.pops_played > before, "client plays the pop")
	var once := TdAudio.pops_played
	_ok(errors, TdAudio.heard_count(1) == 1 and TdAudio.heard_def(1) == "juice_strawberry" and TdAudio.heard_style(1) == "a", "client latches strawberry id 1")
	await get_tree().process_frame
	client._unpack_snapshot(host._pack_snapshot())
	await get_tree().process_frame
	_ok(errors, TdAudio.pops_played == once and TdAudio.heard_count(1) == 1, "the same snapshot pop is not played twice")
	_ok(errors, juice.min_gravity() >= 500.0, "pop droplets have gravity")
	_ok(errors, juice.z_index >= 8, "juice draws above the field")
	return 0


func _motion(errors: PackedStringArray) -> void:
	var juice := get_node("Juice") as TdJuice
	var y0 := juice.mean_drop_y()
	await get_tree().create_timer(0.18).timeout
	var y1 := juice.mean_drop_y()
	_ok(errors, juice.drop_count() > 0 and y1 > y0 + 6.0, "droplets fall (%.1f -> %.1f)" % [y0, y1])


func _flash_and_core(errors: PackedStringArray) -> void:
	var session := TdSession.new()
	session.name = "FlashSession"
	session.paused = true
	add_child(session)
	session.spawned = true
	session.core_hp = 80.0
	session.core_max_hp = 100.0
	var data := TdCatalog.enemy(&"juice_lime")
	session.enemies[3] = {
		"path": 0,
		"progress": 0.2,
		"def_id": data.id,
		"hp": data.max_hp,
		"spread": 0.0,
	}
	var view := TdEnemyView.new()
	add_child(view)
	view.setup(3, session)
	await get_tree().process_frame
	await get_tree().process_frame
	session.enemies[3]["hp"] = data.max_hp - 4.0
	await get_tree().process_frame
	_ok(errors, view.flash_left() > 0.0, "hit flash on hp drop")
	var core := TdCore.new()
	add_child(core)
	core.setup(session)
	await get_tree().process_frame
	session.core_hp = 60.0
	await get_tree().process_frame
	_ok(errors, core.hurt_left() > 0.0, "core flashes when hp drops")
	var cam := Camera2D.new()
	add_child(cam)
	var juice := TdJuice.new()
	add_child(juice)
	juice.setup(session, cam)
	await get_tree().process_frame
	await get_tree().process_frame
	Game.screen_shake = false
	session.core_hp = 20.0
	await get_tree().process_frame
	_ok(errors, cam.offset.length() < 0.2, "screen shake stays off when disabled")
	Game.screen_shake = true


func _buses(errors: PackedStringArray) -> void:
	_ok(errors, AudioServer.get_bus_index("UI") >= 0, "UI bus exists")
	_ok(errors, AudioServer.get_bus_send(AudioServer.get_bus_index("UI")) == "Master", "UI sends to Master")
	var prev := Game.ui_volume
	Game.ui_volume = 0.42
	Game.screen_shake = false
	Game.save_settings()
	Game.ui_volume = 0.9
	Game.screen_shake = true
	Game.load_settings()
	_ok(errors, is_equal_approx(Game.ui_volume, 0.42) and not Game.screen_shake, "ui volume and screen shake persist")
	Game.ui_volume = prev
	Game.screen_shake = true
	Game.save_settings()
	Game.apply_volumes()
