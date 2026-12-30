class_name CityWarmUp
extends RefCounted
## Draws everything a job may show once, while the loading cloth hides it, so that
## no shader is compiled in the middle of a jump: every look of the weather, the
## inside of the dome, dye drops, a sheet in motion and a warden's bucket of water.

const VIEWS := [ ## [eye, target, look]
	[Vector3(0, 28, 80), Vector3(0, 8, 0), "clear"],
	[Vector3(-8, 1.7, 15), Vector3(-7, 3.4, 2), "dusk"],
	[Vector3(50, 2.4, 20), Vector3(50, 2.5, 50), "night"],
	[Vector3(50, 2.4, 20), Vector3(50, 2.5, 50), "rain"],
]
const PATIENCE := 90 ## frames to wait for the last pipelines
const QUIET := 4 ## frames without a new one before going on
const KINDS := [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]


static func run(city: City) -> void:
	var tree := city.get_tree()
	var before := city.get_viewport().get_camera_3d()
	var props := _props(city)
	var cam := Camera3D.new()
	cam.far = 900.0
	city.add_child(cam)
	cam.make_current()
	for v: Array in VIEWS:
		cam.look_at_from_position(v[0], v[1])
		props.global_transform = cam.global_transform
		city.weather.show_look(v[2])
		city.fx.splash(cam.to_global(Vector3(0, 0, -4)), Vector3.ZERO, Dye.RED)
		for i in 2:
			await tree.process_frame
			if not is_instance_valid(city) or not city.is_inside_tree():
				return
	city.weather.show_look("")
	var made := compiled()
	var quiet := 0
	for i in PATIENCE:
		await tree.process_frame
		if not is_instance_valid(city) or not city.is_inside_tree():
			return
		var n := compiled()
		quiet = quiet + 1 if n == made else 0
		made = n
		if quiet >= QUIET:
			break
	if is_instance_valid(before):
		before.make_current()
	props.queue_free()
	cam.queue_free()


## Pipelines made since the game started.
static func compiled() -> int:
	return KINDS.reduce(func(t: int, k: int) -> int: return t + RenderingServer.get_rendering_info(k), 0)


## Of those, the ones a frame had to wait for: each is a stutter.
static func waited_for() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)


static func _props(city: City) -> Node3D:
	var n := Node3D.new()
	city.add_child(n)
	var c := Cloth.make(Dye.RED, true, Vector2(1.6, 1.6))
	c.position = Vector3(0, 0.8, -5)
	n.add_child(c)
	c.monitoring = false
	c.remove_from_group(&"cloth")
	c.visual.call(&"warm")
	var b := Bucket.new()
	n.add_child(b)
	b.launch(Vector3(1, 0, -4), Vector3(1, 0, -5), 1.0)
	return n
