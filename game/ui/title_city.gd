class_name TitleCity
extends Node3D
## The real city behind the title: a clear washing day, people in the streets
## and Ilo up on the roofs, seen in a few slow shots.
##
## The build takes over half a second, so it runs on a thread while the menu is
## already in use. Textures loaded on that thread wait for this one to draw,
## which would lock up anybody leaving meanwhile, so the shared materials are
## fetched here first, one a frame. `ready_to_show` fires with the whole thing still outside the
## scene; call show_city() behind a cover, wait for `shown`, then lift the cover.
## Nothing here touches the save, and close() may be called at any moment.

signal ready_to_show
signal shown
signal cut_wanted ## a shot is over: cover the view, then call next_shot()

const DAY := {"index": 0, "wash": [Dye.YELLOW, Dye.RED, Dye.BLUE], "weather": "clear", "wind": 0.45, "job": ""}
const SHOT_TIME := 18.0
const PEOPLE := 34
const NEAR := 42.0 ## people are only put this close to what a shot looks at
const MATERIALS: Array[StringName] = [&"city", &"kit", &"tiles", &"tiles_far", &"foliage", &"glass", &"water",
	&"water_low", &"boat", &"boat_out", &"cloth", &"contact", &"eye", &"foot"] ## all of them: a shader with an #include, first read on a thread, waits for the next frame, and when the game closes there is none
const PATIENCE := 30000 ## ms to wait for the builder when leaving: the game must not close under it
const ANSWER := 2000 ## us of answering the builder without a break
const NAP := 50 ## us between; some systems make this many times longer
const SETTLE := 4 ## frames drawn behind the cover, so that the first look is smooth

## from, to: the camera's slow way. look: what it keeps in view. The left third
## of the picture lies under the menu, so everything worth seeing is right of it.
## ilo: feet, yaw in degrees, clip, dye. streets: where people are wanted.
const SHOTS := [
	{"from": Vector3(43.0, 15.1, 37.0), "to": Vector3(42.2, 14.8, 36.2), "look": Vector3(14.0, 11.6, 25.5), "fov": 48.0,
		"ilo": [Vector3(38.15, 13.75, 32.9), 90.0, &"crouch_perch", Dye.NONE], "street": Vector3(36, 0, 50)},
	{"from": Vector3(51.4, 1.8, 31.0), "to": Vector3(51.0, 2.1, 29.4), "look": Vector3(47.2, 4.4, 8.0), "fov": 52.0,
		"ilo": [Vector3(50.8, 0.0, 25.2), 0.0, &"idle", Dye.YELLOW], "street": Vector3(50, 0, 14)},
	{"from": Vector3(28.9, 11.9, 63.7), "to": Vector3(28.3, 11.6, 63.0), "look": Vector3(2.0, 9.5, 24.0), "fov": 50.0,
		"ilo": [Vector3(26.4, 9.6, 59.6), 40.0, &"idle", Dye.RED], "street": Vector3(24, 0, 49)},
]

var maker: Callable = City.build
var city: City
var crowd: Crowd
var cam: Camera3D
var ilo: HubFigure
var shot := 0
static var _stuck: Array[Thread] = [] ## builders that never came back; kept so that they are not freed while running

## The renderer that stands in when there is no window crashes when two threads
## make textures or meshes at once, so there the city is built on this one.
static var on_thread := DisplayServer.get_name() != "headless"

var _thread: Thread
var _warm := -1 ## next of MATERIALS to fetch
var _t := 0.0
var _asked := false
var _live := false
var _quitting := false
var _culling := false
var _quarter := 0


## Low quality keeps the light backdrop.
static func wanted() -> bool:
	return int(Settings.get_v("quality")) > 0


func start() -> void:
	if _warm < 0:
		_warm = 0


## From start() until the city is made or has failed.
func building() -> bool:
	return _warm >= 0 and (_warm <= MATERIALS.size() or _at_work())


func _at_work() -> bool:
	return _thread != null and _thread.is_started()


func _prepare() -> void:
	if _warm < MATERIALS.size():
		CityMaterials.get_mat(MATERIALS[_warm])
	elif not on_thread:
		_made(maker.call(DAY))
	else:
		_thread = Thread.new()
		_thread.start(maker.bind(DAY))
		get_tree().auto_accept_quit = false # closing the window waits as well
	_warm += 1


func _process(dt: float) -> void:
	if _warm >= 0 and _warm <= MATERIALS.size():
		_prepare()
		return
	if _at_work() and not _thread.is_alive():
		var made: Variant = _thread.wait_to_finish()
		get_tree().auto_accept_quit = true
		_made(made)
	if not _live:
		return
	_t += dt
	_aim()
	if _t >= SHOT_TIME and not _asked:
		_asked = true
		cut_wanted.emit()


