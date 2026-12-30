extends TestCase
## Numbers, tactics and the real player among the crowd.


func test_flankers_take_another_street() -> void:
	var r := CrowdRig.make(self)
	r.town(3)
	await r.ready_up()
	var pack: Array[Warden] = []
	for i in 3:
		pack.append(r.warden(r.at(0, 1) + Vector3(2.0 + i, 0, i * 0.8), r.at(1, 1)))
	r.player.coat.set_dry(Dye.BLUE)
	r.player.position = r.at(0.5, 1)
	r.step()
	pack[0].shout_out(Dye.BLUE)
	r.player.speed = 5.0
	r.player.route = [r.at(3, 1)]
	var parted := [false]
	await r.run(8.0, func() -> bool:
		for w in pack:
			if w.role == Warden.Role.FLANK and absf(w.position.z - r.at(0, 1).z) > 4.0:
				parted[0] = true
		return parted[0])
	check(parted[0], "someone goes round by another street")


func test_numbers_are_kept_up_out_of_sight() -> void:
	var r := CrowdRig.make(self)
	r.town(4)
	await r.ready_up()
	r.crowd.spawner.recycling = true
	r.crowd.spawner.populate(80, 6)
	r.player.position = r.at(2, 2)
	r.player.coat.set_dry(Dye.YELLOW)
	r.step()
	for i in 30:
		var n := r.crowd.people[-1]
		r.crowd.spawner.remove(n)
	eq(r.crowd.people.size(), 50)
	var popped := [INF]
	var before := {}
	for n in r.crowd.people:
		before[n.id] = true
	await r.run(40.0, func() -> bool:
		for n in r.crowd.people:
			if not before.has(n.id):
				before[n.id] = true
				popped[0] = minf(popped[0], n.distance_to_player())
		return r.crowd.people.size() >= 80)
	eq(r.crowd.people.size(), 80)
	check(popped[0] > 25.0, "newcomers walk in from afar, %.0f m" % popped[0])


func test_difficulty_moves_the_numbers() -> void:
	var took: Array[float] = []
	for level in 3:
		var r := CrowdRig.make(self)
		r.street(40)
		await r.ready_up()
		Settings.values["difficulty"] = level
		r.warden(Vector3(12, 0, 0), Vector3.ZERO, true)
		r.player.position = Vector3(2, 0, 0)
		r.player.coat.set_dry(Dye.BLUE)
		took.append(await r.run(60.0, func() -> bool: return Game.suspicion.level == Suspicion.Level.WANTED))
		r.queue_free()
		await get_tree().process_frame
	Settings.values["difficulty"] = 1
	check(took[0] > took[1] and took[1] > took[2] and took[2] > 0.0, "gentle to sharp: %s" % str(took))


## A thrown bucket can be dodged and doesn't go through walls.
func test_bucket_misses() -> void:
	var r := CrowdRig.make(self)
	r.street(40)
	await r.ready_up()
	var w := r.warden(Vector3(12, 0, 0), Vector3.ZERO, true)
	r.player.position = Vector3(4, 0, 0)
	r.player.coat.set_dry(Dye.RED)
	r.step()
	var splashes: Array[bool] = []
	r.crowd.splashed.connect(func(_p: Vector3, hit: bool) -> void: splashes.append(hit))
	r.crowd.throw_bucket(w, false)
	r.player.position = Vector3(4, 0, 2.2)
	await r.run(3.0)
	eq(splashes, [false] as Array[bool])
	eq(r.player.coat.dye, Dye.RED)


## In quarter terms: washed in yellow, forgiven in red.
func test_leaving_the_quarter_clears_washed() -> void:
	var r := CrowdRig.make(self)
	r.street(40)
	await r.ready_up()
	r.crowd.quarter_override = -1
	r.player.position = Vector3(5, 0, 1.6)
	r.player.coat.set_dry(Dye.RED)
	await r.run(1.0)
	eq(Game.quarter, Quarter.YELLOW)
	for i in 3:
		Game.suspicion.witnessed_change(Dye.BLUE, Quarter.YELLOW)
	eq(Game.suspicion.level, Suspicion.Level.WASHED)
	r.player.position = Vector3(-5, 0, 1.6)
	await r.run(1.0)
	eq(Game.quarter, Quarter.RED)
	eq(Game.suspicion.level, Suspicion.Level.CALM)


