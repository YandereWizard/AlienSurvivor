extends Node
## Autoload `Tuning` — always-live GameTuning resource.

var data: GameTuning

func _ready() -> void:
	data = load("res://data/tuning/game_tuning.tres") as GameTuning
	if data == null:
		data = GameTuning.new()
		push_warning("GameTuning missing; using defaults.")


func reset_to_defaults() -> void:
	data = GameTuning.new()
