class_name Arena
extends FarmMap
## Farm arena wrapper: builds the map for the selected level and herds cows.

const COW_SCENE := "res://scenes/entities/cow.tscn"


func _ready() -> void:
	var lv := Game.current_level
	var sz := lv.arena_size if lv else Tuning.data.arena_size
	Tuning.data.arena_size = sz
	build(sz, lv != null and lv.show_police_cars)
	if lv:
		_spawn_cows(lv.cow_count)


func _spawn_cows(count: int) -> void:
	var packed := load(COW_SCENE) as PackedScene
	if packed == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var half := size * 0.32
	for i in count:
		var c := packed.instantiate() as Node2D
		c.position = Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
		# Keep cows out of the exact spawn center.
		if c.position.length() < 180.0:
			c.position = c.position.normalized() * 220.0
		add_child(c)