func test_green_neighbours_are_nosier() -> void:
	var r := CrowdRig.make(self)
	r.street(60)
	await r.ready_up()
	var green := r.crowd.spawner.add_folk(Vector3(24, 0, 1), Quarter.GREEN)
	var yellow := r.crowd.spawner.add_folk(Vector3(24, 0, -1), Quarter.YELLOW)
	for n: Npc in [green, yellow]:
		n.yaw = PI / 2
		n.place(n.position)
	r.player.position = Vector3(2, 0, 0)
	r.step()
	check(r.crowd.sight.can_see(green, r.player.position) > 0, "sees 22 m")
	check(r.crowd.sight.can_see(yellow, r.player.position) <= 0, "does not")


## The real Player in the real physics loop: hunted, caught, released.
func test_real_player_is_caught_and_released() -> void:
	var script: GDScript = load("res://player/player.gd")
	check(script != null and script.can_instantiate(), "player.gd loads")
	if not script.can_instantiate():
		return
	var r := CrowdRig.make(self, false)
	r.street(60)
	var p: Node3D = script.new()
	r.add_child(p)
	p.global_position = Vector3(4, 0.1, 0)
	r.crowd.auto = true
	await r.ready_up()
	var w := r.warden(Vector3(12, 0, 0), Vector3.ZERO)
	(p.get(&"coat") as CoatState).set_dry(Dye.BLUE)
	var order: Array[String] = []
	var c := func() -> void: order.append("caught")
	var o := func(_p: Vector3) -> void: order.append("out")
	Events.player_caught.connect(c)
	Events.player_thrown_out.connect(o)
	await get_tree().physics_frame
	w.shout_out(Dye.BLUE)
	for i in 600:
		await get_tree().physics_frame
		if order.size() == 2:
			break
	eq(order, ["caught", "out"] as Array[String])
	eq((p.get(&"coat") as CoatState).dye, Dye.NONE)
	check(p.call(&"has_control"), "control is back")
	Events.player_caught.disconnect(c)
	Events.player_thrown_out.disconnect(o)


func test_loaded_wanted_state_is_taken_up() -> void:
	var r := CrowdRig.make(self)
	r.street(60)
	await r.ready_up()
	r.warden(Vector3(40, 0, 0), Vector3(60, 0, 0))
	r.player.position = Vector3(5, 0, 0)
	r.player.coat.set_dry(Dye.BLUE)
	Game.suspicion.from_dict({"level": Suspicion.Level.WANTED, "wanted": Dye.BLUE, "seen": 1})
	await r.run(3.0)
	eq(Game.suspicion.level, Suspicion.Level.WANTED, "still on after loading")
	eq(r.crowd.wardens[0].state, Warden.State.SEARCH)


func test_cut_line_buries_whoever_is_under_it() -> void:
	var r := CrowdRig.make(self)
	r.street(40)
	await r.ready_up()
	var under := r.warden(Vector3(10, 0, 0), Vector3.ZERO, true)
	var clear := r.warden(Vector3(16, 0, 0), Vector3.ZERO, true)
	var sheet := Node3D.new()
	r.add_child(sheet)
	sheet.position = Vector3(10, 5, 0)
	Events.line_cut.emit(sheet)
	await r.run(1.0)
	eq(under.state, Warden.State.BURIED)
	check(clear.state != Warden.State.BURIED, "six metres off is safe")


