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
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	if not Game.player_hurt.is_connected(_on_hurt):
		Game.player_hurt.connect(_on_hurt)
	rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		call_deferred("rebuild")


func extra_ids() -> Array[StringName]:
	var seen: Dictionary = {}
	var want: Array[StringName] = []
	for id in WeaponCatalog.ORDER:
		var sid := StringName(String(id))
		if Game.owns_weapon(sid) and sid != Game.run_main and not seen.has(String(sid)):
			seen[String(sid)] = true
			want.append(sid)
	for id in Game.run_loadout.keys():
		var sid := StringName(String(id))
		if Game.owns_weapon(sid) and sid != Game.run_main and not seen.has(String(sid)):
			seen[String(sid)] = true
			want.append(sid)
	return want


func _alive_mate(id: StringName) -> CompanionAlien:
	var c: CompanionAlien = _mates.get(id) as CompanionAlien
	if c == null:
		c = _mates.get(String(id)) as CompanionAlien
	if c == null or not is_instance_valid(c) or c.is_queued_for_deletion():
		return null
	return c


func rebuild() -> void:
	var want := extra_ids()
	var keep: Dictionary = {}
	for id in want:
		var c := _alive_mate(id)
		if c:
			keep[id] = c
	for key in _mates.keys():
		if not keep.has(key) and not keep.has(StringName(String(key))):
			var n: Node = _mates[key]
			if n and is_instance_valid(n) and not n.is_queued_for_deletion():
				n.queue_free()
	_mates.clear()
	_order = want
	for i in want.size():
		var id: StringName = want[i]
		var data := WeaponCatalog.get_data(id)
		var div: StringName = data.division if data else &"support"
		var c: CompanionAlien = keep.get(id) as CompanionAlien
		if c == null:
			c = CompanionAlien.new()
			c.name = "Companion_%s" % String(id)
			c.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(c)
			c.setup(id, div, i)
			_beam_pop(c)
		else:
			c.slot = i
			c.division = div
			c.weapon_id = id
			if c.get_parent() != self:
				if c.get_parent():
					c.reparent(self)
				else:
					add_child(c)
		_mates[id] = c
	_sync_zapper()


func _beam_pop(c: CompanionAlien) -> void:
	var at := Game.player.global_position + Vector2(0, -20) if Game.player else Vector2.ZERO
	if c and is_instance_valid(c):
		at = c.global_position
	Vfx.sparks(at, 5)


func origin_of(id: StringName) -> Vector2:
	var c := _alive_mate(id)
	if c:
		return c.global_position + Vector2(0, -14)
	return Vector2(1000000, 1000000)


func has_division(div: StringName) -> bool:
	for id in _mates.keys():
		var c := _alive_mate(StringName(String(id)))
		if c and c.division == div:
			return true
	return false


func play_use(id: StringName) -> void:
	var c := _alive_mate(id)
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
	if Game.ufo_active or Game.player == null or Game.is_dead:
		return
	if get_tree().paused:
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
			zap.reparent(pebble)
		zap.visible = Game.owns_weapon(&"zapper")
		return
	var c := _alive_mate(&"zapper")
	if c == null:
		return
	if zap.get_parent() != c:
		zap.reparent(c)
	zap.position = Vector2(12, -10)
	zap.visible = true
	if c._held:
		c._held.visible = false


func _on_hurt() -> void:
	if _cover_cd > 0.0:
		return
	if Game.class_perk_rank(&"covering_fire") < 1 or not has_division(&"firepower"):
		return
	_cover_cd = 8.0
	if Game.player and Game.player.arsenal and Game.player.arsenal.has_method("force_fire"):
		for id in _mates.keys():
			var c := _alive_mate(StringName(String(id)))
			if c and c.division == &"firepower":
				Game.player.arsenal.force_fire(c.weapon_id)
				play_use(c.weapon_id)
				break
