extends TestCase
## The runner on a real pad: every test sends the pad's own events, through the
## bindings, so triggers, dead zones and shared buttons count.

const AXES := {"move_x": JOY_AXIS_LEFT_X, "move_y": JOY_AXIS_LEFT_Y, "look_x": JOY_AXIS_RIGHT_X, "look_y": JOY_AXIS_RIGHT_Y,
	"lt": JOY_AXIS_TRIGGER_LEFT, "rt": JOY_AXIS_TRIGGER_RIGHT}

var b: MoveBench
var p: Player
var rig: CameraRig
var h: HumanDriver


func _exit_tree() -> void:
	for a: String in AXES:
		_axis(a, 0.0)
	for k: int in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER]:
		_button(k, false)
	Input.flush_buffered_events()
	# the next test starts as if no pad had been touched
	Settings._set_device(Settings.Device.KEYBOARD)
	Settings.pad_id = 0
	Settings.values["hold_run"] = true
	Settings.values["vibration"] = true


func _stage(at := Vector3(0, 0.05, 0)) -> void:
	b = MoveBench.new()
	b.visuals = false
	add_child(b)
	b.floor_at()
	p = b.spawn(at)
	rig = CameraRig.new()
	b.add_child(rig)
	rig.follow(p)
	h = HumanDriver.new(rig)
	b.add_child(h)
	p.driver = h
	await b.ticks(12)


