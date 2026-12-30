extends SceneTree
## Pictures of the city without playing it, several from one build.
##   godot --path game -s "$PWD/tools/city/view.gd" -- out_dir shots.json
## shots.json: {"size": [1280, 720], "wash": [1], "shots": [{"name": "a", "at": [x, y, z], "to": [x, y, z],
##   "look": "rain", "quality": 2, "frames": 6, "fov": 70, "cut": 4.0, "after": 60}]}
## `cut` cuts every line within that many metres of `to`, then waits `after` frames.
## Prints draw calls (seen + shadow) and triangles for each.
## With "perches": quality instead of "shots", only counts, four ways from every perch, worst first.


func _initialize() -> void:
	_run.call_deferred()


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	var px: Array = spec.get("size", [1280, 720])
	root.size = Vector2i(px[0], px[1])
	root.content_scale_size = root.size
	await process_frame
	var settings := root.get_node(^"Settings")
	root.disable_3d = true
	var city: Node3D = load("res://world/city.gd").call(&"build", {"index": spec.get("day", 0),
		"wash": spec.get("wash", [1, 2, 3]).map(func(x: float) -> int: return int(x)), "weather": spec.get("weather", "clear"), "job": spec.get("job", "")})
	root.add_child(city)
	city.weather.env.sky.process_mode = Sky.PROCESS_MODE_QUALITY # a still has no time for the sky to catch up
	var cam := Camera3D.new()
	cam.far = 900.0
	root.add_child(cam)
	cam.make_current()
	for i in 3:
		await physics_frame
	if spec.has("perches"):
		await _perches(city, cam, settings, int(spec.perches))
	for s: Dictionary in spec.get("shots", []):
		settings.values.quality = int(s.get("quality", 2))
		settings.call(&"_apply_display")
		city.weather.call(&"_quality")
		city.weather.change(s.get("look", "clear"), 0.01)
		cam.fov = s.get("fov", 70.0)
		cam.look_at_from_position(_v(s.at), _v(s.to))
		if s.has("cut"):
			for l in get_nodes_in_group(&"swing_line"):
				if ((l.a + l.b) * 0.5).distance_to(_v(s.to)) < float(s.cut):
					l.cut()
			for i in int(s.get("after", 60)):
				await physics_frame
		root.disable_3d = false
		for i in int(s.get("frames", 3)):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(s.name + ".png"))
		print("%-14s q%d %s" % [s.name, s.get("quality", 2), _count()[1]])
		root.disable_3d = true
	quit()


## [draw calls, text] of the last frame.
func _count() -> Array:
	var n: Array[int] = []
	for what: int in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
		for kind: int in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
			n.append(root.get_render_info(kind, what))
	return [n[0] + n[1], "draws %4d = %4d seen + %4d shadow   tris %.2fM + %.2fM" % [n[0] + n[1], n[0], n[1], n[2] / 1e6, n[3] / 1e6]]


func _perches(city: Node3D, cam: Camera3D, settings: Node, quality: int) -> void:
	settings.values.quality = quality
	settings.call(&"_apply_display")
	city.weather.call(&"_quality")
	root.disable_3d = false
	var out := []
	for p: Vector3 in city.perches() + [Vector3(0, 0, 40), Vector3(0, 28, 80)]:
		for side in 4:
			var way := Vector3.FORWARD.rotated(Vector3.UP, side * PI * 0.5 + 0.3)
			cam.look_at_from_position(p + Vector3.UP * 1.7, p + Vector3.UP * 0.9 + way * 6.0)
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var c := _count()
			out.append([c[0], "%-22s side %d  %s" % [p.snappedf(0.1), side, c[1]]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for e: Array in out.slice(0, 12):
		print(e[1])
	print("mean %d over %d views, %d over 1050" % [out.reduce(func(t: int, e: Array) -> int: return t + e[0], 0) / out.size(), out.size(), out.filter(func(e: Array) -> bool: return e[0] > 1050).size()])
