extends Node
## Headless: companions spawn on extras not main; perk cards; every 3-extra combo; round transition.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var errors: PackedStringArray = []
	WeaponCatalog.clear_cache()
	CompanionCatalog.clear_cache()
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.run_class_ranks = {}
	Game.is_run_active = false
	_ok(errors, not Game.has_companion_for(&"zapper"), "main zapper has no companion")
	_ok(errors, not Game.has_companion_division(&"support"), "no support companion at run start")
	var perks_at_start := 0
	for o in Game.build_offers():
		if bool(o.get("is_class_perk", false)):
			perks_at_start += 1
	_ok(errors, perks_at_start == 0, "no companion perk cards without a companion")
	Game.apply_offer({"id": &"goo", "is_new": true, "is_crate": true})
	_ok(errors, Game.has_companion_for(&"goo") and not Game.has_companion_for(&"zapper"), "goo extra gets a companion; main does not")
	_ok(errors, Game.has_companion_division(&"support") and not Game.has_companion_division(&"psychic"), "support companion only")
	var saw_support := false
	var saw_psychic := false
	var saw_fire := false
	for i in 80:
		for o in Game.build_offers():
			if not bool(o.get("is_class_perk", false)):
				continue
			var cid := StringName(o.get("class_id", &""))
			if cid == &"support":
				saw_support = true
			elif cid == &"psychic":
				saw_psychic = true
			elif cid == &"firepower":
				saw_fire = true
		if saw_support:
			break
	_ok(errors, saw_support, "support perk cards appear with a support companion")
	_ok(errors, not saw_psychic and not saw_fire, "psychic/firepower perk cards stay hidden")
	Game.apply_offer({"id": &"telekinesis", "is_new": true, "is_crate": true})
	_ok(errors, Game.has_companion_for(&"telekinesis") and Game.has_companion_division(&"psychic"), "tk extra companion is psychic")
	var saw_psy := false
	for i in 80:
		for o in Game.build_offers():
			if bool(o.get("is_class_perk", false)) and StringName(o.get("class_id", &"")) == &"psychic":
				saw_psy = true
		if saw_psy:
			break
	_ok(errors, saw_psy, "psychic perk cards appear once a psychic companion joins")
	Game.apply_offer({"id": &"quick_dispatch", "is_class_perk": true, "perk_id": &"quick_dispatch", "max_rank": 3})
	_ok(errors, Game.class_perk_rank(&"quick_dispatch") == 1, "class perk does not spend a weapon pick")
	_ok(errors, Game.weapon_level(&"goo") == 0 and Game.weapon_level(&"zapper") == 0, "weapon 6-cap untouched by class perk")
	var sc := CompanionCatalog.div_class(&"support")
	_ok(errors, sc != null and sc.perks.size() == 5 and sc.perks[0].source == "meta" and sc.perks[0].permanent, "support has 5 permanent meta perks")
	_ok(errors, sc.perks[0].in_run and sc.perks[1].in_run and not sc.perks[2].in_run, "only original two support perks are in-run cards")
	var in_run_ids: Dictionary = {}
	for i in 80:
		for o in Game.build_offers():
			if bool(o.get("is_class_perk", false)):
				in_run_ids[String(o.get("perk_id", o.get("id", "")))] = true
	_ok(errors, in_run_ids.has("quick_dispatch") and in_run_ids.has("field_medic"), "in-run still offers original support cards")
	_ok(errors, not in_run_ids.has("scrap_magnet") and not in_run_ids.has("overclock"), "new support perks are meta-only")
	for div in ["support", "firepower", "psychic"]:
		_ok(errors, FileAccess.file_exists("res://art/characters/companion/%s/idle_0.png" % div), "%s idle frames" % div)
		_ok(errors, FileAccess.file_exists("res://art/characters/companion/%s/walk_5.png" % div), "%s walk frames" % div)
		_ok(errors, FileAccess.file_exists("res://art/characters/companion/%s/use_2.png" % div), "%s use frames" % div)
		_ok(errors, FileAccess.file_exists("res://art/characters/companion/%s/spawn_2.png" % div), "%s spawn frames" % div)

	await _live_spawn_checks(errors)

	if errors.is_empty():
		print("COMPANION PASS")
		get_tree().quit(0)
	else:
		print("COMPANION FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _live_spawn_checks(errors: PackedStringArray) -> void:
	Meta.unlock_all()
	Game.god_mode = true
	Game.damage_numbers = false
	Game.is_run_active = true
	Game.is_dead = false
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	Game.run_main = &"zapper"
	Game.run_class_ranks = {}
	var pool: Array[StringName] = []
	for id in WeaponCatalog.offer_ids():
		if id != Game.run_main:
			pool.append(id)
	_ok(errors, pool.size() >= 6, "extra pool for combo test")
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(4)
	_mute(game)
	var combos := _combos3(pool)
	_ok(errors, combos.size() >= 20, "all C(n,3) extra combos (%d)" % combos.size())
	var same_div := 0
	for combo in combos:
		_load_extras(combo)
		if Game.player and Game.player.has_method("rebuild_arsenal"):
			Game.player.rebuild_arsenal()
		await _frames(2)
		var host := _host()
		var n := _mate_count(host)
		var label := "%s+%s+%s" % [String(combo[0]), String(combo[1]), String(combo[2])]
		_ok(errors, n == 3, "combo %s spawned 3 companions (got %d)" % [label, n])
		if host:
			for id in combo:
				_ok(errors, host._alive_mate(id) != null, "combo %s has %s node" % [label, String(id)])
			_ok(errors, host._alive_mate(&"zapper") == null, "combo %s has no main companion" % label)
		if _same_division(combo):
			same_div += 1
			_ok(errors, n == 3, "same-division combo %s still 3 nodes" % label)
	_ok(errors, same_div >= 1, "tested at least one same-division triple")
	await _ring_checks(errors)

	# Pick while the tree is paused (level-up / crate overlay).
	_load_extras([&"goo", &"cryo"])
	if Game.player:
		Game.player.rebuild_arsenal()
	await _frames(2)
	get_tree().paused = true
	Game.apply_offer({"id": &"disc", "is_new": true, "is_crate": true})
	await _frames(3)
	var paused_host := _host()
	_ok(errors, _mate_count(paused_host) == 3, "paused crate pick spawned the third companion")
	if paused_host:
		var disc_c := paused_host._alive_mate(&"disc")
		_ok(errors, disc_c != null and disc_c.visible and disc_c.modulate.a > 0.5, "paused spawn is visible (not stuck at alpha 0)")
		_ok(errors, paused_host._alive_mate(&"goo") != null and paused_host._alive_mate(&"cryo") != null, "same-division extras each keep a node while paused")
	get_tree().paused = false
	await _frames(2)

	# Round / scene transition: extras stay in loadout, pebble is reinstanced.
	var persist: Array[StringName] = [&"goo", &"grenade", &"telekinesis"]
	_load_extras(persist)
	if Game.player:
		Game.player.rebuild_arsenal()
	await _frames(2)
	_ok(errors, _mate_count(_host()) == 3, "pre-transition 3 companions")
	game.queue_free()
	Game.player = null
	await _frames(2)
	var game2 := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game2)
	await _frames(6)
	_mute(game2)
	_ok(errors, Game.extra_weapon_count() == 3, "loadout extras survive scene reload")
	var host2 := _host()
	_ok(errors, _mate_count(host2) == 3, "round transition respawned 3 companions")
	if host2:
		for id in persist:
			_ok(errors, host2._alive_mate(id) != null, "round transition kept %s" % String(id))
	game2.queue_free()
	Game.player = null
	get_tree().paused = false


