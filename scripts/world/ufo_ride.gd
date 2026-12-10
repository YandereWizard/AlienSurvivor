class_name UfoRide
extends Node2D
## 6s abduction flight. Invulnerable, beam-kills fodder, chips the boss.

enum Stage { LIFT, FLY, LAND, DONE }

const SAUCER := "res://art/vfx/ufo_saucer.png"
const GLOW := "res://art/vfx/ufo_glow.png"

var stage: Stage = Stage.LIFT
var _left: float = 6.0
var _stage_t: float = 0.35
var _craft: Sprite2D
var _glow: Sprite2D
var _beam: ColorRect
var _chip_cd: float = 0.0
var _hud: HUD


func _ready() -> void:
	add_to_group("ufo_ride")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 20


func begin(from: Vector2) -> void:
	Game.ufo_active = true
	_left = Tuning.data.ufo_flight if Tuning.data else 6.0
	stage = Stage.LIFT
	_stage_t = 0.38
	var player := Game.player
	if player:
		global_position = player.global_position
		player.global_position = from
	_craft = Sprite2D.new()
	if ResourceLoader.exists(SAUCER):
		_craft.texture = load(SAUCER) as Texture2D
	_craft.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_craft.scale = Vector2(0.22, 0.22)
	_craft.position = Vector2(0, 12)
	add_child(_craft)
	_glow = Sprite2D.new()
	if ResourceLoader.exists(GLOW):
		_glow.texture = load(GLOW) as Texture2D
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.modulate = Color(0.6, 1.0, 1.15, 0.7)
	_glow.z_index = -1
	add_child(_glow)
	_beam = ColorRect.new()
	_beam.color = Color(0.45, 0.92, 1.0, 0.28)
	_beam.size = Vector2(18, 1)
	_beam.position = Vector2(-9, 0)
	_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_beam)
	_hud = get_tree().get_first_node_in_group("hud") as HUD
	if _hud == null:
		_hud = get_tree().root.find_child("HUD", true, false) as HUD
	if _hud and _hud.has_method("show_ufo_timer"):
		_hud.show_ufo_timer(_left, _left)
	_hide_pebble(true)
	AudioMgr.play(&"beam", 0.02, -4.0)
	AudioMgr.duck(0.4, 0.5)


func _process(delta: float) -> void:
	if stage == Stage.DONE:
		return
	if get_tree().paused:
		return
	var player := Game.player
	if player == null or not is_instance_valid(player) or Game.is_dead:
		abort()
		return
	global_position = player.global_position
	_chip_cd = maxf(_chip_cd - delta, 0.0)
	if _hud and _hud.has_method("show_ufo_timer"):
		_hud.show_ufo_timer(_left, Tuning.data.ufo_flight)
	match stage:
		Stage.LIFT:
			_stage_t -= delta
			var u := 1.0 - clampf(_stage_t / 0.38, 0.0, 1.0)
			if _craft:
				_craft.scale = Vector2.ONE * lerpf(0.22, 0.55, u)
				_craft.position.y = lerpf(18, -22, u)
			if _beam:
				_beam.size.y = lerpf(4, 70, u)
				_beam.position.y = -u * 20.0
			if _stage_t <= 0.0:
				stage = Stage.FLY
				if _beam:
					_beam.visible = false
		Stage.FLY:
			_left -= delta
			if _glow:
				_glow.scale = Vector2.ONE * (1.2 + 0.15 * sin(Time.get_ticks_msec() * 0.01))
			_abduct_near()
			if _left <= 0.0:
				_start_land()
		Stage.LAND:
			_stage_t -= delta
			var u := 1.0 - clampf(_stage_t / 0.4, 0.0, 1.0)
			if _craft:
				_craft.scale = Vector2.ONE * lerpf(0.55, 0.2, u)
				_craft.position.y = lerpf(-22, 10, u)
			if _stage_t <= 0.0:
				_finish_land()


func _abduct_near() -> void:
	var player := Game.player
	if player == null:
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if player.global_position.distance_squared_to(n.global_position) > 58.0 * 58.0:
			continue
		if n.is_in_group("chicken_egg"):
			continue
		if n.is_in_group("boss"):
			if _chip_cd <= 0.0 and n.has_method("take_hit") and n.has_method("is_targetable") and n.is_targetable():
				n.take_hit(Tuning.data.ufo_boss_chip, player.global_position)
				_chip_cd = 0.4
				Vfx.sparks(n.global_position, 4)
			continue
		if n.has_method("abduct"):
			n.abduct()
		elif n.has_method("take_hit") and n.has_method("is_targetable") and n.is_targetable():
			n.take_hit(9999.0, player.global_position, false, &"electric")


func _start_land() -> void:
	stage = Stage.LAND
	_stage_t = 0.4
	if _beam:
		_beam.visible = true
		_beam.size.y = 50
	AudioMgr.play(&"ufo_hum", 0.0, -6.0)


func _finish_land() -> void:
	stage = Stage.DONE
	var player := Game.player
	_shockwave()
	_hide_pebble(false)
	Game.ufo_active = false
	if player and player.has_method("grant_iframes"):
		player.grant_iframes(Tuning.data.ufo_land_iframes)
	if _hud and _hud.has_method("hide_ufo_timer"):
		_hud.hide_ufo_timer()
	queue_free()


func _shockwave() -> void:
	var player := Game.player
	if player == null:
		return
	Vfx.impulse_shake(3.0)
	Vfx.smoke(player.global_position, 8)
	Vfx.sparks(player.global_position, 8)
	AudioMgr.play(&"fence_thunk", 0.04, -4.0)
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n) or n is TractorBoss:
			continue
		var d: Vector2 = n.global_position - player.global_position
		if d.length_squared() > 160.0 * 160.0:
			continue
		var push := d.normalized() * 280.0
		if "_knockback" in n:
			n._knockback = push
		elif "_knock" in n:
			n._knock = push
		if "velocity" in n:
			n.velocity += push


func _hide_pebble(hide: bool) -> void:
	var player := Game.player
	if player == null:
		return
	if "visual" in player and player.visual:
		player.visual.visible = not hide
	if "shadow" in player and player.shadow:
		player.shadow.visible = not hide
	if "zapper" in player and player.zapper:
		player.zapper.visible = not hide
	if "arsenal" in player and player.arsenal:
		player.arsenal.visible = not hide


func abort() -> void:
	if stage == Stage.DONE:
		return
	stage = Stage.DONE
	Game.ufo_active = false
	_hide_pebble(false)
	if _hud and _hud.has_method("hide_ufo_timer"):
		_hud.hide_ufo_timer()
	var player := Game.player
	if player and player.has_method("grant_iframes"):
		player.grant_iframes(0.4)
	queue_free()
