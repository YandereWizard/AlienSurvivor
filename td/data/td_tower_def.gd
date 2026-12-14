class_name TdTowerDef
extends Resource
## Tower numbers and which existing art a later milestone should borrow.
## Placement, targeting, and firing are not in this milestone.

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
