extends MissionTest
## The rest of what Play does: the practice yard, a time trial with its ghost,
## the tools, the lines from the roofs, somebody at the controls, and giving up.


func test_practice_yard() -> void:
	Game.mode = Game.Mode.PRACTICE
	var p := Play.new()
	p.cfg = {"light": true, "quiet": true}
	add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	check(p.yard != null and p.runner == null, "a yard and no job")
	eq(p.crowd.wardens.size(), 0, "no wardens")
	var plan := RoutePlanner.new(p.city).to_dye(p.player.global_position, Dye.ORANGE)
	check(plan.ok, "orange can be mixed here")
	p.player.driver = BotDriver.along(plan.steps)
	await seconds(plan.seconds * 1.6 + 6.0)
	check(p.yard.done.has("wet") and p.yard.done.has("mix"), "noted: %s" % [p.yard.done.keys()])
	eq(Save.data.checkpoint, {}, "nothing here counts")
	await end(p)


func test_time_trial_keeps_a_ghost() -> void:
	Save.data.jobs["first_wash"] = {"best": {}, "unseen": false, "routes": [], "done": true} # so there is no looking round first
	Game.mode = Game.Mode.TIME_TRIAL
	var p := await begin("first_wash", 0, "hatch")
	check(p.ghost.best.is_empty(), "no ghost the first time")
	await finish(p)
	var n := p.ghost.path.size()
	await end(p)
	p = await begin("first_wash", 0, "hatch")
	check(absi(p.ghost.best.size() - n) <= 2, "the best run is there")
	await seconds(4.0)
	check(p.ghost.visible and p.ghost.global_position.distance_to(p.player.global_position) < 12.0, "and runs along")
	await end(p)


func test_tools() -> void:
	Save.data.tools = ["flask", "hook", "wax"]
	Game.flask_dye = Dye.BLUE
	var p := await begin("before_noon", 0, "")
	var reach := p.player.line_reach
	check(p.tools.use("flask"), "flask")
	await seconds(0.2)
	eq(p.player.coat.dye, Dye.BLUE, "one splash of blue")
	check(not p.tools.use("flask"), "only one")
	check(p.tools.use("hook"), "hook")
	check(p.player.line_reach > reach + 1.0, "reaches further")
	check(p.tools.use("wax"), "wax")
	var c: Dictionary = p.tools.to_dict()
	p.tools.from_dict(c)
	eq(p.tools.to_dict(), c, "counters go with the safe point")
	await end(p)


func test_lines_from_a_roof() -> void:
	Settings.values["route_lines"] = true
	var p := await begin("before_noon", 0, "")
	p.runner.enter(p.runner.stage_index("swap"))
	p.player.warp(Transform3D(Basis(), Vector3(44.0, 6.4, 68.0)))
	await seconds(4.0)
	var lines: RouteLines = p.find_children("*", "RouteLines", true, false)[0]
	eq(lines.shown, 3, "a line for each way")
	for r: Dictionary in p.def.routes:
		var way := lines.points(r, p.player.global_position)
		check(way.size() > 3 and way[-1].distance_to(p.runner.target()) < 4.0, "%s ends at the target" % r.id)
	p.player.warp(p.city.marker("square"))
	await seconds(0.5)
	eq(lines.shown, 0, "gone on the way")
	Settings.values["route_lines"] = false
	await end(p)


## Everything on, as a player has it: camera, HUD, results.
func test_with_everything_on() -> void:
	get_tree().current_scene = self # results hang themselves there
	var p := Play.new()
	p.cfg = {"job": "first_wash", "day": 0, "fresh": true, "crowd": 30}
	add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	check(p.hud != null and p.rig != null and p.player.driver is HumanDriver, "camera, HUD and controls")
	var from := p.player.global_position
	Input.action_press(&"move_forward")
	await seconds(1.0)
	Input.action_release(&"move_forward")
	check(p.player.global_position.distance_to(from) > 1.5, "Ilo walks")
	p.runner.enter(p.def.stages.size())
	check(p.runner.finished, "finished")
	for i in 60 * 40:
		await get_tree().physics_frame
		if get_tree().paused or not find_children("*", "Results", true, false).is_empty():
			break
	check(not find_children("*", "Results", true, false).is_empty(), "results are shown")
	get_tree().paused = false
	get_tree().current_scene = null
	await end(p)


func test_give_up() -> void:
	var p := await begin("first_wash", 1, "")
	check(not Save.data.checkpoint.is_empty(), "a safe point from the start")
	Events.mission_event.emit(&"give_up", {})
	await seconds(0.1)
	check(p.runner.finished, "over")
	eq(Save.data.checkpoint, {}, "nothing to come back to")
	check(not JobBook.is_done("first_wash"), "not done")
	await end(p)


## Nobody waits at a meeting without knowing why it has gone quiet.
func test_a_hunted_coat_hears_nothing_and_is_told_why() -> void:
	var p := await begin("under_glass", 0, "")
	var said: Array[String] = []
	var hear := func(_at: Node3D, text: String, _kind: String, _s: float) -> void: said.append(text)
	Events.callout.connect(hear)
	p.runner.enter(p.runner.stage_index("listen"))
	p.player.warp(Transform3D(Basis(), p.runner.target()))
	Game.suspicion.raise(Dye.RED)
	p.runner._listen(p.runner.stage(), 5.0)
	eq(p.runner.heard, 0, "nothing heard while hunted")
	check(said.any(func(t: String) -> bool: return t.begins_with("They stop talking")), "and the reason is given")
	Game.suspicion.hunt_lost()
	p.runner._listen(p.runner.stage(), 5.0)
	eq(p.runner.heard, 1, "heard once it is over")
	Events.callout.disconnect(hear)
	await end(p)
