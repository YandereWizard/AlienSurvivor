class_name TitleScreen
extends Control

@onready var settings: Control = $SettingsLayer/SettingsPanel
@onready var portrait: TextureRect = $Portrait
@onready var l1_btn: Button = $Menu/Level1
@onready var l2_btn: Button = $Menu/Level2
@onready var l3_btn: Button = $Menu/Level3
@onready var upgrades_btn: Button = $Menu/Upgrades
@onready var settings_btn: Button = $Menu/Settings
@onready var quit_btn: Button = $Menu/Quit
@onready var meta_label: Label = $MetaLabel
@onready var debug_meta: HBoxContainer = $DebugMeta


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	get_tree().paused = false
	Engine.time_scale = 1.0
	settings.visible = false
	l1_btn.pressed.connect(func() -> void: _start(&"level_1"))
	l2_btn.pressed.connect(func() -> void: _start(&"level_2"))
	l3_btn.pressed.connect(func() -> void: _start(&"level_3"))
	upgrades_btn.pressed.connect(_on_upgrades)
	settings_btn.pressed.connect(_on_settings)
	quit_btn.pressed.connect(_on_quit)
	l1_btn.grab_focus()
	debug_meta.get_node("Grant").pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.grant_xp(80.0)
	)
	debug_meta.get_node("Reset").pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.reset_all()
	)
	AudioMgr.play(&"menu_open", 0.0, -8.0)
	AudioMgr.start_music(&"title")
	_refresh_meta()
	if not Meta.changed.is_connected(_refresh_meta):
		Meta.changed.connect(_refresh_meta)
	var tw := portrait.create_tween().set_loops()
	tw.tween_property(portrait, "position:y", portrait.position.y - 8.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(portrait, "position:y", portrait.position.y, 0.9).set_trans(Tween.TRANS_SINE)


func _refresh_meta() -> void:
	meta_label.text = "PLAYER LV %d   ·   %d UPGRADE POINT%s" % [
		Meta.level,
		Meta.points,
		"" if Meta.points == 1 else "S",
	]
	_lock(l2_btn, 2, "LEVEL 2  ·  ARMED FARM")
	_lock(l3_btn, 3, "LEVEL 3  ·  POLICE")


func _lock(btn: Button, idx: int, label: String) -> void:
	var open := Meta.is_level_unlocked(idx)
	btn.disabled = not open
	btn.text = label if open else "%s  (LOCKED)" % label


func _start(id: StringName) -> void:
	AudioMgr.play_ui()
	Game.start_run(id)


func _on_upgrades() -> void:
	AudioMgr.play_ui()
	Game.go_upgrades()


func _on_settings() -> void:
	AudioMgr.play_ui()
	settings.visible = not settings.visible
	if settings.visible and settings.has_method("refresh"):
		settings.refresh()
		var sl := settings.find_child("Slider", true, false)
		if sl is Control:
			(sl as Control).grab_focus()


func _on_quit() -> void:
	AudioMgr.play_ui()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and settings.visible:
		settings.visible = false
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("debug_toggle"):
		debug_meta.visible = not debug_meta.visible
		get_viewport().set_input_as_handled()
