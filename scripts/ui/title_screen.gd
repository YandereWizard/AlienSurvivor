class_name TitleScreen
extends Control

@onready var settings: Control = $SettingsLayer/SettingsPanel
@onready var portrait: TextureRect = $Portrait
@onready var start_btn: Button = $Menu/Start
@onready var settings_btn: Button = $Menu/Settings
@onready var quit_btn: Button = $Menu/Quit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	get_tree().paused = false
	Engine.time_scale = 1.0
	settings.visible = false
	start_btn.pressed.connect(_on_start)
	settings_btn.pressed.connect(_on_settings)
	quit_btn.pressed.connect(_on_quit)
	start_btn.grab_focus()
	AudioMgr.play(&"title_sting", 0.0, -6.0)
	AudioMgr.start_music()
	var tw := portrait.create_tween().set_loops()
	tw.tween_property(portrait, "position:y", portrait.position.y - 8.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(portrait, "position:y", portrait.position.y, 0.9).set_trans(Tween.TRANS_SINE)


func _on_start() -> void:
	AudioMgr.play_ui()
	Game.start_run()


func _on_settings() -> void:
	AudioMgr.play_ui()
	settings.visible = not settings.visible


func _on_quit() -> void:
	AudioMgr.play_ui()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and settings.visible:
		settings.visible = false
		get_viewport().set_input_as_handled()
