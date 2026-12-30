extends TestCase
## Each move on its own, and the joins between them.

const F := Vector3.FORWARD
const UP := Vector3.UP


func _bench() -> MoveBench:
	var b := MoveBench.new()
	b.visuals = false
	add_child(b)
	return b


func test_jump_in_eight_directions() -> void:
	for k in 8:
		var b := _bench()
		b.floor_at()
		var p := b.spawn(Vector3(0, 0.05, 0))
		await b.ticks(8)
		var d := F.rotated(UP, k * PI / 4)
		var c := {"n": 0}
		b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
			c.n += 1
			i.dir = d
			i.jump = c.n == 1)
		await b.ticks(3)
		await b.until(func() -> bool: return p.is_on_floor())
		var went := p.global_position
		check(went.length() > 2.0 and went.normalized().dot(d) > 0.97, "direction %d went %s" % [k, went])
		b.queue_free()


func test_jump_from_a_hang_in_all_directions() -> void:
	# wall face at z=0 looking towards +Z; the lip at 8 m
	for row: Array in [["back", Vector3.BACK], ["left", Vector3.LEFT], ["right", Vector3.RIGHT], ["up", F]]:
		var b := _bench()
		b.floor_at()
		b.box(Vector3(-10, 0, -6), Vector3(20, 8, 6))
		var p := b.spawn(Vector3(0, 8.05, -0.5), Vector3.BACK)
		await b.ticks(8)
		await _lower(b, p)
		eq(p.state, &"hang", "lowers to a hang")
		var c := {"n": 0}
		var from := p.global_position
		b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
			c.n += 1
			i.dir = row[1]
			i.jump = c.n == 5)
		if row[0] == "up":
			await b.ticks(50)
			near(p.global_position.y, 8.0, 0.1, "pulls up")
		else:
			var seen := {"air": false}
			await b.until(func() -> bool:
				seen.air = seen.air or p.state == &"air"
				return seen.air and p.global_position.distance_to(from) > 1.5, 90)
			var went := p.global_position - from
			check(seen.air and Vector3(went.x, 0, went.z).normalized().dot(row[1]) > 0.9, "%s: %s" % [row[0], went])
		b.queue_free()


func _lower(b: MoveBench, p: Player) -> void:
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void: i.let_go = pl.state == &"ground")
	await b.until(func() -> bool: return p.move_name() == &"hang", 60)


func test_wall_jump() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-5, 0, -8), Vector3(10, 12, 6))
	var p := b.spawn(Vector3(0, 0.05, 2))
	var c := {"wall": 0, "top": 0.0, "kicked": false}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		i.run = true
		i.dir = F if not c.kicked else Vector3.BACK
		if pl.state == &"ground" and pl.global_position.z < -1.3 and not c.kicked:
			i.jump = true
		if pl.state == &"wallrun":
			c.wall += 1
			if c.wall == 10:
				i.jump = true
				i.dir = Vector3.BACK
				c.kicked = true)
	await b.until(func() -> bool: return c.kicked)
	await b.ticks(20)
	check(p.velocity.z > 4.0 and p.global_position.z > -0.8, "kicks away from the wall: %s" % p.velocity)
	check(p.global_position.y > 1.5, "gains height: %.2f" % p.global_position.y)


func test_a_miss_catches_something_lower() -> void:
	var b := _bench()
	b.floor_at(-12.0)
	b.box(Vector3(-3, -12, 0), Vector3(6, 12, 10))
	b.box(Vector3(-3, -12, -16), Vector3(6, 12, 9)) # 7 m gap: a jog cannot make it
	b.box(Vector3(-3, -4.0, -7), Vector3(6, 0.4, 0.8)) # a cornice below
	var p := b.spawn(Vector3(0, 0.05, 5))
	var c := {"j": false, "hang": false}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		i.dir = F
		c.hang = c.hang or pl.state in [&"hang", &"mantle", &"vault"]
		if not c.j and pl.global_position.z < 0.15:
			i.jump = true
			c.j = true)
	await b.ticks(200)
	check(c.hang, "catches the cornice (ended %s)" % p.global_position)
	near(p.global_position.y, -3.6, 0.6, "and stays there")


func test_walk_stops_at_the_edge_and_running_goes_off() -> void:
	for d: Vector3 in [F, Vector3(0.7, 0, -0.7)]:
		var b := _bench()
		b.floor_at(-6.0)
		b.box(Vector3(-6, -6, 0), Vector3(12, 6, 6))
		var p := b.spawn(Vector3(0, 0.05, 1.5))
		var c := {"dir": d * 0.45}
		b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = c.dir)
		await b.ticks(240)
		near(p.global_position.y, 0.0, 0.05, "walking stops %s" % p.global_position)
		c.dir = d
		await b.ticks(120)
		check(p.global_position.y < -5.0, "jogging goes over")
		b.queue_free()


