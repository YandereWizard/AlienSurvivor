class_name Chick
extends CharacterBody2D
## Tiny farm chick. One zap, lots of scurrying.

const RUN := [
	"res://art/characters/chick/run_0.png",
	"res://art/characters/chick/run_1.png",
	"res://art/characters/chick/run_2.png",
]
const SHADOW := "res://art/vfx/shadow.png"
## Old take_hit wrote 160 px/s into `_knock` and added it to velocity every
## physics frame (the soap launch bug), decaying at only 680/s with no cap.
const KNOCK_HIT := 140.0
const KNOCK_MAX := 200.0
const KNOCK_DECAY := 900.0

var data: EnemyData
var hp: float = 6.0
var _dead: bool = false
var _abducted: bool = false
var _iframes: float = 0.0
var _flash: float = 0.0
var _touch_cd: float = 0.0
var _knock: Vector2 = Vector2.ZERO
var _walk: Vector2 = Vector2.ZERO
var _slow_left: float = 0.0
var _slow_remain: float = 1.0
var _vuln: float = 1.0
var _frame_t: float = 0.0
var _frame: int = 0
var _on_out: Callable
var _body: Sprite2D
var _shadow: Sprite2D
var _col: CollisionShape2D
var _from_egg: bool = false
var _golden: bool = false


static func spawn(tree: SceneTree, at: Vector2, from_egg: bool = false, on_out: Callable = Callable(), golden: bool = false) -> Chick:
	var c := Chick.new()
	c._from_egg = from_egg
	c._golden = golden
	c._on_out = on_out
	var parent := tree.get_first_node_in_group("entity_layer")
	if parent == null:
		parent = tree.current_scene
	if parent == null:
		return c
	# Adding a CollisionShape2D inside a physics query (body_entered) errors.
	if Engine.is_in_physics_frame():
		parent.add_child.call_deferred(c)
		c.set_deferred("global_position", at)
	else:
		parent.add_child(c)
		c.global_position = at
	return c


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("chicks")
	if _golden:
		add_to_group("golden_chicks")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 4
	z_index = 4
	_shadow = Sprite2D.new()
	if ResourceLoader.exists(SHADOW):
		_shadow.texture = load(SHADOW) as Texture2D
	_shadow.z_index = -2
	_shadow.position = Vector2(0, 10)
	_shadow.scale = Vector2(0.45, 0.28)
	_shadow.modulate = Color(0.08, 0.1, 0.16, 0.45)
	add_child(_shadow)
	_body = Sprite2D.new()
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body.centered = true
	_paint(0)
	add_child(_body)
	_col = CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 9.0
	_col.shape = sh
	add_child(_col)
	hp = Tuning.data.chick_hp if Tuning.data else 6.0
	if data:
		hp = data.max_hp
	_frame_t = randf()


func configure(p_data: EnemyData, on_out: Callable) -> void:
	data = p_data
	_on_out = on_out
	_dead = false
	visible = true
	hp = p_data.max_hp if p_data else (Tuning.data.chick_hp if Tuning.data else 6.0)
	var lv := Game.current_level
	if lv and lv.test_level:
		hp *= lv.hp_mult
	set_physics_process(true)


func is_targetable() -> bool:
	return not _dead and _iframes <= 0.0


func is_elite() -> bool:
	return false


func _nudge(from: Vector2, impulse: float) -> void:
	var dir := global_position - from
	if dir.length_squared() < 0.0001:
		dir = Vector2.RIGHT.rotated(randf() * TAU)
	else:
		dir = dir.normalized()
	_knock = dir * minf(impulse, KNOCK_MAX)


func apply_knockback(impulse: Vector2) -> void:
	if impulse.length_squared() < 0.0001:
		return
	_knock = (_knock + impulse).limit_length(KNOCK_MAX)


func apply_slow(remain: float, duration: float, vuln: float = 1.0) -> void:
	_slow_left = maxf(_slow_left, duration)
	_slow_remain = minf(_slow_remain, clampf(remain, 0.2, 1.0))
	_vuln = maxf(_vuln, vuln)
	Foes.slime(self, duration)


