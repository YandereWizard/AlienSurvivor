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
@export var role: StringName = &"melee" ## melee, gun, police
@export var gun_kind: StringName = &"" ## blunderbuss, rifle, shotgun, pistol
@export var body_variant: int = 0
@export var keep_range: float = 0.0
@export var aim_time: float = 0.5
@export var burst: int = 1
@export var pellet_count: int = 1
@export var projectile_speed: float = 220.0
@export var projectile_spread: float = 0.18
@export var gun_recoil: float = 18.0
@export var hp_scale: float = 1.0
@export var elite: bool = false
@export var bubble_layers: int = 0
@export var inner_id: StringName = &""
@export var bubble_color: Color = Color(0.45, 0.9, 1.0, 1.0)
@export var bubble_scale: float = 1.0
@export var bubble_bob: float = 10.0
