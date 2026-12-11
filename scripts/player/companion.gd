class_name CompanionAlien
extends Node2D
## Mini Pebble: extra-weapon buddy. Non-colliding, lags behind Pebble.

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
const GLOW := "res://art/characters/companion/helmet_glow.png"
const SHADOW := "res://art/vfx/shadow.png"
const CANVAS := Vector2(192, 192)
const ANCHOR := Vector2(96, 190)
## 60–65% of Pebble's on-screen height (Pebble ART_SCALE is 0.5).
const HEIGHT_RATIO := 0.62
const ART_SCALE := 0.5 * HEIGHT_RATIO
const LAG := 0.15
const BOB_PX := 2.5
const ACCENTS := {
	&"support": Color("7ED9B0"),
	&"firepower": Color("EF6B4A"),
	&"psychic": Color("9B7ED4"),
}

var weapon_id: StringName = &""
var division: StringName = &"support"
var slot: int = 0
var _visual: Node2D
var _anim: AnimatedSprite2D
var _held: Sprite2D
var _aura: Sprite2D
var _glow: Sprite2D
var _shadow: Sprite2D
var _use: float = 0.0
var _spawn: float = 0.42
var _kick: float = 0.0
var _flash: float = 0.0
var _hit: float = 0.0
var _blink_cd: float = 0.0
var _blink_left: float = 0.0
var _bob_t: float = 0.0
var _lean: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _radio: bool = false
var _psychic: bool = false
var _flip: bool = false
var _walking: bool = false


static func accent_for(div: StringName) -> Color:
	return ACCENTS.get(div, ACCENTS[&"support"])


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
	_bob_t = float(slot) * 2.094
	_blink_cd = 1.6 + float(slot) * 0.85
	_build_visual()
	_apply_held()
	modulate.a = 1.0
	visible = true
	position = _slot_pos() + Vector2(0, -20)
	if _anim.sprite_frames and _anim.sprite_frames.has_animation(&"spawn"):
		_anim.play(&"spawn")
	else:
		_anim.play(&"idle")
		_spawn = 0.0


func _build_visual() -> void:
	_shadow = Sprite2D.new()
	_shadow.centered = true
	_shadow.z_index = -2
	_shadow.z_as_relative = true
	_shadow.position = Vector2(0, 3)
	_shadow.scale = Vector2(0.55, 0.28)
	_shadow.modulate = Color(0.08, 0.1, 0.16, 0.42)
	if ResourceLoader.exists(SHADOW):
		_shadow.texture = load(SHADOW) as Texture2D
	add_child(_shadow)

	_visual = Node2D.new()
	_visual.name = "Visual"
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_visual)

	_anim = AnimatedSprite2D.new()
	_anim.centered = true
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var folder: String = FRAMES.get(division, FRAMES[&"support"])
	if ResourceLoader.exists("%s/idle_0.png" % folder):
		var specs := {
			"idle": [4, 6.0, "idle"],
			"walk": [6, 12.0, "walk"],
			"use": [3, 10.0, "use"],
			"spawn": [3, 14.0, "spawn"],
			"blink": [1, 8.0, "blink"],
		}
		_anim.sprite_frames = FrameSheets.from_folder(folder, specs, {
			"use": false, "spawn": false, "blink": false,
		})
		FrameSheets.apply_feet(_anim, CANVAS, ANCHOR)
		_anim.scale = Vector2.ONE
	else:
		var path: String = FALLBACK.get(division, FALLBACK[&"support"])
		if ResourceLoader.exists(path):
			var sf := SpriteFrames.new()
			sf.add_animation(&"idle")
			sf.add_frame(&"idle", load(path) as Texture2D)
			_anim.sprite_frames = sf
			_anim.offset = Vector2(0, -28)
	_visual.add_child(_anim)

	_glow = Sprite2D.new()
	_glow.centered = true
	_glow.z_index = 4
	_glow.visible = false
	var glow_c := accent_for(division)
	_glow.modulate = Color(glow_c.r, glow_c.g, glow_c.b, 0.0)
	if ResourceLoader.exists(GLOW):
		_glow.texture = load(GLOW) as Texture2D
		FrameSheets.apply_feet(_glow, CANVAS, ANCHOR)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_visual.add_child(_glow)

	if not _anim.animation_finished.is_connected(_on_anim_done):
		_anim.animation_finished.connect(_on_anim_done)

	_held = Sprite2D.new()
	_held.centered = true
	_held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held.z_index = 1
	_held.position = Vector2(10, -14)
	_held.scale = Vector2(0.55, 0.55)
	_visual.add_child(_held)

	_aura = Sprite2D.new()
	_aura.centered = true
	_aura.z_index = -1
	var psy := accent_for(&"psychic")
	_aura.modulate = Color(psy.r, psy.g, psy.b, 0.0)
	_aura.scale = Vector2(0.42, 0.42)
	if ResourceLoader.exists("res://art/weapons/telekinesis/aura.png"):
		_aura.texture = load("res://art/weapons/telekinesis/aura.png") as Texture2D
	_visual.add_child(_aura)
	_visual.scale = Vector2(ART_SCALE, ART_SCALE)