func test_letting_the_stick_go_at_an_edge_stops() -> void:
	for z: float in [0.5, 0.3, 0.1]:
		var b := _bench()
		b.floor_at(-6.0)
		b.box(Vector3(-6, -6, 0), Vector3(12, 6, 6))
		var p := b.spawn(Vector3(0, 0.05, 4))
		b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
			i.dir = F if pl.global_position.z > z else Vector3.ZERO)
		await b.ticks(120)
		near(p.global_position.y, 0.0, 0.05, "let go %.1f m before the drop" % z)
		b.queue_free()


func test_drop_to_hang_and_climb_back() -> void:
	var b := _bench()
	b.floor_at(-6.0)
	b.box(Vector3(-6, -6, 0), Vector3(12, 6, 6))
	var p := b.spawn(Vector3(0, 0.05, 0.4))
	await b.ticks(8)
	await _lower(b, p)
	near(p.global_position.y, -1.85, 0.05, "hanging")
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = Vector3.BACK
		i.run = true)
	var t := await b.until(func() -> bool: return p.state == &"ground", 90)
	near(p.global_position.y, 0.0, 0.07, "back on top")
	check(t > 0 and t < 36, "in %d ticks" % t)
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: pass)


func test_shimmy_round_outside_and_inside_corners() -> void:
	var b := _bench()
	b.floor_at(-6.0)
	b.box(Vector3(-2, -6, -4), Vector3(4, 6, 4)) # tower
	b.box(Vector3(2, -6, -8), Vector3(6, 6, 6)) # an L beside it: inside corner at x=2, z=-2
	var p := b.spawn(Vector3(0, 0.05, -0.4), Vector3.BACK)
	await b.ticks(8)
	await _lower(b, p)
	near(p.global_position.z, 0.34, 0.03, "hangs on the south face")
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		# always towards the hanging player's right
		var n: Vector3 = pl.pose_info.wall_normal
		i.dir = (-n).cross(UP) if n != Vector3.ZERO else Vector3.ZERO)
	await b.until(func() -> bool: return p.move_name() == &"hang" and (p.pose_info.wall_normal as Vector3).dot(Vector3.RIGHT) > 0.9, 400)
	near(p.global_position.x, 2.34, 0.05, "round the outside corner")
	await b.until(func() -> bool: return p.move_name() == &"hang" and (p.pose_info.wall_normal as Vector3).dot(Vector3.BACK) > 0.9, 400)
	near(p.global_position.z, -1.66, 0.05, "round the inside corner")
	await b.ticks(60)
	eq(p.state, &"hang", "still holding on")
	check(p.global_position.x > 2.8, "and moving on: %.2f" % p.global_position.x)


func test_climb_surface() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-5, 0, -6), Vector3(10, 7, 6))
	b.add_child(ClimbSurface.make("trellis", Vector2(1.6, 6.8), Vector3(0, 0, 0.05), Vector3.BACK))
	var p := b.spawn(Vector3(0.3, 0.05, 2))
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = F)
	var t := await b.until(func() -> bool: return p.global_position.y > 6.9 and p.is_on_floor(), 400)
	check(t > 0, "climbs 7 m and gets on top (%s, %s)" % [p.state, p.global_position])
	check(t < 260, "in %d ticks" % t)


func test_slide_under_and_stand_up_after() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-3, 1.0, -5), Vector3(6, 2, 2.5))
	var p := b.spawn(Vector3(0, 0.05, 4))
	var c := {"slid": false}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		i.dir = F
		i.run = true
		i.slide = pl.global_position.z < -1.0 and pl.global_position.z > -4.0 # let go while still under
		c.slid = c.slid or pl.state == &"slide")
	await b.until(func() -> bool: return p.global_position.z < -6.5, 300)
	check(c.slid, "slides")
	check(p.global_position.z < -6.4, "gets through: %s" % p.global_position)
	await b.ticks(10)
	eq(p.state, &"ground", "stands up again")


func test_coyote_and_buffer() -> void:
	for late: int in [2, 5]:
		var b := _bench()
		b.floor_at(-6.0)
		b.box(Vector3(-6, -6, 0), Vector3(12, 6, 6))
		var p := b.spawn(Vector3(0, 0.05, 4))
		var c := {"n": 0}
		b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
			i.dir = F
			if pl.state == &"air" and pl.global_position.z < 0.0:
				c.n += 1
				i.jump = c.n == late)
		await b.until(func() -> bool: return c.n > late + 1)
		check(p.velocity.y > 3.0, "jumps %d ticks after the edge: %.1f" % [late, p.velocity.y])
		b.queue_free()
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 0))
	await b.ticks(8)
	var c := {"n": 0, "again": 0}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		c.n += 1
		i.dir = F
		i.jump = c.n == 1 or (pl.velocity.y < -3.0 and pl.global_position.y < 0.45 and c.again == 0)
		if c.n > 1 and i.jump:
			c.again = c.n)
	await b.until(func() -> bool: return c.again > 0)
	await b.ticks(12)
	check(p.velocity.y > 1.0, "a press just before landing jumps again")


