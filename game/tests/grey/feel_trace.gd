extends Node
## Writes down what the runner and the camera do, tick by tick, for tuning.
##   godot --headless --fixed-fps 60 --path game res://tests/grey/feel_trace.tscn --
##       --out=/tmp/a.csv [--job=ledger --day=0 --route=<id>] [--seconds=120]
##       [--shot=/tmp/a.png@12.5]  (drop --headless for pictures)
##       [--tour=0]  run for fun over the roofs of a quarter (0 yellow, 1 red,
##       2 blue, 3 green), always to the next roof that is a fair way off
##       [--sharp]  with good timing on lines and landings
##       [--plain]  without the speed that a chain of moves gives
## Without a job the bot runs the grey course. Nobody touches the look stick, so
## the camera is judged on what it does by itself.
## Read the file with tools/feel/report.py.

var _out := "user://feel.csv"
var _limit := 120.0
var _shots: Array = [] ## [path, seconds]
var _cfg := {}
var _rows: PackedStringArray = ["t,state,x,y,z,vx,vy,vz,dx,dz,cx,cy,cz,fx,fy,fz,fov,hid,bx,by"]
var _player: Player
var _rig: CameraRig
var _over: Callable
var _t := 0.0
var _tour := -1
var _roofs: RoofTour
var _plain := false
var _sharp := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").get_slice("=", 0)
		var v := a.get_slice("=", 1)
		match k:
			"out": _out = v
			"seconds": _limit = float(v)
			"job", "route": _cfg[k] = v
			"day": _cfg[k] = int(v)
			"tour": _tour = int(v)
			"plain": _plain = true
			"sharp": _sharp = true
			"shot": _shots.append([v.get_slice("@", 0), float(v.get_slice("@", 1))])
	if not _shots.is_empty(): # software rendering is slow: draw only what is kept
		get_window().disable_3d = true
	if _cfg.has("job") or _tour >= 0:
		await _city()
	else:
		_course()
	_run()


func _course() -> void:
	var c := MoveCourse.build(true)
	add_child(c)
	if not _shots.is_empty():
		GrinStreet.light(c)
	_player = c.spawn(MoveCourse.START)
	_rig = CameraRig.new()
	c.add_child(_rig)
	_rig.follow(_player)
	_rig.camera.make_current()
	var bot := BotDriver.along(MoveCourse.steps())
	_player.driver = bot
	_over = func() -> bool: return bot.done


func _city() -> void:
	var p := Play.new()
	p.cfg = {"day": 0, "bot": true, "quiet": true, "crowd": 20, "wardens": 0}.merged(_cfg, true)
	if _tour >= 0 and _shots.is_empty():
		p.cfg.light = true
	add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	_player = p.player
	_rig = p.rig
	if _rig == null:
		_rig = CameraRig.new()
		p.add_child(_rig)
		_rig.follow(_player)
	_over = func() -> bool: return p.runner.finished or p.bot.gave_up != ""
	if _tour >= 0:
		p.runner.set_physics_process(false)
		_roofs = RoofTour.make(p, _tour)
		_roofs.sharp = _sharp
		p.player.driver = _roofs
		_over = func() -> bool: return false


func _run() -> void:
	while _t < _limit and not _over.call():
		await get_tree().process_frame
		_t += get_process_delta_time()
		if _plain:
			_player.chain.links = 0
			_player.chain.level = 0.0
		_note()
		if not _shots.is_empty() and _t >= float(_shots[0][1]):
			await _shoot(_shots.pop_front()[0])
			if _shots.is_empty():
				break
	var f := FileAccess.open(_out, FileAccess.WRITE)
	f.store_string("\n".join(_rows))
	f.close()
	print("feel: %.1f s, %d rows" % [_t, _rows.size() - 1])
	if _roofs != null:
		print("tour: timed %s of %s" % [_roofs.paid, _roofs.chances])
	get_tree().quit()


func _note() -> void:
	var p := _player
	var cam := _rig.camera
	var at := p.get_global_transform_interpolated().origin
	var from := cam.global_position
	var fwd := -cam.global_basis.z
	# head, chest and knees: how much of the runner is behind something
	var hid := 0
	for h: float in [0.45, 1.05, 1.55]:
		var q := PhysicsRayQueryParameters3D.create(from, at + Vector3.UP * h, 1, [p.get_rid()])
		hid += 0 if p.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 1
	var body := cam.global_transform.affine_inverse() * (at + Vector3.UP)
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	var nums: Array[float] = [at.x, at.y, at.z, p.velocity.x, p.velocity.y, p.velocity.z, p.intent.dir.x, p.intent.dir.z,
		from.x, from.y, from.z, fwd.x, fwd.y, fwd.z, cam.fov, hid, body.x / maxf(-body.z, 0.01) / half / (16.0 / 9.0), body.y / maxf(-body.z, 0.01) / half]
	_rows.append("%.4f,%s,%s" % [_t, p.state, ",".join(nums.map(func(n: float) -> String: return "%.6f" % n))])


## The world stands still while the slow picture is drawn.
func _shoot(path: String) -> void:
	get_tree().paused = true
	get_window().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_window().get_texture().get_image().save_png(path)
	get_window().disable_3d = true
	get_tree().paused = false