func _apply_held() -> void:
	if _psychic:
		_held.visible = false
		return
	if _radio:
		if ResourceLoader.exists(RADIO):
			_held.texture = load(RADIO) as Texture2D
		_held.visible = true
		_held.position = Vector2(9, -12)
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
	_flash = 0.22
	if _psychic:
		_use = 0.45
	if _anim.sprite_frames and _anim.sprite_frames.has_animation(&"use"):
		_anim.play(&"use")


func flash_hit() -> void:
	## Companions do not take damage; kept for a white flash + wobble if something hits them.
	_hit = 0.22


func _on_anim_done() -> void:
	if _anim.animation == &"spawn":
		_spawn = 0.0
		_anim.play(&"idle")
	elif _anim.animation == &"use" or _anim.animation == &"blink":
		_anim.play(&"walk" if _walking else &"idle")


func _process(delta: float) -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if Game.live_player() == null or Game.is_dead:
		return
	_spawn = maxf(_spawn - delta, 0.0)
	_use = maxf(_use - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_hit = maxf(_hit - delta, 0.0)
	_kick = move_toward(_kick, 0.0, delta * 18.0)
	var want: Vector2 = _slot_pos()
	if _spawn > 0.0:
		want += Vector2(0, -18.0 * (_spawn / 0.42))
	var prev := position
	var k := 1.0 / LAG
	position = position.lerp(want, 1.0 - exp(-delta * k))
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
		if is_instance_valid(_glow):
			_glow.flip_h = _flip
	var spd := world_v.length()
	var want_lean := clampf(world_v.x / 90.0, -1.0, 1.0) * 0.16
	if spd < 18.0:
		want_lean = 0.0
	_lean = lerpf(_lean, want_lean, 1.0 - exp(-delta * 8.0))
	var want_squash := Vector2.ONE
	if spd > 40.0:
		want_squash = Vector2(1.08, 0.92)
	elif _kick > 0.4:
		want_squash = Vector2(0.94, 1.08)
	_squash = _squash.lerp(want_squash, 1.0 - exp(-delta * 12.0))
	_bob_t += delta
	var bob := sin(_bob_t * 2.7 + float(slot) * 2.094) * BOB_PX
	if is_instance_valid(_visual):
		_visual.rotation = _lean
		if _hit > 0.0:
			_visual.rotation += sin(_hit * 70.0) * 0.18
		_visual.scale = Vector2(ART_SCALE * _squash.x, ART_SCALE * _squash.y)
		var recoil_x := (-_kick if not _flip else _kick) * 0.35
		_visual.position = Vector2(recoil_x, bob)
	if is_instance_valid(_shadow):
		_shadow.scale = Vector2(0.55 * (1.0 + spd * 0.001), 0.28)
		_shadow.modulate.a = 0.42
	if is_instance_valid(_anim) and _anim.animation != &"use" and _anim.animation != &"spawn" and _anim.animation != &"blink":
		var want_anim := &"walk" if _walking else &"idle"
		if _anim.animation != want_anim:
			_anim.play(want_anim)
	_tick_blink(delta)
	var hand := Vector2(-10 if _flip else 10, -14)
	if is_instance_valid(_held) and _held.visible:
		_held.position = hand + Vector2(-_kick if not _flip else _kick, 0)
		_held.flip_h = _flip
		if _radio and _use > 0.0:
			_held.rotation = sin(Time.get_ticks_msec() * 0.018) * 0.14
		else:
			_held.rotation = move_toward(_held.rotation, 0.0, delta * 6.0)
	if _psychic and is_instance_valid(_aura):
		_aura.modulate.a = 0.55 if _use > 0.0 else 0.08
		_aura.scale = Vector2.ONE * (0.7 if _use > 0.0 else 0.42)
	if is_instance_valid(_glow):
		if _flash > 0.0:
			_glow.visible = true
			var a := accent_for(division)
			_glow.modulate = Color(a.r, a.g, a.b, 0.85 * (_flash / 0.22))
		else:
			_glow.visible = false
	if _hit > 0.0:
		_visual.modulate = Color(1.6, 1.6, 1.6, 1.0)
	else:
		_visual.modulate = Color.WHITE
	queue_redraw()


func _tick_blink(delta: float) -> void:
	if _blink_left > 0.0:
		_blink_left -= delta
		return
	_blink_cd -= delta
	if _blink_cd > 0.0:
		return
	_blink_cd = 2.4 + float(slot) * 0.55 + fmod(_bob_t, 1.1)
	if is_instance_valid(_anim) and _anim.animation == &"idle" and _anim.sprite_frames and _anim.sprite_frames.has_animation(&"blink"):
		_blink_left = 0.12
		_anim.play(&"blink")


func _draw() -> void:
	if _psychic and _use > 0.0:
		var arc_c := accent_for(&"psychic")
		draw_arc(Vector2(0, -18), 11.0, 0.0, TAU, 16, Color(arc_c.r, arc_c.g, arc_c.b, 0.45), 1.3, true)
