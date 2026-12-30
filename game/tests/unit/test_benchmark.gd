extends TestCase
## The benchmark's numbers, its way through the city, and what follows from them.


func test_sums() -> void:
	var ms := PackedFloat32Array()
	for i in 198:
		ms.append(10.0)
	ms.append_array([30.0, 50.0])
	var d := BenchReport.sum(ms)
	near(d.fps_avg, 1000.0 * 200 / 2060.0, 0.01, "average")
	near(d.fps_low, 25.0, 0.01, "slowest hundredth")
	eq(d.worst_ms, 50.0, "worst")
	eq(BenchReport.sum(PackedFloat32Array()).fps_avg, 0.0, "nothing measured")
	near(BenchReport.busy(ms), 10.0, 0.01, "busy")


func test_suggestions() -> void:
	eq(Quality.suggest(2, 1.0, 5.0, 0.0), {"quality": 3, "scale": 1.0}, "a fast card")
	eq(Quality.suggest(2, 1.0, 13.0, 0.0), {"quality": 2, "scale": 1.0}, "just enough")
	eq(Quality.suggest(2, 1.0, 25.0, 0.0), {"quality": 1, "scale": 1.0}, "too slow for high")
	var s := Quality.suggest(2, 1.0, 60.0, 0.0)
	check(s.quality == 0 and s.scale < 1.0 and s.scale >= Quality.MIN_SCALE, "very slow: %s" % s)
	eq(Quality.suggest(0, 0.5, 5.0, 0.0).quality, 0, "a small picture is counted at full size")
	for q in 3:
		check(Quality.COST[q] < Quality.COST[q + 1], "each level costs more")


func test_report_names_no_owner() -> void:
	var r := BenchReport.new()
	r.load_s = 3.2
	r.steps = {"city": 2.1, "people": 0.4}
	for p: Array in Benchmark.PARTS:
		check(str(p[0]).length() <= 20, p[0])
		r.begin(p[0])
		for i in 20:
			r.add(12.0, 9.0, 4.0)
	r.finish(get_viewport())
	var t := r.text()
	eq(BenchReport.latest().saved_to, "benchmark.txt")
	eq(FileAccess.get_file_as_string(BenchReport.FILE), t, "saved as shown")
	check(t.contains("The Red Dome") and t.contains("83.3") and t.contains("3.2 s: city 2.1, people 0.4"), t)
	for who: String in [OS.get_environment("USER"), OS.get_environment("USERNAME"), OS.get_environment("COMPUTERNAME"), OS.get_environment("HOSTNAME"), OS.get_user_data_dir()]:
		check(who == "" or not t.contains(who), "mentions %s" % who)
	check(not t.contains("/home") and not t.contains(":\\"), "holds a path")


func test_scale_settles_where_sixty_holds() -> void:
	for full: float in [8.0, 20.0, 35.0, 200.0]: # ms a frame takes at full size
		var scale := 1.0
		var calm := 0.0
		var changes := 0
		for i in 200:
			calm += 0.4
			var to := FrameKeeper.next(scale, full * scale * scale, 1.0, calm)
			if not is_equal_approx(to, scale):
				calm = 0.0
				changes += int(i > 20)
			scale = to
		check(scale >= Quality.MIN_SCALE - 0.001 and (full * scale * scale < 1000.0 / 60.0 or is_equal_approx(scale, Quality.MIN_SCALE)), "%d ms: scale %.2f" % [full, scale])
		eq(changes, 0, "%d ms: goes on changing" % full)
	near(FrameKeeper.next(0.8, 30.0, 0.8, 9.0), 0.6, 0.001)
	check(FrameKeeper.next(0.7, 2.0, 0.75, 9.0) <= 0.75, "never sharper than the setting")


func test_the_way_is_clear() -> void:
	var c := City.build({"index": 0, "wash": [Dye.YELLOW, Dye.RED, Dye.BLUE], "backdrop": false})
	add_child(c)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := c.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1 | 1 << 3
	for p: Array in Benchmark.PARTS:
		for i in 41:
			q.transform.origin = Benchmark.at(p, i / 40.0, 0)
			check(space.intersect_shape(q, 1).is_empty(), "%s: something in the way at %s" % [p[0], q.transform.origin.snappedf(0.1)])
	var total := 0.0
	for p: Array in Benchmark.PARTS:
		total += p[2]
	near(total, 90.0, 5.0, "about ninety seconds")
	c.queue_free()


func test_showing_a_look_changes_nothing() -> void:
	var c := City.build({"index": 0, "backdrop": false, "only": ["square"], "weather": "clear"})
	add_child(c)
	c.weather.show_look("rain")
	c.weather.show_look("night")
	check(CityMaterials.env("night") > 0.9, "shown")
	c.weather.show_look("")
	eq(CityMaterials.env("night"), 0.0, "and gone")
	check(not c.weather.is_raining() and not Game.raining and c.weather.look == "clear", "still clear")
	c.queue_free()
