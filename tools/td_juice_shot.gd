extends Node2D
## Renders a mid-wave pop burst over the one-lane field and saves a few frames.

const OUT := "/tmp/td_pop_frames"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_go")


func _go() -> void:
	TdNet.apply_map("one_lane")
	var field := TdBattlefield.new()
	field.name = "Battlefield"
	field.z_index = 0
	add_child(field)
	await get_tree().process_frame
	var block := Polygon2D.new()
	block.z_index = 2
	block.color = Color("25354C")
	block.polygon = PackedVector2Array([
		Vector2(560, 300), Vector2(720, 300), Vector2(720, 420), Vector2(560, 420),
	])
	add_child(block)
	var juice := TdJuice.new()
	juice.name = "Juice"
	add_child(juice)
	juice.z_index = 8
	juice.set_process(false)
	var cam := Camera2D.new()
	cam.position = Vector2(640, 360)
	cam.zoom = Vector2(1, 1)
	add_child(cam)
	cam.make_current()
	DirAccess.make_dir_recursive_absolute(OUT)
	var pops := [
		{"at": Vector2(420, 390), "id": &"juice_strawberry", "tier": 0, "delay": 0.0},
		{"at": Vector2(640, 360), "id": &"juice_grape", "tier": 2, "delay": 0.04},
		{"at": Vector2(860, 400), "id": &"juice_lemon", "tier": 1, "delay": 0.08},
		{"at": Vector2(1040, 370), "id": &"juice_blueberry", "tier": 0, "delay": 0.02},
	]
	var impacts := [
		{"at": Vector2(300, 400), "kind": TdCombat.FX_HIT_ZAP, "delay": 0.0},
		{"at": Vector2(500, 330), "kind": TdCombat.FX_FROST, "delay": 0.05},
		{"at": Vector2(760, 450), "kind": TdCombat.FX_BLAST, "delay": 0.06},
		{"at": Vector2(960, 340), "kind": TdCombat.FX_FLAME, "delay": 0.03},
	]
	var clock := 0.0
	var spawned_pops := {}
	var spawned_hits := {}
	for frame in 18:
		for i in pops.size():
			if spawned_pops.has(i) or clock < float(pops[i]["delay"]):
				continue
			spawned_pops[i] = true
			var spec: Dictionary = pops[i]
			juice.debug_spawn_pop(spec["at"], TdJuice.color_of(spec["id"]), int(spec["tier"]))
		for i in impacts.size():
			if spawned_hits.has(i) or clock < float(impacts[i]["delay"]):
				continue
			spawned_hits[i] = true
			var spec: Dictionary = impacts[i]
			juice.debug_spawn_impact(spec["at"], int(spec["kind"]))
		juice.debug_step(1.0 / 60.0)
		await get_tree().process_frame
		await _save("%s/pop_%02d.png" % [OUT, frame])
		clock += 1.0 / 60.0
	await _save("%s/pop_mid.png" % OUT)
	print("TD_JUICE_SHOT %s" % OUT)
	get_tree().quit(0)


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	img.save_png(path)
	print("TD_POP_FRAME %s" % path)
