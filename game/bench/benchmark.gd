class_name Benchmark
extends Node3D
## Ninety seconds through the busiest places of the city, always the same way, to
## find out how fast this computer draws it. Started from the settings, or with
##   Turncoat --measure          (from source: godot --path game -- --measure)
## Not `--benchmark`: the engine has an option of that name and keeps it to itself.
## `--measure-seconds=20` makes it shorter, `--measure-quit` ends the game afterwards,
## `--measure-cold` leaves out the warm-up, to see what it saves.
## Runs at the quality and sharpness that are set, without waiting for the screen.
## BenchReport holds the outcome. Escape or B leaves.

const SCENE := "res://bench/benchmark.tscn"
const PAGE := "res://ui/benchmark_page.tscn"
const DAY := {"index": 0, "wash": [Dye.YELLOW, Dye.RED, Dye.BLUE], "weather": "clear", "wind": 0.45, "job": ""}
const FOV := 70.0
const AFTER_CUT := 6 ## frames left out when the view jumps, which the game never does

## name, look, seconds, then the camera's way as [eye, target] points.
const PARTS := [
	["Market", "clear", 18.0, [[Vector3(51.5, 2.3, 20), Vector3(50, 2.4, 50)], [Vector3(50.9, 2.5, 34), Vector3(50.5, 2.2, 54)], [Vector3(49.4, 3.4, 42), Vector3(56, 1.5, 58)]]],
	["Over the roofs", "clear", 16.0, [[Vector3(0, 28, 80), Vector3(-50, 6, 20)], [Vector3(3, 27, 77), Vector3(0, 8, 0)], [Vector3(6, 26, 74), Vector3(60, 5, 10)]]],
	["Harbour", "clear", 14.0, [[Vector3(-64.8, 12.4, -47.5), Vector3(-85, 1, -14)], [Vector3(-64.2, 12.8, -46.5), Vector3(-90, 1, -44)], [Vector3(-63.6, 13.2, -45.5), Vector3(-40, 3, -46)]]],
	["Rain", "rain", 16.0, [[Vector3(0, 1.9, 42), Vector3(-3, 6, 8)], [Vector3(0, 2.1, 34), Vector3(-6, 5, 8)], [Vector3(1, 2.4, 27), Vector3(-8, 7, 8)]]],
	["Lanterns at night", "night", 14.0, [[Vector3(51.5, 2.3, 12), Vector3(50, 2.4, 44)], [Vector3(51.5, 2.3, 24), Vector3(49.5, 2.6, 50)], [Vector3(50, 2.5, 36), Vector3(46, 2.2, 54)]]],
	["The Red Dome", "clear", 12.0, [[Vector3(-8, 1.7, 15), Vector3(-7, 3.4, 2)], [Vector3(-7, 1.7, 12), Vector3(-13, 4.5, 4)], [Vector3(-5, 1.7, 10), Vector3(-9, 8.5, 6)]]],
]
## Where the crowd stands: middle, spread, people.
const CROWD := [[Vector3(50, 0, 47), 20.0, 46], [Vector3(0, 0, 26), 18.0, 18], [Vector3(-60, 0, -44), 22.0, 12]]
const WARDENS := 10

static var back := ""
static var _started := 0

var loading_progress := 0.0
var city: City
var crowd: Crowd
var cam: Camera3D
var report := BenchReport.new()
var length := 1.0 ## of the usual ninety seconds
var quit_after := false
var cold := false

var _part := -1
var _t := 0.0
var _skip := 0
var _last := 0
var _poke_in := 0.0
var _live := false
var _vsync := DisplayServer.VSYNC_ENABLED
var _waited := 0
var _made := 0


## Was the game started with --measure?
static func asked() -> bool:
	return "--measure" in _words() or "--benchmark" in _words()


## What the game was started with, before and after a lone `--`.
static func _words() -> PackedStringArray:
	return OS.get_cmdline_args() + OS.get_cmdline_user_args()


## Runs it, then shows the results page, or opens `back_to` if there is none.
static func start(back_to: String) -> void:
	back = back_to
	_started = Time.get_ticks_msec()
	Loading.go(SCENE, "Measuring this computer", "A minute and a half through the city")


func _ready() -> void:
	if _started == 0:
		_started = Time.get_ticks_msec()
	for a in _words():
		if a.begins_with("--measure-seconds="):
			length = clampf(float(a.get_slice("=", 1)) / 90.0, 0.02, 1.0)
		quit_after = quit_after or a == "--measure-quit"
		cold = cold or a == "--measure-cold"
	_build()