func abduct(instant: bool = false) -> void:
	if _dead or _abducted:
		return
	_abducted = true
	_iframes = 9.0
	_award()
	set_physics_process(false)
	if instant:
		_die()
		return
	AudioMgr.play_at(&"beam", global_position, 0.08, -8.0)
	AudioMgr.play_at(&"chicken_cluck", global_position, 0.1, -8.0)
	Vfx.sparks(global_position, 3)
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + Vector2(0, -56), 0.2)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(self, "scale", Vector2(0.3, 1.2), 0.2)
	tw.tween_callback(_die)


func take_hit(amount: float, from: Vector2, _chained: bool = false, _effect: StringName = &"", _status: Dictionary = {}) -> void:
	if _dead or _iframes > 0.0:
		return
	amount = Game.outgoing_hit(self, amount, _status)
	hp = maxf(hp - amount * _vuln, 0.0)
	_flash = 0.05
	_nudge(from, KNOCK_HIT)
	Vfx.damage_number(global_position + Vector2(0, -10), amount, false)
	Vfx.sparks(global_position, 2)
	if hp > 0.0:
		return
	_award_gem()
	_die()


func _award() -> void:
	var xp := Tuning.data.chick_xp if Tuning.data else 3.0
	if data and data.xp_value > 0:
		xp = float(data.xp_value)
	Game.add_run_xp(xp)
	Game.register_kill()


func _award_gem() -> void:
	var xp := Tuning.data.chick_xp if Tuning.data else 3.0
	if data and data.xp_value > 0:
		xp = float(data.xp_value)
	XpGem.spawn(get_tree(), global_position + Vector2(0, -4), xp)
	Game.register_kill()
	AudioMgr.play_at(&"chicken_cluck", global_position, 0.12, -6.0)
	AudioMgr.play_at(&"kill_pop", global_position, 0.06, -8.0)


func _die() -> void:
	if _dead:
		return
	_dead = true
	visible = false
	set_physics_process(false)
	if _on_out.is_valid():
		_on_out.call(self)
	queue_free()


func _paint(i: int) -> void:
	var path: String = RUN[clampi(i, 0, RUN.size() - 1)]
	if ResourceLoader.exists(path):
		_body.texture = load(path) as Texture2D


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _iframes > 0.0:
		_iframes = maxf(_iframes - delta, 0.0)
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		modulate = Color(1.6, 1.5, 1.3)
	else:
		modulate = Color.WHITE
	_frame_t += delta * 10.0
	if _frame_t >= 1.0:
		_frame_t = 0.0
		_frame = (_frame + 1) % RUN.size()
		_paint(_frame)
	var spd := Tuning.data.chick_speed if Tuning.data else 118.0
	if data:
		spd = data.move_speed
	var lv := Game.current_level
	if lv:
		spd *= lv.speed_mult
	_slow_left = maxf(_slow_left - delta, 0.0)
	if _slow_left <= 0.0:
		_slow_remain = 1.0
		_vuln = 1.0
	else:
		spd *= _slow_remain
	var player := Game.player
	var wish := Vector2.ZERO
	if player and is_instance_valid(player):
		wish = player.global_position - global_position
		if wish.length_squared() > 4.0:
			wish = wish.normalized()
		wish = wish.rotated(sin(Time.get_ticks_msec() * 0.012 + float(get_instance_id() % 17)) * 0.45)
	_walk = _walk.move_toward(wish * spd, 520.0 * delta)
	_knock = _knock.move_toward(Vector2.ZERO, KNOCK_DECAY * delta)
	if _knock.length() > KNOCK_MAX:
		_knock = _knock.limit_length(KNOCK_MAX)
	velocity = _walk + _knock
	move_and_slide()
	if _body and wish.x != 0.0:
		_body.flip_h = wish.x < 0.0
	_touch_cd = maxf(_touch_cd - delta, 0.0)
	if player and is_instance_valid(player) and player.has_method("is_alive") and player.is_alive():
		if _touch_cd <= 0.0 and global_position.distance_to(player.global_position) < 16.0:
			_touch_cd = 0.55
			player.take_damage(1.0, global_position)
