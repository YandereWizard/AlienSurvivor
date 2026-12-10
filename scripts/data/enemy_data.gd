class_name EnemyData
extends Resource
## Slot-in enemy definition. New enemies copy this resource, swap art, and
## optionally supply a custom damage profile.

@export var id: StringName = &"farmer"
@export var display_name: String = "Pitchfork Farmer"
@export var scene_path: String = "res://scenes/entities/farmer.tscn"
@export var frames_folder: String = "res://art/characters/farmer"
@export var max_hp: float = 72.0
@export var move_speed: float = 76.0
@export var limp_speed: float = 46.0
@export var attack_damage: float = 14.0
@export var attack_range: float = 58.0
@export var windup_time: float = 0.42
@export var swing_time: float = 0.20
@export var attack_cooldown: float = 0.90
@export var radius: float = 14.0
@export var separation_radius: float = 30.0
@export var xp_value: int = 1
@export var damage_profile: DamageProfile
