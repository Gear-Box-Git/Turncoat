extends TestCase
## The metrics table of docs/ARCHITECTURE.md, measured in real physics.

const F := Vector3.FORWARD


func _bench() -> MoveBench:
	var b := MoveBench.new()
	b.visuals = false
	add_child(b)
	return b


func test_speeds_and_acceleration() -> void:
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 20))
	var c := {"stick": 0.45, "run": false}
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = F * c.stick
		i.run = c.run)
	await b.ticks(60)
	near(p.speed(), 1.6, 0.05, "walk")
	c.stick = 1.0
	var t := await b.until(func() -> bool: return p.speed() > 4.5)
	near(p.speed(), 4.6, 0.12, "jog")
	check(t <= 14, "jog within %d ticks" % t)
	c.run = true
	t = await b.until(func() -> bool: return p.speed() > 7.3)
	near(p.speed(), 7.4, 0.12, "sprint")
	check(t <= 18, "sprint within %d ticks" % t)
	c.stick = 0.0
	var z := p.global_position.z
	t = await b.until(func() -> bool: return p.speed() < 0.05)
	check(t <= 20, "stops in %d ticks" % t)
	check(z - p.global_position.z < 1.3, "stops in %.2f m" % (z - p.global_position.z))


## Runs off a platform over a gap; returns [landed on far side, ever hung].
func _gap(width: float, run: bool, rise := 0.0) -> Array:
	var b := _bench()
	b.floor_at(-8.0)
	b.box(Vector3(-3, -8, 0), Vector3(6, 8, 14))
	b.box(Vector3(-3, -8, -width - 10), Vector3(6, 8 + rise, 10))
	var p := b.spawn(Vector3(0, 0.05, 10))
	var seen := {"hang": false, "jumped": false}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		i.dir = F
		i.run = run
		if pl.state == &"hang":
			seen.hang = true
		if not seen.jumped and pl.global_position.z < 0.12:
			i.jump = true
			seen.jumped = true)
	await b.until(func() -> bool: return seen.jumped and p.is_on_floor() and p.grounded_for > 0.05, 400)
	var ok := p.global_position.y > rise - 0.2 and p.global_position.z < -width + 0.5
	b.queue_free()
	return [ok, seen.hang, p.global_position]


func test_flat_gaps() -> void:
	var r := await _gap(3.5, false)
	check(r[0] and not r[1], "3.5 m at a jog, on the feet %s" % [r])
	r = await _gap(5.5, true)
	check(r[0] and not r[1], "5.5 m at a sprint, on the feet %s" % [r])


func test_gaps_with_a_catch() -> void:
	var r := await _gap(4.5, false)
	check(r[0], "4.5 m at a jog %s" % [r])
	r = await _gap(6.5, true)
	check(r[0], "6.5 m at a sprint %s" % [r])
	r = await _gap(8.5, true)
	check(not r[0], "8.5 m is out of reach %s" % [r])


func test_step_up_keeps_pace() -> void:
	for h: float in [0.12, 0.2, 0.35, 0.5]:
		for run: bool in [false, true]:
			var b := _bench()
			b.floor_at()
			b.box(Vector3(-3, 0, -20), Vector3(6, h, 16))
			var p := b.spawn(Vector3(0, 0.05, 3))
			b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
				i.dir = F
				i.run = run)
			await b.until(func() -> bool: return p.global_position.z < -3.0)
			var top := p.speed()
			var slowest := 99.0
			for k in 40:
				var z := p.global_position.z
				await b.ticks(1)
				slowest = minf(slowest, (z - p.global_position.z) * 60.0)
			near(p.global_position.y, h, 0.04, "stands on %.2f" % h)
			check(slowest > top * 0.8, "%.2f step at %.1f slows to %.1f" % [h, top, slowest])
			b.queue_free()


func test_walk_up_stairs() -> void:
	var b := _bench()
	b.floor_at()
	for k in 12:
		b.box(Vector3(-2, 0, -2.0 - k * 0.3), Vector3(4, 0.18 * (k + 1), 0.3))
	b.box(Vector3(-2, 0, -12), Vector3(4, 0.18 * 12, 6.4))
	var p := b.spawn(Vector3(0, 0.05, 1))
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = F)
	var t := await b.until(func() -> bool: return p.global_position.z < -6.5, 300)
	near(p.global_position.y, 2.16, 0.05, "top of the stairs")
	check(t > 0 and t < 130, "in %d ticks" % t)


func test_vault_keeps_85_percent() -> void:
	for h: float in [0.6, 0.9, 1.2]:
		for run: bool in [true, false]:
			var b := _bench()
			b.floor_at()
			b.box(Vector3(-3, 0, -5.3), Vector3(6, h, 0.3))
			var p := b.spawn(Vector3(0, 0.05, 3))
			var s := {"vault": false, "press": false}
			b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
				i.dir = F
				i.run = run
				if not run and pl.global_position.z < -4.0 and not s.press:
					i.jump = true
					s.press = true
				s.vault = s.vault or pl.state == &"vault")
			await b.until(func() -> bool: return p.global_position.z < -3.0)
			var before := p.speed()
			var slowest := 99.0
			while p.global_position.z > -7.5:
				var z := p.global_position.z
				await b.ticks(1)
				slowest = minf(slowest, (z - p.global_position.z) * 60.0)
				if slowest < 0.2:
					break
			check(s.vault, "vaults %.1f" % h)
			check(slowest >= before * 0.85, "vault %.1f at %.1f drops to %.1f" % [h, before, slowest])
			b.queue_free()


