extends Node
## The small scenes of CrowdScenes in the real city, one picture each.
##   godot --path game --fixed-fps 60 -s "$PWD/tools/characters/preview/late.gd" -- res://npc/dev/scenes_view.gd out.png [x z]

var _play := Play.new()
var _shots: Array[Image] = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	RenderingServer.render_loop_enabled = false # drawn only for the shots; needs --fixed-fps
	get_window().disable_3d = true
	_play.process_mode = Node.PROCESS_MODE_PAUSABLE
	_play.cfg = {"job": "first_wash", "day": 0, "quiet": true, "fresh": true}
	add_child(_play)
	while not _play.ready_to_play:
		await get_tree().process_frame
	_play.hud.visible = false
	_play.coach.process_mode = Node.PROCESS_MODE_DISABLED
	_play.player.set_control(false)
	_play.player.coat.set_dry(Dye.YELLOW)
	_play.player.warp(Transform3D(Basis(), Vector3(float(a[1]) if a.size() > 2 else 46.0, 0, float(a[2]) if a.size() > 2 else 44.0)))
	_play.rig.set_process(false)
	_play.rig.set_physics_process(false)
	_play.rig.camera.top_level = true
	_play.rig.camera.fov = 45.0
	var s := _play.crowd.scenes
	s._apple_in = 0.0
	await _wait(4.0)
	print("racks ", s.racks.map(func(r: CrowdScenes.Rack) -> Vector3: return r.pos.snapped(Vector3.ONE)))
	await _look(func() -> Vector3: return (s.cast[0].position + s.cast[1].position) * 0.5, 4.2)
	await _look(func() -> Vector3: return s.cast[2].position.lerp(s.cast[3].position, 0.5) - Vector3.UP * 0.3, 4.0)
	await _look(func() -> Vector3: return s.cast[4].position, 3.8)
	for i in 1500:
		if s.buyer and s.buyer.look.eating:
			break
		await get_tree().physics_frame
	print("buyer ", s.buyer)
	await _wait(1.2)
	await _look(func() -> Vector3: return s.buyer.position + Vector3.UP * 0.3 if s.buyer else Vector3.ZERO, 3.0)
	var z := _shots[0].get_size()
	var sheet := Image.create(z.x * 2, z.y * 2, false, Image.FORMAT_RGB8)
	for i in _shots.size():
		sheet.blit_rect(_shots[i], Rect2i(Vector2i.ZERO, z), Vector2i(i % 2 * z.x, i / 2 * z.y))
	sheet.save_png(a[0])
	print("crowd step") # the capture wrapper waits for this
	get_tree().quit()


func _wait(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


## From whichever side is clear.
func _look(what: Callable, away: float) -> void:
	var at: Vector3 = what.call() + Vector3.UP * 0.95
	var from := at
	var best := 0.0
	for i in 12:
		var way := Vector3(sin(TAU * i / 12.0), 0.22, cos(TAU * i / 12.0))
		var hit := _play.crowd.ray(at, at + way * (away + 1.0), 1)
		var far := away if hit.is_empty() else minf(away, at.distance_to(hit.position) - 0.4)
		if far > best + 0.01:
			best = far
			from = at + way * far
	_play.rig.camera.look_at_from_position(from, at)
	await get_tree().process_frame
	get_tree().paused = true
	get_window().disable_3d = false
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	_shots.append(img)
	RenderingServer.render_loop_enabled = false
	get_window().disable_3d = true
	get_tree().paused = false
