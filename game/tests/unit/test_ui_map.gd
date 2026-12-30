extends TestCase
## The job map against the real city: every job, way in and start has its
## place, nothing overlaps or leaves the board, and arrows reach every pin.

const SIZES := [Vector2i(1920, 1080), Vector2i(2520, 1080), Vector2i(1920, 1200)]
const SCALES := [1.0, 1.3, 1.6, 2.0]
const SIDES := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]

var _keep: Dictionary
var _view: SubViewport


func _enter_tree() -> void:
	_keep = Save.data
	Save.data = Save.FRESH.duplicate(true)
	Save.data.unlocked = 10
	Save.data.jobs = {"high_wind": {"best": {}, "unseen": false, "routes": ["masts"], "done": true}}
	Game.job_id = "high_wind"


func _exit_tree() -> void:
	Save.data = _keep
	Settings.set_v("text_scale", 1.0)


func _open(size: Vector2i) -> JobMap:
	_view = SubViewport.new()
	_view.size = Vector2i(int(1080.0 * size.x / size.y), 1080)
	add_child(_view)
	var m := JobMap.new()
	_view.add_child(m)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	return m


func _close() -> void:
	_view.free()


func test_everything_has_a_place_in_the_city() -> void:
	var city := Rect2(-CityMap.HALF, -CityMap.HALF, CityMap.HALF * 2.0, CityMap.HALF * 2.0)
	var ways := 0
	for job: Dictionary in JobBook.all():
		var at := CityMap.target(job.id)
		check(city.has_point(at), "%s is in the city: %s" % [job.id, at])
		check(city.has_point(CityMap.start(job.id)), "%s starts in the city" % job.id)
		for r: Dictionary in job.routes:
			check(city.has_point(CityMap.way(job.id, r.id)), "%s, %s has a place" % [job.id, r.id])
			ways += 1
	eq(JobBook.all().size(), 10, "jobs")
	eq(ways, 30, "ways in")


## The dome puts its own markers out, so the map keeps a copy of two.
func test_dome_markers_match_the_dome() -> void:
	var real := {}
	var root := Node3D.new()
	add_child(root)
	CityDome.build(Vector3(CityMap.DOME.x, 0, CityMap.DOME.y), CityBatch.new(), CitySolids.new(root), real)
	for id: String in CityMap.INDOORS:
		near(CityMap.flat(real[id].pos).distance_to(CityMap.spot("purple_room", id)), 0.0, 0.01, id)
	root.free()


func test_quarters_lie_as_in_the_city() -> void:
	var m := await _open(SIZES[0])
	var c := m._city
	near(c.to_board(Vector2(50, 0)).x - c.to_board(Vector2.ZERO).x, c.to_board(Vector2(0, 50)).y - c.to_board(Vector2.ZERO).y, 0.01, "one scale both ways")
	check(c.to_board(Vector2(0, -90)).y < c.to_board(Vector2(0, 90)).y, "north is up")
	check(c.field().grow(0.5).encloses(Rect2(c.to_board(Vector2.ONE * -CityMap.HALF), Vector2.ONE * CityMap.HALF * 2.0 * c.zoom())), "whole city shown")
	for l: Dictionary in CityMap.layouts():
		for b: Dictionary in l.buildings:
			eq(b.quarter, Quarter.at(b.pos), "%s in its quarter's dye" % b.id)
	_close()


func test_nothing_overlaps_at_any_shape() -> void:
	for size: Vector2i in SIZES:
		for k: float in SCALES:
			Settings.set_v("text_scale", k)
			var m := await _open(size)
			var tag := "%s x%.1f" % [size, k]
			var board := Rect2(Vector2.ZERO, m._board.size)
			var pins: Array[Rect2] = []
			for b in m._pins:
				pins.append(b.get_rect())
			_apart(pins, board, tag + " pins")
			for i in m._pins.size():
				m._show(i)
				eq(m._marks.size(), 4, "%s: ways and start of %d" % [tag, i + 1])
				var all := pins.duplicate()
				for d in m._marks:
					all.append(d.rect)
				_apart(all, board, "%s job %d" % [tag, i + 1])
				for n in m._city.labels:
					for d in m._marks:
						check(not n.intersects(d.rect), "%s job %d: a name is covered" % [tag, i + 1])
			_close()
	Settings.set_v("text_scale", 1.0)


func _apart(all: Array[Rect2], board: Rect2, tag: String) -> void:
	for i in all.size():
		check(board.encloses(all[i]), "%s: %d on the board" % [tag, i])
		for k in i:
			check(not all[i].intersects(all[k]), "%s: %d and %d apart" % [tag, k, i])


func test_arrows_reach_every_pin_and_go_the_way_pressed() -> void:
	for size: Vector2i in SIZES:
		var m := await _open(size)
		for from in m._pins:
			var seen: Array[Control] = [from]
			var todo: Array[Control] = [from]
			while not todo.is_empty():
				var c: Control = todo.pop_back()
				for to: int in SIDES:
					var path := c.get_focus_neighbor(to)
					if path.is_empty():
						continue
					var o := c.get_node(path) as Control
					var d := o.get_rect().get_center() - c.get_rect().get_center()
					check(d.dot(JobMap.TOWARDS[to]) > 0.0, "%s to %s goes the way pressed" % [c.accessibility_name, o.accessibility_name])
					if o not in seen:
						seen.append(o)
						todo.append(o)
			eq(seen.size(), 10, "all pins from %s at %s" % [from.accessibility_name, size])
		_close()


func test_found_ways_are_ticked_and_locked_jobs_keep_theirs() -> void:
	Save.data.unlocked = 4
	var m := await _open(SIZES[0])
	m._show(3)
	eq(m._marks.map(func(d: Dictionary) -> bool: return d.found), [false, true, false, false], "only the masts are found")
	eq(m._marks.map(func(d: Dictionary) -> String: return d.letter), ["A", "B", "C", ""], "letters as in the list, then the start")
	check(m._marks[0].spot.distance_to(m._city.to_board(Vector2(-77.6, -74.0))) < 1.0, "gangplank where it is")
	m._show(9)
	eq(m._marks.size(), 0, "nothing given away")
	eq(m._ways.get_child_count(), 0, "nor in the list")
	check(m._pins[9].visible, "but the pin is there")
	_close()


func test_second_opening_reuses_the_print() -> void:
	var a := CityMap.sheet()
	check(a == CityMap.sheet(), "one print")
	var t := Time.get_ticks_usec()
	var m := await _open(SIZES[0])
	check(Time.get_ticks_usec() - t < 400000, "opens at once")
	check(m._city.is_inside_tree(), "map up")
	_close()
