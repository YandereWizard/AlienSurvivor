extends SceneTree
## Places the host and client viewport shots side by side.


func _init() -> void:
	var host := Image.load_from_file("/tmp/td_host.png")
	var client := Image.load_from_file("/tmp/td_client.png")
	if host == null or client == null:
		push_error("missing /tmp/td_host.png or /tmp/td_client.png")
		quit(1)
		return
	var width := 640
	var height := 360
	host.resize(width, height, Image.INTERPOLATE_NEAREST)
	client.resize(width, height, Image.INTERPOLATE_NEAREST)
	var out := Image.create(width * 2 + 8, height, false, Image.FORMAT_RGBA8)
	out.fill(Color("25354C"))
	out.blit_rect(host, Rect2i(0, 0, width, height), Vector2i(0, 0))
	out.blit_rect(client, Rect2i(0, 0, width, height), Vector2i(width + 8, 0))
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	out.save_png("/opt/cursor/artifacts/td_two_players.png")
	print("COMPOSITE OK")
	quit(0)