## A sprint, vault, jump, catch and pull-up in a row never stands still.
func test_chain_has_no_dead_frames() -> void:
	var b := _bench()
	b.floor_at(-8.0)
	b.box(Vector3(-3, -8, -4), Vector3(6, 8, 16))
	b.box(Vector3(-3, 0, 2), Vector3(6, 1.0, 0.3))
	b.box(Vector3(-3, -8, -20), Vector3(6, 8, 10.5)) # 5.5 m gap
	b.box(Vector3(-3, 0, -20), Vector3(6, 1.8, 5)) # then a high step
	var p := b.spawn(Vector3(0, 0.05, 10))
	var c := {"j": false, "seen": {}}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		i.dir = F
		i.run = true
		c.seen[pl.state] = true
		if not c.j and pl.global_position.z < -3.85:
			i.jump = true
			c.j = true)
	await b.until(func() -> bool: return p.speed() > 7.0)
	var still := 0
	var worst := 0
	while p.global_position.z > -18.0 and worst < 20:
		var at := p.global_position
		await b.ticks(1)
		still = still + 1 if p.global_position.distance_to(at) < 0.02 else 0
		worst = maxi(worst, still)
	eq(worst, 0, "frames without motion")
	check(c.seen.has(&"vault") and c.seen.has(&"air") and c.seen.has(&"mantle"), "all moves used %s" % [c.seen.keys()])


func test_bow_blends_and_moving_ends_it() -> void:
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 0))
	await b.ticks(8)
	var c := {"n": 0}
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		c.n += 1
		i.let_go = c.n == 1
		i.dir = F if c.n > 30 else Vector3.ZERO)
	await b.ticks(10)
	eq(p.state, &"bow")
	check(p.is_blending(), "a bow blends in")
	await b.ticks(30)
	eq(p.state, &"ground")
	check(not p.is_blending(), "walking off does not")
	p.set_group_blend(true)
	c.n = -9999
	await b.ticks(30)
	check(p.is_blending(), "a group does")


func test_deadly_water_returns() -> void:
	var b := _bench()
	b.floor_at(-6.0)
	b.box(Vector3(-6, -6, 0), Vector3(12, 6, 6))
	b.water(Vector3(-20, -6, -20), Vector3(40, 2, 20))
	var p := b.spawn(Vector3(0, 0.05, 4))
	var c := {"fell": 0, "fade": 0}
	Events.player_fell.connect(func(_p: Vector3) -> void: c.fell += 1)
	p.fade.connect(func(a: float, _s: float) -> void: c.fade += 1 if a > 0.5 else 10)
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = F if c.fell == 0 else Vector3.ZERO)
	await b.until(func() -> bool: return c.fell > 0)
	await b.ticks(50)
	eq(c.fell, 1, "one fall")
	eq(c.fade, 11, "fades out and in")
	near(p.global_position.y, 0.0, 0.05, "back on the quay")


func test_beam_balance() -> void:
	var b := _bench()
	b.floor_at(-6.0)
	b.box(Vector3(-3, -6, 0), Vector3(6, 6, 6))
	b.box(Vector3(-3, -6, -14), Vector3(6, 6, 6))
	b.add_child(Beam.make(Vector3(0, 0, 0.5), Vector3(0, 0, -8.5)))
	var p := b.spawn(Vector3(0.12, 0.05, 2))
	var c := {"bal": false}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		i.dir = Vector3(0.12, 0, -1).normalized() # not quite straight
		i.run = true
		c.bal = c.bal or pl.state == &"balance")
	await b.until(func() -> bool: return p.global_position.z < -9.0, 300)
	check(c.bal, "balances")
	near(p.global_position.y, 0.0, 0.1, "gets across: %s" % p.global_position)


## Turning and jumping in one go: the jump follows the thumb, not the old run.
func test_jump_follows_a_stick_that_arrives_late() -> void:
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 6))
	var c := {"n": 0}
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		c.n += 1
		i.run = true
		i.dir = Vector3.FORWARD if c.n < 64 else Vector3.RIGHT
		i.jump = c.n == 60)
	await b.ticks(85)
	eq(p.state, &"air")
	check(p.velocity.x > 5.0 and absf(p.velocity.z) < 2.4, "to the right: %s" % p.velocity)


