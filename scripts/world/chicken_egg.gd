class_name ChickenEgg
extends CharacterBody2D
## Destructible Cluck egg. Age scales hatch count. Sweep-safe.

const TEX := [
	"res://art/characters/chicken/egg.png",
	"res://art/characters/chicken/egg_crack_1.png",
	"res://art/characters/chicken/egg_crack_2.png",
	"res://art/characters/chicken/egg_crack_3.png",
	"res://art/characters/chicken/egg_crack_4.png",
]

var hp: float = 8.0
var _age: float = 0.0
var _life: float = 6.0
var _t: float = 0.0
var _hatched: bool = false
var _hatch_emitted: bool = false
var _flash: float = 0.0
var _body: Sprite2D
var _glow: Sprite2D
var _on_out: Callable
var _stage: int = -1


static func chicks_for_age(age: float) -> int:
	var step := 1.25
	var mx := 5
	if Tuning.data:
		step = maxf(Tuning.data.chicken_egg_step, 0.05)
		mx = maxi(Tuning.data.chicken_egg_hatch_max, 1)
	return clampi(1 + int(floor(age / step)), 1, mx)


static func spawn(tree: SceneTree, at: Vector2, on_out: Callable = Callable()) -> ChickenEgg:
	var e := ChickenEgg.new()
	e._on_out = on_out
	var parent := tree.get_first_node_in_group("entity_layer")
	if parent == null:
		parent = tree.get_first_node_in_group("prop_layer")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(e)
	e.global_position = at
	return e


func _ready() -> void:
	add_to_group("chicken_egg")
	add_to_group("enemies")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 0
	z_index = 7
	hp = Tuning.data.chicken_egg_hp if Tuning.data else 8.0
	_life = Tuning.data.chicken_egg_time if Tuning.data else 6.0
	_body = Sprite2D.new()
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body.centered = true
	_body.position = Vector2(0, -10)
	add_child(_body)
	_glow = Sprite2D.new()
	if ResourceLoader.exists("res://art/vfx/ufo_glow.png"):
		_glow.texture = load("res://art/vfx/ufo_glow.png") as Texture2D
	_glow.centered = true
	_glow.position = Vector2(0, -8)
	_glow.z_index = -1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.modulate = Color(0.45, 0.9, 1.0, 0.15)
	_glow.scale = Vector2(0.22, 0.22)
	add_child(_glow)
	var sh := Sprite2D.new()
	if ResourceLoader.exists("res://art/vfx/shadow.png"):
		sh.texture = load("res://art/vfx/shadow.png") as Texture2D
	sh.position = Vector2(0, 8)
	sh.scale = Vector2(0.4, 0.22)
	sh.modulate = Color(0.08, 0.1, 0.16, 0.4)
	sh.z_index = -2
	add_child(sh)
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	col.shape = circle
	add_child(col)
	_t = randf() * TAU
	scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_paint_stage(0)


func is_targetable() -> bool:
	return not _hatched and hp > 0.0


func is_elite() -> bool:
	return false


func take_hit(amount: float, from: Vector2, _chained: bool = false, _effect: StringName = &"", _status: Dictionary = {}) -> void:
	if _hatched:
		return
	hp = maxf(hp - amount, 0.0)
	_flash = 0.08
	Vfx.damage_number(global_position + Vector2(0, -12), amount, false)
	Vfx.sparks(global_position, 2)
	_knock_visual(from)
	if hp <= 0.0:
		_begin_hatch(true)


func _knock_visual(from: Vector2) -> void:
	var d: Vector2 = global_position - from
	if d.length_squared() > 0.01:
		global_position += d.normalized() * 4.0


func _process(delta: float) -> void:
	if _hatched or get_tree().paused:
		return
	_t += delta
	_age += delta
	_life -= delta
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
	var ripe := clampf(_age / maxf(Tuning.data.chicken_egg_time if Tuning.data else 6.0, 0.2), 0.0, 1.0)
	var wob := 0.12 + ripe * 0.38
	var bob := 1.2 + ripe * 2.4
	if _body:
		_body.rotation = sin(_t * (7.0 + ripe * 8.0)) * wob
		_body.position.y = -10 + sin(_t * (9.0 + ripe * 6.0)) * bob
		if _flash > 0.0:
			_body.modulate = Color(1.7, 1.55, 1.35)
		else:
			_body.modulate = Color(1.0, 1.0, 1.0).lerp(Color(0.85, 1.05, 1.15), ripe * 0.55)
	if _glow:
		var pulse := 0.12 + ripe * 0.55 + 0.08 * sin(_t * 6.0)
		_glow.modulate = Color(0.5, 0.92, 1.0, pulse)
		_glow.scale = Vector2.ONE * (0.2 + ripe * 0.28)
	_paint_stage(chicks_for_age(_age) - 1)
	queue_redraw()
	if _life <= 0.0:
		_begin_hatch(false)


func _draw() -> void:
	if _hatched:
		return
	var ripe := clampf(_age / maxf(Tuning.data.chicken_egg_time if Tuning.data else 6.0, 0.2), 0.0, 1.0)
	var r := 16.0 + ripe * 6.0
	draw_arc(Vector2(0, -8), r, -PI * 0.5, -PI * 0.5 + TAU * ripe, 28, Color(0.55, 0.91, 1.0, 0.35 + ripe * 0.45), 2.0, true)


func _paint_stage(i: int) -> void:
	var idx := clampi(i, 0, TEX.size() - 1)
	if idx == _stage:
		return
	_stage = idx
	var path: String = TEX[idx]
	if not ResourceLoader.exists(path):
		path = TEX[0]
	if _body and ResourceLoader.exists(path):
		_body.texture = load(path) as Texture2D


func _begin_hatch(smashed: bool) -> void:
	if _hatched:
		return
	_hatched = true
	if Engine.is_in_physics_frame():
		call_deferred("_hatch", smashed)
	else:
		_hatch(smashed)


func _hatch(smashed: bool) -> void:
	if _hatch_emitted:
		return
	_hatch_emitted = true
	set_physics_process(false)
	set_process(false)
	visible = false
	AudioMgr.play_at(&"egg_hatch", global_position, 0.06, -6.0)
	Vfx.sparks(global_position, 4 if smashed else 6)
	Vfx.smoke(global_position, 2)
	var want := chicks_for_age(_age)
	var babies := 0
	var cap := 10
	if get_tree():
		babies = get_tree().get_nodes_in_group("chicks").size()
	if Tuning.data:
		cap = Tuning.data.chicken_baby_cap
	var n := mini(want, maxi(cap - babies, 0))
	var chick_data := load("res://data/enemies/chick.tres") as EnemyData
	for i in n:
		var ang := TAU * float(i) / float(maxi(n, 1))
		var at := global_position + Vector2.RIGHT.rotated(ang) * (10.0 if n > 1 else 0.0)
		var chick := Chick.spawn(get_tree(), at, true, _on_out)
		if chick.data == null and chick_data:
			chick.configure(chick_data, _on_out)
	queue_free()