## "An orange coat", never "a orange coat", in every line there is.
func test_articles_agree_with_the_colour() -> void:
	var wrong := RegEx.create_from_string("(?i)\\b(a [aeiou]|an [^aeiou])")
	var colours := []
	for line_set: Dictionary in ([Barks.LINES, Barks.BY_DYE] + Barks.LOCAL):
		for key: StringName in line_set:
			var lines: Variant = line_set[key]
			for line: String in (lines if lines is Array else lines.values().reduce(func(a: Array, b: Array) -> Array: return a + b)):
				for dye in range(-1, 7):
					if line.contains("{"):
						var said := Barks.fill(line, dye)
						check(wrong.search(said) == null and not said.contains("{"), said)
						colours.append(dye)
	check(colours.size() > 200, "%d lines" % colours.size())
	eq(Barks.fill("Seen a {dye} coat? A {Dye} one?", Dye.ORANGE), "Seen an orange coat? An Orange one?")
	eq(Barks.fill("Seen a {dye} coat?", Dye.NONE), "Seen a plain coat?")
	eq(Barks.fill("Seen a {dye} coat?", -1), "Seen a strange coat?")


## Somebody brought round the corner has heard only what was said where they are now.
func test_moved_people_bring_no_rumour() -> void:
	var r := CrowdRig.make(self)
	r.street(160)
	await r.ready_up()
	var n := r.folk(Vector3(4, 0, 0))
	r.step()
	r.crowd.net.tell(n.id, Dye.BLUE)
	n.become(Quarter.YELLOW)
	n.place(Vector3(80, 0, 0))
	eq(r.crowd.net.knows(n.id), -1, "forgets when it becomes somebody else")
	r.crowd.net.shout(Vector3(4, 0, 0), Dye.BLUE, 7.0)
	eq(r.crowd.net.knows(n.id), -1, "and does not hear a shout from the old place")
	r.crowd.net.shout(Vector3(80, 0, 0), Dye.BLUE, 7.0)
	eq(r.crowd.net.knows(n.id), Dye.BLUE, "but does hear one from here")


## A job showing the coat it starts with is no change of colour.
func test_the_starting_coat_is_not_a_change() -> void:
	var r := CrowdRig.make(self)
	r.street(40)
	await r.ready_up()
	r.warden(Vector3(16, 0, 0), Vector3.ZERO, true)
	r.player.position = Vector3(8, 0, 0)
	r.player.coat.set_dry(Dye.YELLOW)
	Game.suspicion.reset()
	r.step()
	Events.coat_changed.emit(Dye.YELLOW, Dye.YELLOW, false, r.player.position)
	eq(Game.suspicion.level, Suspicion.Level.CALM)
	Events.coat_changed.emit(Dye.YELLOW, Dye.BLUE, false, r.player.position)
	check(Game.suspicion.level != Suspicion.Level.CALM, "a real one, in front of a warden, is")


## Neighbours come from a grid of squares: it must never miss one.
func test_everyone_close_by_is_found() -> void:
	var r := CrowdRig.make(self)
	r.town(4)
	await r.ready_up()
	r.crowd.spawner.populate(80, 6)
	r.step()
	var crowd := r.crowd
	var pairs := 0
	for p in crowd.positions:
		var found := crowd.around(p)
		check(found.size() < crowd.positions.size(), "it looks only nearby")
		for i in crowd.positions.size():
			var d := crowd.positions[i] - p
			if Vector2(d.x, d.z).length() <= Crowd.CELL:
				pairs += 1
				check(i in found, "somebody %.2f m away is found" % Vector2(d.x, d.z).length())
	check(pairs > crowd.positions.size(), "some of them stand together")


func test_with_no_player_the_camera_says_who_is_near() -> void:
	var r := CrowdRig.make(self, false)
	r.town(4)
	await r.ready_up()
	var n := r.folk(r.at(1, 1))
	var cam := Camera3D.new()
	r.add_child(cam)
	cam.make_current()
	for far: Array in [[0.5, Npc.Lod.NEAR], [1.2, Npc.Lod.MID], [2.5, Npc.Lod.FAR]]:
		cam.global_position = n.position + Vector3(Crowd.NEAR * far[0], 0, 0)
		r.crowd._slow_tick()
		eq(n.lod, far[1], "seen from %.0f m" % (Crowd.NEAR * far[0]))
