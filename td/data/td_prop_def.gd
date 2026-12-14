class_name TdPropDef
extends Resource
## Farm prop. Empty texture_path is collision only (the core footprint).

@export var texture_path: String = ""
@export var position: Vector2 = Vector2.ZERO
@export var sprite_scale: float = 0.25
@export var blocked: PackedVector2Array = PackedVector2Array()