func _ring_checks(errors: PackedStringArray) -> void:
	_ok(errors, is_equal_approx(CompanionAlien.HEIGHT_RATIO, 0.62) and CompanionAlien.HEIGHT_RATIO >= 0.60 and CompanionAlien.HEIGHT_RATIO <= 0.65, "Mini Pebbles are 60–65% of Pebble height")
	_ok(errors, is_equal_approx(CompanionAlien.LAG, 0.15), "follow lag is 0.15s")
	_ok(errors, is_equal_approx(CompanionAlien.ART_SCALE, 0.5 * CompanionAlien.HEIGHT_RATIO), "art scale is Pebble scale × height ratio")
	_ok(errors, is_equal_approx(CompanionHost.RING_R, 75.0), "ring radius ~1.3× Pebble width")
	_ok(errors, CompanionHost.RING_R >= 70.0 and CompanionHost.RING_R <= 80.0, "ring still a tight triangle")
	_ok_accent(errors, &"support", Color("7ED9B0"))
	_ok_accent(errors, &"firepower", Color("EF6B4A"))
	_ok_accent(errors, &"psychic", Color("9B7ED4"))
	for div in [&"support", &"firepower", &"psychic"]:
		_ok(errors, FileAccess.file_exists("res://art/characters/companion/%s/blink_0.png" % String(div)), "%s blink frame" % String(div))
	_ok(errors, FileAccess.file_exists("res://art/characters/companion/helmet_glow.png"), "helmet glow overlay")
	_ok(errors, CompanionHost.RING_SPIN >= deg_to_rad(40.0) and CompanionHost.RING_SPIN <= deg_to_rad(60.0), "spin 40–60 deg/s")
	_load_extras([&"goo"])
	if Game.player:
		Game.player.rebuild_arsenal()
		Game.player.velocity = Vector2.ZERO
	await _frames(28)
	_ok_ring(errors, 1, "1 companion sits on the ring")
	_load_extras([&"goo", &"grenade"])
	if Game.player:
		Game.player.rebuild_arsenal()
		Game.player.velocity = Vector2.ZERO
	await _frames(36)
	_ok_ring(errors, 2, "2 companions opposite on the ring")
	_load_extras([&"goo", &"grenade", &"telekinesis"])
	if Game.player:
		Game.player.rebuild_arsenal()
		Game.player.velocity = Vector2.ZERO
	await _frames(36)
	_ok_ring(errors, 3, "3 companions form an equilateral triangle")
	var host := _host()
	if host == null or Game.player == null:
		_ok(errors, false, "ring host")
		return
	var a0 := host._ring
	Game.player.velocity = Vector2.ZERO
	await _frames(16)
	_ok(errors, absf(host._ring - a0) < 0.04, "formation angle frozen while Pebble is still")
	_ok(errors, absf(host._spin_rate) < 0.05, "spin rate eased to 0 when still")
	var idle_ok := true
	for id in host._order:
		var c := host._alive_mate(id)
		if c and c._walking:
			idle_ok = false
	_ok(errors, idle_ok, "companions idle while Pebble is still")
	Input.action_press("move_right")
	await _frames(20)
	_ok(errors, host._ring > a0 + 0.12, "ring rotates clockwise while moving (Δ=%.2f)" % (host._ring - a0))
	_ok(errors, host._spin_rate > 0.25, "spin rate eases up while moving")
	var walk_ok := false
	for id in host._order:
		var c := host._alive_mate(id)
		if c and c._walking:
			walk_ok = true
	_ok(errors, walk_ok, "companions walk while the ring rotates")
	Input.action_release("move_right")
	if Game.player:
		Game.player.velocity = Vector2.ZERO
	await _frames(24)
	_ok(errors, host._spin_rate < 0.12, "spin eases down after stop")


