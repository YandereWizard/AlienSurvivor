class_name TdCharacterDef
extends Resource
## Playable battlefield character. Companions are defined here and stay
## playable = false until they have an active ability.

@export var id: StringName = &"pebble"
@export var display_name: String = "Pebble-9"
@export var blurb: String = ""
@export var playable: bool = true
@export var max_hp: float = 5.0
@export var speed: float = 168.0
@export var weapon_id: StringName = &"zapper"
@export var ability_id: StringName = &""
@export var shot_range: float = 210.0
@export var shot_damage: float = 9.0
@export var shot_interval: float = 0.34
@export var shot_speed: float = 860.0
@export var frames_folder: String = "res://art/characters/pebble9"
@export var body_idle_stem: String = "body_idle"
@export var body_idle_frames: int = 4
@export var body_walk_stem: String = "body_walk"
@export var body_walk_frames: int = 6
@export var face_texture: String = ""
@export var glass_texture: String = ""
@export var gun_texture: String = ""
@export var gun_scale: float = 0.69
@export var canvas: Vector2 = Vector2(192, 192)
@export var anchor: Vector2 = Vector2(96, 190)
@export var art_scale: float = 0.5
@export var composite_head: bool = true
