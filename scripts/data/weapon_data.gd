class_name WeaponData
extends Resource
## Slot-in weapon. Three paths × five data-driven tiers. `max_path_sum` is the
## 6-pick cap across all paths. `epic` is a bonus card with path prerequisites.

@export var id: StringName = &"zapper"
@export var display_name: String = "Zapper"
@export var blurb: String = "A tiny teal pistol."
@export var enabled: bool = true
@export var exclusive_group: StringName = &""
@export var projectile_scene: String = "res://scenes/entities/bolt.tscn"
@export var hold_sprite: String = ""
## Discoverable held-weapon prop (Pebble main / companion extras). Not wired into gameplay drawing yet.
## Empty string = no physical gun (see `presentation`).
@export var held_sprite: String = ""
## How the companion presents this weapon. Empty = hold `held_sprite`.
## `hand_to_forehead` = psychic pose + violet aura (Telekinesis).
@export var presentation: String = ""
## Companion division: &"support", &"firepower", or &"psychic".
@export var division: StringName = &"firepower"
@export var emitter_sprite: String = ""
@export var icon: String = ""
@export var idle_frames_folder: String = ""
@export var idle_stem: String = "idle"
@export var idle_count: int = 0
@export var idle_fps: float = 8.0
@export var fire_frames_folder: String = ""
@export var fire_stem: String = "fire"
@export var fire_count: int = 0
@export var fire_fps: float = 14.0
@export var muzzle_flash: String = ""
@export var arc_texture: String = ""
@export var muzzle_offset: Vector2 = Vector2(53.6, -16.5)
@export var hold_scale: float = 0.69
@export var muzzle_flash_stem: String = "muzzle_flash"
@export var muzzle_flash_count: int = 4
@export var muzzle_flash_fps: float = 24.0
@export var impact_stem: String = "impact_spark"
@export var impact_count: int = 5
@export var chain_fork_stem: String = "chain_fork"
@export var chain_fork_count: int = 3
@export var arc_stem: String = "arc"
@export var arc_count: int = 4
@export var kill_effect_id: StringName = &"electric"
@export var evolution_id: StringName = &""
@export var max_path_sum: int = 6
@export var base_damage: float = 9.0
@export var base_fire_rate: float = 3.4
@export var base_range: float = 290.0
@export var base_speed: float = 560.0
@export var base_chain: int = 0
@export var base_drones: int = 0
@export var base_pierce: int = 0
@export var paths: Array[WeaponPath] = []
@export var epic: WeaponEpic


func path_by_id(path_id: StringName) -> WeaponPath:
	for p in paths:
		if p and p.id == path_id:
			return p
	return null
