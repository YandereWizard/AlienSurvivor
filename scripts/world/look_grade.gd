class_name LookGrade
extends Node2D
## Per-level color grade, ambient vignette particles, cheap bloom-less atmosphere.

const GRADE := {
	&"level_1": Color(1.08, 0.98, 0.86), ## warm afternoon
	&"level_2": Color(1.14, 0.90, 0.64), ## golden hour
	&"level_3": Color(0.74, 0.80, 1.10), ## dusk
	&"test_farmers": Color(1.08, 0.98, 0.86),
	&"test_chickens": Color(1.14, 0.90, 0.64),
	&"test_orbs": Color(0.92, 0.88, 1.12),
}
const AMBIENT := {
	&"level_1": {"tex": "res://art/vfx/pollen.png", "col": Color("F3C75E"), "count": 8, "grav": Vector2(6, 8)},
	&"level_2": {"tex": "res://art/vfx/leaf.png", "col": Color("EF765E"), "count": 7, "grav": Vector2(12, 18)},
	&"level_3": {"tex": "res://art/vfx/firefly.png", "col": Color("8CE8FF"), "count": 9, "grav": Vector2(0, -6)},
	&"test_farmers": {"tex": "res://art/vfx/pollen.png", "col": Color("F3C75E"), "count": 8, "grav": Vector2(6, 8)},
	&"test_chickens": {"tex": "res://art/vfx/leaf.png", "col": Color("EF765E"), "count": 7, "grav": Vector2(12, 18)},
	&"test_orbs": {"tex": "res://art/vfx/firefly.png", "col": Color("F48FB1"), "count": 9, "grav": Vector2(0, -4)},
}

var _mod: CanvasModulate
var _dust: CPUParticles2D


func apply(level_id: StringName) -> void:
	add_to_group("look_grade")
	if _mod == null:
		_mod = CanvasModulate.new()
		_mod.name = "LookMod"
		add_child(_mod)
	_mod.color = GRADE.get(level_id, GRADE[&"level_1"])
	_build_ambient(level_id)


func _build_ambient(level_id: StringName) -> void:
	if _dust:
		_dust.queue_free()
		_dust = null
	var spec: Dictionary = AMBIENT.get(level_id, AMBIENT[&"level_1"])
	_dust = CPUParticles2D.new()
	_dust.name = "Ambient"
	_dust.emitting = true
	_dust.amount = int(spec.get("count", 8))
	_dust.lifetime = 4.2
	_dust.preprocess = 1.6
	_dust.explosiveness = 0.0
	_dust.randomness = 0.7
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(520, 320)
	_dust.direction = Vector2(0.4, -0.2)
	_dust.spread = 80.0
	_dust.gravity = spec.get("grav", Vector2(4, 10))
	_dust.initial_velocity_min = 6.0
	_dust.initial_velocity_max = 18.0
	_dust.scale_amount_min = 0.45
	_dust.scale_amount_max = 0.9
	_dust.color = spec.get("col", Color.WHITE)
	var path := String(spec.get("tex", ""))
	if path != "" and ResourceLoader.exists(path):
		_dust.texture = load(path) as Texture2D
	_dust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dust.z_index = 6
	_dust.local_coords = false
	_dust.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_dust)


func hush() -> void:
	if _dust:
		_dust.emitting = false


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and _dust:
		_dust.global_position = cam.global_position
		_dust.emitting = Game.is_run_active and not Game.is_dead and not Game.run_cleared
