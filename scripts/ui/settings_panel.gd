class_name SettingsPanel
extends Control

@onready var master_s: HSlider = $VBox/Master/Slider
@onready var sfx_s: HSlider = $VBox/Sfx/Slider
@onready var music_s: HSlider = $VBox/Music/Slider
@onready var numbers: CheckButton = $VBox/DamageNumbers


func _ready() -> void:
	master_s.value = Game.master_volume
	sfx_s.value = Game.sfx_volume
	music_s.value = Game.music_volume
	numbers.button_pressed = Game.damage_numbers
	master_s.value_changed.connect(_on_master)
	sfx_s.value_changed.connect(_on_sfx)
	music_s.value_changed.connect(_on_music)
	numbers.toggled.connect(_on_numbers)


func _on_master(v: float) -> void:
	Game.master_volume = v
	Game.apply_volumes()
	Game.save_settings()


func _on_sfx(v: float) -> void:
	Game.sfx_volume = v
	Game.apply_volumes()
	Game.save_settings()


func _on_music(v: float) -> void:
	Game.music_volume = v
	Game.apply_volumes()
	Game.save_settings()


func _on_numbers(on: bool) -> void:
	Game.damage_numbers = on
	Tuning.data.damage_numbers = on
	Game.save_settings()
