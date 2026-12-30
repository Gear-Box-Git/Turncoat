extends TestCase
## Gulls leave when somebody comes, nothing moves with reduced motion, and the two
## places that no job points to can be climbed to.


func _city() -> City:
	var c := City.build({"backdrop": false, "only": ["blue", "green"]})
	add_child(c)
	return c


func test_gulls_lift_off_and_land_elsewhere() -> void:
	var shake: float = Settings.get_v("shake")
	Settings.set_v("shake", 1.0)
	var c := _city()
	var life := c.get_node(^"SmallLife") as SmallLife
	check(life.gulls.size() > 10, "gulls %d" % life.gulls.size())
	var g := life.gulls[0]
	var was := g.at
	eq(life.startle(was + Vector3(0, 40, 0)), 0, "nobody near, nobody leaves")
	check(life.startle(was + Vector3(1, 0, 0)) >= 1, "it leaves")
	check(g.t >= 0.0, "into the air")
	for i in 60 * 20:
		life._process(1.0 / 60.0)
		if g.t < 0.0:
			break
	eq(g.at, life.spots[g.spot], "it lands on a free place")
	check(g.at.distance_to(was) > SmallLife.FREE - 2.0, "well away")
	var seen := {}
	for o in life.gulls:
		check(not seen.has(o.spot), "one gull to a place")
		seen[o.spot] = true
	Settings.set_v("shake", 0.0)
	check(life.still, "still without camera shake")
	var before := life._time
	life._process(0.5)
	eq(life._time, before, "nothing moves")
	Settings.set_v("shake", shake)
	c.queue_free()


func _climbs(c: City, from: Vector3, steps: Array, seconds: float) -> Vector3:
	var p := Player.new()
	c.add_child(p)
	p.warp(Transform3D(Basis(), from))
	var bot := BotDriver.along(steps)
	p.driver = bot
	for i in int(seconds * 60):
		if bot.done:
			break
		await get_tree().physics_frame
	var at := p.global_position
	p.queue_free()
	await get_tree().physics_frame
	return at


func test_the_gulls_nest_can_be_reached() -> void:
	var c := _city()
	await get_tree().physics_frame
	var to := c.marker("gull_nest").origin
	var at: Vector3 = await _climbs(c, Vector3(-84.3, -0.3, -24.2), [{"to": to, "via": "climb", "radius": 0.9}], 20.0)
	check(at.distance_to(to) < 1.3, "up the mast: got to %s" % at)
	c.queue_free()


func test_the_bee_roof_can_be_reached_over_the_roofs() -> void:
	var c := _city()
	await get_tree().physics_frame
	var at: Vector3 = await _climbs(c, Vector3(87.0, 9.0, -40.0), [{"to": Vector3(87.0, 7.0, -43.2), "pace": "walk"},
		{"to": Vector3(87.0, 7.0, -49.2), "pace": "walk"}, {"to": Vector3(87.0, 9.6, -52.0), "via": "climb", "radius": 1.5}, {"to": c.marker("bee_roof").origin, "pace": "walk"}], 25.0)
	check(at.distance_to(c.marker("bee_roof").origin) < 1.5, "over the beam and up the trellis: got to %s" % at)
	c.queue_free()


func test_secrets_are_remembered_once() -> void:
	var before: Array = Save.data.heard.duplicate()
	Save.data.heard = []
	var c := _city()
	var s := c.get_node(^"Secrets") as Secrets
	eq(s.places.size(), 2, "one in each quarter")
	eq(s.visit(Vector3(0, 0, 0)), "", "not from the square")
	eq(s.visit(c.marker("gull_nest").origin), "gull_nest", "found")
	eq(s.visit(c.marker("gull_nest").origin), "", "once")
	eq(Save.sanitise(Save.data).heard, ["found_gull_nest"], "and a save keeps it")
	Save.data.heard = before
	c.queue_free()


func test_boxes_make_a_stair_to_the_lemon_wall() -> void:
	var c := _city()
	await get_tree().physics_frame
	var top := Vector3(67.0, 2.3, -60.15)
	var at: Vector3 = await _climbs(c, Vector3(66.2, 0.1, -57.4), [{"to": Vector3(66.38, 0.81, -59.2), "via": "jump", "radius": 0.6}, {"to": Vector3(66.4, 1.62, -60.15), "via": "jump", "radius": 0.6}, {"to": top, "via": "jump", "radius": 0.7}], 15.0)
	check(at.distance_to(top) < 1.2, "on the wall: got to %s" % at)
	c.queue_free()
