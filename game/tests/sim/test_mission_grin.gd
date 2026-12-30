extends TestCase
## The three promises of the game, in the real city: a hunted coat walks past
## the hunter in another colour, three primaries make a plan, and a crowd can
## be outrun but not ignored.

const FAR := 12


class Street extends Node3D:
	var city: City
	var player: Player
	var crowd: Crowd
	var said := []

	func setup(day: Dictionary, at: Vector3, folk: int, wardens: int) -> void:
		city = City.build({"backdrop": false, "wind": 0.2}.merged(day, true))
		add_child(city)
		await get_tree().physics_frame
		player = Player.new()
		add_child(player)
		player.warp(Transform3D(Basis(), at))
		crowd = Crowd.new()
		add_child(crowd)
		crowd.setup(city.streets, city.spots(), city.flows(), 3)
		crowd.spawner.recycling = folk > 0
		if folk > 0:
			crowd.spawner.populate(folk, wardens)
		Events.bark.connect(_heard)
		await get_tree().physics_frame

	func _exit_tree() -> void:
		Events.bark.disconnect(_heard)

	func _heard(n: Node3D, text: String, kind: String) -> void:
		said.append([kind, text, n])

	func run(steps: Array, limit := 60.0, each := Callable()) -> BotDriver:
		var b := BotDriver.along(steps)
		player.driver = b
		for i in int(limit * 60):
			if b.done:
				break
			await get_tree().physics_frame
			if each.is_valid():
				each.call()
		return b


## Round the corner, through the yellow sheet, and back past the warden.
static func grin(s: Street, each := Callable()) -> Dictionary:
	var w := s.crowd.spawner.add_warden(Vector3(25.5, 0, 1.0))
	s.player.coat.set_dry(Dye.BLUE)
	await s.get_tree().physics_frame
	s.crowd.step(0.0)
	w.shout_out(Dye.BLUE)
	var out := {"warden": w, "nearest": INF, "witnessed": false, "caught": false, "after": INF}
	var seen := func(_n: Node3D, _d: int) -> void: out.witnessed = true
	var got := func() -> void: out.caught = true
	Events.change_witnessed.connect(seen)
	Events.player_caught.connect(got)
	var look := func() -> void:
		var d := w.position.distance_to(s.player.global_position)
		out.nearest = minf(out.nearest, d)
		if s.player.coat.dye == Dye.YELLOW:
			out.after = minf(out.after, d)
		if each.is_valid():
			each.call()
	out.bot = await s.run([
		{"to": Vector3(25.5, 0, 14.6), "pace": "sprint"},
		{"to": Vector3(28.0, 0, 16.2), "pace": "sprint"},
		{"to": Vector3(33.4, 0, 16.4), "pace": "sprint"},
		{"to": Vector3(30.2, 0, 15.2), "pace": "walk", "radius": 0.5},
		{"to": Vector3(26.0, 0, 15.4), "pace": "walk"},
		{"to": Vector3(25.5, 0, 8.0), "pace": "walk"},
	], 60.0, look)
	Events.change_witnessed.disconnect(seen)
	Events.player_caught.disconnect(got)
	return out


func test_hunted_coat_strolls_past_its_hunter() -> void:
	var s := Street.new()
	add_child(s)
	await s.setup({"wash": [Dye.YELLOW]}, Vector3(25.5, 0.1, 7.5), 0, 0)
	var r := await grin(s)
	check(r.bot.is_ok(), r.bot.report())
	check(not r.witnessed, "nobody saw the change")
	check(not r.caught, "not caught")
	eq(s.player.coat.dye, Dye.YELLOW, "wearing yellow")
	eq(Game.suspicion.wanted_dye, Dye.BLUE, "they still want blue")
	check(r.after < 2.6, "passes the warden within arm's reach, got %.1f m" % r.after)
	print("     passed at %.1f m; %s" % [r.after, s.said.map(func(e: Array) -> String: return e[1])])
	s.queue_free()
	await get_tree().process_frame


## Each mixed colour from three wet primaries, and a guarded door that opens for it.
func test_three_primaries_open_a_guarded_door() -> void:
	var s := Street.new()
	add_child(s)
	await s.setup({"wash": [Dye.RED, Dye.YELLOW, Dye.BLUE], "job": "running_orange"}, Vector3(-50, 0.1, 6), 0, 0)
	var plan := RoutePlanner.new(s.city)
	for want: int in [Dye.PURPLE, Dye.GREEN, Dye.ORANGE]:
		var p := plan.to_dye(s.player.global_position, want, s.player.coat)
		check(p.ok, "a plan for %s: %s" % [Dye.label(want), p.get("why", "")])
		if not p.ok:
			continue
		var b := await s.run(p.steps, 90.0)
		check(b.is_ok(), "%s: %s" % [Dye.label(want), b.report()])
		eq(s.player.coat.dye, want, "wears %s" % Dye.label(want))
	## a door for one colour only: it admits orange and minds red
	var cast := MissionCast.new(s.crowd, s.city)
	var z := MissionZone.new({"id": "x", "guard": "g", "boxes": [], "pass": [{"dye": Dye.ORANGE}]})
	check(z.admits(s.player, cast), "orange is let in")
	s.player.coat.set_dry(Dye.RED)
	check(not z.admits(s.player, cast), "red is not")
	cast.close()
	s.queue_free()
	await get_tree().process_frame


## The market on a full day: a shouted description travels from mouth to mouth,
## slower than a sprint, and people who have it react to that colour only.
func test_a_description_crosses_the_market() -> void:
	var s := Street.new()
	add_child(s)
	await s.setup({"wash": [Dye.YELLOW]}, Vector3(31, 6.5, 9), 80, 8)
	## fill the market street, as at noon
	for i in 44:
		var n := s.crowd.people[8 + i]
		if n is Townsfolk:
			(n as Townsfolk).leave_spot()
			n.place(Vector3(48.4 + (i % 3) * 1.6, 0, 3.0 + i * 1.9))
			n.stop()
			n.halt = 90.0
	s.player.coat.set_dry(Dye.BLUE)
	await get_tree().physics_frame
	var t0 := s.crowd.now
	s.crowd.net.shout(Vector3(50, 0, 3), Dye.BLUE, 7.0)
	Game.suspicion.raise(Dye.BLUE)
	var told := {}
	var far_at := -1.0
	for i in 60 * 45:
		await get_tree().physics_frame
		for n in s.crowd.people:
			if s.crowd.net.knows(n.id) == Dye.BLUE and not told.has(n.id):
				told[n.id] = s.crowd.now - t0
				if n.position.distance_to(Vector3(50, 0, 3)) > 60.0 and far_at < 0.0:
					far_at = s.crowd.now - t0
	check(told.size() >= 40, "%d people heard of the blue coat" % told.size())
	check(far_at > 60.0 / 7.4, "news needs %.0f s for 60 m, a sprint %.0f s" % [far_at, 60.0 / 7.4])
	check(far_at > 0.0, "it gets there in the end")
	var knower: Npc = null
	for n in s.crowd.people:
		if told.has(n.id) and s.crowd.net.knows(n.id) == Dye.BLUE:
			knower = n
	if knower != null:
		s.crowd.step(0.0)
		check(s.crowd.is_hunted_by(knower), "the blue coat is known")
		s.player.coat.set_dry(Dye.YELLOW)
		s.crowd.step(0.0)
		check(not s.crowd.is_hunted_by(knower), "the yellow one is nobody")
	print("     %d heard it, 60 m in %.0f s" % [told.size(), far_at])
	s.queue_free()
	await get_tree().process_frame
