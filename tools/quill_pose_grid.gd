extends Node
## Renders Quill the way the match draws him: body, face, glass, and zapper.
## Walk frames, both facings, a shot, the surge, the hurt flash, and the downed turn.

const OUT := "/tmp/quill_pose_grid.png"
const SCALE := 2
const CELL := Vector2(220, 250)


func _ready() -> void:
	var cols := 6
	var rows := 4
	var vp := SubViewport.new()
	vp.size = Vector2i(int(CELL.x * cols * SCALE), int(CELL.y * rows * SCALE))
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.snap_2d_transforms_to_pixel = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var world := Node2D.new()
	world.scale = Vector2(SCALE, SCALE)
	vp.add_child(world)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.12, 0.16)
	bg.size = CELL * Vector2(cols, rows)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(bg)
	var skin := SkinCatalog.get_skin(&"quill")
	var col := 0
	var row := 0
	for frame in 6:
		_cell(world, skin, col, row, frame, 1.0, "walk %d  right" % frame, false, false, false)
		col += 1
	col = 0
	row = 1
	for frame in 6:
		_cell(world, skin, col, row, frame, -1.0, "walk %d  left" % frame, false, false, false)
		col += 1
	_cell(world, skin, 0, 2, 0, 1.0, "idle  right", false, false, false, true)
	_cell(world, skin, 1, 2, 0, -1.0, "idle  left", false, false, false, true)
	_cell(world, skin, 2, 2, 0, 1.0, "fire  right", true, false, false, true)
	_cell(world, skin, 3, 2, 0, -1.0, "fire  left", true, false, false, true)
	_cell(world, skin, 4, 2, 0, 1.0, "hurt flash", false, false, true, true)
	_cell(world, skin, 5, 2, 0, 1.0, "downed", false, true, false, true)
	_cell(world, skin, 0, 3, 0, -1.0, "downed  left", false, true, false, true)
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(OUT)
	print("TD_POSE_GRID ", OUT)
	_save_ability(skin)
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var ability_vp := get_node("Ability") as SubViewport
	ability_vp.get_texture().get_image().save_png("/tmp/quill_ability.png")
	print("TD_POSE_ABILITY /tmp/quill_ability.png")
	get_tree().quit(0)


func _save_ability(skin: AlienSkin) -> void:
	var vp := SubViewport.new()
	vp.name = "Ability"
	vp.size = Vector2i(1100, 560)
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.snap_2d_transforms_to_pixel = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var world := Node2D.new()
	vp.add_child(world)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.12, 0.16)
	bg.size = Vector2(1100, 560)
	world.add_child(bg)
	_ability_actor(world, skin, Vector2(340, 430), 1.0, "surge right")
	_ability_actor(world, skin, Vector2(760, 430), -1.0, "surge left")


func _ability_actor(world: Node2D, skin: AlienSkin, origin: Vector2, face: float, caption: String) -> void:
	var label := Label.new()
	label.text = caption
	label.position = origin + Vector2(-80, -250)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("F3C75E"))
	world.add_child(label)
	_ring(world, origin, 220.0, 5.0, Color(0.95, 0.78, 0.28, 0.95))
	_ring(world, origin, 210.0, 2.0, Color("FFF1A8"))
	var visual := Node2D.new()
	visual.position = origin
	visual.scale = Vector2(skin.art_scale * face, skin.art_scale)
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(visual)
	var body := AnimatedSprite2D.new()
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.sprite_frames = FrameSheets.from_folder(skin.frames_folder, {
		"idle": [skin.body_idle_frames, 6.0, skin.body_idle_stem],
	})
	body.animation = &"idle"
	body.frame = 0
	body.pause()
	FrameSheets.apply_feet(body, skin.canvas, skin.anchor)
	visual.add_child(body)
	var face_spr := Sprite2D.new()
	face_spr.texture = load(skin.face_cute)
	face_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	FrameSheets.apply_feet(face_spr, skin.canvas, skin.anchor)
	visual.add_child(face_spr)
	var glass := Sprite2D.new()
	glass.texture = load(skin.glass_texture)
	glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	FrameSheets.apply_feet(glass, skin.canvas, skin.anchor)
	visual.add_child(glass)
	var gun := Sprite2D.new()
	gun.texture = load("res://art/weapons/zapper/zapper.png")
	gun.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gun.centered = true
	gun.scale = Vector2(1.15, 1.15)
	var side := 1.0 if face >= 0.0 else -1.0
	gun.position = origin + Vector2(16.0 * side, -18.0)
	gun.rotation = 0.0 if side > 0.0 else PI
	gun.flip_v = side < 0.0
	world.add_child(gun)