func _ok_accent(errors: PackedStringArray, div: StringName, want: Color) -> void:
	var got := CompanionAlien.accent_for(div)
	_ok(errors, _color_near(got, want), "%s accent matches Mini Pebble palette" % String(div))
	var cc := CompanionCatalog.div_class(div)
	_ok(errors, cc != null and _color_near(cc.accent, want), "%s class resource uses the same accent" % String(div))
	var path := "res://art/characters/companion/%s.png" % String(div)
	_ok(errors, ResourceLoader.exists(path), "%s portrait exists" % String(div))
	var tex := load(path) as Texture2D
	_ok(errors, tex != null and tex.get_width() >= 128, "%s portrait is Pebble-sized" % String(div))
	var img := tex.get_image() if tex else null
	_ok(errors, img != null and _sprite_has_accent(img, want), "%s sprite carries the class accent" % String(div))


func _color_near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.08 and absf(a.g - b.g) < 0.08 and absf(a.b - b.b) < 0.08


func _sprite_has_accent(img: Image, accent: Color) -> bool:
	if img == null:
		return false
	var hits := 0
	var step := 2
	for y in range(0, img.get_height(), step):
		for x in range(0, img.get_width(), step):
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if absf(c.r - accent.r) < 0.22 and absf(c.g - accent.g) < 0.22 and absf(c.b - accent.b) < 0.22:
				hits += 1
				if hits >= 8:
					return true
	return false