func test_jumping_at_a_dead_end_keeps_hold() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-3, 0, -4), Vector3(6, 9, 3))
	b.box(Vector3(-3, 5, -1), Vector3(6, 0.2, 0.15)) # a sill, and a blank wall above
	var p := b.spawn(Vector3(0, 3.3, -0.4))
	var c := {"jump": false}
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = Vector3.FORWARD
		i.jump = c.jump
		c.jump = false)
	check(await b.until(func() -> bool: return p.state == &"hang", 60) > 0, "holds the sill")
	await b.ticks(20)
	c.jump = true
	await b.ticks(20)
	eq(p.state, &"hang", "still there")


func test_jogging_along_a_beam_stops_at_its_end() -> void:
	var b := _bench()
	b.floor_at(-8.0)
	b.box(Vector3(-3, -8, 0), Vector3(6, 8, 6))
	b.add_child(Beam.make(Vector3(0, 0, 0.4), Vector3(0, 0, -6)))
	var p := b.spawn(Vector3(0, 0.05, 3))
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = Vector3.FORWARD)
	await b.ticks(240)
	check(p.global_position.y > -0.5 and p.global_position.z < -5.0, "at the end: %s" % p.global_position)


func test_a_post_is_no_wall() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-0.08, 0, -4), Vector3(0.16, 4, 0.16), &"wood")
	var p := b.spawn(Vector3(0, 0.05, 2))
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = Vector3.FORWARD)
	var t := await b.until(func() -> bool: return p.global_position.z < -6.0, 240)
	check(t > 0 and t < 150, "past it in %d ticks" % t)


func test_running_under_a_line_along_it() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-20, 0, 0), Vector3(40, 4, 6))
	b.box(Vector3(-20, 0, -9), Vector3(40, 4, 6))
	b.add_child(SwingLine.make(Vector3(-15, 6.6, 1.4), Vector3(15, 6.6, 1.4)))
	var p := b.spawn(Vector3(0, 4.05, 4))
	var c := {"n": 0}
	var seen := {}
	b.drive(func(i: PlayerIntent, q: Player, _dt: float) -> void:
		seen[q.state] = true
		i.dir = Vector3.FORWARD
		i.run = true
		if q.global_position.z < 0.5 and c.n == 0:
			c.n = 1
			i.jump = true
		elif c.n > 0 and c.n < 8:
			c.n += 1
			i.jump_held = true)
	await b.until(func() -> bool: return p.global_position.z < -4.0 and p.state == &"ground", 200)
	check(not seen.has(&"swing"), "a tap clears the gap without the line")
	near(p.global_position.y, 4.0, 0.3, "over")


func test_stepping_off_a_box_does_not_grab_the_line_above() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-3, 0, 0), Vector3(6, 0.9, 6))
	b.add_child(SwingLine.make(Vector3(-5, 2.9, -0.7), Vector3(5, 2.9, -0.7)))
	var p := b.spawn(Vector3(0, 0.95, 4))
	var seen := {}
	b.drive(func(i: PlayerIntent, q: Player, _dt: float) -> void:
		seen[q.state] = true
		i.dir = Vector3.FORWARD
		i.run = true)
	await b.until(func() -> bool: return p.global_position.z < -4.0, 200)
	check(not seen.has(&"swing"), "runs on: %s" % [seen.keys()])


## Hanging under a sill that leads nowhere, with a trellis just beside it.
func test_from_a_sill_over_to_the_trellis() -> void:
	for aside: float in [0.2, 1.3, 2.4]:
		var b := _bench()
		b.floor_at()
		b.box(Vector3(-6, 0, -4), Vector3(12, 7, 4))
		b.box(Vector3(-6, 2.9, 0), Vector3(12, 0.3, 0.1)) # a sill too narrow to stand on
		b.add_child(ClimbSurface.make("trellis", Vector2(0.8, 6.9), Vector3(aside, 0, 0.12), Vector3.BACK))
		var p := b.spawn(Vector3(0, 0.05, 4))
		var c := {"hung": 0}
		b.drive(func(i: PlayerIntent, q: Player, _dt: float) -> void:
			c.hung += int(q.state == &"hang")
			i.dir = Vector3.FORWARD
			i.run = true)
		var t := await b.until(func() -> bool: return p.global_position.y > 6.8 and p.state == &"ground", 600)
		check((t > 0) == (aside < 2.0), "trellis %.1f m aside: %s at %s, hung %d ticks" % [aside, p.state, p.global_position.snappedf(0.1), c.hung])
		b.queue_free()
		await get_tree().process_frame
