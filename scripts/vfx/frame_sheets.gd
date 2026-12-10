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
