extends TestCase
## Camera rig, the human driver, carrying, crowds and pose_info.

const F := Vector3.FORWARD


func _bench() -> MoveBench:
	var b := MoveBench.new()
	b.visuals = false
	add_child(b)
	return b


func _release() -> void:
	for a: String in ["move_forward", "move_right", "run", "jump", "slide", "let_go", "walk", "interact", "look_closer", "look_back"]:
		Input.action_release(a)


func test_human_driver_reads_the_actions() -> void:
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 0))
	var rig := CameraRig.new()
	b.add_child(rig)
	rig.follow(p)
	rig.assist = false
	var h := HumanDriver.new(rig)
	b.add_child(h)
	p.driver = h
	await b.ticks(10)
	Input.action_press(&"move_forward")
	await b.ticks(30)
	near(p.speed(), 4.6, 0.1, "full stick jogs")
	check(p.velocity.z < -4.0, "away from the camera")
	Input.action_press(&"walk")
	await b.ticks(40)
	near(p.speed(), 1.6, 0.1, "walk held")
	Input.action_release(&"walk")
	Input.action_press(&"run")
	await b.ticks(40)
	near(p.speed(), 7.4, 0.1, "run held")
	rig.yaw = PI * 0.5
	await b.ticks(40)
	check(p.velocity.x < -7.0, "forward follows the camera: %s" % p.velocity)
	Input.action_press(&"jump")
	await b.ticks(3)
	eq(p.state, &"air", "jump")
	_release()
	await b.ticks(80)
	Input.action_press(&"look_closer")
	await b.ticks(30)
	check(p.looking_closer, "looks closer when still")
	check(rig.camera.fov < 30.0, "the lens narrows: %.0f" % rig.camera.fov)
	_release()
	await b.ticks(30)
	check(rig.camera.fov > 60.0, "and opens again")


func test_run_as_a_toggle() -> void:
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 0))
	var h := HumanDriver.new()
	b.add_child(h)
	p.driver = h
	var was: Variant = Settings.get_v("hold_run")
	Settings.values["hold_run"] = false
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await b.ticks(3)
	Input.action_release(&"run")
	await b.ticks(50)
	near(p.speed(), 7.4, 0.1, "one press keeps running")
	Input.action_release(&"move_forward")
	await b.ticks(20)
	Input.action_press(&"move_forward")
	await b.ticks(30)
	near(p.speed(), 4.6, 0.1, "standing still ends it")
	Settings.values["hold_run"] = was
	_release()


func test_losing_the_controller_asks_for_a_pause() -> void:
	var h := HumanDriver.new()
	add_child(h)
	var got := []
	var f := func(id: StringName, _d: Dictionary) -> void: got.append(id)
	Events.mission_event.connect(f)
	var was: int = Settings.device
	Settings.device = Settings.Device.XBOX
	Input.joy_connection_changed.emit(0, false)
	Settings.device = Settings.Device.KEYBOARD
	Input.joy_connection_changed.emit(0, false)
	Settings.device = was
	Events.mission_event.disconnect(f)
	await get_tree().process_frame
	UiOverlays.instance._resume() # the notice and the pause have done their job
	eq(got, [&"controller_lost"], "only when the pad was in use")


