class_name WeaponData
extends Resource
## Slot-in weapon. Three ranked `paths` replace a linear level table.
## Displayed weapon level = sum of path ranks (0–15). `evolution_id` is a hook only.

@export var id: StringName = &"zapper"
@export var display_name: String = "Zapper"
@export var blurb: String = "A tiny teal pistol."
@export var projectile_scene: String = "res://scenes/entities/bolt.tscn"
@export var hold_sprite: String = ""
@export var emitter_sprite: String = ""
@export var icon: String = ""
@export var kill_effect_id: StringName = &"electric"
@export var evolution_id: StringName = &""
@export var max_path_sum: int = 15
@export var base_damage: float = 9.0
@export var base_fire_rate: float = 3.4
@export var base_range: float = 290.0
@export var base_speed: float = 560.0
@export var base_chain: int = 0
@export var base_drones: int = 0
@export var base_pierce: int = 0
@export var paths: Array[WeaponPath] = []


func path_by_id(path_id: StringName) -> WeaponPath:
	for p in paths:
		if p and p.id == path_id:
			return p
	return null
