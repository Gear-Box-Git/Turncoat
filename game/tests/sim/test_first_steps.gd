extends MissionTest
## The first minute of a new game: one key at a time, one wet sheet on the way,
## and nobody who tells on you for it.

var _prompts: Array = []
var _signs: Array = []


func _note(a: Array) -> void:
	for x: Array in a:
		_prompts.append(x[0])


func _sign(_n: Node3D, text: String, _k: String, _s: float) -> void:
	if text != "" and not _signs.has(text):
		_signs.append(text)


func _hold(p: Play, actions: Array, s: float) -> void:
	for a: String in actions:
		Input.action_press(a)
	await seconds(s)
	for a: String in actions:
		Input.action_release(a)
	check(is_instance_valid(p), "still there")


func test_the_first_minute() -> void:
	Game.mode = Game.Mode.STORY
	Game.job_id = "first_wash"
	Game.start_dye = Dye.NONE
	Game.day_index = 0
	var seen := [0]
	var saw := func(_n: Node3D, _d: int) -> void: seen[0] += 1
	Events.prompt.connect(_note)
	Events.callout.connect(_sign)
	Events.change_witnessed.connect(saw)
	var p := Play.new()
	p.cfg = {"quiet": true, "resume": {}}
	add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	await seconds(1.0)
	eq(_prompts, ["move"], "walking first, and no word of cutting lines")
	check(_signs.has("Wet yellow: run through it") and not _signs.has("A view of the market house"), "the sheet before the goal: %s" % [_signs])
	await _hold(p, ["move_forward"], 1.6)
	eq(p.player.coat.dye, Dye.YELLOW, "straight on lies the sheet")
	await seconds(1.0)
	eq(seen[0], 0, "Oda never saw a thing")
	eq(Game.suspicion.level, Suspicion.Level.CALM, "and nobody hunts")
	check(_signs.has("A view of the market house"), "now the goal")
	eq(_prompts[-1], "look", "then looking")
	await _hold(p, ["look_right"], 0.7)
	await seconds(0.3)
	eq(_prompts[-1], "hold:run", "then running")
	p.coach._first.step = 3
	await seconds(0.3)
	eq(_prompts[-1], "jump", "then jumping")
	await _hold(p, ["jump"], 0.3)
	await seconds(0.3)
	check(p.coach._first == null and Save.data.heard.has(FirstSteps.KEY), "over for good")
	check(not FirstSteps.wanted(p.runner), "not a second time")
	Events.prompt.disconnect(_note)
	Events.callout.disconnect(_sign)
	Events.change_witnessed.disconnect(saw)
	await end(p)


func _yard(done_jobs: bool) -> Play:
	Game.mode = Game.Mode.PRACTICE
	Game.start_dye = Dye.NONE
	if done_jobs:
		Save.data.jobs["first_wash"] = {"best": {}, "unseen": false, "routes": [], "done": true}
	var p := Play.new()
	p.cfg = {"quiet": true}
	add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	return p


func test_the_yard_says_what_where_and_how() -> void:
	Events.prompt.connect(_note)
	Events.callout.connect(_sign)
	var p := await _yard(false)
	await seconds(0.6)
	eq(_prompts, ["move"], "somebody new learns to walk first, here as well")
	check(not p.tools.owned("flask"), "and is lent nothing yet")
	Save.data.heard.append(FirstSteps.KEY)
	p.coach._first = null
	for t: Array in PracticeYard.TRIES:
		_signs.clear()
		p.yard._seen = 0.0
		eq(p.yard.next()[0], t[0], "in order")
		await seconds(0.5)
		check(not _signs.is_empty(), "a sign for " + t[0])
		var d := p.yard.mark.global_position.distance_to(p.player.global_position)
		check(d < 45.0, "%s is near: %.0f m" % [t[0], d])
		check(p.coach._shown.size() > 0, "a key for " + t[0])
		p.yard._did(t[0])
	check(p.yard.next().is_empty(), "all done")
	Events.prompt.disconnect(_note)
	Events.callout.disconnect(_sign)
	await end(p)


func test_a_flask_that_would_help_and_a_catch_that_is_not_the_end() -> void:
	Save.data.jobs["first_wash"] = {"best": {}, "unseen": false, "routes": [], "done": true}
	Save.data.tools = ["flask"]
	Game.flask_dye = Dye.BLUE
	Game.start_dye = Dye.YELLOW
	Events.prompt.connect(_note)
	Events.callout.connect(_sign)
	var p := await begin("before_noon", 0, "")
	await seconds(0.4)
	check(not _prompts.has("tool_flask"), "no need of it yet")
	p.player.coat.set_dry(Dye.YELLOW)
	p.player.coat.dye_left *= 0.1
	await seconds(0.4)
	check(_prompts.has("tool_flask"), "the key when the dye is nearly gone")
	Events.player_thrown_out.emit(p.player.global_position)
	await seconds(0.2)
	check(_signs.any(func(t: String) -> bool: return t.begins_with("They have forgotten you")), "what to do after being caught")
	Events.prompt.disconnect(_note)
	Events.callout.disconnect(_sign)
	await end(p)


func test_only_cloth_of_the_quarter_is_pointed_out() -> void:
	Save.data.jobs["first_wash"] = {"best": {}, "unseen": false, "routes": [], "done": true}
	Save.data.heard.append(FirstSteps.KEY)
	_signs.clear()
	Events.callout.connect(_sign)
	var p := await begin("high_wind", 0, "")
	await seconds(0.6)
	check(_signs.has("Wet blue: run through it"), "blue in the blue quarter")
	check(not _signs.has("Wet yellow: run through it"), "yellow hangs just as near and would stand out")
	Events.callout.disconnect(_sign)
	await end(p)


func test_the_colour_they_hunt_is_not_pointed_out() -> void:
	Save.data.jobs["first_wash"] = {"best": {}, "unseen": false, "routes": [], "done": true}
	Save.data.heard.append(FirstSteps.KEY)
	var p := await begin("high_wind", 0, "")
	_signs.clear()
	p.coach._told.clear()
	Save.data.heard = [FirstSteps.KEY]
	Game.suspicion.raise(Dye.BLUE)
	Events.callout.connect(_sign)
	await seconds(0.6)
	check(not _signs.has("Wet blue: run through it"), "a blue coat is the one they are after")
	Events.callout.disconnect(_sign)
	await end(p)
