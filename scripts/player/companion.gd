class_name CompanionAlien
extends Node2D
## Extra-weapon buddy. Non-colliding, follows Pebble, presents that weapon.

const SPRITE := {
	&"support": "res://art/characters/companion/support.png",
	&"firepower": "res://art/characters/companion/firepower.png",
	&"psychic": "res://art/characters/companion/psychic.png",
}
const GLOW := "res://art/characters/companion/psychic_glow.png"
const RADIO := "res://art/characters/companion/radio.png"
const SLOT: Array[Vector2] = [Vector2(-52, 18), Vector2(52, 18), Vector2(0, 40)]

var weapon_id: StringName = &""
var division: StringName = &"support"
var slot: int = 0
var _body: Sprite2D
var _held: Sprite2D
var _aura: Sprite2D
var _bob: float = 0.0
var _use: float = 0.0
var _spawn: float = 0.35
var _kick: float = 0.0
var _radio: bool = false
var _psychic: bool = false


func setup(id: StringName, div: StringName, index: int) -> void:
	weapon_id = id
	division = div
	slot = index
	_radio = div == &"support" and (id == &"saucer" or id == &"probe")
	_psychic = div == &"psychic"
	z_index = 6
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body = Sprite2D.new()
	_body.centered = true
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var path: String = SPRITE.get(div, SPRITE[&"support"])
	if ResourceLoader.exists(path):
		_body.texture = load(path) as Texture2D
	_body.scale = Vector2(0.72, 0.72)
	_body.offset = Vector2(0, -28)
	add_child(_body)
	_held = Sprite2D.new()
	_held.centered = true
	_held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held.z_index = 1
	_held.position = Vector2(12, -10)
	_held.scale = Vector2(0.85, 0.85)
	add_child(_held)
	_aura = Sprite2D.new()
	_aura.centered = true
	_aura.z_index = -1
	_aura.modulate = Color(0.62, 0.48, 0.91, 0.0)
	_aura.scale = Vector2(0.7, 0.7)
	if ResourceLoader.exists("res://art/weapons/telekinesis/aura.png"):
		_aura.texture = load("res://art/weapons/telekinesis/aura.png") as Texture2D
	add_child(_aura)
	_apply_held()
	modulate.a = 0.0
	position = SLOT[clampi(slot, 0, 2)] + Vector2(0, -40)


func _apply_held() -> void:
	if _psychic:
		_held.visible = false
		return
	if _radio:
		if ResourceLoader.exists(RADIO):
			_held.texture = load(RADIO) as Texture2D
		_held.visible = true
		_held.position = Vector2(11, -8)
		return
	var data := WeaponCatalog.get_data(weapon_id)
	var spr := data.held_sprite if data else ""
	if spr != "" and ResourceLoader.exists(spr):
		_held.texture = load(spr) as Texture2D
		_held.visible = true
	else:
		_held.visible = false


func play_use() -> void:
	_use = 0.28
	_kick = 4.0
	if _psychic:
		_use = 0.4
		if ResourceLoader.exists(GLOW):
			_body.texture = load(GLOW) as Texture2D


func _process(delta: float) -> void:
	if Game.player == null or Game.is_dead:
		return
	_bob += delta
	_spawn = maxf(_spawn - delta, 0.0)
	_use = maxf(_use - delta, 0.0)
	_kick = move_toward(_kick, 0.0, delta * 18.0)
	var want: Vector2 = SLOT[clampi(slot, 0, SLOT.size() - 1)]
	if _spawn > 0.0:
		want += Vector2(0, -28.0 * (_spawn / 0.35))
		modulate.a = 1.0 - _spawn / 0.35
	else:
		modulate.a = 1.0
	want.y += sin(_bob * 3.2 + float(slot)) * 2.4
	position = position.lerp(want, 1.0 - exp(-delta * 8.0))
	if _held.visible:
		_held.position = Vector2(12, -10) + Vector2(-_kick, 0)
		if _radio and _use > 0.0:
			_held.rotation = sin(_bob * 18.0) * 0.12
		else:
			_held.rotation = move_toward(_held.rotation, 0.0, delta * 6.0)
	if _psychic:
		_aura.modulate.a = 0.55 if _use > 0.0 else 0.12
		_aura.scale = Vector2.ONE * (0.85 if _use > 0.0 else 0.55)
		if _use <= 0.0 and ResourceLoader.exists(SPRITE[&"psychic"]):
			_body.texture = load(SPRITE[&"psychic"]) as Texture2D
	queue_redraw()


func _draw() -> void:
	if _psychic and _use > 0.0:
		draw_arc(Vector2(0, -22), 16.0, 0.0, TAU, 16, Color(0.62, 0.48, 0.91, 0.5), 1.4, true)
