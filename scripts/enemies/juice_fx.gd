class_name JuiceFx
extends Sprite2D
## Shared glass-jelly look: refraction, iridescent rim, visual-only bob.
## One ShaderMaterial for every bubble; per-instance uniforms carry phase/velocity.

const SHADER := preload("res://shaders/juice_bubble.gdshader")

static var _mat: ShaderMaterial
static var _headless: bool = false
static var _inited: bool = false

var phase: float = 0.0
var bob_freq: float = 2.2
var bob_amp: float = 1.6
var cluster_jiggle: float = 0.0


static func _boot() -> void:
	if _inited:
		return
	_inited = true
	_headless = DisplayServer.get_name() == "headless"
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER


func _ready() -> void:
	_boot()
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = _mat
	if phase == 0.0:
		phase = randf() * TAU
	bob_freq = 1.85 + randf() * 0.85
	bob_amp = 1.15 + randf() * 0.9
	_push(Vector2.ZERO)


func bind_motion(vel: Vector2) -> void:
	if not _inited:
		_boot()
		material = _mat
	_push(vel)


func _push(vel: Vector2) -> void:
	set_instance_shader_parameter("velocity", vel)
	set_instance_shader_parameter("phase", phase)
	set_instance_shader_parameter("bob_freq", bob_freq)
	set_instance_shader_parameter("bob_amp", bob_amp)
	set_instance_shader_parameter("iridescence", 1.0)
	set_instance_shader_parameter("refraction", 0.0 if _headless else 0.012)
	set_instance_shader_parameter("use_screen", 0.0 if _headless else 1.0)
	set_instance_shader_parameter("cluster_jiggle", cluster_jiggle)
