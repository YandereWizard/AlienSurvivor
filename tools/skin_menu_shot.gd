extends Node

var _title: Node
var _t: float = 0.0
var _step: int = 0


func _ready() -> void:
	Game.set_skin(&"pebble")
	_title = (load("res://scenes/ui/title.tscn") as PackedScene).instantiate()
	add_child(_title)


func _process(delta: float) -> void:
	_t += delta
	if _step == 0 and _t > 0.5:
		_save("/tmp/menu_pebble.png")
		_title.choose_skin(&"quill")
		_step = 1
		_t = 0.0
	elif _step == 1 and _t > 0.6:
		_save("/tmp/menu_quill.png")
		get_tree().quit()


func _save(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("saved ", path)
