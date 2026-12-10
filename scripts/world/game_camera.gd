class_name GameCamera
extends Camera2D

var _follow: Node2D
var _base_zoom := Vector2(1.35, 1.35)


func _ready() -> void:
	enabled = true
	# Built-in smoothing at 8 felt like ice; lerp ourselves with a tight exponential, no overshoot.
	position_smoothing_enabled = false
	drag_horizontal_enabled = false
	drag_vertical_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	zoom = _base_zoom
	Vfx.camera = self
	ignore_rotation = true


func punch(amount: float = 0.1) -> void:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "zoom", _base_zoom * (1.0 + amount), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "zoom", _base_zoom, 0.28).set_trans(Tween.TRANS_SINE)


func follow(node: Node2D) -> void:
	_follow = node
	if _follow and is_instance_valid(_follow):
		global_position = _follow.global_position


func _physics_process(delta: float) -> void:
	if _follow == null or not is_instance_valid(_follow):
		return
	var target := _follow.global_position
	var k := 1.0 - exp(-28.0 * delta)
	global_position = global_position.lerp(target, k)
	if global_position.distance_squared_to(target) < 0.25:
		global_position = target