## Does a wall of height h get climbed from a standing jump, or a run?
func _wall(h: float, run: bool) -> bool:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-3, 0, -8), Vector3(6, h, 6))
	var p := b.spawn(Vector3(0, 0.05, 1.5 if run else -1.45))
	var c := {"n": 0}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		c.n += 1
		if c.n < 5:
			return
		i.run = run
		i.dir = F if run or pl.state != &"ground" or c.n > 6 else Vector3.ZERO
		i.jump = c.n == 6 and not run)
	await b.until(func() -> bool: return p.global_position.y > h - 0.1 and p.is_on_floor(), 240)
	var ok := p.global_position.y > h - 0.1
	b.queue_free()
	return ok


## A sill with a low roof right over it: no room to stand, but a lip above within reach.
func test_a_leap_from_a_blocked_lip_reaches_the_next() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-3, 0, -4), Vector3(6, 3.0, 4))
	b.box(Vector3(-3, 3.7, -4.16), Vector3(6, 0.3, 4))
	var p := b.spawn(Vector3(0, 0.05, 0.4), Vector3.FORWARD)
	await b.ticks(3)
	var low := p.probe.ledge(Vector3(0, 1.1, 0.4), Vector3.FORWARD, 1.6, 2.4, 0.9)
	p.go(&"hang", {"ledge": low})
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = Vector3.FORWARD
		i.run = true)
	await b.ticks(60)
	check(p.global_position.y > 3.9, "still at the lower lip: %.2f m up, %s" % [p.global_position.y, p.state])


func test_ledge_reach() -> void:
	check(await _wall(2.6, false), "2.6 m from a standing jump")
	check(not await _wall(3.2, false), "3.2 m is too high for a standing jump")
	check(await _wall(3.8, true), "3.8 m with a run-up")
	check(not await _wall(4.4, true), "4.4 m is too high for a run-up")
	check(await _wall(1.6, true), "1.6 m pulls straight up")


## Runs off a height; returns the states seen and whether the player respawned.
func _fall(h: float, holding: bool) -> Dictionary:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-3, 0, 0), Vector3(6, h, 6))
	var p := b.spawn(Vector3(0, h + 0.05, 2))
	var seen := {}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		seen[pl.state] = true
		i.dir = F if holding or pl.global_position.z > -0.5 else Vector3.ZERO)
	await b.until(func() -> bool: return p.global_position.y < h - 1.0)
	await b.until(func() -> bool: return p.is_on_floor() or p.state == &"fallen", 400)
	await b.ticks(3)
	seen[p.state] = true
	if p.state == &"fallen":
		await b.ticks(40)
		seen.back = p.global_position.y > h - 0.2
	b.queue_free()
	return seen


func test_drops() -> void:
	var s := await _fall(4.0, false)
	check(not s.has(&"stumble") and not s.has(&"roll"), "4 m is a clean landing %s" % [s.keys()])
	s = await _fall(4.6, false)
	check(s.has(&"stumble"), "4.6 m without a roll stumbles")
	s = await _fall(8.9, true)
	check(s.has(&"roll") and not s.has(&"stumble"), "8.9 m rolls %s" % [s.keys()])
	s = await _fall(12.0, true)
	check(s.has(&"stumble") and not s.has(&"fallen"), "12 m hurts %s" % [s.keys()])
	s = await _fall(14.6, true)
	check(s.has(&"fallen") and s.get("back", false), "14.6 m returns to the last ledge %s" % [s])


func test_falls_faster_than_it_rises() -> void:
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 0))
	await b.ticks(10)
	var c := {"n": 0}
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		c.n += 1
		i.jump = c.n == 1)
	var up := await b.until(func() -> bool: return p.velocity.y < 0.0)
	var top := p.global_position.y
	var down := await b.until(func() -> bool: return p.is_on_floor())
	near(top, 0.85, 0.06, "standing jump height")
	check(down < up - 2, "rise %d ticks, fall %d" % [up, down])


## Nobody meets a wall quite square: high ones forgive as much as low ones.
func test_walls_are_climbed_at_a_slant() -> void:
	for h: float in [1.6, 2.6, 3.6]:
		for deg: float in [0.0, 30.0, 45.0]:
			var b := _bench()
			b.floor_at()
			b.box(Vector3(-25, 0, -10), Vector3(50, h, 10))
			var p := b.spawn(Vector3(0, 0.05, 4))
			var d := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(deg))
			b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
				i.dir = d
				i.run = true)
			var t := await b.until(func() -> bool: return p.global_position.y > h - 0.05 and p.state == &"ground", 150)
			check(t > 0, "%.1f m at %.0f degrees" % [h, deg])
			b.queue_free()
			await get_tree().process_frame


## Running along a wall, leaning into it a little, is still running.
func test_brushing_a_wall_does_not_climb_it() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-40, 0, -10), Vector3(80, 3.0, 10))
	var p := b.spawn(Vector3(0, 0.05, 1))
	var d := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(60))
	var seen := {}
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = d
		i.run = true
		seen[p.state] = true)
	await b.ticks(100)
	check(not seen.has(&"wallrun"), "states: %s" % [seen.keys()])
	check(p.speed() > 5.0, "and keeps moving: %.1f" % p.speed())
