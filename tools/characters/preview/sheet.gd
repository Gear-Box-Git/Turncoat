extends SceneTree
## Contact sheet: each row a clip, frames spread over its length.
##   godot --path game -s <this> -- out.png who clip[,clip...] frames side|front|q [--raw] [--look=1]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var world := Node3D.new()
	root.add_child(world)
	(load(OS.get_environment("SHOT")) as GDScript).new()._stage(world, "sun")
	var v := CharacterVisual.create(a[1])
	world.add_child(v)
	v.set_dye(1, 1)
	for s in a:
		if s.begins_with("--look="): # which of the townspeople who share the model
			v.vary(int(s.get_slice("=", 1)))
	if "--raw" in a:
		for m in v.skeleton.find_children("*", "SkeletonModifier3D", true, false):
			m.set("active", false)
		v.set_process(false)
	v.set_physics_process(false)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	world.add_child(cam)
	var clips := a[2].split(",")
	var n := int(a[3])
	var w := root.size
	var cell := Vector2i(w)
	var out := Image.create(cell.x * n, cell.y * clips.size(), false, Image.FORMAT_RGB8)
	for r in clips.size():
		var clip := clips[r]
		var L := v.clip_length(clip)
		var loops: bool = v.player.get_animation(clip).loop_mode != Animation.LOOP_NONE
		var tall := clip in ["hang", "shimmy_l", "shimmy_r", "mantle", "climb_up", "climb_down", "swing", "banner_slide", "wallrun_up"]
		cam.size = 2.9 if tall else 2.25
		var y := 1.15 if tall else 0.98
		var dir := {"side": Vector3(4, 0, 0), "front": Vector3(0, 0, -4), "q": Vector3(2.6, 0.7, -3.0), "back": Vector3(-1.8, 0.9, 3.4)}[a[4]] as Vector3
		cam.look_at_from_position(Vector3(0, y, 0) + dir, Vector3(0, y, 0))
		v.play(clip, 0.0)
		v.player.pause()
		for i in n:
			v.player.seek(L * (float(i) / n if loops else float(i) / (n - 1)), true)
			for k in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			out.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * i, cell.y * r))
	out.save_png(a[0])
	quit()
