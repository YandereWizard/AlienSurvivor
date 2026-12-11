extends Node
## Load every level twice from a title-like state and start a run.
## Fails the process (SCRIPT ERROR) if any freed-object cast fires.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	Game.damage_numbers = false
	Game.god_mode = true
	await _plant_stale_arena()
	await _plant_stale_companion()
	await _plant_stale_disc()
	await _title_then_levels()
	for id in LevelCatalog.ORDER:
		await _boot_level(id, "first")
		await _boot_level(id, "retry")
	print("SCENE_RELOAD PASS")
	get_tree().quit(0)


func _plant_stale_arena() -> void:
	## Title-after-round: Game.arena still points at the freed FarmMap.
	var dummy := Node2D.new()
	dummy.name = "StaleArena"
	Game.arena = dummy
	dummy.free()
	Vfx.sweep_live()
	print("  ok  sweep_live with freed Game.arena")


func _plant_stale_companion() -> void:
	var host := CompanionHost.new()
	host.name = "StaleHost"
	add_child(host)
	await _frames(1)
	var mate := CompanionAlien.new()
	host.add_child(mate)
	mate.setup(&"goo", &"support", 0)
	host._mates[&"goo"] = mate
	host._order = [&"goo"]
	mate.free()
	var got := host._alive_mate(&"goo")
	if got != null:
		push_error("stale companion should be null")
		get_tree().quit(1)
		return
	host.rebuild()
	host.queue_free()
	await _frames(1)
	print("  ok  _alive_mate on freed companion")


func _plant_stale_disc() -> void:
	var disc := PinkDisc.new()
	add_child(disc)
	PinkDisc._pool.append(disc)
	disc.free()
	PinkDisc.hide_live()
	var launched := PinkDisc.launch(get_tree(), Vector2.ZERO, 0.0, 1.0, {})
	if is_instance_valid(launched):
		launched.queue_free()
	PinkDisc.clear_pool()
	await _frames(1)
	print("  ok  PinkDisc pool pop of freed disc")


func _title_then_levels() -> void:
	## Fresh launch from the title screen (the editor path Phillip hits).
	var packed := load(Game.TITLE_SCENE) as PackedScene
	if packed == null:
		push_error("missing title scene")
		get_tree().quit(1)
		return
	var title := packed.instantiate()
	add_child(title)
	await _frames(4)
	title.queue_free()
	Game.player = null
	Game.arena = null
	await _frames(2)
	print("  ok  title screen boot")


func _boot_level(id: StringName, pass_name: String) -> void:
	Game.selected_level_id = id
	Game.current_level = LevelCatalog.get_data(id)
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.god_mode = true
	Game.damage_numbers = false
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"goo": WeaponCatalog.blank_entry(&"goo"),
		&"grenade": WeaponCatalog.blank_entry(&"grenade"),
		&"disc": WeaponCatalog.blank_entry(&"disc"),
	}
	Game.run_class_ranks = {}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	## start_run calls this while Game.arena may still be the previous (freed) farm.
	Vfx.sweep_live()
	PinkDisc.clear_pool()
	var game := (load(Game.GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	_mute(game)
	await _frames(8)
	var p := Game.live_player()
	if p == null:
		push_error("%s %s: no player after load" % [id, pass_name])
		get_tree().quit(1)
		return
	if p.has_method("rebuild_arsenal"):
		p.rebuild_arsenal()
	await _frames(4)
	if p.get("arsenal") and is_instance_valid(p.arsenal) and p.arsenal.has_method("force_fire"):
		p.arsenal.force_fire(&"disc")
		p.arsenal.force_fire(&"goo")
	await _frames(10)
	game.queue_free()
	Game.player = null
	## Leave a window where Game.arena is dangling, matching go_title then start_run.
	await _frames(3)
	Vfx.sweep_live()
	print("  ok  %s %s" % [id, pass_name])


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc and Game.level_up_queued.is_connected(rc._on_level_up):
		Game.level_up_queued.disconnect(rc._on_level_up)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp"]:
		var n := game.get_node_or_null(path)
		if n:
			n.visible = false
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
