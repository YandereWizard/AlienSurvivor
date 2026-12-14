class_name AlienSkin
extends Resource
## Cosmetic alien. Stats stay on TdCharacterDef; a skin only swaps art.
## Add one by dropping frames in a folder (same names, counts, and pivots as
## Pebble) and appending a resource to SkinCatalog.PATHS.

@export var id: StringName = &"pebble"
@export var display_name: String = "Pebble-9"
@export var blurb: String = ""
@export var frames_folder: String = "res://art/characters/pebble9"
@export var portrait: String = ""
@export var face_cute: String = ""
@export var face_mischief: String = ""
@export var face_smug: String = ""
@export var face_evil: String = ""
@export var glass_texture: String = ""
@export var aura_texture: String = ""
@export var body_idle_stem: String = "body_idle"
@export var body_idle_frames: int = 4
@export var body_walk_stem: String = "body_walk"
@export var body_walk_frames: int = 6
@export var canvas: Vector2 = Vector2(192, 192)
@export var anchor: Vector2 = Vector2(96, 190)
@export var art_scale: float = 0.5
@export var accent: Color = Color("51BFB4")


func face_path(mood: StringName) -> String:
	match mood:
		&"mischief":
			return face_mischief
		&"smug":
			return face_smug
		&"evil":
			return face_evil
		_:
			return face_cute


func crack_path(pips: int) -> String:
	return "%s/helmet_crack_%d.png" % [frames_folder, pips]
