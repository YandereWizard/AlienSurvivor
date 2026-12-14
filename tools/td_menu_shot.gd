extends Node
## Saves the front menu and the classic submenu.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var title := (load("res://scenes/ui/title.tscn") as PackedScene).instantiate()
	add_child(title)
	await _frames(8)
	await _shot("/opt/cursor/artifacts/td_main_menu.png")
	title.open_legacy()
	await _frames(4)
	await _shot("/opt/cursor/artifacts/td_legacy_menu.png")
	print("TD_MENU_SHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for %s" % path)
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png(path)
	print("TD_SHOT %s" % path)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame
