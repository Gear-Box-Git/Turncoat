extends MissionTest
## The rules the jobs are made of: looking from above, tasks in any order,
## hunts to shake off, help for the stuck, and signs that take turns.


func _still(p: Play, at: Vector3) -> void:
	p.crowd.immune_until = INF
	p.player.warp(Transform3D(Basis(), at))
	await seconds(0.5)


## A bot with nothing to do, which can still look at things.
func _watcher(p: Play) -> void:
	p.bot = RouteBot.new(p, p.def.routes[0].id)


func test_sights_are_noted_from_above() -> void:
	var p := await begin("first_wash", 0, "")
	_watcher(p)
	var hatch: Dictionary = p.runner.scout.sight("hatch")
	await _still(p, Vector3(50, 0.1, 30))
	p.bot.peer = p.runner.place(hatch.at) + Vector3.UP * 0.8
	await seconds(1.5)
	check(p.runner.noted.is_empty(), "not from the street")
	p.bot.peer = Vector3(0, 20, 0)
	await _still(p, Vector3(38.0, 6.7, 41.0))
	check(p.runner.scout.can_see(p.player.global_position + Vector3.UP * 1.6, hatch), "in view")
	await seconds(1.5)
	check(p.runner.noted.is_empty(), "not by looking elsewhere")
	p.bot.peer = p.runner.place(hatch.at) + Vector3.UP * 0.8
	await seconds(1.5)
	eq(p.runner.noted.keys(), ["hatch"], "one noted")
	p.bot.peer = p.runner.place("hall_west")
	eq(p.runner.stage().id, "look", "one is not enough")
	var seen := p.runner.scout.wanted().filter(func(e: Dictionary) -> bool: return e.id != "hatch" and p.runner.scout.can_see(p.player.global_position + Vector3.UP * 1.6, e))
	check(not seen.is_empty(), "another in view from here")
	p.bot.peer = p.runner.place(seen[0].at) + Vector3.UP * 0.8
	await seconds(1.5)
	eq(p.runner.stage().id, "pears", "two are")
	p.bot.close()
	p.bot = null
	await end(p)


func test_the_view_is_known_the_second_time() -> void:
	Save.data.jobs["first_wash"] = {"best": {}, "unseen": false, "routes": [], "done": true}
	Game.mode = Game.Mode.REPLAY
	var p := await begin("first_wash", 0, "")
	eq(p.runner.stage().id, "pears", "straight to work")
	await end(p)


func test_any_two_notices_will_do() -> void:
	var p := await begin("first_wash", 1, "")
	p.runner.enter(p.runner.stage_index("hand"))
	eq(p.runner.need(), 2, "two of them")
	p.runner._on_used(p.runner.thing("bill_d"))
	p.runner._on_used(p.runner.thing("bill_d"))
	eq(p.runner.gathered(), 1, "the same one counts once")
	eq(p.runner.stage().id, "hand", "one to go")
	p.runner._on_used(p.runner.thing("bill_b"))
	eq(p.runner.stage().id, "home", "in any order")
	await end(p)


func test_a_hunt_is_shaken_off_by_changing() -> void:
	var p := await begin("first_wash", 0, "")
	p.player.coat.set_dry(Dye.YELLOW)
	await _still(p, Vector3(12.0, 9.8, 39.0))
	p.crowd.immune_until = -1.0
	p.runner.enter(p.runner.stage_index("shake"))
	await seconds(1.0)
	eq(Game.suspicion.level, Suspicion.Level.CALM, "a head start")
	await seconds(8.0)
	check(Game.suspicion.matches(Dye.YELLOW), "yellow is wanted")
	eq(p.runner.stage().id, "shake", "still at it")
	p.player.coat.set_dry(Dye.BLUE)
	await seconds(4.0)
	eq(p.runner.stage().id, "page", "nobody looks for blue")
	eq(Game.suspicion.level, Suspicion.Level.CALM, "over")
	await end(p)


## Help comes after a while of getting nowhere, vague first, and sooner on gentle.
func test_nudges_wait_for_a_stall() -> void:
	var p := await begin("first_wash", 0, "")
	var said := []
	var hear := func(_w: String, t: String, _s: float) -> void: said.append(t)
	await _still(p, Vector3(31.5, 6.5, 9.0))
	Events.subtitle.connect(hear)
	p.runner.enter(p.runner.stage_index("pears"))
	var n: MissionNudge = p.runner.nudge
	var words: Array = n.words()
	while p.runner.talking():
		await get_tree().physics_frame
	for i in 40:
		n.tick(1.0)
	eq(n.given, 0, "nothing for forty seconds")
	for i in 8:
		n.tick(1.0)
	eq(n.given, 1, "then a word")
	await seconds(0.3)
	check(words[0][1] in said, "the vague one first")
	n.moved()
	eq(n.still, 0.0, "getting on resets it")
	Settings.values["difficulty"] = 0
	p.runner.enter(p.runner.stage_index("pears"))
	while p.runner.talking():
		await get_tree().physics_frame
	for i in 30:
		n.tick(1.0)
	eq(n.given, 1, "sooner on gentle")
	Settings.values["difficulty"] = 1
	Events.subtitle.disconnect(hear)
	await end(p)


