class_name FrameSheets
extends RefCounted
## Loads `name_0.png` … `name_N-1.png` from a folder into SpriteFrames.


static func from_folder(folder: String, specs: Dictionary, loop_overrides: Dictionary = {}) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	for anim in specs.keys():
		var spec: Array = specs[anim]
		var count: int = int(spec[0])
		var fps: float = float(spec[1])
		var file_stem: String = String(spec[2]) if spec.size() > 2 else String(anim)
		sf.add_animation(anim)
		sf.set_animation_speed(anim, fps)
		var looping := true
		if loop_overrides.has(anim):
			looping = bool(loop_overrides[anim])
		sf.set_animation_loop(anim, looping)
		for i in count:
			var path := "%s/%s_%d.png" % [folder, file_stem, i]
			if not ResourceLoader.exists(path) and i == 0:
				path = "%s/%s.png" % [folder, file_stem]
			if ResourceLoader.exists(path):
				sf.add_frame(anim, load(path) as Texture2D)
	return sf


static func with_inbetweens(sf: SpriteFrames, anim: StringName) -> void:
	if sf == null or not sf.has_animation(anim):
		return
	var n := sf.get_frame_count(anim)
	if n < 2:
		return
	var fps := sf.get_animation_speed(anim)
	var frames: Array[Texture2D] = []
	for i in n:
		var a: Texture2D = sf.get_frame_texture(anim, i)
		var b: Texture2D = sf.get_frame_texture(anim, (i + 1) % n)
		if a:
			frames.append(a)
		var mid: Texture2D = blend_textures(a, b, 0.5)
		if mid:
			frames.append(mid)
	sf.clear(anim)
	for tex in frames:
		sf.add_frame(anim, tex)
	sf.set_animation_speed(anim, fps * 1.85)


static func blend_textures(a: Texture2D, b: Texture2D, t: float) -> Texture2D:
	if a == null or b == null:
		return a
	var ia: Image = a.get_image()
	var ib: Image = b.get_image()
	if ia == null or ib == null:
		return a
	if ia.get_size() != ib.get_size():
		return a
	ia.convert(Image.FORMAT_RGBA8)
	ib.convert(Image.FORMAT_RGBA8)
	var w := ia.get_width()
	var h := ia.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var ca := ia.get_pixel(x, y)
			var cb := ib.get_pixel(x, y)
			if ca.a < 0.04:
				out.set_pixel(x, y, cb)
			elif cb.a < 0.04:
				out.set_pixel(x, y, ca)
			else:
				out.set_pixel(x, y, ca.lerp(cb, t))
	return ImageTexture.create_from_image(out)


static func foot_offset(canvas: Vector2, anchor: Vector2) -> Vector2:
	## For centered sprites: offset so `anchor` sits on the node origin.
	return canvas * 0.5 - anchor


static func apply_feet(spr: Node2D, canvas: Vector2, anchor: Vector2) -> void:
	if spr is Sprite2D:
		(spr as Sprite2D).centered = true
		(spr as Sprite2D).offset = foot_offset(canvas, anchor)
	elif spr is AnimatedSprite2D:
		(spr as AnimatedSprite2D).centered = true
		(spr as AnimatedSprite2D).offset = foot_offset(canvas, anchor)
