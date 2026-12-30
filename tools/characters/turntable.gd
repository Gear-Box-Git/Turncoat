extends SceneTree
## Somebody from every side: a row for each moment, a column for each view.
##   xvfb-run -a godot --path game -s "$PWD/tools/characters/turntable.gd" -- out.png warden idle:0,walk:0.25,throw_water:0.5
##     folk_a:child is the same person as a child
##     [--look=3] which of those who share the model   [--dye=1]
##     [--near=Head] close up on a bone               [--away=5] metres from the camera: 5, 12 and 30 show the three models
##     [--bare]     a warden without his helmet
##     [--wide=0.62] metres across the picture
##     [--cell=240] pixels of one picture
## A moment is a clip and how far into it, 0 to 1.

const VIEWS := {"front": Vector3(0, 0, -1), "quarter": Vector3(0.7, 0.15, -0.7), "right": Vector3(1, 0, 0), "behind_r": Vector3(0.7, 0.15, 0.7),
	"back": Vector3(0, 0, 1), "left": Vector3(-1, 0, 0), "above": Vector3(0.25, 1.0, -0.45), "below": Vector3(0.25, -0.7, -0.7)}
const APART := 60.0


func _initialize() -> void:
	_run.call_deferred()


func _opt(name_: String, otherwise: String) -> String:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--" + name_ + "="):
			return s.get_slice("=", 1)
	return otherwise


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var who := a[1]
	var moments := a[2].split(",")
	var cell := int(_opt("cell", "240"))
	var near := _opt("near", "")
	var away := float(_opt("away", "5"))
	root.disable_3d = true
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.5
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.55, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.7
	world.add_child(env)
	var full := who in ["ilo", "oda", "mordant", "judge"]
	var tall := cell if near != "" else cell * 5 / 4
	var wide := float(_opt("wide", "0.62" if near != "" else "2.3"))
	var people: Array[CharacterVisual] = []
	var cams: Array = []
	for r in moments.size():
		var v := CharacterVisual.create(who.trim_suffix(PoseBake.CHILD), not full)
		v.position = Vector3(r, 0, r * 0.4) * APART
		world.add_child(v)
		if not full:
			v.vary(int(_opt("look", "0")))
		if v.helmet and "--bare" in OS.get_cmdline_user_args():
			v.helmet.hide()
		v.set_dye(int(_opt("dye", "1")), int(_opt("dye", "1")))
		v.set_physics_process(false)
		if who.ends_with(PoseBake.CHILD):
			v.scale = Vector3.ONE * PoseBake.CHILD_SIZE
		v.play(moments[r].get_slice(":", 0), 0.0)
		people.append(v)
		for view: String in VIEWS:
			var sub := SubViewport.new()
			sub.size = Vector2i(cell, tall)
			sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			sub.msaa_3d = Viewport.MSAA_2X
			sub.world_3d = root.world_3d
			root.add_child(sub)
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = wide
			cam.far = away + 8.0
			sub.add_child(cam)
			cams.append([cam, sub, view, r])
	var things: Array[MeshInstance3D] = []
	for r in moments.size():
		var clip := StringName(moments[r].get_slice(":", 0))
		var kind: StringName = PoseBake.HOLDS.get(clip, &"")
		things.append(null)
		if kind != &"":
			var thing := MeshInstance3D.new()
			thing.mesh = NpcProps.mesh(kind)
			people[r].skeleton.add_child(thing)
			things[r] = thing
	RenderingServer.render_loop_enabled = false # nothing to see until the cloth has settled
	for k in 24: # cloth on springs finds its place
		for r in moments.size():
			var t := float(moments[r].get_slice(":", 1)) * people[r].player.current_animation_length
			people[r].player.speed_scale = 0.0
			people[r].player.seek(minf(t, people[r].player.current_animation_length - 0.001), true)
			if who.ends_with(PoseBake.CHILD):
				people[r].skeleton.set_bone_pose_scale(people[r].skeleton.find_bone("Head"), Vector3.ONE * PoseBake.CHILD_HEAD)
			if things[r]:
				things[r].transform = NpcProps.place(PoseBake.HOLDS[StringName(moments[r].get_slice(":", 0))], people[r].skeleton, moments[r].get_slice(":", 0), t)
		if k == 21:
			RenderingServer.render_loop_enabled = true
		for c: Array in cams:
			var v := people[c[3]]
			var at := v.position + Vector3(0, 0.95, 0)
			if near != "":
				at = v.joint_at(near) + Vector3(0, 0.08 if near == "Head" else 0.0, 0)
			var way: Vector3 = (VIEWS[c[2]] as Vector3).normalized()
			(c[0] as Camera3D).look_at_from_position(at + way * away, at)
		await process_frame
	await RenderingServer.frame_post_draw
	var out := Image.create(cell * VIEWS.size(), tall * moments.size(), false, Image.FORMAT_RGB8)
	for i in cams.size():
		var img: Image = (cams[i][1] as SubViewport).get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		out.blit_rect(img, Rect2i(0, 0, cell, tall), Vector2i(cell * (i % VIEWS.size()), tall * int(cams[i][3])))
	out.save_png(a[0])
	quit()
