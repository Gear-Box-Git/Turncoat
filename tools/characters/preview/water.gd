extends Node
## Thrown water close up, before dark cloth and before pale stone.
##   godot --path game --resolution 1280x800 -s <late.gd> -- <this> out.png     (needs env SHOT)
## Top: the bucketful in flight. Bottom: the crown where it lands. Left to right: later.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	add_child(world)
	(load(OS.get_environment("SHOT")) as GDScript).new()._stage(world, "sun")
	for i in 8:
		var wall := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.75, 5, 0.1)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.03, 0.03, 0.04) if i % 2 == 0 else Color(0.62, 0.52, 0.38)
		b.material = m
		wall.mesh = b
		wall.position = Vector3(i * 0.75 - 2.625, 1.3, -0.9)
		world.add_child(wall)
	var cam := Camera3D.new()
	cam.fov = 34.0
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 4.6), Vector3(0, 1.45, 0))
	for i in 4:
		var x := i * 1.5 - 2.25
		var age: float = [0.06, 0.18, 0.32, 0.5][i]
		var tongue := MeshInstance3D.new()
		tongue.mesh = Bucket._tongue_shape()
		var spray := MultiMeshInstance3D.new()
		spray.multimesh = Bucket._spray_drops()
		for g: GeometryInstance3D in [tongue, spray]:
			g.material_override = WaterSplash.material(&"throw" if g == tongue else &"drops")
			g.custom_aabb = AABB(Vector3.ONE * -4, Vector3.ONE * 8)
			world.add_child(g)
			g.global_transform = Transform3D(Basis.looking_at(Vector3(1, 0.1, 0.35)), Vector3(x, 2.15, 0))
			g.set_instance_shader_parameter(&"age", age)
		tongue.set_instance_shader_parameter(&"seed", 3.0 + i)
		spray.set_instance_shader_parameter(&"flow", Vector3(5, 0.5, 1.7))
		var s := WaterSplash.at(world, Vector3(x, 0.9, 0), Vector3(-0.8, 0.1, 0.6), Vector3(5, -1, -2))
		s.set_process(false)
		s._process([0.05, 0.14, 0.26, 0.4][i])
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1])
	get_tree().quit()
