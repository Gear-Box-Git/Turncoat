extends SceneTree
## The caught moment, warden and Ilo together, from the height and distance of the
## gameplay camera (top) and close (bottom).
##   godot --path game -s <this> -- out.png t[,t...]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var world := Node3D.new()
	root.add_child(world)
	(load(OS.get_environment("SHOT")) as GDScript).new()._stage(world, "sun")
	var ilo := CharacterVisual.create("ilo")
	var w := CharacterVisual.create("warden", true)
	world.add_child(ilo)
	world.add_child(w)
	ilo.set_dye(3, 3)
	w.position = Vector3(0, 0, -0.85)
	w.rotation.y = PI
	w.look_towards(Vector3(0, 1.6, 0))
	var cam := Camera3D.new()
	world.add_child(cam)
	ilo.play(&"caught", 0.12)
	w.play(&"collar", 0.25)
	var times := a[1].split_floats(",")
	var cell := root.size
	var out := Image.create(cell.x * times.size(), cell.y * 2, false, Image.FORMAT_RGB8)
	var t := 0.0
	for i in times.size():
		while t < times[i]:
			await process_frame
			t += 1.0 / 60.0 # with --fixed-fps 60
		for r in 2:
			cam.fov = 60.0 if r == 0 else 45.0
			cam.look_at_from_position(Vector3(2.4, 2.3, 3.2) if r == 0 else Vector3(2.5, 1.6, 0.6), Vector3(0, 1.2, -0.4) if r == 0 else Vector3(0, 1.05, -0.4))
			await process_frame
			t += 1.0 / 60.0
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			out.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * i, cell.y * r))
	out.save_png(a[0])
	quit()
