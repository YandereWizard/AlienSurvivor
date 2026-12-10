class_name RunController
extends Node2D
## Owns a run: wires player, camera, waves, HUD, pause, death, debug.

@onready var arena: Arena = $Arena
@onready var entities: Node2D = $Arena/Entities
@onready var projectiles: Node2D = $Arena/Projectiles
@onready var props: Node2D = $Arena/Props
@onready var vfx_layer: Node2D = $Arena/Vfx
@onready var player: Pebble9 = $Arena/Entities/Pebble9
@onready var camera: GameCamera = $Camera
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var death_screen: CanvasLayer = $DeathScreen
@onready var victory_screen: CanvasLayer = $VictoryScreen
@onready var debug_panel: CanvasLayer = $DebugPanel
@onready var level_up: CanvasLayer = $LevelUp
@onready var spawner: WaveSpawner = $WaveSpawner


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if arena:
		arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	if spawner:
		spawner.process_mode = Node.PROCESS_MODE_PAUSABLE
	if camera:
		camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	if hud:
		hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	projectiles.add_to_group("projectile_layer")
	props.add_to_group("prop_layer")
	entities.y_sort_enabled = true
	Vfx.bind_world(vfx_layer)
	camera.follow(player)
	Game.player = player
	spawner.begin(entities)
	var buffs := BuffSpawner.new()
	buffs.name = "BuffSpawner"
	buffs.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(buffs)
	Game.notify_hp(player.hp, player.max_hp)
	pause_menu.visible = false
	death_screen.visible = false
	if victory_screen:
		victory_screen.visible = false
	debug_panel.visible = false
	level_up.visible = false
	var mid: StringName = &"farm"
	if Game.current_level:
		mid = Game.current_level.music_id
	AudioMgr.start_music(mid)
	Game.player_died.connect(_on_died)
	if not Game.run_won.is_connected(_on_won):
		Game.run_won.connect(_on_won)
	if not Game.level_up_queued.is_connected(_on_level_up):
		Game.level_up_queued.connect(_on_level_up)


func _exit_tree() -> void:
	Vfx.sweep_live()
	Vfx.unbind()
	Bolt.clear_pool()
	XpGem.clear_pool()
	HitStop.cancel()
	Game.player = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_toggle"):
		debug_panel.visible = not debug_panel.visible
		get_viewport().set_input_as_handled()
		return
	if Game.is_dead:
		return
	if level_up.visible:
		return
	if event.is_action_pressed("pause"):
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	if Game.is_dead:
		return
	var now := not get_tree().paused
	get_tree().paused = now
	pause_menu.visible = now
	if now:
		HitStop.cancel()
		Engine.time_scale = 1.0
		Vfx.sweep_live()


func _on_level_up() -> void:
	if Game.is_dead or Game.run_cleared:
		return
	if pause_menu:
		pause_menu.visible = false
	if level_up.visible:
		return
	Vfx.sweep_live()
	HitStop.cancel()
	if level_up.has_method("offer"):
		level_up.offer(Game.build_offers())


func _on_died() -> void:
	Vfx.sweep_live()
	HitStop.cancel()
	Engine.time_scale = 1.0
	if level_up:
		level_up.visible = false
	get_tree().paused = true
	pause_menu.visible = false
	if hud and hud.has_method("hide_boss_chrome"):
		hud.hide_boss_chrome()
	death_screen.visible = true
	if death_screen.has_method("show_summary"):
		death_screen.show_summary()


func _on_won() -> void:
	Vfx.sweep_live()
	HitStop.cancel()
	Engine.time_scale = 1.0
	if level_up:
		level_up.visible = false
	get_tree().paused = true
	pause_menu.visible = false
	if hud and hud.has_method("hide_boss_chrome"):
		hud.hide_boss_chrome()
	if victory_screen:
		victory_screen.visible = true
		if victory_screen.has_method("show_summary"):
			victory_screen.show_summary()