func test_camera_is_steady_and_stays_out_of_walls() -> void:
	var c := MoveCourse.build()
	add_child(c)
	var p := c.spawn(MoveCourse.START)
	var rig := CameraRig.new()
	c.add_child(rig)
	rig.follow(p)
	var bot := BotDriver.along(MoveCourse.steps())
	p.driver = bot
	var last := rig.camera.global_position
	var worst := 0.0
	var where := ""
	var inside := 0
	var far_swing := 0.0
	var widest := 0.0
	var n := 0
	while not bot.done and n < 60 * 100:
		n += 1
		await get_tree().process_frame
		if n < 20:
			last = rig.camera.global_position
			continue
		var at := rig.camera.global_position
		var step := at.distance_to(last) * 60.0
		if step > worst:
			worst = step
			where = "%s at %s" % [p.state, p.global_position]
		last = at
		var q := PhysicsPointQueryParameters3D.new()
		q.position = at
		q.collision_mask = 1
		if not c.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty():
			inside += 1
		if p.state == &"swing":
			far_swing = maxf(far_swing, at.distance_to(p.global_position))
		widest = maxf(widest, rig.camera.fov)
		check(at.is_finite(), "finite") if not at.is_finite() else null
	check(bot.is_ok(), bot.report())
	check(inside <= 16, "%d frames passing through something" % inside)
	check(worst < 42.0, "fastest the camera moves is %.0f m/s, %s" % [worst, where])
	check(far_swing > 4.4, "pulls back in a swing: %.1f" % far_swing)
	check(widest > float(Settings.get_v("fov")) + 6.0, "widens with speed: %.0f" % widest)


func test_camera_looks_down_before_a_drop() -> void:
	var b := _bench()
	b.floor_at(-9.0)
	b.box(Vector3(-5, -9, 0), Vector3(10, 9, 30))
	var p := b.spawn(Vector3(0, 0.05, 26))
	var rig := CameraRig.new()
	b.add_child(rig)
	rig.follow(p)
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = F
		i.run = true)
	await b.until(func() -> bool: return p.global_position.z < 8.0)
	var level := rig.camera.global_basis.z.y
	await b.until(func() -> bool: return p.global_position.z < 0.1)
	check(rig.camera.global_basis.z.y > level + 0.03, "tips down %.2f -> %.2f" % [level, rig.camera.global_basis.z.y])


func test_turning_a_corner_keeps_the_runner_in_view() -> void:
	var b := _bench()
	b.floor_at()
	b.box(Vector3(-20, 0, 0.8), Vector3(40, 8, 4)) # a wall behind, and a lane along it
	b.box(Vector3(-20, 0, -9), Vector3(40, 8, 4))
	var p := b.spawn(Vector3(0, 0.05, -4), Vector3.BACK)
	var rig := CameraRig.new()
	b.add_child(rig)
	rig.follow(p)
	rig.yaw = 0.0
	b.drive(func(i: PlayerIntent, q: Player, _dt: float) -> void:
		i.dir = Vector3.BACK if q.global_position.z < -0.6 else Vector3.RIGHT)
	var worst := 0
	for k in 240:
		await get_tree().process_frame
		if k > 60:
			worst += int(rig.camera.global_position.distance_to(p.global_position + Vector3.UP * 1.5) < 1.2)
	check(worst < 25, "%d frames pressed against the head" % worst)


func test_view_never_jerks_round_at_a_wall() -> void:
	var b := _bench()
	b.floor_at()
	b.add_child(ClimbSurface.make("trellis", Vector2(2, 7), Vector3(0, 0, -6), Vector3.BACK))
	b.box(Vector3(-5, 0, -10.05), Vector3(10, 7, 4))
	var p := b.spawn(Vector3(0, 0.05, 0))
	var rig := CameraRig.new()
	b.add_child(rig)
	rig.follow(p)
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = F)
	await b.until(func() -> bool: return p.state == &"climb", 200)
	rig.yaw = 1.8
	var last := rig.yaw
	var speed := 0.0
	var jerk := 0.0
	for k in 100:
		await get_tree().process_frame
		var now := angle_difference(last, rig.yaw) * 60.0
		last = rig.yaw
		if k > 0:
			jerk = maxf(jerk, absf(now - speed))
		speed = now
	eq(p.state, &"climb")
	check(absf(angle_difference(rig.yaw, 0.0)) < 0.5, "it does come round")
	check(jerk < 1.6, "turning speed changes by %.1f rad/s in a frame" % jerk)