func _build() -> void:
	await _step(0.2)
	var t := Time.get_ticks_msec()
	city = City.build(DAY)
	add_child(city)
	t = _spent("city", t)
	await _step(0.55)
	cam = Camera3D.new()
	cam.near = 0.1
	cam.far = 900.0
	cam.fov = FOV
	add_child(cam)
	cam.make_current()
	_look(PARTS[0], 0.0)
	crowd = Crowd.new()
	add_child(crowd)
	crowd.setup(city.streets, city.spots(), city.flows(), 7)
	crowd.spawner.recycling = false
	populate(crowd, city)
	await _step(0.8)
	t = _spent("people and the first picture", t)
	if not cold:
		await city.warm_up()
		_spent("every kind of view", t)
	loading_progress = 1.0
	while is_instance_valid(Loading.instance):
		await get_tree().process_frame
	if not is_inside_tree():
		return
	report.load_s = (Time.get_ticks_msec() - _started) / 1000.0
	_started = 0
	_vsync = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_waited = CityWarmUp.waited_for()
	_made = CityWarmUp.compiled()
	_next()
	_live = true


## Notes the seconds since `from` and returns the time now.
func _spent(on: String, from: int) -> int:
	var now := Time.get_ticks_msec()
	report.steps[on] = (now - from) / 1000.0
	return now


func _step(f: float) -> void:
	loading_progress = f
	await get_tree().process_frame
	await get_tree().physics_frame


static func populate(who: Crowd, where: City) -> void:
	who.spawner.populate(0, WARDENS)
	for place: Array in CROWD:
		for i: int in place[2]:
			var node := where.streets.random_street_node(who.rng, place[0], place[1])
			if node < 0:
				continue
			var at: Vector3 = where.streets.pos[node]
			var n := who.spawner.add_folk(at, Quarter.at(at))
			if i % 4 == 0:
				var s := who.spawner.free_spot(n)
				if s != null and s.pos.distance_to(place[0]) < place[1]:
					n.take_spot(s, true)


func _process(dt: float) -> void:
	if not _live:
		return
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	if _skip > 0:
		_skip -= 1
	else:
		var vp := get_viewport().get_viewport_rid()
		report.add(ms, RenderingServer.viewport_get_measured_render_time_gpu(vp),
			RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		_t += ms / 1000.0 / length # dt stops at an eighth of a second
	var p: Array = PARTS[_part]
	if _t >= p[2]:
		_next()
		return
	_look(p, _t / p[2])
	_poke_in -= dt
	if _poke_in < 0.0:
		_poke_in = 1.5
		_poke()


func _next() -> void:
	_part += 1
	_t = 0.0
	_last = Time.get_ticks_usec()
	_skip = AFTER_CUT
	if _part >= PARTS.size():
		_finish()
		return
	var p: Array = PARTS[_part]
	report.begin(p[0])
	city.weather.change(p[1], 0.01, 0.45)
	_look(p, 0.0)


## Along the points at an even pace, eased round each.
func _look(p: Array, k: float) -> void:
	cam.look_at_from_position(at(p, k, 0), at(p, k, 1))


static func at(p: Array, k: float, what: int) -> Vector3:
	var w: Array = p[3]
	var x := clampf(k, 0.0, 1.0) * (w.size() - 1)
	var i := mini(int(x), w.size() - 2)
	var pre: Vector3 = w[maxi(i - 1, 0)][what]
	var post: Vector3 = w[mini(i + 2, w.size() - 1)][what]
	return (w[i][what] as Vector3).cubic_interpolate(w[i + 1][what], pre, post, x - i)


## Somebody runs through the washing: the dearest thing cloth can do.
func _poke() -> void:
	var near := city.cloths().filter(func(c: Cloth) -> bool: return c.kind == "sheet" and c.global_position.distance_to(cam.global_position) < 24.0)
	near.sort_custom(func(a: Cloth, b: Cloth) -> bool: return a.global_position.distance_squared_to(cam.global_position) < b.global_position.distance_squared_to(cam.global_position))
	for c: Cloth in near.slice(0, 3):
		c.visual.call(&"push", c.centre(), c.face() * 6.0)


func _finish() -> void:
	_live = false
	report.stutters = CityWarmUp.waited_for() - _waited
	report.made = CityWarmUp.compiled() - _made
	report.finish(get_viewport())
	print(report.text())
	if quit_after:
		get_tree().quit()
	else:
		Loading.go(PAGE if ResourceLoader.exists(PAGE) else back, "Adding it up")


func _unhandled_input(e: InputEvent) -> void:
	if _live and e.is_action_pressed(&"ui_cancel"):
		_live = false
		get_viewport().set_input_as_handled()
		Loading.go(back if back != "" else "res://ui/title.tscn", "Turncoat")


func _exit_tree() -> void:
	if report.load_s > 0.0:
		DisplayServer.window_set_vsync_mode(_vsync)
	_started = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), bool(Settings.get_v("hold_60")))
