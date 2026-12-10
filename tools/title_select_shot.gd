extends Node
## Title screen with campaign levels + TEST row.

const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(ART)
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		print("TITLE SELECT SHOT TIMEOUT")
		get_tree().quit(0)
	)
	call_deferred("_go")


func _go() -> void:
	Meta.reset_all()
	var title := (load("res://scenes/ui/title.tscn") as PackedScene).instantiate()
	add_child(title)
	print("TITLE SELECT frames")
	await _frames(10)
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			img.save_png("%s/level_select.png" % OUT)
			img.save_png("%s/level_select.png" % ART)
			print("SHOT level_select")
	print("TITLE SELECT SHOT DONE")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
