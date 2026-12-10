class_name ChickenEgg
extends Node2D
## Short incubation, then a baby chick. Sweep-safe.

const TEX := "res://art/characters/chicken/egg.png"

var _left: float = 2.2
var _t: float = 0.0
var _hatched: bool = false
var _body: Sprite2D
var _on_out: Callable


static func spawn(tree: SceneTree, at: Vector2, on_out: Callable = Callable()) -> ChickenEgg:
	var e := ChickenEgg.new()
	e._on_out = on_out
	var parent := tree.get_first_node_in_group("prop_layer")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(e)
	e.global_position = at
	return e


func _ready() -> void:
	add_to_group("chicken_egg")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 7
	_left = Tuning.data.chicken_egg_time if Tuning.data else 2.2
	_body = Sprite2D.new()
	if ResourceLoader.exists(TEX):
		_body.texture = load(TEX) as Texture2D
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body.centered = true
	_body.position = Vector2(0, -10)
	add_child(_body)
	var sh := Sprite2D.new()
	if ResourceLoader.exists("res://art/vfx/shadow.png"):
		sh.texture = load("res://art/vfx/shadow.png") as Texture2D
	sh.position = Vector2(0, 8)
	sh.scale = Vector2(0.4, 0.22)
	sh.modulate = Color(0.08, 0.1, 0.16, 0.4)
	sh.z_index = -1
	add_child(sh)
	_t = randf() * TAU
	scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _hatched or get_tree().paused:
		return
	_t += delta
	_left -= delta
	if _body:
		_body.rotation = sin(_t * 7.0) * 0.12
		_body.position.y = -10 + sin(_t * 9.0) * 1.2
		if _left < 0.6:
			_body.modulate = Color(1.15, 1.05, 0.9)
	if _left <= 0.0:
		_hatch()


func _hatch() -> void:
	if _hatched:
		return
	_hatched = true
	AudioMgr.play_at(&"egg_hatch", global_position, 0.06, -6.0)
	Vfx.sparks(global_position, 4)
	Vfx.smoke(global_position, 2)
	var babies := get_tree().get_nodes_in_group("chicks").size()
	var cap := Tuning.data.chicken_baby_cap if Tuning.data else 6
	if babies < cap:
		var chick := Chick.spawn(get_tree(), global_position + Vector2(randf_range(-8, 8), 4), true, _on_out)
		if chick.data == null:
			var d := load("res://data/enemies/chick.tres") as EnemyData
			if d:
				chick.configure(d, _on_out)
	visible = false
	queue_free()
