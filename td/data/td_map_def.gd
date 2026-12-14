class_name TdMapDef
extends Resource

@export var id: StringName = &"farm_test"
@export var display_name: String = "Farm Test"
@export var blurb: String = ""
@export var world_size: Vector2 = Vector2(1280, 720)
@export var core_position: Vector2 = Vector2(640, 360)
@export var spawn_points: PackedVector2Array = PackedVector2Array()
@export var paths: Array[TdPointList] = []
@export var build_areas: Array[TdPointList] = []
@export var props: Array[TdPropDef] = []
## Empty uses the catalog's default march. A map with one lane points at its own wave file.
@export var wave_path: String = ""
## -1 keeps the balance-file starting purse. A test map can top both up.
@export var start_gold: int = -1
@export var start_scrap: int = -1
## N skips to the next wave. Off on the farm map.
@export var wave_skip: bool = false
## One lane lets every tower shoot the king, so that map gives him more health.
@export var boss_hp_mul: float = 1.0
## When set, every build-pad corner must sit inside the shortest tower range.
@export var pads_must_reach: bool = false
## Empty keeps the original farm flower scatter.
@export var decor: PackedVector2Array = PackedVector2Array()


func blocked_shapes() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for prop in props:
		if prop != null and prop.blocked.size() >= 3:
			out.append(prop.blocked)
	return out
