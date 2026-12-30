extends TestCase
## Cloth, lines, banners and awnings, and what they do to the runner.

const F := Vector3.FORWARD
const UP := Vector3.UP


class Dummy extends Node3D:
	var buried := 0.0
	func bury(seconds: float) -> void:
		buried = seconds


func _bench() -> MoveBench:
	var b := MoveBench.new()
	b.visuals = false
	add_child(b)
	return b


func _sheet(b: MoveBench, z: float, dye: int, wet: bool) -> Cloth:
	var l := SwingLine.make(Vector3(-4, 2.7, z), Vector3(4, 2.7, z))
	b.add_child(l)
	return l.hang(Cloth.make(dye, wet, Vector2(3, 2.4)))


func test_running_through_sheets() -> void:
	var b := _bench()
	b.floor_at()
	_sheet(b, 0, Dye.YELLOW, false)
	var red := _sheet(b, -3, Dye.RED, true)
	_sheet(b, -8, Dye.BLUE, true)
	var p := b.spawn(Vector3(0, 0.05, 4))
	var log := []
	Events.coat_changed.connect(func(a: int, c: int, m: bool, _pos: Vector3) -> void: log.append([a, c, m]))
	var touched := []
	Events.cloth_touched.connect(func(_c: Node3D, wet: bool) -> void: touched.append(wet))
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = F
		i.run = true)
	await b.until(func() -> bool: return p.global_position.z < -1.0)
	eq(p.coat.dye, Dye.NONE, "dry cloth does nothing")
	eq(red.is_physics_processing(), false, "a sheet nobody is in costs nothing")
	await b.until(func() -> bool: return touched.size() > 1)
	eq(red.is_physics_processing(), true, "and moves with whoever is in it")
	await b.until(func() -> bool: return p.global_position.z < -5.0)
	eq(p.coat.dye, Dye.RED)
	eq(red.is_physics_processing(), false, "then rests again")
	near(p.speed(), 7.4, 0.1, "cloth does not slow a run")
	await b.until(func() -> bool: return p.global_position.z < -10.0)
	eq(p.coat.dye, Dye.PURPLE, "red then blue")
	eq(log, [[Dye.NONE, Dye.RED, false], [Dye.RED, Dye.PURPLE, true]])
	eq(touched, [false, true, true], "each sheet counts once")


## Swings across a wide street. Returns {dist from the line, time, state}.
func _swing(wet: bool) -> Dictionary:
	var b := _bench()
	b.floor_at(-9.0)
	b.box(Vector3(-6, -9, 0), Vector3(12, 9, 10))
	var l := SwingLine.make(Vector3(-4, 1.9, -3.2), Vector3(4, 1.9, -3.2))
	b.add_child(l)
	l.hang(Cloth.make(Dye.RED, wet, Vector2(3, 2.4)), 0.8)
	var p := b.spawn(Vector3(0, 0.05, 6))
	var c := {"j": false, "caught": 0, "off": 0, "n": 0, "low": 99.0}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		c.n += 1
		i.dir = F
		i.jump_held = pl.state != &"swing"
		if not c.j and pl.global_position.z < 0.2:
			i.jump = true
			c.j = true
		if pl.state == &"swing":
			if c.caught == 0:
				c.caught = c.n
			if c.n == c.caught + 5:
				i.jump = true
		elif c.caught > 0 and c.off == 0:
			c.off = c.n)
	await b.until(func() -> bool: return c.off > 0 and p.velocity.y < 0.0 and p.global_position.y < 0.0, 400)
	var r := {"dist": -3.2 - p.global_position.z, "time": c.off - c.caught, "ok": c.off > 0}
	b.queue_free()
	return r


func test_swing_wet_is_slower_and_further() -> void:
	var dry := await _swing(false)
	var wet := await _swing(true)
	check(dry.ok and wet.ok, "both swing")
	check(dry.dist > 4.0, "dry carries %.2f m past the line" % dry.dist)
	check(wet.dist > dry.dist + 0.8, "wet %.2f m, dry %.2f m" % [wet.dist, dry.dist])
	check(dry.time >= 15, "a swing lasts long enough to see: %d ticks" % dry.time)
	check(wet.time > dry.time, "wet takes %d ticks, dry %d" % [wet.time, dry.time])


