class_name CompanionHost
extends Node2D
## Spawns one companion per extra weapon. Main stays on Pebble.

var _mates: Dictionary = {} ## StringName -> CompanionAlien
var _order: Array[StringName] = []
var _medic_cd: float = 20.0
var _cover_cd: float = 0.0
var _shield_cd: float = 0.0
var _shield_ready: bool = true


func _ready() -> void:
	z_index = 6
	set_process(true)
	if not Game.player_hurt.is_connected(_on_hurt):
		Game.player_hurt.connect(_on_hurt)
	rebuild()


func rebuild() -> void:
	var want: Array[StringName] = []
	for id in WeaponCatalog.ORDER:
		if Game.owns_weapon(id) and id != Game.run_main:
			want.append(id)
	for id in _mates.keys():
		if not want.has(id):
			var n: Node = _mates[id]
			if n and is_instance_valid(n):
				n.queue_free()
			_mates.erase(id)
	_order = want
	for i in want.size():
		var id: StringName = want[i]
		var data := WeaponCatalog.get_data(id)
		var div: StringName = data.division if data else &"support"
		var c: CompanionAlien = _mates.get(id) as CompanionAlien
		if c == null or not is_instance_valid(c):
			c = CompanionAlien.new()
			c.name = "Companion_%s" % String(id)
			add_child(c)
			c.setup(id, div, i)
			_mates[id] = c
			_beam_pop(c)
		else:
			c.slot = i
			c.division = div
			c.weapon_id = id
	_sync_zapper()


func _beam_pop(c: CompanionAlien) -> void:
	Vfx.sparks(Game.player.global_position + Vector2(0, -20) if Game.player else Vector2.ZERO, 4)


func origin_of(id: StringName) -> Vector2:
	var c: CompanionAlien = _mates.get(id) as CompanionAlien
	if c and is_instance_valid(c):
		return c.global_position + Vector2(0, -12)
	return Vector2(1000000, 1000000)


func has_division(div: StringName) -> bool:
	for id in _mates.keys():
		var c: CompanionAlien = _mates[id] as CompanionAlien
		if c and c.division == div:
			return true
	return false


func play_use(id: StringName) -> void:
	var c: CompanionAlien = _mates.get(id) as CompanionAlien
	if c:
		c.play_use()


func try_mind_shield() -> bool:
	if not _shield_ready or not has_division(&"psychic"):
		return false
	if Game.class_perk_rank(&"mind_shield") < 1:
		return false
	_shield_ready = false
	_shield_cd = 25.0
	Vfx.sparks(Game.player.global_position if Game.player else Vector2.ZERO, 6)
	return true


func _process(delta: float) -> void:
	if Game.ufo_active or Game.player == null or Game.is_dead or get_tree().paused:
		return
	_cover_cd = maxf(_cover_cd - delta, 0.0)
	_shield_cd = maxf(_shield_cd - delta, 0.0)
	if _shield_cd <= 0.0:
		_shield_ready = true
	if has_division(&"support") and Game.class_perk_rank(&"field_medic") >= 1:
		_medic_cd -= delta
		if _medic_cd <= 0.0:
			_medic_cd = 20.0
			if Game.player.has_method("heal"):
				Game.player.heal(1.0)


func _sync_zapper() -> void:
	var pebble := get_parent() as Pebble9
	if pebble == null or pebble.zapper == null:
		return
	var zap: Node2D = pebble.zapper
	if Game.run_main == &"zapper" or not Game.owns_weapon(&"zapper"):
		if zap.get_parent() != pebble:
			pebble.add_child(zap)
		zap.visible = Game.owns_weapon(&"zapper")
		return
	var c: CompanionAlien = _mates.get(&"zapper") as CompanionAlien
	if c == null:
		return
	if zap.get_parent() != c:
		zap.reparent(c)
	zap.position = Vector2(12, -8)
	zap.visible = true
	c._held.visible = false


func _on_hurt() -> void:
	if _cover_cd > 0.0:
		return
	if Game.class_perk_rank(&"covering_fire") < 1 or not has_division(&"firepower"):
		return
	_cover_cd = 8.0
	if Game.player and Game.player.arsenal and Game.player.arsenal.has_method("force_fire"):
		for id in _mates.keys():
			var c: CompanionAlien = _mates[id] as CompanionAlien
			if c and c.division == &"firepower":
				Game.player.arsenal.force_fire(id)
				play_use(id)
				break
