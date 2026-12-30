extends Node3D
## Ilo and the people in the real city: a bot runs a job, and each moment is
## seen from the gameplay camera and again from close by.
##   godot --fixed-fps 60 --path game -s <late.gd> -- <this> out.png [job] [day] [route] [weather]
## Rows: the gameplay camera, close, the face. Columns: standing, sprinting, climbing
## or pulling up, then the nearest warden and townsperson.

const UP := Vector3.UP
const LIMIT := 60.0 ## seconds of play to wait for all the moments

var play: Play
var near_cam := Camera3D.new()
var rows: Array = [[], [], []]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	RenderingServer.render_loop_enabled = false # drawn only for the shots; needs --fixed-fps
	get_window().disable_3d = true
	play = Play.new()
	play.process_mode = Node.PROCESS_MODE_PAUSABLE
	play.cfg = {"job": a[1] if a.size() > 1 else "first_wash", "day": int(a[2]) if a.size() > 2 else 0,
		"route": a[3] if a.size() > 3 else "hatch", "bot": true, "quiet": true, "dye": "yellow"}
	Game.start_dye = Dye.YELLOW
	add_child(play)
	near_cam.fov = 40.0
	add_child(near_cam)
	while not play.ready_to_play:
		await get_tree().process_frame
	play.hud.visible = false
	play.coach.process_mode = Node.PROCESS_MODE_DISABLED
	if a.size() > 4:
		play.city.weather.change(a[4], 0.0)
		await _ticks(30)
	var p := play.player
	p.set_control(false)
	await _ticks(40)
	await _shoot("standing", p)
	p.set_control(true)
	var left := {"sprint": func() -> bool: return p.state == &"ground" and p.speed() > 6.8,
		"over": func() -> bool: return p.state in [&"mantle", &"climb", &"hang"]}
	var t := 0.0
	var held := 0
	while not left.is_empty() and t < LIMIT:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var now := ""
		for k: String in left:
			if (left[k] as Callable).call():
				now = k
		held = held + 1 if now != "" else 0
		if held >= 14: # well into the move, not its first frame
			await _shoot("%s (%s) at %.1f s" % [now, p.state, t], p)
			left.erase(now)
			held = 0
	if not left.is_empty():
		print("never seen in %d s: %s" % [LIMIT, left.keys()])
	await _people()
	var size: Vector2i = (rows[0][0] as Image).get_size()
	var sheet := Image.create(size.x * (rows[1] as Array).size(), size.y * 3, false, Image.FORMAT_RGB8)
	for r in 3:
		for i in (rows[r] as Array).size():
			sheet.blit_rect(rows[r][i], Rect2i(Vector2i.ZERO, size), Vector2i(size.x * i, size.y * r))
	sheet.save_png(a[0])
	get_tree().quit()


func _people() -> void:
	var from := play.player.global_position
	for warden: bool in [true, false]:
		var best: Npc = null
		for n: Npc in play.crowd.people:
			if (n is Warden) == warden and n.is_inside_tree() and (best == null or n.global_position.distance_to(from) < best.global_position.distance_to(from)):
				best = n
		if best != null:
			await _shoot("warden" if warden else "townsperson", best)


func _shoot(what: String, who: Node3D) -> void:
	print("%s at %s" % [what, who.global_position.snappedf(0.1)])
	get_tree().paused = true
	var ahead := -who.global_basis.z
	if who is Player:
		ahead = (who as Player).facing
	for r in 3:
		var cam := near_cam
		var at := who.global_position + UP * (1.6 if r == 2 else 1.0)
		near_cam.fov = 17.0 if r == 2 else 40.0
		if r == 0 and who is Player:
			cam = play.rig.camera
		else:
			# in front and to the side, wherever there is a clear view
			var side := ahead.cross(UP)
			for d: Vector3 in [ahead + side * 0.7, ahead - side * 0.7, side, -side, -ahead + side, -ahead - side]:
				var eye := at + d.normalized() * (5.0 if r == 0 else (2.9 if r == 1 else 2.0)) + UP * (0.1 if r == 2 else 0.45)
				near_cam.look_at_from_position(eye, at - UP * 0.05)
				var q := PhysicsRayQueryParameters3D.create(at, eye, 1 | 4 | 8) # walls, people, washing
				q.collide_with_areas = true
				q.exclude = [(who as CollisionObject3D).get_rid()]
				if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					break
		cam.make_current()
		get_window().disable_3d = false
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		get_window().disable_3d = true
		img.convert(Image.FORMAT_RGB8)
		rows[r].append(img)
	play.rig.camera.make_current()
	get_tree().paused = false


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
