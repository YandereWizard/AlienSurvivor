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
## shield, burst, aura, split, or boss. Empty is a plain walker.
@export var ability: StringName = &""
## shield: pool. burst: speed multiplier. aura: radius px. boss: seconds between pulses.
@export var ability_a: float = 0.0
## shield: regen per second. burst: burst length. aura: heal per second. boss: telegraph seconds.
@export var ability_b: float = 0.0
## shield: regen delay. burst: gap between bursts. aura: speed bonus. boss: tower lock seconds.
@export var ability_c: float = 0.0
## Tower roles that ignore armor. Cannons are splash, tesla is chain.
@export var pierce_role: StringName = &""
@export var pierce_role_b: StringName = &""
## Boss phases trip when current HP falls to each fraction, highest first.
@export var phase_at: PackedFloat32Array = PackedFloat32Array()
@export var minion_id: StringName = &""
@export var minion_count: int = 0
@export var frames_folder: String = "res://art/characters/farmer"
@export var frame_stem: String = "run"
@export var frame_count: int = 6
@export var frame_fps: float = 10.0
@export var canvas: Vector2 = Vector2(234, 316)
@export var anchor: Vector2 = Vector2(117, 273)
@export var art_scale: float = 0.32
@export var child_id: StringName = &""
@export var child_count: int = 0
