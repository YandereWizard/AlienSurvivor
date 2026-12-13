class_name TdMapDef
extends Resource

@export var id: StringName = &"farm_test"
@export var display_name: String = "Farm Test"
@export var world_size: Vector2 = Vector2(1280, 720)
@export var core_position: Vector2 = Vector2(640, 360)
@export var spawn_points: PackedVector2Array = PackedVector2Array()
@export var paths: Array[TdPointList] = []
@export var build_areas: Array[TdPointList] = []
@export var props: Array[TdPropDef] = []


func blocked_shapes() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for prop in props:
		if prop != null and prop.blocked.size() >= 3:
			out.append(prop.blocked)
	return out
