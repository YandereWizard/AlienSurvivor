extends Node
## Screenshot of the Companion Upgrades screen.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	call_deferred("_go")


func _go() -> void:
	Meta.reset_all()
	Meta.level = 14
	Meta.class_points = 14
	Meta.class_points_granted = 14
	Meta.buy_class_perk(&"support", &"quick_dispatch")
	Meta.buy_class_perk(&"support", &"quick_dispatch")
	Meta.buy_class_perk(&"support", &"field_medic")
	Meta.buy_class_perk(&"firepower", &"hot_barrels")
	Meta.class_points = 8
	var ui := (load("res://scenes/ui/companion_upgrades.tscn") as PackedScene).instantiate()
	add_child(ui)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			img.save_png("/opt/cursor/artifacts/companion_upgrades.png")
			print("SHOT companion_upgrades")
	print("CLASS_PERK SHOT DONE")
	get_tree().quit(0)