func test_pendulum_keeps_its_height_and_never_grows_by_itself() -> void:
	var b := _bench()
	b.floor_at(-9.0)
	b.box(Vector3(-6, -9, 0), Vector3(12, 9, 10))
	b.add_child(SwingLine.make(Vector3(-4, 1.9, -3.2), Vector3(4, 1.9, -3.2)))
	var p := b.spawn(Vector3(0, 0.05, 6))
	var c := {"j": false, "tops": [], "last": 0.0}
	b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		i.dir = F if pl.state != &"swing" else Vector3.ZERO
		i.jump_held = true
		if not c.j and pl.global_position.z < 0.2:
			i.jump = true
			c.j = true)
	await b.until(func() -> bool: return p.state == &"swing")
	await b.ticks(20)
	var was := 0.0
	var rising := false
	for k in 400:
		await b.ticks(1)
		var a := absf(p.pose_info.swing_angle)
		if rising and a < was:
			(c.tops as Array).append(was)
		rising = a > was
		was = a
	eq(p.state, &"swing", "still holding")
	check(c.tops.size() >= 4, "swings to and fro")
	for k in range(1, c.tops.size()):
		check(c.tops[k] <= c.tops[k - 1] + 0.02, "never gains by itself %s" % [c.tops])


func test_banner_slide_roof_to_street() -> void:
	for wet: bool in [true, false]:
		var b := _bench()
		b.floor_at()
		b.box(Vector3(-5, 0, 0), Vector3(10, 11, 10))
		b.add_child(Banner.make_banner(Vector3(0, 11.0, -0.08), Vector3(0, 1.0, -0.08), F, 2.4, Dye.RED, wet))
		var p := b.spawn(Vector3(0.4, 11.05, 4))
		var c := {"seen": {}, "top": 0.0}
		b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
			c.seen[pl.state] = true
			i.dir = F
			i.slide = pl.global_position.z < 1.0
			c.top = maxf(c.top, -pl.velocity.y if pl.state == &"banner" else 0.0))
		var t := await b.until(func() -> bool: return p.global_position.y < 0.1 and p.is_on_floor(), 400)
		check(t > 0 and c.seen.has(&"banner"), "slides down %s" % [c.seen.keys()])
		check(c.top > 7.0 and c.top < 8.5, "at %.1f m/s" % c.top)
		check(not c.seen.has(&"fallen") and not c.seen.has(&"stumble"), "lands lightly")
		eq(p.coat.dye, Dye.RED if wet else Dye.NONE, "wet banner dyes")
		b.queue_free()


func test_banner_jump_off_and_let_go() -> void:
	for jump: bool in [true, false]:
		var b := _bench()
		b.floor_at()
		b.box(Vector3(-5, 0, 0), Vector3(10, 11, 10))
		b.add_child(Banner.make_banner(Vector3(0, 11.0, -0.08), Vector3(0, 1.0, -0.08), F, 2.4, Dye.RED, true))
		var p := b.spawn(Vector3(0, 11.05, 1.2), F)
		var c := {"off": false, "n": 0}
		b.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
			i.slide = not c.off
			if pl.state == &"banner" and pl.global_position.y < 6.0 and not c.off:
				c.off = true
				i.jump = jump
				i.let_go = not jump)
		await b.until(func() -> bool: return c.off, 300)
		await b.ticks(12)
		eq(p.state, &"air", "off the banner")
		if jump:
			check(p.velocity.z < -4.0, "jumps out over the street: %s" % p.velocity)
		else:
			check(absf(p.velocity.z) < 2.0 and p.velocity.y < -2.0, "just drops: %s" % p.velocity)
		b.queue_free()


func _drop_on_awning(striped: bool, times: int) -> Dictionary:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-5, 0, 0), Vector3(10, 16, 4))
	var a := Awning.make_awning(3.0, 2.0, Dye.RED, striped)
	a.transform = Transform3D(Basis.looking_at(Vector3.BACK), Vector3(0, 3.4, 0))
	b.add_child(a)
	var p := b.spawn(Vector3(0, 13.0, -1.1))
	var c := {"bounces": 0, "tops": []}
	p.jumped.connect(func(k: StringName) -> void: c.bounces += 1 if k == &"awning" else 0)
	b.drive(func(_i: PlayerIntent, _pl: Player, _dt: float) -> void: pass)
	await b.ticks(75 * times)
	await b.ticks(120)
	c.states = p.state
	c.y = p.global_position.y
	b.queue_free()
	return c


