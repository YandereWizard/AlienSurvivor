extends Node
## Autoload `HitStop` — coalesced frame freeze for kills / big hits only.
## Uses Engine.time_scale and real (unscaled) time so 40–70ms stays honest.

var _left_ms: float = 0.0
var _active: bool = false
var _saved_scale: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if not _active:
		return
	# delta is already scaled; recover real milliseconds via time_scale.
	var real_ms := delta * 1000.0
	if Engine.time_scale > 0.0001:
		real_ms = (delta / Engine.time_scale) * 1000.0
	_left_ms -= real_ms
	if _left_ms <= 0.0:
		Engine.time_scale = _saved_scale
		_active = false
		_left_ms = 0.0


func freeze_ms(ms: float) -> void:
	if ms <= 0.0:
		return
	if get_tree().paused:
		return
	if not _active:
		_saved_scale = Engine.time_scale if Engine.time_scale > 0.2 else 1.0
		_active = true
		Engine.time_scale = Tuning.data.hitstop_timescale
	_left_ms = maxf(_left_ms, ms)


func freeze_kill() -> void:
	freeze_ms(Tuning.data.hitstop_kill_ms)
	AudioMgr.play(&"hit_thump", 0.04, -4.0)
	AudioMgr.duck(0.42, 0.45)


func freeze_big_hit() -> void:
	freeze_ms(Tuning.data.hitstop_big_hit_ms)


func cancel() -> void:
	if _active:
		Engine.time_scale = 1.0
	_active = false
	_left_ms = 0.0
	_saved_scale = 1.0
