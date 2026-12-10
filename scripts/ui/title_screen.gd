class_name TitleScreen
extends Control

@onready var settings: Control = $SettingsLayer/SettingsPanel
@onready var upgrades: Control = $SettingsLayer/UpgradesScreen
@onready var portrait: TextureRect = $Portrait
@onready var start_btn: Button = $Menu/Start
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
	upgrades.visible = false
	start_btn.pressed.connect(_on_start)
	upgrades_btn.pressed.connect(_on_upgrades)
	settings_btn.pressed.connect(_on_settings)
	quit_btn.pressed.connect(_on_quit)
	start_btn.grab_focus()
	debug_meta.get_node("Grant").pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.grant_xp(80.0)
	)
	debug_meta.get_node("Reset").pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.reset_all()
	)
	AudioMgr.play(&"title_sting", 0.0, -6.0)
	AudioMgr.start_music()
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


func _on_start() -> void:
	AudioMgr.play_ui()
	Game.start_run()


func _on_upgrades() -> void:
	AudioMgr.play_ui()
	upgrades.visible = not upgrades.visible
	settings.visible = false


func _on_settings() -> void:
	AudioMgr.play_ui()
	settings.visible = not settings.visible
	upgrades.visible = false


func _on_quit() -> void:
	AudioMgr.play_ui()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and (settings.visible or upgrades.visible):
		settings.visible = false
		upgrades.visible = false
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("debug_toggle"):
		debug_meta.visible = not debug_meta.visible
		get_viewport().set_input_as_handled()
