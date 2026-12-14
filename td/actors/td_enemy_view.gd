class_name TdEnemyView
extends Node2D
## Draws a host-simulated path enemy. Position comes from path progress,
## so both peers share the same curve and the same replicated progress.

var enemy_id: int = 0
var _session: TdSession
var _body: AnimatedSprite2D
var _visual: Node2D
var _facing: float = 1.0


func setup(id: int, session: TdSession) -> void:
	enemy_id = id
	_session = session
	z_index = 1
	var st: Dictionary = session.enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	if data == null:
		return
	_visual = Node2D.new()
	_visual.scale = Vector2(data.art_scale, data.art_scale)
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_visual)
	_body = AnimatedSprite2D.new()
	_body.sprite_frames = FrameSheets.from_folder(data.frames_folder, {
		"run": [data.frame_count, data.frame_fps, data.frame_stem],
	})
	if _body.sprite_frames.has_animation("run"):
		_body.play("run")
	FrameSheets.apply_feet(_body, data.canvas, data.anchor)
	_visual.add_child(_body)
	if ResourceLoader.exists("res://art/vfx/shadow.png"):
		var shadow := Sprite2D.new()
		shadow.texture = load("res://art/vfx/shadow.png")
		shadow.position = Vector2(0, 6)
		shadow.scale = Vector2(1.6, 0.6)
		shadow.modulate = Color(0.08, 0.1, 0.16, 0.45)
		shadow.z_index = -1
		add_child(shadow)
		move_child(shadow, 0)


func _process(_delta: float) -> void:
	if _session == null or not _session.enemies.has(enemy_id):
		return
	var st: Dictionary = _session.enemies[enemy_id]
	var path_index := int(st["path"])
	var progress := float(st["progress"])
	position = _session.sample(path_index, progress)
	var dir := _session.heading(path_index, progress)
	if absf(dir.x) > 0.02:
		_facing = signf(dir.x)
	if _visual:
		_visual.scale.x = absf(_visual.scale.x) * _facing
