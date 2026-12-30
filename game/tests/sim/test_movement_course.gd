extends TestCase
## The bot runs a full lap, and random input never breaks the runner.


func test_bot_runs_the_course() -> void:
	var c := MoveCourse.build()
	add_child(c)
	var p := c.spawn(MoveCourse.START)
	var bot := BotDriver.along(MoveCourse.steps())
	p.driver = bot
	var seen := {}
	Events.player_state.connect(func(s: StringName) -> void: seen[s] = true)
	await c.until(func() -> bool: return bot.done, 60 * 150)
	check(bot.is_ok(), bot.report())
	if not bot.is_ok():
		failures.append("\n     ".join(bot.log_lines))
	eq(bot.falls, 0, "falls")
	check(bot.time > 40.0 and bot.time < 90.0, "a lap of about a minute: %.1f s" % bot.time)
	for s: StringName in [&"vault", &"slide", &"wallrun", &"climb", &"balance", &"swing", &"banner", &"hang", &"cut", &"bow", &"mantle"]:
		check(seen.has(s), "uses %s" % s)
	eq(p.coat.dye, Dye.PURPLE, "ends up purple")


func test_bot_reports_being_stuck() -> void:
	var c := MoveBench.new()
	c.visuals = false
	add_child(c)
	c.floor_at()
	c.box(Vector3(-20, 0, -8), Vector3(40, 9, 1))
	var p := c.spawn(Vector3(0, 0.05, 0))
	var bot := BotDriver.along([{"to": Vector3(0, 0, -14)}])
	p.driver = bot
	await c.until(func() -> bool: return bot.done, 60 * 40)
	check(bot.done and not bot.is_ok(), "gives up")
	check(bot.report().contains("stuck") or bot.report().contains("timed out"), bot.report())


func _fuzz(seed_: int, seconds: int) -> void:
	var c := MoveCourse.build()
	add_child(c)
	# awkward shapes on top of the course: a wedge, a steep roof, a tight slot
	c.slope(Vector3(12, 1, -10), Vector3(4, 0.4, 6), Vector3(0, 0, 62))
	c.slope(Vector3(14.4, 1, -10), Vector3(4, 0.4, 6), Vector3(0, 0, -62))
	c.slope(Vector3(12, 5, -30), Vector3(8, 0.3, 8), Vector3(38, 0, 0))
	c.box(Vector3(8, 0, -40), Vector3(1, 5, 4))
	c.box(Vector3(9.7, 0, -40), Vector3(1, 5, 4))
	c.water(Vector3(-40, 0, -30), Vector3(20, 0.6, 20))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var spots: Array[Vector3] = [MoveCourse.START, Vector3(0, 3.7, -30), Vector3(0, 10.1, -65), Vector3(0, 10.1, -85), Vector3(0, 10.1, -105),
		Vector3(20, 8.1, -116), Vector3(36, 4.1, -116), Vector3(13.2, 4, -10), Vector3(12, 9, -30), Vector3(9.35, 6, -38), Vector3(45, 0.1, -104), Vector3(-15, 0.1, -20)]
	var p := c.spawn(spots[0])
	var want := {"dir": Vector3.ZERO, "run": false, "held": false, "slide": false, "left": 0}
	c.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		want.left -= 1
		if want.left <= 0:
			want.left = rng.randi_range(3, 45)
			want.dir = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * (0.0 if rng.randf() < 0.12 else rng.randf_range(0.2, 1.0))
			want.run = rng.randf() < 0.6
			want.held = rng.randf() < 0.5
			want.slide = rng.randf() < 0.25
		i.dir = want.dir
		i.run = want.run
		i.jump_held = want.held
		i.slide = want.slide
		i.jump = rng.randf() < 0.05
		i.let_go = rng.randf() < 0.012
		i.interact = rng.randf() < 0.004)
	var inside := 0
	var worst_inside := 0
	var frozen := 0
	var where := Vector3.ZERO
	for n in seconds * 60:
		if n % 600 == 0:
			p.warp(Transform3D(Basis(), spots[(n / 600 + seed_) % spots.size()]))
		await c.ticks(1)
		if not p.global_position.is_finite() or not p.velocity.is_finite():
			failures.append("seed %d tick %d: not a number" % [seed_, n])
			break
		if p.global_position.y < -2.0 and p.state != &"fallen" and p.global_position.y > -1.0e9:
			failures.append("seed %d tick %d: fell out of the world at %s" % [seed_, n, p.global_position])
			break
		inside = 0 if p.probe.fits(p.global_position, 0.85, 0.18) else inside + 1
		if inside > worst_inside:
			worst_inside = inside
			where = p.global_position
		frozen = frozen + 1 if p.state == &"air" and p.velocity.length() < 0.01 else 0
		if frozen > 60:
			failures.append("seed %d tick %d: hung in the air at %s" % [seed_, n, p.global_position])
			break
	check(worst_inside < 30, "seed %d: %d ticks inside geometry at %s" % [seed_, worst_inside, where])
	c.queue_free()
	await get_tree().process_frame


func test_fuzz_one() -> void:
	await _fuzz(1, 90)


func test_fuzz_two() -> void:
	await _fuzz(20, 90)


func test_fuzz_three() -> void:
	await _fuzz(333, 90)