func test_cloth_in_the_way_turns_sheer() -> void:
	var b := _bench()
	b.floor_at()
	var c := Cloth.make(Dye.RED, true, Vector2(4, 3))
	c.position = Vector3(0, 3, 2)
	b.add_child(c)
	var p := b.spawn(Vector3(0, 0.05, 0))
	var rig := CameraRig.new()
	b.add_child(rig)
	rig.follow(p)
	await b.ticks(30)
	var sheer := func() -> float: return (c.find_children("*", "GeometryInstance3D", true, false)[0] as GeometryInstance3D).transparency
	check(sheer.call() > 0.6, "between view and runner: %.2f" % sheer.call())
	p.warp(Transform3D(Basis(), Vector3(0, 0.05, -12)))
	await b.ticks(40)
	near(sheer.call(), 0.0, 0.01, "solid again")


class Walker extends CharacterBody3D:
	var shoved := 0
	func _init() -> void:
		collision_layer = 1 << 2
		collision_mask = 0
		var c := CollisionShape3D.new()
		c.shape = CapsuleShape3D.new()
		c.position.y = 1.0
		add_child(c)
	func shove(_v: Vector3) -> void:
		shoved += 1


func test_running_through_people_slows_but_never_stops() -> void:
	var b := _bench()
	b.floor_at()
	var folk: Array[Walker] = []
	for k in 6:
		var w := Walker.new()
		w.position = Vector3(0.15 * (k % 3 - 1), 0, -4.0 - k * 1.2)
		b.add_child(w)
		folk.append(w)
	var p := b.spawn(Vector3(0, 0.05, 2))
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = F
		i.run = true)
	var t := await b.until(func() -> bool: return p.global_position.z < -13.0, 300)
	check(t > 0 and t < 240, "through in %d ticks" % t)
	check(folk.any(func(w: Walker) -> bool: return w.shoved > 0), "and people feel it")


func test_carrying() -> void:
	var b := _bench()
	b.floor_at()
	var p := b.spawn(Vector3(0, 0.05, 0))
	var got := []
	p.item_dropped.connect(func(i: StringName) -> void: got.append(i))
	p.carrying = &"basket"
	var c := {"n": 0, "go": false}
	b.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		c.n += 1
		i.dir = F
		i.run = true
		i.let_go = c.go
		c.go = false)
	await b.ticks(40)
	check(p.speed() <= 3.05, "no sprinting with a basket: %.1f" % p.speed())
	eq(p.pose_info.anim, &"carry_walk")
	c.go = true
	await b.ticks(40)
	eq(got, [&"basket"], "let go puts it down")
	near(p.speed(), 7.4, 0.1, "and off again")


func test_pose_info_is_complete() -> void:
	var c := MoveCourse.build()
	add_child(c)
	var p := c.spawn(MoveCourse.START)
	var bot := BotDriver.along(MoveCourse.steps())
	p.driver = bot
	var known: Array = ("idle walk jog sprint turn_180 jump_start fall land land_hard roll vault step_up wallrun_up hang shimmy_l shimmy_r "
		+ "mantle climb_up climb_down slide banner_slide swing balance_walk balance_idle awning_bounce bow carry_walk carry_idle cut interact crouch_perch caught").split(" ")
	var hands := {}
	var anims := {}
	while not bot.done:
		await c.ticks(1)
		var i := p.pose_info
		anims[i.anim] = true
		if not known.has(String(i.anim)):
			failures.append("unknown animation %s" % i.anim)
			break
		if i.hand_l != null and p.move_name() != &"path":
			hands[p.state] = maxf(hands.get(p.state, 0.0), (i.hand_l as Vector3).distance_to(p.global_position + Vector3.UP * 1.4))
	check(anims.size() >= 14, "%d animations used" % anims.size())
	for s: StringName in [&"swing", &"hang", &"climb", &"banner"]:
		check(hands.has(s), "%s gives hand targets" % s)
		check(float(hands.get(s, 9.0)) < 1.25, "%s hands within reach: %.2f" % [s, hands.get(s, 9.0)])
