class_name LevelUp
extends CanvasLayer
## Vampire Survivors-style pause: 3 random weapon cards.

signal closed

@onready var flash: ColorRect = $Flash
@onready var headline: Label = $Root/Headline
@onready var cards: HBoxContainer = $Root/Cards


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UiStyle.apply_tree(self)


func offer(choices: Array[Dictionary]) -> void:
	visible = true
	get_tree().paused = true
	AudioMgr.play(&"level_up", 0.02, -4.0)
	_flash()
	headline.text = "LEVEL %d" % Game.run_level
	for c in cards.get_children():
		c.queue_free()
	for i in mini(3, choices.size()):
		cards.add_child(_make_card(choices[i], i))
	UiStyle.apply_tree(cards)


func _flash() -> void:
	flash.visible = true
	flash.modulate = Color(0.55, 0.9, 1.0, 0.85)
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void: flash.visible = false)


func _make_card(offer: Dictionary, idx: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(220, 220)
	var title := String(offer.get("title", "??"))
	var body := String(offer.get("body", ""))
	var tag := "NEW" if bool(offer.get("is_new", false)) else "UP"
	b.text = "%s\n\n%s\n\n%s" % [tag, title, body]
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(_pick.bind(offer))
	if idx == 0:
		b.grab_focus()
	return b


func _pick(offer: Dictionary) -> void:
	AudioMgr.play_ui()
	Game.apply_offer(offer)
	Game.pending_level_ups = maxi(Game.pending_level_ups - 1, 0)
	if Game.pending_level_ups > 0:
		offer_next()
		return
	visible = false
	get_tree().paused = false
	closed.emit()


func offer_next() -> void:
	offer(Game.build_offers())
