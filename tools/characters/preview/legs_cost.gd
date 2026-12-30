extends SceneTree
## What telling the cloth shader about the legs costs with 80 people.
##   godot --path game --resolution 160x90 -s <this>
## Prints microseconds a frame with and without: main thread, and the renderer's CPU side.

const NAMES := ["folk_a", "folk_b", "folk_c", "folk_d", "folk_e", "folk_f", "warden"]
var people: Array[CharacterVisual] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.2, 4), Vector3(0, 0.8, -8))
	for i in 80: # a street: from 4 to 30 metres away
		var v := CharacterVisual.create(NAMES[i % 7], true)
		root.add_child(v)
		v.position = Vector3((i % 8) * 1.3 - 4.5, 0, -(i / 8) * 2.6)
		v.play(&"walk", 0.0)
		people.append(v)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for k in 20:
		await process_frame
	# The call alone, everybody at once.
	var t := Time.get_ticks_usec()
	for k in 200:
		for v in people:
			v._tell_legs()
	print("telling all 80: %.0f us" % ((Time.get_ticks_usec() - t) / 200.0))
	for on: bool in [true, false, true, false]:
		for v in people:
			if v.skeleton.skeleton_updated.is_connected(v._tell_legs) != on:
				if on:
					v.skeleton.skeleton_updated.connect(v._tell_legs)
				else:
					v.skeleton.skeleton_updated.disconnect(v._tell_legs)
		var render: Array[float] = []
		var frame: Array[float] = []
		var pose: Array[float] = []
		for k in 60:
			await process_frame
			render.append((RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()) * 1000.0)
			# one step of every skeleton, as a frame at 60 a second would do it near the camera
			t = Time.get_ticks_usec()
			for v in people:
				v.player.advance(1.0 / 60.0)
				v.skeleton.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
			frame.append(float(Time.get_ticks_usec() - t))
		render.sort()
		frame.sort()
		print("legs %s: animate and pose all 80 %.0f us, renderer %.0f us (medians)" % ["on " if on else "off", frame[30], render[30]])
	# As the game runs them: far people less often, near ones with faces and looks.
	for v in people:
		v.set_process(false)
		if v.has_method(&"look_towards"):
			v.call(&"look_towards", cam.global_position)
	for z: float in [4.0, -12.0]: # everybody in view, then from the middle of the crowd
		cam.position.z = z
		await process_frame
		var sum := 0.0
		for k in 240:
			t = Time.get_ticks_usec()
			for v in people:
				v._process(1.0 / 60.0)
			sum += Time.get_ticks_usec() - t
			if k % 10 == 0:
				await process_frame
		print("a frame of the game, all 80, camera at %d: %.0f us on average" % [z, sum / 240.0])
	quit()