func _ok_ring(errors: PackedStringArray, n: int, msg: String) -> void:
	var host := _host()
	if host == null:
		_ok(errors, false, msg)
		return
	_ok(errors, _mate_count(host) == n, "%s count" % msg)
	var pts: Array[Vector2] = []
	for i in host._order.size():
		var c := host._alive_mate(host._order[i])
		if c:
			pts.append(c.position)
	_ok(errors, pts.size() == n, "%s live positions" % msg)
	for p in pts:
		_ok(errors, absf(p.length() - CompanionHost.RING_R) < 10.0, "%s radius %.1f" % [msg, p.length()])
		_ok(errors, p.length() >= 60.0, "%s does not overlap Pebble (r=%.1f)" % [msg, p.length()])
	if n == 2 and pts.size() == 2:
		var d := absf(angle_difference(pts[0].angle(), pts[1].angle()))
		_ok(errors, absf(d - PI) < 0.25, "%s 180° apart (%.2f)" % [msg, d])
	if n == 3 and pts.size() == 3:
		var angs: Array[float] = [pts[0].angle(), pts[1].angle(), pts[2].angle()]
		angs.sort()
		var d01 := absf(angle_difference(angs[1], angs[0]))
		var d12 := absf(angle_difference(angs[2], angs[1]))
		var d20 := absf(angle_difference(angs[0] + TAU, angs[2]))
		_ok(errors, absf(d01 - TAU / 3.0) < 0.25, "%s 120° A (%.2f)" % [msg, d01])
		_ok(errors, absf(d12 - TAU / 3.0) < 0.25, "%s 120° B (%.2f)" % [msg, d12])
		_ok(errors, absf(d20 - TAU / 3.0) < 0.25, "%s 120° C (%.2f)" % [msg, d20])


func _load_extras(ids: Array) -> void:
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	for id in ids:
		Game.run_loadout[id] = WeaponCatalog.blank_entry(id)


func _combos3(pool: Array[StringName]) -> Array:
	var out: Array = []
	for i in pool.size():
		for j in range(i + 1, pool.size()):
			for k in range(j + 1, pool.size()):
				var row: Array[StringName] = [pool[i], pool[j], pool[k]]
				out.append(row)
	return out


func _same_division(combo: Array) -> bool:
	var div := &""
	for id in combo:
		var d := WeaponCatalog.get_data(id)
		if d == null:
			return false
		if div == &"":
			div = d.division
		elif d.division != div:
			return false
	return div != &""


func _host() -> CompanionHost:
	var p := Game.live_player()
	if p == null:
		return null
	return p.get_node_or_null("CompanionHost") as CompanionHost


func _mate_count(host: CompanionHost) -> int:
	if host == null:
		return 0
	var n := 0
	for id in host._order:
		if host._alive_mate(id):
			n += 1
	return n


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp"]:
		var n := game.get_node_or_null(path)
		if n:
			n.visible = false
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		errors.append(msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