func _made(it: Variant) -> void:
	if it is City:
		city = it
	if _quitting:
		get_tree().quit()
	elif it is City:
		ready_to_show.emit()


## Puts everything into the scene, a little each frame.
func show_city() -> void:
	_quarter = Game.quarter
	_culling = get_viewport().use_occlusion_culling
	add_child(city)
	cam = Camera3D.new()
	cam.near = 0.1
	cam.far = 600.0
	add_child(cam)
	ilo = HubFigure.make("ilo", Dye.color(Dye.NONE), 1.7)
	add_child(ilo)
	_place(0)
	cam.make_current()
	await get_tree().process_frame
	crowd = Crowd.new()
	add_child(crowd)
	crowd.setup(city.streets, city.spots().filter(_in_picture), city.flows(), 5)
	crowd.spawner.recycling = false
	for i in PEOPLE:
		if not is_inside_tree():
			return
		_add_person(i)
		if i % 3 == 2:
			await get_tree().process_frame
	for i in SETTLE:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	_live = true
	shown.emit()


func _add_person(i: int) -> void:
	var middle: Vector3 = SHOTS[1 if i % 2 == 0 else (i >> 1) % 2 * 2].street ## half of them where the camera stands among them
	var node := city.streets.random_street_node(crowd.rng, middle, 24.0)
	if node < 0:
		return
	var at: Vector3 = city.streets.pos[node]
	var n := crowd.spawner.add_folk(at, Quarter.at(at))
	if i % 3 == 0:
		var s := crowd.spawner.free_spot(n)
		if s != null:
			n.take_spot(s, true)


func _in_picture(s: Dictionary) -> bool:
	var at := StreetGraph._vec(s.pos)
	return s.get("kind", "") != "patrol" and SHOTS.any(func(x: Dictionary) -> bool: return at.distance_to(x.street) < NEAR)


func next_shot() -> void:
	_place((shot + 1) % SHOTS.size())


func _place(i: int) -> void:
	shot = i
	_t = 0.0
	_asked = false
	var s: Dictionary = SHOTS[i]
	ilo.position = s.ilo[0]
	ilo.rotation_degrees.y = s.ilo[1]
	ilo.set_dye(s.ilo[3])
	if ilo.visual != null and ilo.visual.has_method("play"):
		ilo.visual.call_deferred("play", s.ilo[2], 0.0, 1.0)
	cam.fov = s.fov
	_aim()


## With camera shake at nothing the camera stands still.
func _aim() -> void:
	var s: Dictionary = SHOTS[shot]
	var k := smoothstep(-0.25, 1.25, _t / SHOT_TIME) if float(Settings.get_v("shake")) > 0.0 else 0.5
	cam.look_at_from_position((s.from as Vector3).lerp(s.to, k), s.look)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


## Leave the game: at once, or when the builder is done. The game runs on until
## then, because whatever the builder waits for comes with the next frame.
func quit() -> void:
	if _at_work():
		_quitting = true
	else:
		get_tree().quit()


func _exit_tree() -> void:
	close()


## Wait for a builder. It stops some two thousand times to have this thread
## draw something, so a nap after every answer would add up: at 5 ms each, which
## a Mac may well make of one, to 9 seconds. False if it is still not done.
static func answer(builder: Thread, nap: int) -> bool:
	var t0 := Time.get_ticks_msec()
	while builder.is_alive() and Time.get_ticks_msec() - t0 < PATIENCE:
		var till := Time.get_ticks_usec() + ANSWER
		while builder.is_alive() and Time.get_ticks_usec() < till:
			RenderingServer.force_sync()
		OS.delay_usec(nap)
	return not builder.is_alive()


## Safe while the city is still being built: waits for it, then throws it away.
func close() -> void:
	_live = false
	if _at_work():
		get_tree().auto_accept_quit = true
		var t0 := Time.get_ticks_msec()
		var done := answer(_thread, NAP)
		print_verbose("TitleCity: waited %d ms for the builder" % (Time.get_ticks_msec() - t0))
		if not done:
			push_warning("TitleCity: the builder did not finish in time")
			_stuck.append(_thread)
		else:
			var made: Variant = _thread.wait_to_finish()
			if made is Node:
				made.free()
		_thread = null
	if city != null and is_instance_valid(city) and city.get_parent() == null:
		city.free()
		city = null
	if cam != null:
		cam = null
		get_viewport().use_occlusion_culling = _culling
		Game.quarter = _quarter
