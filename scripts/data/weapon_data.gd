class_name WeaponData
extends Resource
## Slot-in weapon definition. Future weapons (Probe Drone, Disintegrator, Cryo)
## get their own resource and a unique kill-effect id.

@export var id: StringName = &"zapper"
@export var display_name: String = "Zapper"
@export var damage: float = 9.0
@export var fire_rate: float = 3.4
@export var attack_range: float = 290.0
@export var projectile_speed: float = 560.0
@export var projectile_scene: String = "res://scenes/entities/bolt.tscn"
@export var hold_sprite: String = "res://art/weapons/zapper/zapper.png"
@export var chain_enabled: bool = false
@export var chain_targets: int = 2
@export var chain_range: float = 150.0
@export var chain_falloff: float = 0.72
@export var kill_effect_id: StringName = &"electric"
