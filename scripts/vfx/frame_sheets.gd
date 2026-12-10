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
		sf.add_animation(anim)
		sf.set_animation_speed(anim, fps)
		var looping := true
		if loop_overrides.has(anim):
			looping = bool(loop_overrides[anim])
		sf.set_animation_loop(anim, looping)
		for i in count:
			var path := "%s/%s_%d.png" % [folder, anim, i]
			if ResourceLoader.exists(path):
				sf.add_frame(anim, load(path) as Texture2D)
	return sf
