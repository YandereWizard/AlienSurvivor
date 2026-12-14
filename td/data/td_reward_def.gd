class_name TdRewardDef
extends Resource
## One map-clear reward. scope is "team" or "self".
## mode "mul" stacks by multiplying. mode "add" stacks by adding.

@export var id: StringName = &""
@export var display_name: String = ""
@export var blurb: String = ""
@export var scope: StringName = &"team"
@export var stat: StringName = &""
@export var mode: StringName = &"mul"
@export var amount: float = 1.0
@export var icon_path: String = ""
@export var accent: Color = Color("51BFB4")