func test_the_last_nudge_points_at_two_sheets() -> void:
	for job: Array in [["running_orange", Dye.ORANGE], ["purple_room", Dye.PURPLE]]:
		for day in 3:
			var p := await begin(job[0], day, "")
			var pair: Array = p.runner.nudge.pair_for(job[1])
			check(pair.size() == 2 and Dye.mix(pair[0].dye, pair[1].dye) == job[1], "%s day %d: two sheets" % [job[0], day])
			await end(p)


func test_signs_take_turns() -> void:
	var n := Node3D.new()
	add_child(n)
	var s := MissionSigns.new(n)
	var shown := []
	var see := func(_n: Node3D, t: String, _k: String, _s: float) -> void: shown.append(t)
	Events.callout.connect(see)
	s.say("one", "info", 1.0)
	s.tick(0.1)
	s.say("two", "info", 1.0)
	s.say("two", "info", 1.0)
	s.tick(0.1)
	eq(shown, ["one"], "one at a time")
	s.say("run", "danger", 1.0)
	s.tick(0.1)
	eq(shown, ["one", "run"], "danger does not wait")
	for i in 40:
		s.tick(0.1)
	eq(shown, ["one", "run", "two"], "and nothing twice")
	Events.callout.disconnect(see)
	n.queue_free()


func test_every_perch_can_be_reached() -> void:
	var p := await begin("first_wash", 0, "")
	var plan := RoutePlanner.new(p.city)
	for at: Variant in p.city.perches():
		var to: Vector3 = at if at is Vector3 else at.pos
		var r := plan.to_point(p.player.global_position, to, {"dy": 1.7, "reach": 2})
		check(r.ok, "%s: %s" % [to, r.get("why", "")])
	await end(p)


## The first grabs miss: three in each part of the first job, two in any job on gentle, none on sharp.
func test_near_misses() -> void:
	for e: Array in [["first_wash", 0, 3], ["first_wash", 1, 3], ["first_wash", 2, 0], ["high_wind", 0, 2], ["high_wind", 1, 0]]:
		Settings.values["difficulty"] = e[1]
		var p := await begin(e[0], 0, "")
		eq(p.crowd.hunt.slips, e[2], "%s at difficulty %d" % [e[0], e[1]])
		if e[0] == "first_wash" and e[1] == 1:
			p.crowd.immune_until = -1.0
			var w := p.crowd.nearest_warden(p.player.global_position)
			p.crowd.raise_hunt(w, p.player.coat.dye)
			w.position = p.crowd.player_pos
			p.crowd.hunt.try_catch(w)
			eq(p.crowd.hunt.catching(), false, "slipped away")
			eq(p.crowd.hunt.slips, 2, "two more")
			check(p.crowd.immune_until > p.crowd.now + 3.0, "a moment to be gone")
		await end(p)
	Settings.values["difficulty"] = 1


## A lookout with nothing left to show gives the sign up to the next.
func test_the_sign_leaves_a_lookout_that_is_done() -> void:
	var p := await begin("first_wash", 0, "")
	await _still(p, Vector3(38.0, 6.7, 41.0))
	check(p.runner.goal().distance_to(Vector3(38.0, 6.6, 41.0)) < 0.5, "the nearest first: %s" % p.runner.goal())
	p.runner.noted["pock"] = true
	p.runner.noted["hatch"] = true
	check(p.runner.goal().distance_to(Vector3(66.0, 11.8, 54.0)) < 0.5, "then the one that shows the porters: %s" % p.runner.goal())
	p.runner.noted["porters"] = true
	check(p.runner.goal().is_finite(), "and somewhere at all")
	await end(p)


## A lamp out of reach from the wall above it: the test walker gets down and tries again.
func test_the_walker_gets_down_from_a_wall_top() -> void:
	var p := await begin("hidden_book", 0, "walls")
	p.crowd.immune_until = INF
	p.player.coat.set_dry(Dye.GREEN)
	p.runner.enter(p.runner.stage_index("lamps"))
	p.runner._on_used(p.runner.thing("lamp_a"))
	p.player.warp(Transform3D(Basis(), Vector3(27.5, 2.35, -63.9)))
	await until(p, func() -> bool: return p.runner.stage().id != "lamps", 90.0)
	check(p.runner.stage().id != "lamps", "still there, at %s\n%s" % [p.player.global_position, "\n".join(p.bot.trace.slice(-8))])
	await end(p)
