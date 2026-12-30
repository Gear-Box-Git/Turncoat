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
	check(_signs.has("Wet yellow: run through it") and not _signs.has("The dyers' roof"), "the sheet before the goal: %s" % [_signs])
	await _hold(p, ["move_forward"], 1.6)
	eq(p.player.coat.dye, Dye.YELLOW, "straight on lies the sheet")
	await seconds(1.0)
	eq(seen[0], 0, "Oda never saw a thing")
	eq(Game.suspicion.level, Suspicion.Level.CALM, "and nobody hunts")
	check(_signs.has("The dyers' roof"), "now the goal")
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
