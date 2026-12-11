class_name CompanionClass
extends Resource
## Permanent-class foundation. One resource per division.

@export var id: StringName = &"support"
@export var display_name: String = "Support"
@export var accent: Color = Color("51BFB4")
@export var perks: Array[CompanionPerk] = []


func perk_by_id(perk_id: StringName) -> CompanionPerk:
	for p in perks:
		if p and p.id == perk_id:
			return p
	return null
