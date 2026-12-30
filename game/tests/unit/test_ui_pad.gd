extends TestCase
## Menus driven by a controller alone, with the events a real one sends.

const A := JOY_BUTTON_A
const B := JOY_BUTTON_B
const MENU := JOY_BUTTON_START
const DOWN := JOY_BUTTON_DPAD_DOWN
const RIGHT := JOY_BUTTON_DPAD_RIGHT

var _keep: Dictionary
var _dir: String
var _path: String
var _heard: Array[StringName] = []


func _enter_tree() -> void:
	_keep = Save.data
	_dir = Save.dir
	_path = Settings.path
	Settings.path = "user://test_pad_settings.cfg"
	Save.dir = "user://test_pad/"
	DirAccess.make_dir_recursive_absolute(Save.dir)
	Save.data = Save.FRESH.duplicate(true)
	Save.data.unlocked = 10
	Save.data.heard = ["welcome"]
	Game.job_id = JobBook.all()[0].id
	Game.day_index = 0
	Game.mode = Game.Mode.STORY


func _exit_tree() -> void:
	for x: int in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_Y]:
		_axis(x, 0.0)
	Input.flush_buffered_events()
	for s in Save.SLOTS:
		Save.erase_slot(s)
	Save.dir = _dir
	Save.data = _keep
	Settings.set_v("text_scale", 1.0)
	Settings.set_v("bindings", {})
	Settings.path = _path
	Settings._set_device(0)
	get_tree().paused = false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _button(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b as JoyButton
	e.pressed = down
	Input.parse_input_event(e)


func _axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a as JoyAxis
	e.axis_value = v
	Input.parse_input_event(e)


func _press(b: int) -> void:
	for down: bool in [true, false]:
		_button(b, down)
		await _frames(3)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _text() -> String:
	var f := _focus()
	return "" if f == null else str(f.get("text") if f is Button else f.get("title"))


func _open(s: UiScreen) -> UiScreen:
	add_child(s)
	await _frames(4)
	return s


## Walk down until the wanted thing is selected.
func _seek(words: String, by := DOWN) -> void:
	for i in 40:
		if _text().begins_with(words):
			return
		await _press(by)
	check(false, "never reached '%s', stopped at '%s'" % [words, _text()])


func _count_focus(s: UiScreen) -> Array:
	var n := [0]
	for c: Control in s.find_children("*", "Control", true, false):
		if c.focus_mode == Control.FOCUS_ALL:
			c.focus_entered.connect(func() -> void: n[0] += 1)
	return n


func test_stick_steps_once_then_repeats() -> void:
	var s: UiScreen = await _open(SettingsScreen.new())
	var n := _count_focus(s)
	for v: float in [0.3, 0.62, 0.8, 0.95, 1.0]: # one push arrives as many events
		_axis(JOY_AXIS_LEFT_Y, v)
	await _frames(4)
	eq(n[0], 1, "one push, one step")
	for i in 8: # a thumb is never quite still
		_axis(JOY_AXIS_LEFT_Y, 0.9 + 0.01 * (i % 3))
		await _frames(1)
	eq(n[0], 1, "still one while it settles")
	await _frames(50)
	check(n[0] >= 4 and n[0] <= 10, "held stick repeats at a readable pace, %d steps" % n[0])
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _frames(2)
	var was: int = n[0]
	await _frames(40)
	eq(n[0], was, "stops when let go")
	s.queue_free()


func test_stick_wobble_and_diagonals() -> void:
	var s: UiScreen = await _open(SettingsScreen.new())
	var row: OptionRow = _focus()
	var before: Variant = row.value
	var n := _count_focus(s)
	for v: float in [0.3, 0.45, 0.5, 0.45, 0.3]:
		_axis(JOY_AXIS_LEFT_Y, v)
		await _frames(1)
	eq(n[0], 0, "a leaning stick does nothing")
	for v: float in [0.7, 0.48, 0.55, 0.47, 0.56]:
		_axis(JOY_AXIS_LEFT_Y, v)
		await _frames(1)
	eq(n[0], 1, "wobbling round the threshold is one push")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _frames(2)
	row.grab_focus()
	n[0] = 0
	_axis(JOY_AXIS_LEFT_X, 0.55)
	_axis(JOY_AXIS_LEFT_Y, 0.85)
	await _frames(3)
	eq(n[0], 1, "down and a bit right is down")
	eq(row.value, before, "and changes no value")
	s.queue_free()


func test_holding_changes_a_slider_but_not_a_choice() -> void:
	var s: SettingsScreen = await _open(SettingsScreen.new())
	s.show_tab(2)
	await _frames(3)
	var was: float = Settings.get_v("vol_master")
	Settings.set_v("vol_master", 0.0)
	s.show_tab(2)
	await _frames(3)
	var bar: OptionRow = s.first()
	for by: String in ["d-pad", "stick"]:
		bar.value = 0.0
		bar.grab_focus()
		if by == "stick":
			for v: float in [0.7, 0.9, 1.0]:
				_axis(JOY_AXIS_LEFT_X, v)
		else:
			_button(RIGHT, true)
		await _frames(3)
		near(bar.value, 0.05, 0.001, by + ": one step")
		await _frames(60)
		check(bar.value > 0.2 and bar.value < 0.7, "%s: held, it runs on: %s" % [by, bar.value])
		_button(RIGHT, false)
		_axis(JOY_AXIS_LEFT_X, 0.0)
		await _frames(2)
	Settings.set_v("vol_master", was)
	s.show_tab(0)
	await _frames(3)
	var row: OptionRow = s.first()
	var hits := [0]
	row.value_changed.connect(func(_v: Variant) -> void: hits[0] += 1)
	row.grab_focus()
	_button(RIGHT, true)
	await _frames(60)
	_button(RIGHT, false)
	eq(hits[0], 1, "a choice does not spin")
	Settings.reset_all(["difficulty"])
	s.queue_free()


## The timer of a held direction is shared, so it must count once a frame.
func test_two_screens_at_once_do_not_double_the_pace() -> void:
	var under: UiScreen = await _open(InfoList.make("Under", []))
	var s: SettingsScreen = await _open(SettingsScreen.new())
	check(under.awake() and s.awake(), "both are awake")
	var bar := OptionRow.slider("a", "", 0.0, 10.0, 0.05, "%", 0.0)
	s._list.add_child(bar)
	bar.grab_focus()
	_button(RIGHT, true)
	await _frames(63)
	_button(RIGHT, false)
	check(bar.value > 0.2 and bar.value < 0.5, "one pace: %s" % bar.value)
	under.queue_free()
	s.queue_free()


func test_right_stick_reads_a_long_page() -> void:
	Settings.set_v("text_scale", 1.6)
	var long := "A rather long line about something that somebody left on the shelf for you. ".repeat(4)
	var rows: Array = []
	for i in 6:
		rows.append([[], "Heading", long])
	var s: UiScreen = await _open(InfoList.make("List", rows))
	var sc: UiScroll = s.find_children("*", "UiScroll", true, false)[0]
	check(sc.overflows(), "long enough")
	await _press(DOWN)
	sc.scroll_vertical = 0
	_axis(JOY_AXIS_RIGHT_Y, 1.0)
	await _frames(30)
	_axis(JOY_AXIS_RIGHT_Y, 0.0)
	check(sc.scroll_vertical > 150, "right stick scrolls, %d" % sc.scroll_vertical)
	sc.scroll_vertical = 300
	await _press(JOY_BUTTON_DPAD_UP)
	check(sc.scroll_vertical < 300, "with nothing above to select, up scrolls")
	s.queue_free()


func test_shoulders_change_tabs_and_b_closes_one_screen() -> void:
	var p: UiScreen = await _open(PauseMenu.Page.new())
	var shut := [0]
	p.closed.connect(func() -> void: shut[0] += 1)
	await _seek("Settings")
	await _press(A)
	var s := p.child as SettingsScreen
	check(s != null, "settings opened")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	eq(s.tab, 1, "RB")
	check(s.is_ancestor_of(_focus()), "something selected")
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	eq(s.tab, 4, "LB wraps")
	await _press(B)
	check(p.child == null, "settings closed")
	eq(shut[0], 0, "the page behind stays")
	eq(_text(), "Settings", "selection came back")
	p.queue_free()


class Watch extends Node:
	var seen: Array[String] = []
	func _physics_process(_dt: float) -> void:
		for a: String in ["jump", "let_go", "interact"]:
			if Input.is_action_just_pressed(a):
				seen.append(a)


func test_leaving_pause_does_not_move_the_player() -> void:
	var hud: Hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	for how: int in [B, A, MENU]:
		await _press(MENU)
		check(get_tree().paused, "Menu pauses")
		var w := Watch.new()
		add_child(w)
		await _press(how)
		await _frames(4)
		check(not get_tree().paused and not is_instance_valid(PauseMenu.instance), "%d carries on and stays closed" % how)
		eq(w.seen, [] as Array[String], "button %d leaked into play" % how)
		w.free()


func test_erasing_a_slot_keeps_a_selection() -> void:
	Save.data.jobs = {}
	Save.save_game()
	var s: Slots = await _open(Slots.new())
	await _seek("1.")
	await _press(RIGHT)
	eq(_text(), "Erase", "beside the slot")
	await _press(A)
	check(s.child != null, "asks first")
	await _press(A)
	check(s.child == null, "done")
	check(not Save.slot_info(0).used, "erased")
	check(_focus() != null and s.is_ancestor_of(_focus()), "something is still selected")
	var shut := [0]
	s.closed.connect(func() -> void: shut[0] += 1)
	await _press(B)
	eq(shut[0], 1, "B goes back")
	s.queue_free()


func test_rebinding_with_the_pad() -> void:
	var s: SettingsScreen = await _open(SettingsScreen.new())
	s.show_tab(3)
	await _frames(3)
	var b: BindButton
	for x: BindButton in s.find_children("*", "BindButton", true, false):
		if x.action == "mark" and x.dev == Bindings.PAD:
			b = x
	b.grab_focus()
	await _press(A)
	check(s.child is BindDialog, "waits for a button")
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	await _frames(1)
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	await _frames(3)
	check(s.child is BindDialog, "clash is asked about")
	await _seek("Keep")
	await _press(A)
	check(s.child == null, "kept")
	await _press(A)
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _frames(3)
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	eq(Settings.token("mark", 1), "joy:10", "taken")
	eq(s.tab, 3, "and did not turn the page")
	eq(_focus(), b, "selection came back")
	Settings.bind("jump", 1, "joy:1")
	Settings.bind("let_go", 1, "joy:0")
	for dev: int in [Settings.Device.XBOX, Settings.Device.PLAYSTATION]:
		var ps := dev == Settings.Device.PLAYSTATION
		eq(KeyCap.pieces("ui_accept", dev, Settings.get_v("bindings")), [&"cross" if ps else "A"], "menus keep their own yes")
		eq(KeyCap.pieces("ui_cancel", dev, Settings.get_v("bindings")), [&"circle" if ps else "B"], "and no")
		eq(KeyCap.pieces("jump", dev, Settings.get_v("bindings")), [&"circle" if ps else "B"], "play follows the binding")
	s.queue_free()


func test_stick_that_binds_does_not_also_steer() -> void:
	var s: SettingsScreen = await _open(SettingsScreen.new())
	s.show_tab(3)
	await _frames(3)
	var b: BindButton = s.find_children("*", "BindButton", true, false)[1]
	b.grab_focus()
	await _press(A)
	for v: float in [0.5, 0.7, 0.9, 1.0]:
		_axis(JOY_AXIS_LEFT_Y, -v)
		await _frames(1)
	await _frames(20)
	check(s.child == null, "same stick taken")
	eq(_focus(), b, "selection has not run off")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _frames(1)
	s.queue_free()


func test_opening_a_menu_with_the_stick_pushed() -> void:
	Settings._set_device(Settings.Device.XBOX)
	Settings.pad_id = 0
	_axis(JOY_AXIS_LEFT_Y, 0.9)
	await _frames(2)
	var s: UiScreen = await _open(PauseMenu.Page.new())
	var f := _focus()
	for v: float in [0.92, 0.97, 0.95]:
		_axis(JOY_AXIS_LEFT_Y, v)
		await _frames(15)
	eq(_focus(), f, "running on does not move the selection")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_axis(JOY_AXIS_LEFT_Y, 0.9)
	await _frames(2)
	check(_focus() != f, "a fresh push does")
	s.queue_free()


func test_controller_lost_over_the_pause_menu() -> void:
	var hud: Hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	await _press(MENU)
	var o := UiOverlays.new()
	add_child(o)
	move_child(o, 0) ## as in the game: the overlays are older than any menu
	Settings.pad_id = 0
	o._joy(0, false)
	await _frames(4)
	var lost := o._lost
	check(lost != null and lost.is_ancestor_of(_focus()), "selected on the notice")
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		var n := _focus().find_valid_focus_neighbor(side)
		check(n == null or lost.is_ancestor_of(n), "arrows stay on the notice")
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(5)
	check(o._lost == null, "back closes the notice")
	check(is_instance_valid(PauseMenu.instance) and get_tree().paused, "not the menu under it")
	check(_focus() != null and PauseMenu.instance.is_ancestor_of(_focus()), "menu has its selection again")
	await _press(B)
	await _frames(4)
	check(not get_tree().paused, "and still works")


## Nothing but A, from the first morning at home to the first job.
func test_a_newcomer_only_needs_one_button() -> void:
	Save.data.heard = []
	var hub: Laundry = load("res://hub/laundry.tscn").instantiate()
	add_child(hub)
	await _frames(6)
	eq(_focus(), hub.ui.button("oda"), "Oda first")
	for id: String in ["days", "vats", "mixes", "tools"]:
		check(hub.ui.button(id) == null, "no sign yet for " + id)
	await _press(A)
	for i in 8:
		if hub.ui.child == null:
			break
		await _press(A)
	eq(_focus(), hub.ui.button("go"), "then the door")
	await _press(JOY_BUTTON_X)
	check(hub.ui.child == null, "no vats yet")
	hub.queue_free()


func test_hub_start_to_finish() -> void:
	Save.data.jobs["first_wash"] = {"best": {}, "unseen": false, "routes": [], "done": true}
	Game.job_id = "before_noon"
	var hub: Laundry = load("res://hub/laundry.tscn").instantiate()
	add_child(hub)
	await _frames(6)
	eq(_focus(), hub.ui.button("map"), "starts at the map")
	await _press(JOY_BUTTON_X)
	check(hub.ui.child is VatPick, "X dyes the coat")
	await _seek("Blue")
	await _press(A)
	eq(Game.start_dye, Dye.BLUE, "blue")
	check(hub.ui.child == null, "vats closed")
	await _press(A)
	check(hub.ui.child is JobMap, "map open")
	await _press(A)
	check(hub.ui.child is Timetable, "on to the days")
	await _press(RIGHT)
	await _press(A)
	eq(Game.day_index, 1, "second day")
	eq(_text(), "Set out", "ready to go")
	await _press(B)
	check(hub.ui.child == null, "back in the room")
	await _press(MENU)
	check(hub.ui.child is UiDialog, "Menu")
	await _press(B)
	check(hub.ui.child == null, "one B, one step")
	hub.queue_free()
