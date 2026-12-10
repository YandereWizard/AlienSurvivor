class_name GameCamera
extends Camera2D

var _follow: Node2D


func _ready() -> void:
	enabled = true
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	zoom = Vector2(1.35, 1.35)
	Vfx.camera = self
	ignore_rotation = true


func follow(node: Node2D) -> void:
	_follow = node


func _physics_process(_delta: float) -> void:
	if _follow and is_instance_valid(_follow):
		global_position = _follow.global_position
