extends Node3D
## Real figures beside the same people drawn from baked poses, for comparing.
##   godot --path game --fixed-fps 60 -s "$PWD/tools/characters/preview/late.gd" -- res://npc/dev/figures_view.gd out.png [metres] [seconds]
## Front row: real. Back row, a step to the right: baked, middle model.

const WORDS: Array[StringName] = [&"idle", &"walk", &"talk", &"sweep", &"carry_walk", &"throw"]


func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	var away := float(a[1]) if a.size() > 1 else 6.0
	var secs := float(a[2]) if a.size() > 2 else 1.0
	RenderingServer.render_loop_enabled = false # drawn only for the shot; needs --fixed-fps
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b9c4cc")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aebccc")
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.6
	add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(60, 60)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("8f8a80")
	ground.material_override = grey
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.look_at_from_position(Vector3(3.2, 1.6, -away), Vector3(3.2, 0.9, 0))
	CrowdFigures.on = true
	var looks: Array[NpcLook] = []
	for baked in 2:
		for i in WORDS.size():
			var l := NpcLook.new()
			l.build("warden" if WORDS[i] == &"throw" else NpcLook.FOLK[i], i % 4 + 1, 40 + i)
			l.clip_t = 0.3
			l.position = Vector3(i * 1.25 + baked * 0.62, 0, baked * 0.9)
			add_child(l)
			l.play(WORDS[i])
			looks.append(l)
	await get_tree().process_frame
	await get_tree().process_frame
	for i in looks.size():
		looks[i].pinned = i < WORDS.size()
	var f: CrowdFigures = find_child("Figures", false, false)
	if f == null:
		for c in get_children():
			if c is CrowdFigures:
				f = c
	for l in looks:
		if not l.pinned:
			l.position.z += 0.0
	f.limit = 0 # nobody but the pinned
	for i in int(secs * 60.0):
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	print("draws %d, script %.2f ms, actors %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), f.last_ms, f.actors.size()])
	for l in looks:
		print(l.model, " ", l.doing, " ", l.clip, " ", snappedf(l.clip_t, 0.01), " ", l.actor != null)
	get_tree().quit()
