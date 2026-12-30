extends SceneTree
## Every piece of the city kit from six sides, below and behind included: what has
## no back, floats apart or is inside out shows here before anybody walks round it.
##   xvfb-run -a godot --path game -s "$PWD/tools/city/turntable.gd" -- out_dir [part of a name,...] [--cell=170] [--rows=8]
##   [--backs]  the insides of surfaces in red instead: nobody should ever see one, except where the piece stands on a floor or wall
## A row a piece, named at its left with its size in metres; `rows` to a picture.

const VIEWS: Array[Vector3] = [Vector3(0.45, 0.35, 1), Vector3(1, 0.2, 0.15), Vector3(-0.45, 0.35, -1), Vector3(-1, 0.2, -0.15), Vector3(0.2, 1, 0.35), Vector3(0.35, -0.9, 0.6)]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cell := 170
	var rows := 8
	var want: PackedStringArray = []
	var backs: ShaderMaterial = null
	var args := OS.get_cmdline_user_args()
	for a in args.slice(1):
		if a.begins_with("--cell="):
			cell = int(a.get_slice("=", 1))
		elif a.begins_with("--rows="):
			rows = int(a.get_slice("=", 1))
		elif a == "--backs":
			backs = ShaderMaterial.new()
			backs.shader = Shader.new()
			backs.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; void fragment() { ALBEDO = FRONT_FACING ? vec3(0.02) : vec3(1.0, 0.0, 0.0); }"
		else:
			want = a.split(",")
	await process_frame
	var kit: GDScript = load("res://world/city_kit.gd")
	var names: Array = kit.names().filter(func(n: StringName) -> bool:
		return want.is_empty() or Array(want).any(func(w: String) -> bool: return String(n).contains(w)))
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	physics_interpolation = false # the camera jumps from side to side
	root.disable_3d = true
	var view := SubViewport.new()
	view.size = Vector2i(cell, cell)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.3
	view.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.85, 0.2, 0.85) # nothing in the city is this colour
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	view.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 28.0
	view.add_child(cam)
	var piece := MeshInstance3D.new()
	piece.material_override = backs
	view.add_child(piece)
	for page in ceili(names.size() / float(rows)):
		var sheet := Image.create(cell * VIEWS.size(), cell * mini(rows, names.size() - page * rows), false, Image.FORMAT_RGB8)
		for r in rows:
			var i := page * rows + r
			if i >= names.size():
				break
			piece.mesh = kit.mesh(names[i])
			var box := piece.mesh.get_aabb()
			var far := box.size.length() * 0.5 / sin(deg_to_rad(cam.fov * 0.5)) + 0.01
			cam.near = maxf(0.01, far * 0.05)
			cam.far = far * 3.0
			var seen: PackedStringArray = []
			for v in VIEWS.size():
				cam.look_at_from_position(box.get_center() + VIEWS[v].normalized() * far, box.get_center())
				await process_frame
				await RenderingServer.frame_post_draw
				var img := view.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				if backs:
					var n := [0, 0]
					for px in range(0, cell * cell, 3):
						var c := img.get_pixel(px % cell, px / cell)
						if c.b < 0.5:
							n[1 if c.r > 0.5 else 0] += 1
					seen.append("%3d%%" % (100.0 * n[1] / maxi(1, n[0] + n[1])))
				sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i(v * cell, r * cell))
			print("%d.%d %s %.2v from %.2v" % [page, r, names[i], box.size, box.position] + ("  insides " + " ".join(seen) if backs else ""))
		sheet.save_png(args[0].path_join("kit_%02d.png" % page))
	quit()
