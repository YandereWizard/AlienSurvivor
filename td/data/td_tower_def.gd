class_name TdTowerDef
extends Resource
## Tower numbers and which existing art the body borrows.

@export var id: StringName = &"machine_gun"
@export var display_name: String = "Machine Gun"
@export var blurb: String = ""
@export var cost: int = 100
@export var range_px: float = 180.0
@export var damage: float = 8.0
@export var fire_rate: float = 5.0
@export var role: StringName = &"single"
@export var visual_path: String = ""
@export var effect_path: String = ""
@export var footprint: float = 20.0
@export var projectile_speed: float = 900.0
@export var splash_radius: float = 0.0
@export var chain_jumps: int = 0
@export var chain_range: float = 110.0
@export var slow_factor: float = 1.0
@export var slow_seconds: float = 0.0
@export var dot_dps: float = 0.0
@export var dot_seconds: float = 0.0
@export var upgrade_cost: int = 0
