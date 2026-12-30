extends SceneTree
## People who share models, side by side, to judge how much they differ.
##   godot --path game -s <this> -- out.png folk_a[,folk_b...] each [close]
## Rows are models; every person in a row is the next one of that model.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var world := Node3D.new()
	root.add_child(world)
	(load(OS.get_environment("SHOT")) as GDScript).new()._stage(world, "sun")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	world.add_child(cam)
	var names := a[1].split(",")
	var each := int(a[2])
	var size := root.size
	var out := Image.create(size.x, size.y * names.size(), false, Image.FORMAT_RGB8)
	for r in names.size():
		var row: Array[CharacterVisual] = []
		for i in each:
			var v := CharacterVisual.create(names[r])
			v.position.x = (i - (each - 1) * 0.5) * (0.5 if a.size() > 3 else 0.85)
			world.add_child(v)
			v.set_dye(r % 7, r % 7)
			row.append(v)
		cam.size = 0.6 if a.size() > 3 else 2.15
		cam.look_at_from_position(Vector3(0, 1.6, -4), Vector3(0, 1.58 if a.size() > 3 else 0.95, 0))
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, size), Vector2i(0, size.y * r))
		for v in row:
			v.free()
	out.save_png(a[0])
	quit()
