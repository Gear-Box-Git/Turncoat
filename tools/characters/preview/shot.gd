extends SceneTree
## Capture dressed figures in sun and shade.
##   godot --path game -s <this> -- out.png "name[:dye[:to:soak:wet]],..." light "x,y,z>tx,ty,tz@fov"...  light: sun | shade
## Optional --anim=clip@time, --mood=name, --look=x,y,z and --boost.

const D := preload("res://core/dye.gd")

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: Array[String] = []
	var anim := ""
	var at := 0.0
	var boost := false
	var moods := PackedStringArray()
	var look: Variant = null
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--anim="):
			anim = s.trim_prefix("--anim=").get_slice("@", 0)
			at = float(s.get_slice("@", 1))
		elif s.begins_with("--mood="):
			moods = s.trim_prefix("--mood=").split(",")
		elif s.begins_with("--look="):
			var l := s.trim_prefix("--look=").split_floats(",")
			look = Vector3(l[0], l[1], l[2])
		elif s == "--boost":
			boost = true
		else:
			a.append(s)
	var world := Node3D.new()
	root.add_child(world)
	_stage(world, a[2])
	var cam := Camera3D.new()
	world.add_child(cam)
	var x := 0.0
	for spec in a[1].split(","):
		var p := spec.split(":")
		var v: CharacterVisual = CharacterVisual.create(p[0])
		v.position.x = x
		x += 1.0
		world.add_child(v)
		if p.size() > 1:
			v.set_dye(int(p[1]), int(p[2]) if p.size() > 2 else int(p[1]), float(p[3]) if p.size() > 3 else 1.0)
		if p.size() > 4:
			v.set_wet(float(p[4]))
		if boost:
			CharacterVisual._mats[p[0] + "/cloth"].set_shader_parameter("patterns_boost", 1.0)
		if moods.size() > 0:
			v.mood(moods[int(x - 1.0) % moods.size()])
		if look != null:
			v.look_towards(v.position + look)
		if anim != "":
			v.play(anim, 0.0)
			v.player.pause()
			v.player.seek(at, true)
	if moods.size() > 0 or look != null:
		for k in 40:
			await process_frame
	var shots: Array[Image] = []
	for i in range(3, a.size()):
		var p := a[i].split(">")
		var e := p[0].split_floats(",")
		var q := p[1].split("@")
		var t := q[0].split_floats(",")
		cam.fov = float(q[1])
		cam.look_at_from_position(Vector3(e[0], e[1], e[2]), Vector3(t[0], t[1], t[2]))
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var out := Image.create(w * shots.size(), h, false, Image.FORMAT_RGB8)
	for i in shots.size():
		shots[i].convert(Image.FORMAT_RGB8)
		out.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(w * i, 0))
	out.save_png(a[0])
	quit()


func _stage(world: Node3D, light: String) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.36, 0.52, 0.74)
	sky.sky_horizon_color = Color(0.80, 0.82, 0.82)
	sky.ground_horizon_color = Color(0.72, 0.66, 0.58)
	sky.ground_bottom_color = Color(0.42, 0.36, 0.30)
	e.sky.sky_material = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.0
	env.environment = e
	world.add_child(env)
	if light == "sun":
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-42, 150, 0)
		sun.light_color = Color(1.0, 0.93, 0.82)
		sun.light_energy = 2.2
		sun.shadow_enabled = true
		sun.shadow_bias = 0.03
		sun.directional_shadow_max_distance = 9.0
		world.add_child(sun)
	else:
		e.ambient_light_energy = 0.6
	var g := MeshInstance3D.new()
	g.mesh = PlaneMesh.new()
	g.mesh.size = Vector2(40, 40)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.46, 0.41, 0.35)
	gm.roughness = 0.95
	g.material_override = gm
	world.add_child(g)
