extends SceneTree
## Look at raw glb files without importing them.
##   godot --path game -s <this> -- file.glb out.png "x,y,z>tx,ty,tz@fov" [more views]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.66, 0.75)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 145, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, -60, 0)
	fill.light_energy = 0.6
	world.add_child(fill)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.8
	var cam := Camera3D.new()
	world.add_child(cam)
	var x := 0.0
	for f in a[0].split(","):
		var d := GLTFDocument.new()
		var s := GLTFState.new()
		if d.append_from_file(f, s) != OK:
			printerr("cannot read ", f)
			quit(1)
			return
		var n: Node3D = d.generate_scene(s)
		n.position.x = x
		x += 1.0
		world.add_child(n)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.material_override = mat
			m.visible = not m.name.begins_with("LOD") or m.name == "LOD0"
	var shots: Array[Image] = []
	for i in range(2, a.size()):
		var p := a[i].split(">")
		var e := p[0].split_floats(",")
		var q := p[1].split("@")
		var t := q[0].split_floats(",")
		cam.fov = float(q[1])
		cam.look_at_from_position(Vector3(e[0], e[1], e[2]), Vector3(t[0], t[1], t[2]))
		for k in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var out := Image.create(w * shots.size(), h, false, Image.FORMAT_RGB8)
	for i in shots.size():
		shots[i].convert(Image.FORMAT_RGB8)
		out.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(w * i, 0))
	out.save_png(a[1])
	quit()
