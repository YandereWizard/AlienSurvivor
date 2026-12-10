class_name PauseMenu
extends CanvasLayer

@onready var settings: Control = $Root/SettingsPanel
@onready var resume_btn: Button = $Root/Menu/Resume
@onready var settings_btn: Button = $Root/Menu/Settings
@onready var title_btn: Button = $Root/Menu/Title


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	resume_btn.pressed.connect(_on_resume)
	settings_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		settings.visible = not settings.visible
	)
	title_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		get_tree().paused = false
		Game.go_title()
	)
	settings.visible = false
	visibility_changed.connect(func() -> void:
		if visible:
			resume_btn.grab_focus()
			settings.visible = false
	)


func _on_resume() -> void:
	AudioMgr.play_ui()
	get_tree().paused = false
	visible = false
	Engine.time_scale = 1.0
