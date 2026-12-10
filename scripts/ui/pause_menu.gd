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
		if settings.visible and settings.has_method("refresh"):
			settings.refresh()
			var sl := settings.find_child("Slider", true, false)
			if sl is Control:
				(sl as Control).grab_focus()
	)
	title_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		get_tree().paused = false
		Game.go_title()
	)
	settings.visible = true
	if settings.has_method("refresh"):
		settings.refresh()
	_wire_nav()
	visibility_changed.connect(func() -> void:
		if visible:
			resume_btn.grab_focus()
			settings.visible = true
			if settings.has_method("refresh"):
				settings.refresh()
			_wire_nav()
	)


func _wire_nav() -> void:
	resume_btn.focus_neighbor_bottom = settings_btn.get_path()
	settings_btn.focus_neighbor_top = resume_btn.get_path()
	settings_btn.focus_neighbor_bottom = title_btn.get_path()
	title_btn.focus_neighbor_top = settings_btn.get_path()
	var master := settings.find_child("Slider", true, false) as Control
	if master:
		title_btn.focus_neighbor_bottom = master.get_path()
		master.focus_neighbor_top = title_btn.get_path()


func _on_resume() -> void:
	AudioMgr.play_ui()
	get_tree().paused = false
	visible = false
	Engine.time_scale = 1.0
