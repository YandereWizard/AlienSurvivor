class_name TdEnemyDef
extends Resource
## Path enemy. child_id / child_count is the split chain: children spawn at
## the death spot, offset sideways, and keep the parent's path progress.

@export var id: StringName = &"farmer"
@export var display_name: String = "Pitchfork Farmer"
@export var max_hp: float = 72.0
@export var speed: float = 78.0
@export var core_damage: float = 8.0
@export var gold: int = 5
@export var xp: int = 4
@export var touch_dps: float = 8.0
@export var armor: float = 0.0
@export var elite: bool = false
@export var frames_folder: String = "res://art/characters/farmer"
@export var frame_stem: String = "run"
@export var frame_count: int = 6
@export var frame_fps: float = 10.0
@export var canvas: Vector2 = Vector2(234, 316)
@export var anchor: Vector2 = Vector2(117, 273)
@export var art_scale: float = 0.32
@export var child_id: StringName = &""
@export var child_count: int = 0
