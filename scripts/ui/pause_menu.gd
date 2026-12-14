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
		_show_settings(not settings.visible)
	)
	title_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		get_tree().paused = false
		Game.go_title()
	)
	_show_settings(false)
	_wire_nav()
	visibility_changed.connect(func() -> void:
		if visible:
			_show_settings(false)
			resume_btn.grab_focus()
			_wire_nav()
	)


func _wire_nav() -> void:
	UiStyle.wire_vertical([resume_btn, settings_btn, title_btn])


func _show_settings(open: bool) -> void:
	settings.visible = open
	var menu := get_node_or_null("Root/Menu") as Control
	if menu:
		menu.visible = not open
	if open and settings.has_method("refresh"):
		settings.refresh()
		var sl := settings.find_child("Slider", true, false) as Control
		if sl:
			sl.grab_focus()
	elif not open and visible:
		resume_btn.grab_focus()


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	var cancel := event.is_action_pressed("ui_cancel")
	var pause := event.is_action_pressed("pause")
	if not cancel and not pause:
		return
	if settings.visible:
		_show_settings(false)
		get_viewport().set_input_as_handled()
		return
	# Gamepad B resumes. Esc is also the pause action, so the run controller
	# unpauses it and this menu does not eat that press.
	if cancel and not pause:
		_on_resume()
		get_viewport().set_input_as_handled()


func _on_resume() -> void:
	AudioMgr.play_ui()
	get_tree().paused = false
	visible = false
	Engine.time_scale = 1.0
