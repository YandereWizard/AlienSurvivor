class_name WeaponData
extends Resource
## Slot-in weapon. Five `levels` (index 0 = level 1). `evolution_id` is a hook only.

@export var id: StringName = &"zapper"
@export var display_name: String = "Zapper"
@export var blurb: String = "A tiny teal pistol."
@export var projectile_scene: String = "res://scenes/entities/bolt.tscn"
@export var hold_sprite: String = ""
@export var emitter_sprite: String = ""
@export var icon: String = ""
@export var kill_effect_id: StringName = &"electric"
@export var evolution_id: StringName = &""
@export var max_level: int = 5
@export var levels: Array[WeaponLevel] = []


func stats_at(level: int) -> WeaponLevel:
	if levels.is_empty():
		return WeaponLevel.new()
	var i := clampi(level - 1, 0, levels.size() - 1)
	return levels[i]
