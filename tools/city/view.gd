extends SceneTree
## Pictures of the city without playing it, several from one build.
##   godot --path game -s "$PWD/tools/city/view.gd" -- out_dir shots.json
## shots.json: {"size": [1280, 720], "wash": [1], "shots": [{"name": "a", "at": [x, y, z], "to": [x, y, z],
##   "look": "rain", "quality": 2, "frames": 6, "fov": 70, "boost": true, "cut": 4.0, "after": 60}]}
## `part`: 0..1 of the way into the look, as when a job brings rain.
## `sheets`: "wet" or "dry" hangs all six dyes in a row at `to`.
## "crowd": true at the top puts the benchmark's townsfolk in the streets.
## `people`: [[x, z], ...] stands dummies there for a sheet to fall on.
## `pieces`: [["jug", [x, y, z]], ...] stands kit pieces there, as a job would.
## `cut` cuts every line within that many metres of `to`, then waits `after` frames.
## `awning`: "runner" drops somebody three metres on to the awning nearest `to`, "cut" cuts it; then waits `after` frames.
## Prints draw calls (seen + shadow) and triangles for each.
## With "bench": quality, stills and counts at the middle of each part of the benchmark.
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
	await load("res://world/first_shaders.gd").call(&"show", root) # or Godot may freeze: docs/PERFORMANCE.md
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
	if spec.has("bench"):
		for p: Array in load("res://bench/benchmark.gd").PARTS:
			var at: Vector3 = load("res://bench/benchmark.gd").at(p, 0.5, 0)
			var to: Vector3 = load("res://bench/benchmark.gd").at(p, 0.5, 1)
			spec.get_or_add("shots", []).append({"name": "q%d_%s" % [spec.bench, String(p[0]).to_snake_case().replace(" ", "_")], "look": p[1],
				"quality": spec.bench, "at": [at.x, at.y, at.z], "to": [to.x, to.y, to.z], "frames": spec.get("frames", 2)})
	if spec.get("crowd", false):
		await _crowd(city)
	var shown: Array[Node3D] = []
	for s: Dictionary in spec.get("shots", []):
		settings.values.patterns_boost = s.get("boost", false)
		city.weather.call(&"_patterns")
		settings.values.quality = int(s.get("quality", 2))
		settings.call(&"_apply_display")
		city.weather.call(&"_quality")
		if s.has("part"): # caught that far into a seven second change of weather
			city.weather.change(s.look, 7.0, 0.7)
			city.weather._process(7.0 * float(s.part))
		else:
			city.weather.change(s.get("look", "clear"), 0.01, spec.get("wind", 0.35))
		cam.fov = s.get("fov", 70.0)
		cam.look_at_from_position(_v(s.at), _v(s.to))
		city.weather._inside = -1.0 # eyes already used to the place
		city.weather._look_in = 0.0
		for q: Array in s.get("people", []):
			var m := MeshInstance3D.new()
			m.mesh = CapsuleMesh.new()
			m.mesh.radius = 0.25
			m.mesh.height = 1.1
			m.position = Vector3(q[0], 0.0, q[1])
			m.add_to_group(&"npc")
			root.add_child(m)
		if s.has("sheets"): # all six dyes hung in a row, wet or dry
			for d in 6:
				var c: Node3D = load("res://world/traversal/cloth.gd").call(&"make", d + 1, s.sheets == "wet", Vector2(1.9, 2.4))
				c.position = _v(s.to) + Vector3((d - 2.5) * 2.1, 1.3, 0)
				root.add_child(c)
				shown.append(c)
		for e: Array in s.get("pieces", []):
			var n: Node3D = load("res://missions/kit_node.gd").call(&"make", e[0])
			n.position = _v(e[1])
			root.add_child(n)
			shown.append(n)
		if s.has("cut"):
			for l in get_nodes_in_group(&"swing_line"):
				if ((l.a + l.b) * 0.5).distance_to(_v(s.to)) < float(s.cut):
					l.cut()
			for i in int(s.get("after", 60)):
				await physics_frame
		if s.has("awning"):
			var near: Node3D = null
			for a: Node3D in get_nodes_in_group(&"awning"):
				if near == null or a.global_position.distance_to(_v(s.to)) < near.global_position.distance_to(_v(s.to)):
					near = a
			if s.awning == "cut":
				near.call(&"cut")
			else:
				var who: Node3D = load("res://player/player.gd").new()
				who.position = near.call(&"centre") + Vector3.UP * 3.0
				root.add_child(who)
				shown.append(who)
				cam.make_current()
			for i in int(s.get("after", 60)):
				await physics_frame
			for w in shown:
				print("runner is %.2f m over the canvas" % (w.position.y - near.call(&"centre").y))
		root.disable_3d = false
		for i in int(s.get("frames", 3)):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(s.name + ".png"))
		print("%-14s q%d %s" % [s.name, s.get("quality", 2), _count()[1]])
		for c in shown:
			c.free()
		shown.clear()
		root.disable_3d = true
	print("memory: textures %d MB; meshes %d MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) >> 20])
	quit()


func _crowd(city: Node3D) -> void:
	var b: GDScript = load("res://bench/benchmark.gd")
	var crowd: Node3D = load("res://npc/crowd.gd").new()
	root.add_child(crowd)
	crowd.setup(city.streets, city.spots(), city.flows(), 7)
	crowd.spawner.recycling = false
	b.populate(crowd, city)
	for i in 30:
		await physics_frame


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
