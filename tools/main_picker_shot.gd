extends Node
## Screenshot of the title Main Weapon picker.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/pebble-shots")
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts/pebble-shots")
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	Meta.set_main_weapon(&"zapper")
	var title := (load("res://scenes/ui/title.tscn") as PackedScene).instantiate()
	add_child(title)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if title.has_method("_refresh_main_picker"):
		title._refresh_main_picker()
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			img.save_png("/tmp/pebble-shots/main_picker.png")
			img.save_png("/opt/cursor/artifacts/pebble-shots/main_picker.png")
			img.save_png("/opt/cursor/artifacts/main_picker.png")
			print("SHOT main_picker")
	print("MAIN PICKER SHOT DONE")
	get_tree().quit(0)