func _ring(world: Node2D, origin: Vector2, radius: float, width: float, color: Color) -> void:
	var line := Line2D.new()
	line.width = width
	line.default_color = color
	line.closed = true
	var pts := PackedVector2Array()
	for i in 64:
		var ang := TAU * float(i) / 64.0
		pts.append(origin + Vector2(cos(ang), sin(ang)) * radius)
	line.points = pts
	world.add_child(line)


func _cell(world: Node2D, skin: AlienSkin, col: int, row: int, frame: int, face: float, caption: String, firing: bool, downed: bool, hurt: bool, idle: bool = false) -> void:
	var origin := Vector2(col * CELL.x + CELL.x * 0.5, row * CELL.y + CELL.y - 78.0)
	var label := Label.new()
	label.text = caption
	label.position = Vector2(col * CELL.x + 6, row * CELL.y + 4)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("F3C75E"))
	world.add_child(label)
	var ground := Line2D.new()
	ground.width = 1.0
	ground.default_color = Color(0.35, 0.55, 0.5, 0.7)
	ground.points = PackedVector2Array([
		Vector2(col * CELL.x + 8, origin.y),
		Vector2((col + 1) * CELL.x - 8, origin.y),
	])
	world.add_child(ground)
	var visual := Node2D.new()
	visual.position = origin
	visual.scale = Vector2(skin.art_scale * face, skin.art_scale)
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if downed:
		visual.rotation = PI * 0.5
		visual.position += Vector2(4.0 * face, 4.0)
		visual.modulate = Color(0.72, 0.76, 0.82)
	elif hurt:
		visual.modulate = Color(1.0, 0.82, 0.82)
	world.add_child(visual)
	var body := AnimatedSprite2D.new()
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.sprite_frames = FrameSheets.from_folder(skin.frames_folder, {
		"idle": [skin.body_idle_frames, 6.0, skin.body_idle_stem],
		"walk": [skin.body_walk_frames, 12.0, skin.body_walk_stem],
	})
	body.animation = &"idle" if idle or downed or hurt else &"walk"
	body.frame = 0 if idle or downed or hurt else frame
	body.pause()
	FrameSheets.apply_feet(body, skin.canvas, skin.anchor)
	visual.add_child(body)
	var face_spr := Sprite2D.new()
	face_spr.texture = load(skin.face_cute)
	face_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	FrameSheets.apply_feet(face_spr, skin.canvas, skin.anchor)
	visual.add_child(face_spr)
	var glass := Sprite2D.new()
	glass.texture = load(skin.glass_texture)
	glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	FrameSheets.apply_feet(glass, skin.canvas, skin.anchor)
	visual.add_child(glass)
	if not downed:
		var gun := Sprite2D.new()
		gun.texture = load("res://art/weapons/zapper/zapper.png")
		gun.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gun.centered = true
		gun.scale = Vector2(1.15, 1.15)
		var side := 1.0 if face >= 0.0 else -1.0
		gun.position = origin + Vector2(16.0 * side, -18.0)
		gun.rotation = 0.0 if side > 0.0 else PI
		gun.flip_v = side < 0.0
		world.add_child(gun)
		if firing:
			_bolt(world, origin, side)


func _bolt(world: Node2D, origin: Vector2, side: float) -> void:
	var muzzle := origin + Vector2(18.0 * side, -28.0)
	var head := muzzle + Vector2(48.0 * side, 0)
	var tail := head - Vector2(36.0 * side, 0)
	var line := Line2D.new()
	line.width = 7.0
	line.default_color = Color("F3C75E")
	line.points = PackedVector2Array([tail, head])
	world.add_child(line)
	var core := Line2D.new()
	core.width = 3.0
	core.default_color = Color("FFF6D0")
	core.points = PackedVector2Array([tail, head])
	world.add_child(core)
	var bolt := Sprite2D.new()
	bolt.texture = load("res://art/weapons/zapper/bolt_0.png")
	bolt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bolt.position = head
	bolt.rotation = 0.0 if side > 0.0 else PI
	bolt.scale = Vector2(2.4, 2.4)
	bolt.modulate = Color("FFE7A0")
	world.add_child(bolt)


