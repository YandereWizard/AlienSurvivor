class_name CompanionAlien
extends Node2D
## Extra-weapon buddy. Non-colliding, follows Pebble with a real walk cycle.

const FRAMES := {
	&"support": "res://art/characters/companion/support",
	&"firepower": "res://art/characters/companion/firepower",
	&"psychic": "res://art/characters/companion/psychic",
}
const FALLBACK := {
	&"support": "res://art/characters/companion/support.png",
	&"firepower": "res://art/characters/companion/firepower.png",
	&"psychic": "res://art/characters/companion/psychic.png",
}
const RADIO := "res://art/characters/companion/radio.png"
const CANVAS := Vector2(128, 160)
const ANCHOR := Vector2(64, 154)
const ART_SCALE := 0.40

var weapon_id: StringName = &""
var division: StringName = &"support"
var slot: int = 0
var _anim: AnimatedSprite2D
var _held: Sprite2D
var _aura: Sprite2D
var _use: float = 0.0
var _spawn: float = 0.42
var _kick: float = 0.0
var _radio: bool = false
var _psychic: bool = false
var _flip: bool = false
var _walking: bool = false


func setup(id: StringName, div: StringName, index: int) -> void:
	weapon_id = id
	division = div
	slot = index
	_radio = div == &"support" and (id == &"saucer" or id == &"probe")
	_psychic = div == &"psychic"
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 6
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim = AnimatedSprite2D.new()
	_anim.centered = true
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var folder: String = FRAMES.get(div, FRAMES[&"support"])
	if ResourceLoader.exists("%s/idle_0.png" % folder):
		_anim.sprite_frames = FrameSheets.from_folder(folder, {
			"idle": [4, 6.0, "idle"],
			"walk": [6, 12.0, "walk"],
			"use": [3, 10.0, "use"],
			"spawn": [3, 14.0, "spawn"],
		}, {"use": false, "spawn": false})
		FrameSheets.apply_feet(_anim, CANVAS, ANCHOR)
		_anim.scale = Vector2(ART_SCALE, ART_SCALE)
	else:
		var path: String = FALLBACK.get(div, FALLBACK[&"support"])
		if ResourceLoader.exists(path):
			var sf := SpriteFrames.new()
			sf.add_animation(&"idle")
			sf.add_frame(&"idle", load(path) as Texture2D)
			_anim.sprite_frames = sf
			_anim.scale = Vector2(0.72, 0.72)
			_anim.offset = Vector2(0, -28)
	add_child(_anim)
	if not _anim.animation_finished.is_connected(_on_anim_done):
		_anim.animation_finished.connect(_on_anim_done)
	_held = Sprite2D.new()
	_held.centered = true
	_held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held.z_index = 1
	_held.position = Vector2(14, -18)
	_held.scale = Vector2(0.72, 0.72)
	add_child(_held)
	_aura = Sprite2D.new()
	_aura.centered = true
	_aura.z_index = -1
	_aura.modulate = Color(0.62, 0.48, 0.91, 0.0)
	_aura.scale = Vector2(0.55, 0.55)
	if ResourceLoader.exists("res://art/weapons/telekinesis/aura.png"):
		_aura.texture = load("res://art/weapons/telekinesis/aura.png") as Texture2D
	add_child(_aura)
	_apply_held()
	modulate.a = 1.0
	visible = true
	position = _slot_pos() + Vector2(0, -20)
	if _anim.sprite_frames and _anim.sprite_frames.has_animation(&"spawn"):
		_anim.play(&"spawn")
	else:
		_anim.play(&"idle")
		_spawn = 0.0


func _apply_held() -> void:
	if _psychic:
		_held.visible = false
		return
	if _radio:
		if ResourceLoader.exists(RADIO):
			_held.texture = load(RADIO) as Texture2D
		_held.visible = true
		_held.position = Vector2(12, -16)
		return
	var data := WeaponCatalog.get_data(weapon_id)
	var spr := data.held_sprite if data else ""
	if spr != "" and ResourceLoader.exists(spr):
		_held.texture = load(spr) as Texture2D
		_held.visible = true
	else:
		_held.visible = false


func _slot_pos() -> Vector2:
	var parent := get_parent()
	if not is_instance_valid(parent):
		return Vector2(0, -CompanionHost.RING_R)
	var host := parent as CompanionHost
	if host:
		return host.slot_offset(slot)
	return Vector2(0, -CompanionHost.RING_R)


func play_use() -> void:
	_use = 0.32
	_kick = 5.0
	if _psychic:
		_use = 0.45
	if _anim.sprite_frames and _anim.sprite_frames.has_animation(&"use"):
		_anim.play(&"use")


func _on_anim_done() -> void:
	if _anim.animation == &"spawn":
		_spawn = 0.0
		_anim.play(&"idle")
	elif _anim.animation == &"use":
		_anim.play(&"walk" if _walking else &"idle")


func _process(delta: float) -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if Game.live_player() == null or Game.is_dead:
		return
	_spawn = maxf(_spawn - delta, 0.0)
	_use = maxf(_use - delta, 0.0)
	_kick = move_toward(_kick, 0.0, delta * 18.0)
	var want: Vector2 = _slot_pos()
	if _spawn > 0.0:
		want += Vector2(0, -18.0 * (_spawn / 0.42))
	var prev := position
	var dist := position.distance_to(want)
	if dist > 0.35:
		var k := 6.5 if dist > 8.0 else 9.0
		position = position.lerp(want, 1.0 - exp(-delta * k))
	else:
		position = want
	var local_v := (position - prev) / maxf(delta, 0.0001)
	var pvel := Vector2.ZERO
	var body := Game.live_body()
	if body:
		pvel = body.velocity
	var world_v := pvel + local_v
	_walking = world_v.length_squared() > 90.0
	if absf(world_v.x) > 10.0:
		_flip = world_v.x < 0.0
	if is_instance_valid(_anim):
		_anim.flip_h = _flip
	rotation = move_toward(rotation, 0.0, delta * 8.0)
	if is_instance_valid(_anim) and _anim.animation != &"use" and _anim.animation != &"spawn":
		var want_anim := &"walk" if _walking else &"idle"
		if _anim.animation != want_anim:
			_anim.play(want_anim)
	var hand := Vector2(-14 if _flip else 14, -18)
	if is_instance_valid(_held) and _held.visible:
		_held.position = hand + Vector2(-_kick if not _flip else _kick, 0)
		_held.flip_h = _flip
		if _radio and _use > 0.0:
			_held.rotation = sin(Time.get_ticks_msec() * 0.018) * 0.14
		else:
			_held.rotation = move_toward(_held.rotation, 0.0, delta * 6.0)
	if _psychic and is_instance_valid(_aura):
		_aura.modulate.a = 0.6 if _use > 0.0 else 0.1
		_aura.scale = Vector2.ONE * (0.8 if _use > 0.0 else 0.5)
	queue_redraw()


func _draw() -> void:
	if _psychic and _use > 0.0:
		draw_arc(Vector2(0, -28), 14.0, 0.0, TAU, 16, Color(0.62, 0.48, 0.91, 0.5), 1.4, true)
