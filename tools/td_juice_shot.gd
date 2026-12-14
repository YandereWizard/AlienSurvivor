extends Node
## Boots a real solo match and records a mid-wave. There is no debug overlay.
##   godot --path . res://tools/td_juice_shot.tscn -- --cap-map=one_lane --cap-out=/tmp/td_pop_lane

func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var map := "one_lane"
	var out := "/tmp/td_pop_lane"
	var sort := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cap-map="):
			map = arg.trim_prefix("--cap-map=")
		elif arg.begins_with("--cap-out="):
			out = arg.trim_prefix("--cap-out=")
		elif arg == "--cap-sort":
			sort = true
	if sort:
		TdNet.sort_probe = out
	else:
		TdNet.juice_capture = out
	TdNet.apply_map(map)
	var err := TdNet.host(24671)
	if err != OK:
		printerr("TD_JUICE_SHOT host failed")
		get_tree().quit(1)
		return
	TdNet.travel_to_match(map)
