extends SceneTree
## What a frame costs the processor in the benchmark's market, without drawing:
##   godot --headless --fixed-fps 60 --path game -s "$PWD/tools/city/cpu.gd"
## Times stretches of frames with one thing switched off, between stretches with
## everything on. The difference is what that thing costs. Compare runs on one computer only.

const FRAMES := 90
const ROUNDS := 5

var city: Node3D
var crowd: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var b: GDScript = load("res://bench/benchmark.gd")
	city = load("res://world/city.gd").call(&"build", b.DAY)
	root.add_child(city)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(50.4, 2.0, 38), Vector3(52, 1.0, 50))
	cam.make_current()
	crowd = load("res://npc/crowd.gd").new()
	root.add_child(crowd)
	crowd.setup(city.streets, city.spots(), city.flows(), 7)
	crowd.spawner.recycling = false
	b.populate(crowd, city)
	for i in 120:
		await process_frame
	var visuals := _with_script("character_visual.gd")
	var cloths := _with_script("cloth_visual.gd")
	var areas := get_nodes_in_group(&"cloth")
	var mixers := root.find_children("*", "AnimationMixer", true, false)
	var bones := root.find_children("*", "SkeletonModifier3D", true, false)
	print("%d people, %d figures, %d cloths, %d animation mixers, %d bone modifiers" % [crowd.people.size(), visuals.size(), cloths.size(), mixers.size(), bones.size()])
	var tests := {
		"crowd: minds, sight, walking": func(on: bool) -> void: crowd.set_physics_process(on),
		"figures: script": func(on: bool) -> void:
			for n in visuals:
				n.set_process(on)
				n.set_physics_process(on),
		"figures: animation": func(on: bool) -> void:
			for n in mixers:
				n.active = on,
		"figures: bone modifiers": func(on: bool) -> void:
			for n in bones:
				n.active = on,
		"cloth: look": func(on: bool) -> void:
			for n in cloths:
				n.set_process(on),
		"cloth: touch": func(on: bool) -> void:
			for n in areas:
				n.set_physics_process(on),
		"foot shadows": func(on: bool) -> void:
			for n in _with_script("foot_shadows.gd"):
				n.set_process(on),
		"weather": func(on: bool) -> void: city.weather.set_process(on),
		"sound": func(on: bool) -> void: root.get_node(^"Audio").process_mode = Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_DISABLED,
	}
	var saved := {}
	var all: Array[float] = []
	for r in ROUNDS:
		for k: String in tests:
			var with: float = await _time()
			tests[k].call(false)
			var without: float = await _time()
			tests[k].call(true)
			saved.get_or_add(k, []).append(with - without)
			all.append(with)
	all.sort()
	print("a frame with everything: %.2f ms" % all[all.size() / 2])
	var rows := []
	for k: String in saved:
		saved[k].sort()
		rows.append([saved[k][ROUNDS / 2], k])
	rows.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
	for r: Array in rows:
		print("%6.2f ms  %s" % r)
	print("crowd says %.2f ms a step" % crowd.cost_ms)
	quit()


func _with_script(file: String) -> Array[Node]:
	return root.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and n.get_script().resource_path.get_file() == file)


## Median milliseconds a frame.
func _time() -> float:
	await process_frame
	var t: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		await process_frame
		var now := Time.get_ticks_usec()
		t.append((now - last) / 1000.0)
		last = now
	t.sort()
	return t[FRAMES / 2]
