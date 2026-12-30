extends TestCase
## Good timing is paid in speed: letting go of a line at the best moment, and
## pressing slide as the feet touch after a drop.

const F := Vector3.FORWARD


func _bench() -> MoveBench:
	var b := MoveBench.new()
	b.visuals = false
	add_child(b)
	return b


## Runs off a 6 m roof; slide goes down `early` seconds before touch-down (below
## zero: after), for a moment. Returns the speed before, after, and what was paid.
func _land(early: float, slide := true) -> Dictionary:
	var b := _bench()
	b.floor_at(0.0, 200.0)
	b.box(Vector3(-3, 0, 0), Vector3(6, 6.0, 14))
	var p := b.spawn(Vector3(0, 6.05, 13))
	var r := {"paid": 0, "before": 0.0, "after": 0.0, "roll": false, "down": -1, "n": 0}
	p.timed.connect(func(_k: StringName) -> void: r.paid += 1)
	b.drive(func(i: PlayerIntent, q: Player, _dt: float) -> void:
		i.dir = F
		i.run = true
		r.n += 1
		if q.state == &"roll":
			r.roll = true
			r.down += 1
		if q.state != &"air" and q.global_position.y > 5.0:
			r.before = maxf(r.before, q.speed())
		var h := q.global_position.y
		var vy := -q.velocity.y
		var left := (-vy + sqrt(maxf(0.0, vy * vy + 2.0 * MoveTune.GRAV_DOWN * h))) / MoveTune.GRAV_DOWN
		if slide and early >= 0.0:
			i.slide = q.state == &"air" and h < 5.0 and left <= early and left > early - 0.05
		elif slide:
			i.slide = q.state == &"roll" and r.down >= int(-early * 60.0) and r.down < int(-early * 60.0) + 3)
	await b.until(func() -> bool: return r.roll and p.state == &"ground", 400)
	r.after = p.speed()
	b.queue_free()
	await get_tree().process_frame
	return r


func test_slide_as_the_feet_touch_keeps_the_speed() -> void:
	var plain := await _land(0.0, false)
	check(plain.roll and plain.paid == 0, "a plain roll is not paid %s" % plain)
	for early: float in [0.12, -0.05]:
		var r := await _land(early)
		eq(r.paid, 1, "paid once at %.2f s" % early)
		check(r.after > r.before + 0.3 and r.after > plain.after + 0.3, "out faster than in: %s, plain %s" % [r, plain])
	var soon := await _land(0.45)
	eq(soon.paid, 0, "far too early")


func test_gentle_is_wider() -> void:
	var was: Variant = Settings.get_v("difficulty")
	Settings.set_v("difficulty", 1)
	var standard := await _land(0.26)
	Settings.set_v("difficulty", 0)
	var gentle := await _land(0.26)
	Settings.set_v("difficulty", was)
	eq(standard.paid, 0, "0.26 s early on standard")
	eq(gentle.paid, 1, "0.26 s early on gentle")


## Lets go when the body is `angle` past the bottom.
func _swing(angle: float) -> Dictionary:
	var b := _bench()
	b.floor_at(-9.0, 200.0)
	b.box(Vector3(-6, -9, 0), Vector3(12, 9, 14))
	b.add_child(SwingLine.make(Vector3(-4, 2.9, -3.2), Vector3(4, 2.9, -3.2)))
	var p := b.spawn(Vector3(0, 0.05, 12))
	var r := {"paid": 0, "came": 0.0, "out": 0.0, "j": false, "let": false}
	p.timed.connect(func(_k: StringName) -> void: r.paid += 1)
	b.drive(func(i: PlayerIntent, q: Player, _dt: float) -> void:
		i.dir = F
		i.run = true
		if q.state == &"swing":
			if not r.let and float(q.pose_info.swing_angle) >= angle:
				r.let = true
				i.jump = true
			return
		i.jump_held = not r.let
		if r.let and r.out == 0.0:
			r.out = q.speed()
		if not r.let:
			r.came = q.speed()
		if not r.j and q.global_position.z < 0.2:
			i.jump = true
			r.j = true)
	await b.until(func() -> bool: return r.out > 0.0, 400)
	b.queue_free()
	await get_tree().process_frame
	return r


func test_letting_go_at_the_best_moment_throws_faster() -> void:
	var early := await _swing(-9.0)
	eq(early.paid, 0, "at once is not timed %s" % early)
	check(early.out > 5.0, "but still flies")
	var good := await _swing(0.6)
	eq(good.paid, 1, "timed %s" % good)
	check(good.out > good.came + 0.5 and good.out > early.out + 0.5, "faster out than in: %s, early %s" % [good, early])
	check(good.out <= MoveTune.TIMED_MAX + 0.01, "and never more than the most")
