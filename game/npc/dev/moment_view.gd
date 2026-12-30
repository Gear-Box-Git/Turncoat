extends Node
## A warden's moments in the real city, in one strip: raising the bucket, the
## water in the air, the splash, the wet patch; then buried, the helmet rolling,
## and dressed again.
##   godot --path game --fixed-fps 60 -s "$PWD/tools/characters/preview/late.gd" -- res://npc/dev/moment_view.gd out.png [weather]

const W := Vector3(27, 0, 27) ## open paving in the square
const P := Vector3(22.5, 0, 23.5)

var _play := Play.new()
var _shots: Array[Image] = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	RenderingServer.render_loop_enabled = false # drawn only for the shots; needs --fixed-fps
	get_window().disable_3d = true
	_play.process_mode = Node.PROCESS_MODE_PAUSABLE
	_play.cfg = {"job": "first_wash", "day": 0, "quiet": true, "crowd": 20, "wardens": 1, "fresh": true}
	add_child(_play)
	while not _play.ready_to_play:
		await get_tree().process_frame
	_play.hud.visible = false
	_play.coach.process_mode = Node.PROCESS_MODE_DISABLED
	if a.size() > 1:
		_play.city.weather.change(a[1], 0.0)
	_play.player.set_control(false)
	_play.player.warp(Transform3D(Basis(), P))
	_play.rig.set_process(false)
	_play.rig.set_physics_process(false)
	_play.rig.camera.top_level = true
	var c := _play.crowd
	c.immune_until = INF
	var w := c.wardens[0]
	w.home = null
	var to := P - W
	w.yaw = atan2(-to.x, -to.z)
	w.place(W)
	w._seek_t = INF
	_aim(Vector3(21.5, 1.7, 29.5), Vector3(24.6, 0.9, 25.4))
	await _wait(0.6)
	w.look.play(&"throw")
	w._think_in = INF
	w.gesture = &"throw"
	await _wait(0.35)
	await _shoot()
	c.throw_bucket(w, false)
	await _wait(0.3)
	await _shoot()
	await _wait(0.42)
	await _shoot()
	await _wait(1.6)
	await _shoot()
	_aim(W + Vector3(-2.6, 1.3, 1.8), W + Vector3(0, 0.6, 0))
	w._think_in = 0.0
	await _wait(0.3)
	w.bury(4.0)
	await _wait(0.45)
	await _shoot()
	await _wait(1.8)
	await _shoot()
	while w._don < 0.8 and w.state == Warden.State.BURIED:
		await _wait(0.02)
	for t: float in [0.0, 0.4, 0.3, 0.3]: # down to the helmet, up with it, on
		await _wait(t)
		_aim(w.position + Vector3(-1.9, 1.2, -2.0), w.position + Vector3(0, 0.8, 0))
		await _shoot()
	await _wait(1.2)
	await _shoot()
	var s := _shots[0].get_size()
	var sheet := Image.create(s.x * 4, s.y * 3, false, Image.FORMAT_RGB8)
	for i in _shots.size():
		sheet.blit_rect(_shots[i], Rect2i(Vector2i.ZERO, s), Vector2i(i % 4 * s.x, i / 4 * s.y))
	sheet.save_png(a[0])
	print("crowd step") # the capture wrapper waits for this
	get_tree().quit()


func _aim(from: Vector3, to: Vector3) -> void:
	_play.rig.camera.fov = 45.0
	_play.rig.camera.look_at_from_position(from, to)


func _wait(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _shoot() -> void:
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
