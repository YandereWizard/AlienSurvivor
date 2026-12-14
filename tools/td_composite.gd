extends SceneTree
## Places the host and client viewport shots side by side.


func _init() -> void:
	var host_path := "/tmp/td_host.png"
	var client_path := "/tmp/td_client.png"
	var out_path := "/opt/cursor/artifacts/td_two_players.png"
	for arg in OS.get_cmdline_user_args():
		var text := String(arg)
		if text.begins_with("--host="):
			host_path = text.trim_prefix("--host=")
		elif text.begins_with("--client="):
			client_path = text.trim_prefix("--client=")
		elif text.begins_with("--out="):
			out_path = text.trim_prefix("--out=")
	var host := Image.load_from_file(host_path)
	var client := Image.load_from_file(client_path)
	if host == null or client == null:
		push_error("missing %s or %s" % [host_path, client_path])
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
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	out.save_png(out_path)
	print("COMPOSITE OK")
	quit(0)