func test_awning_bounce() -> void:
	var s := await _drop_on_awning(true, 1)
	eq(s.bounces, 1, "a striped awning holds once")
	near(s.y, 0.0, 0.05, "then lets the runner through")
	check(s.states == &"ground", "alive after ten metres: %s" % s.states)
	s = await _drop_on_awning(false, 2)
	check(s.bounces >= 2, "a plain one bounces again: %d" % s.bounces)


func test_cloth_breaks_a_deadly_fall() -> void:
	var b := _bench()
	b.floor_at()
	var canopy := Cloth.make(Dye.BLUE, true, Vector2(5, 5))
	canopy.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 4.0, 2.5))
	b.add_child(canopy)
	var p := b.spawn(Vector3(0, 22.0, 0))
	var c := {"fell": false}
	b.drive(func(_i: PlayerIntent, pl: Player, _dt: float) -> void: c.fell = c.fell or pl.state == &"fallen")
	await b.until(func() -> bool: return p.is_on_floor() or c.fell, 400)
	await b.ticks(3)
	check(not c.fell, "a 22 m fall through a canopy is survived")
	eq(p.coat.dye, Dye.BLUE)


func test_cut_line_buries_and_is_gone() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(4.2, 0, -2), Vector3(3, 2.0, 4))
	var l := SwingLine.make(Vector3(-4, 3.6, 0), Vector3(4.2, 3.6, 0))
	b.add_child(l)
	var sheet := l.hang(Cloth.make(Dye.RED, true, Vector2(4, 2.4)), 0.45)
	var under := Dummy.new()
	var clear := Dummy.new()
	for d: Dummy in [under, clear]:
		d.add_to_group(&"npc")
		b.add_child(d)
	under.position = Vector3(0.8, 0, 0.6)
	clear.position = Vector3(0.8, 0, 6)
	var p := b.spawn(Vector3(4.8, 2.05, 0), Vector3.LEFT)
	await b.ticks(8)
	eq(p.interact_target().kind, "cut", "offers the cut")
	var c := {"n": 0, "cut": 0}
	Events.line_cut.connect(func(_c: Node3D) -> void: c.cut += 1)
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		c.n += 1
		i.interact = c.n == 1)
	await b.ticks(4)
	eq(p.state, &"cut")
	await b.ticks(80)
	eq(c.cut, 1)
	eq(under.buried, 4.0, "buried for four seconds")
	eq(clear.buried, 0.0, "the one down the street is not")
	check(not get_tree().get_nodes_in_group(&"cloth").has(sheet), "no longer cloth")
	check(not get_tree().get_nodes_in_group(&"swing_line").has(l), "no longer a line")
	eq(p.interact_target().kind, "", "nothing left to cut")
	await b.ticks(400)
	check(not is_instance_valid(sheet), "gone")


func test_the_job_comes_before_small_talk() -> void:
	var b := _bench()
	b.floor_at()
	var talk := MissionThing.make({"id": "talk", "moment": true})
	var job := MissionThing.make({"id": "job"})
	for order: Array in [[talk, job], [job, talk]]: # both hang on the same person
		for t: MissionThing in order:
			b.add_child(t)
			t.position = Vector3(1, 1, 0)
		var p := b.spawn(Vector3(0, 0.05, 0), Vector3.RIGHT)
		await b.ticks(8)
		eq(p.interact_target().node, job, "the button offers the job")
		job.done = true
		eq(p.interact_target().node, talk, "and then the talk")
		job.done = false
		p.queue_free()
		for t: MissionThing in order:
			b.remove_child(t)
	talk.free()
	job.free()


func test_timing_assist_widens_windows() -> void:
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 0))
	var was: Variant = Settings.get_v("timing_assist")
	Settings.values["timing_assist"] = 0
	var plain := p.assist()
	Settings.values["timing_assist"] = 2
	check(p.assist() > plain * 1.8, "assist doubles the windows")
	Settings.values["timing_assist"] = was