func _axis(a: String, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = AXES[a]
	e.axis_value = v
	Input.parse_input_event(e)


func _button(k: int, on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = k as JoyButton
	e.pressed = on
	e.pressure = 1.0 if on else 0.0
	Input.parse_input_event(e)


func _tap(k: int) -> void:
	_button(k, true)
	await b.ticks(3)
	_button(k, false)
	await b.ticks(1)


func _stick(x: float, y: float) -> void:
	_axis("move_x", x)
	_axis("move_y", y)


func test_stick_walks_jogs_and_rests() -> void:
	await _stage()
	_stick(0.12, -0.1)
	await b.ticks(30)
	near(p.speed(), 0.0, 0.01, "a worn stick at rest stands still")
	_stick(0, -0.5)
	await b.ticks(30)
	near(p.speed(), 1.6, 0.25, "half way walks")
	_stick(0, -1.0)
	await b.ticks(30)
	near(p.speed(), 4.6, 0.1, "all the way jogs")
	_stick(0.68, -0.68)
	await b.ticks(40)
	near(p.speed(), 4.6, 0.1, "corners are no slower")
	_axis("rt", 0.5)
	await b.ticks(40)
	near(p.speed(), 7.4, 0.1, "half a trigger runs")
	_axis("rt", 0.0)
	await b.ticks(40)
	near(p.speed(), 4.6, 0.1, "and letting go jogs")


## A thumb is never quite still: the gait must not flicker between two speeds.
func test_gait_does_not_flicker() -> void:
	await _stage()
	rig.assist = false
	var flips := 0
	var fast := false
	for k in 240:
		_stick(0, -(0.63 + 0.025 * sin(k * 0.9)))
		await b.ticks(1)
		if k > 40 and (p.speed() > 2.3) != fast:
			flips += 1
		fast = p.speed() > 2.3
	check(flips <= 1, "%d changes of gait" % flips)


func test_run_toggle_survives_a_turn() -> void:
	Settings.values["hold_run"] = false
	await _stage()
	rig.assist = false
	_stick(0, -1)
	_axis("rt", 1.0)
	await b.ticks(4)
	_axis("rt", 0.0)
	await b.ticks(40)
	near(p.speed(), 7.4, 0.1, "one pull runs")
	_stick(0, 0)
	await b.ticks(4)
	_stick(1, 0)
	await b.ticks(50)
	near(p.speed(), 7.4, 0.1, "through the middle of the stick and on")
	_stick(0, 0)
	await b.ticks(40)
	_stick(1, 0)
	await b.ticks(30)
	near(p.speed(), 4.6, 0.1, "a real stop ends it")
	Settings.values["hold_run"] = true


## LT looks closer when still and slides when running. Setting off with it
## still held from looking must not throw Ilo to the ground.
func test_trigger_from_looking_does_not_slide() -> void:
	await _stage()
	_axis("lt", 1.0)
	await b.ticks(20)
	check(p.looking_closer, "looks closer")
	_stick(0, -1)
	_axis("rt", 1.0)
	var slid := {"n": 0}
	for k in 50:
		await b.ticks(1)
		slid.n += int(p.state == &"slide")
	eq(slid.n, 0, "no slide")
	_axis("lt", 0.0)
	await b.ticks(5)
	_axis("lt", 1.0)
	await b.ticks(5)
	eq(p.state, &"slide", "a fresh pull slides")


## The button that closes a menu is not also a move.
func test_button_that_closes_a_menu_does_nothing_else() -> void:
	await _stage()
	b.process_mode = Node.PROCESS_MODE_PAUSABLE
	for k: int in [JOY_BUTTON_A, JOY_BUTTON_B]:
		get_tree().paused = true
		await b.ticks(10)
		_button(k, true)
		Input.flush_buffered_events()
		get_tree().paused = false
		var seen := {}
		for i in 12:
			await b.ticks(1)
			seen[p.state] = true
		_button(k, false)
		await b.ticks(70)
		eq(seen.keys(), [&"ground"], "button %d" % k)
	await _tap(JOY_BUTTON_A)
	eq(p.state, &"air", "the next press is a jump")


## Into a wall at a slant: the view comes round, and what the stick means has to
## come round with it once Ilo is over the top.
func test_stick_matches_the_view_after_a_climb() -> void:
	await _stage(Vector3(0, 0.05, 0))
	b.box(Vector3(-30, 0, -30), Vector3(60, 3.0, 26))
	rig.yaw = 0.7
	_stick(0, -1)
	_axis("rt", 1.0)
	check(await b.until(func() -> bool: return p.global_position.y > 2.9 and p.state == &"ground", 200) > 0, "over the top")
	await b.ticks(75)
	var off := rad_to_deg(p.planar().signed_angle_to(rig.forward() * Vector3(1, 0, 1), Vector3.UP))
	check(absf(off) < 8.0, "up on the stick is up the screen: %.0f degrees off" % off)


## Holding away from the wall keeps meaning away while the view swings.
func test_leaping_off_a_wall_goes_where_the_stick_said() -> void:
	await _stage(Vector3(0, 0.05, 0))
	b.box(Vector3(-30, 0, -34), Vector3(60, 6.0, 30))
	rig.yaw = 0.0
	_stick(0, -1)
	_axis("rt", 1.0)
	await b.until(func() -> bool: return p.state == &"wallrun", 120)
	_stick(0, 1)
	await b.ticks(2)
	await _tap(JOY_BUTTON_A)
	check(p.velocity.z > 3.0, "back off the wall: %s" % p.velocity)


func test_face_buttons() -> void:
	await _stage(Vector3(0, 3.05, -4.6))
	b.box(Vector3(-5, 0, -14), Vector3(10, 3.0, 10))
	p.warp(Transform3D(Basis(), Vector3(0, 3.02, -4.6)))
	await b.ticks(20)
	_stick(0, 0)
	p.facing = Vector3.BACK
	await _tap(JOY_BUTTON_B)
	check(await b.until(func() -> bool: return p.state == &"hang", 60) > 0, "B lowers by the hands")
	await b.ticks(30)
	await _tap(JOY_BUTTON_B)
	check(await b.until(func() -> bool: return p.state == &"ground", 90) > 0, "and lets go")
	var line := SwingLine.make(p.global_position + Vector3(-3, 1.9, 0.6), p.global_position + Vector3(3, 1.9, 0.6))
	b.add_child(line)
	await b.ticks(20)
	await _tap(JOY_BUTTON_X)
	await b.ticks(30)
	check(not is_instance_valid(line) or line.is_cut, "X cuts")


func test_look_back_keeps_the_way() -> void:
	await _stage(Vector3(0, 0.05, 30))
	_stick(0, -1)
	_axis("rt", 1.0)
	await b.ticks(40)
	_button(JOY_BUTTON_LEFT_SHOULDER, true)
	await b.ticks(30)
	check(rig.camera.global_basis.z.z < -0.8, "the view is behind")
	check(p.velocity.z < -7.0, "the run goes on")
	_button(JOY_BUTTON_LEFT_SHOULDER, false)
	await b.ticks(30)
	check(rig.camera.global_basis.z.z > 0.8, "and round again")


func test_look_stick_is_fine_near_the_middle_and_fast_at_the_rim() -> void:
	await _stage()
	_axis("look_x", 0.4)
	await b.ticks(5)
	var a := rig.yaw
	await b.ticks(30)
	var slow := absf(wrapf(rig.yaw - a, -PI, PI)) / 0.5
	_axis("look_x", 1.0)
	await b.ticks(30)
	a = rig.yaw
	await b.ticks(30)
	var fast := absf(wrapf(rig.yaw - a, -PI, PI)) / 0.5
	check(slow > 0.12 and slow < 0.7, "a nudge turns %.2f rad/s" % slow)
	check(fast > 2.8, "a full push turns %.2f rad/s" % fast)


func test_the_pad_shakes_only_when_it_may() -> void:
	await _stage()
	var was: int = Settings.device
	Settings.device = Settings.Device.XBOX
	Input.stop_joy_vibration(Settings.pad_id)
	Events.player_landed.emit(3.0, &"stone")
	eq(Input.get_joy_vibration_strength(Settings.pad_id), Vector2.ZERO, "a small step is not felt")
	Events.player_landed.emit(12.0, &"stone")
	check(Input.get_joy_vibration_strength(Settings.pad_id).y > 0.4, "a long drop is")
	Input.stop_joy_vibration(Settings.pad_id)
	Settings.values["vibration"] = false
	Events.player_landed.emit(12.0, &"stone")
	eq(Input.get_joy_vibration_strength(Settings.pad_id), Vector2.ZERO, "switched off")
	Settings.values["vibration"] = true
	Settings.device = Settings.Device.KEYBOARD
	Events.player_landed.emit(12.0, &"stone")
	eq(Input.get_joy_vibration_strength(Settings.pad_id), Vector2.ZERO, "not while on the keyboard")
	Settings.device = was
