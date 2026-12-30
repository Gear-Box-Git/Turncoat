extends SceneTree
## Modifiers at work: hand IK, head look-at, foot IK on a step, tails and scarf in
## a sprint that stops and turns, then the three LODs side by side and a crowd.
##   godot --path game -s <this> -- out.png      (needs env SHOT)

var shots: Array[Image] = []
var cam: Camera3D
var final := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var world := Node3D.new()
	root.add_child(world)
	(load(OS.get_environment("SHOT")) as GDScript).new()._stage(world, "sun")
	cam = Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	_block(world, Vector3(0, -0.5, 0), Vector3(60, 1, 60), false)
	_block(world, Vector3(-0.35, 0.08, 0), Vector3(0.5, 0.16, 0.8), true)
	var v := CharacterVisual.create("ilo")
	world.add_child(v)
	v.set_dye(3, 3)
	v.play(&"idle")
	# Poses are only final after the last modifier ran.
	v._springs.modification_processed.connect(func() -> void:
		for i in v.skeleton.get_bone_count():
			final[v.skeleton.get_bone_name(i)] = v.skeleton.global_transform * v.skeleton.get_bone_global_pose(i))
	_aim(Vector3(1.4, 1.5, -4.2), Vector3(0, 0.95, 0))
	await _wait(40)
	await _snap()
	print("left foot y ", _bone(v, "LeftFoot").y, " right foot y ", _bone(v, "RightFoot").y, " model y ", v._model.position.y)
	var l := Vector3(-0.30, 1.45, -0.42)
	var r := Vector3(0.32, 1.25, -0.40)
	v.hand_ik(l, r)
	v.look_at_point(Vector3(2.0, 2.2, -2.0))
	await _wait(40)
	await _snap()
	print("hand errors ", _bone(v, "LeftHand").distance_to(l), " ", _bone(v, "RightHand").distance_to(r))
	var gaze := (final["Head"] as Transform3D).basis * Vector3.FORWARD
	print("gaze ", gaze, " wanted ", (Vector3(2.0, 2.2, -2.0) - _bone(v, "Head")).normalized())
	v.clear_ik()
	v.look_at_point(null)
	# Sprint along x with real motion, stop, then turn.
	v.position = Vector3(-6, 0, 3)
	v.rotation.y = -PI / 2
	v.settle()
	v.locomotion(7.4)
	for i in 5:
		for k in 9:
			await process_frame
			v.position.x += 7.4 / 60.0
			_aim(v.position + Vector3(0.6, 0.9, 4.6), v.position + Vector3(0, 0.95, 0))
		await _snap()
	v.play(&"idle", 0.2)
	for n in [4, 10, 20]:
		await _wait(n)
		await _snap()
	v.rotation.y = PI / 2
	await _wait(5)
	await _snap()
	await _wait(30)
	await _snap()
	v.visible = false
	# LODs forced, then a cheap crowd.
	for i in 3:
		var f := CharacterVisual.create("folk_b" if i < 3 else "ilo")
		world.add_child(f)
		f.position = Vector3(20 + i, 0, 0)
		f.set_dye(5, 5)
		for m in f._meshes:
			m.visibility_range_begin = 0.0
			m.visibility_range_end = 0.0
			m.visible = m.name == "LOD%d" % i
	_aim(Vector3(21, 1.4, -5.6), Vector3(21, 0.95, 0))
	await _wait(6)
	await _snap()
	var names := ["folk_a", "folk_b", "folk_c", "folk_d", "folk_e", "folk_f"]
	for i in 36:
		var f := CharacterVisual.create(names[i % 6], true)
		world.add_child(f)
		f.position = Vector3(10 + (i % 9) * 1.1, 0, 20 + (i / 9) * 1.6)
		f.rotation.y = i * 1.3
		f.set_dye(1 + i % 6, 1 + i % 6)
		f.play([&"idle", &"talk_a", &"walk", &"haggle"][i % 4], 0.0)
	_aim(Vector3(14, 3.0, 12), Vector3(14.5, 0.9, 22))
	await _wait(6)
	var t := Time.get_ticks_usec()
	await _wait(10)
	print("crowd frame ms ", (Time.get_ticks_usec() - t) / 10000.0)
	await _snap()
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var cols := 7
	var sheet := Image.create(w * cols, h * ceili(shots.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(w * (i % cols), h * (i / cols)))
	sheet.save_png(out)
	quit()


func _bone(_v: CharacterVisual, n: String) -> Vector3:
	return (final[n] as Transform3D).origin


func _aim(from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _snap() -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	shots.append(img)


func _block(world: Node3D, at: Vector3, size: Vector3, seen: bool) -> void:
	var b := StaticBody3D.new()
	b.position = at
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	b.add_child(c)
	if seen:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		(m.mesh as BoxMesh).size = size
		b.add_child(m)
	world.add_child(b)
