extends TestCase
## Overlays and menus as they are really opened: pausing, coming back, notices.


func _exit_tree() -> void:
	get_tree().paused = false
	Settings._set_device(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _action(a: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func test_pause_opens_on_the_button_and_closes_again() -> void:
	var hud: Hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	await _action("pause")
	check(get_tree().paused, "paused")
	check(is_instance_valid(PauseMenu.instance), "menu is up")
	await _frames(1)
	check(not hud.root.visible, "HUD out of the way")
	await _action("pause")
	check(not get_tree().paused, "pause again carries on")
	await _frames(2)
	check(hud.root.visible, "HUD back")
	PauseMenu.open(self)
	await _frames(3)
	await _action("ui_cancel")
	check(not get_tree().paused, "so does back")


func test_another_window_in_front_pauses() -> void:
	var hud: Hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	var p := Player.new()
	add_child(p)
	p.set_physics_process(false)
	Game.player = p
	p.driver = BotDriver.along([])
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(1)
	check(not get_tree().paused, "a bot plays on")
	var h := HumanDriver.new()
	add_child(h)
	p.driver = h
	Loading.begin("Somewhere")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(1)
	check(not get_tree().paused, "not while loading")
	Loading.instance.free()
	Loading.instance = null
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(1)
	check(get_tree().paused and is_instance_valid(PauseMenu.instance), "somebody at the controls: the job waits")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(1)
	await _frames(3)
	await _action("pause")
	check(not get_tree().paused, "and goes on")
	Game.player = null


func test_restart_and_give_up_are_announced() -> void:
	var heard: Array = []
	var ear := func(id: StringName, _d: Dictionary) -> void:
		if id != &"ui":
			heard.append(id)
	Events.mission_event.connect(ear)
	var runner := Node.new()
	add_child(runner)
	Game.mission = runner
	for id: StringName in [&"restart_checkpoint", &"give_up"]:
		var p := PauseMenu.open(self)
		await _frames(3)
		p.page._leave(id)
		check(not get_tree().paused, "unpaused first")
		await _frames(2)
	eq(heard, [&"restart_checkpoint", &"give_up"], "events")
	Game.mission = null
	Events.mission_event.disconnect(ear)


func test_controller_lost_and_found() -> void:
	var o := UiOverlays.new()
	add_child(o)
	await _frames(2)
	o._joy(0, false)
	check(not get_tree().paused, "ignored while the keyboard is in use")
	Settings._set_device(Settings.Device.XBOX)
	Settings.pad_id = 0
	o._joy(1, false)
	check(not get_tree().paused, "another pad does not matter")
	o._joy(0, false)
	check(get_tree().paused, "waits")
	await _frames(3)
	o._joy(3, true)
	check(not get_tree().paused, "carries on")
	eq(Settings.pad_id, 3, "with the new pad")
	get_tree().paused = true
	o._joy(3, false)
	o._joy(3, true)
	check(get_tree().paused, "a paused game stays paused")
	get_tree().paused = false
	await _frames(2)


func test_controller_lost_can_be_dismissed() -> void:
	var o := UiOverlays.new()
	add_child(o)
	await _frames(2)
	o.controller_lost()
	await _frames(3)
	await _action("ui_accept")
	check(not get_tree().paused, "keyboard takes over")


func test_pause_button_answers_the_controller_notice() -> void:
	var hud: Hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	var o := UiOverlays.new()
	add_child(o)
	await _frames(2)
	o.controller_lost()
	await _frames(3)
	await _action("pause")
	check(o._lost == null and not get_tree().paused, "over play: carries on")
	check(not is_instance_valid(PauseMenu.instance), "without opening the pause menu")
	await _action("pause")
	check(get_tree().paused, "and pausing works again")
	o.controller_lost()
	await _frames(3)
	await _action("pause")
	check(o._lost == null and get_tree().paused, "over the pause menu: only the notice goes")
	await _action("pause")
	check(not get_tree().paused, "then the menu")


func test_save_notices() -> void:
	var was := [Save.recovered_from_backup, Save.lost, Save.from_newer]
	SaveNotice.reset()
	Save.recovered_from_backup = false
	Save.lost = false
	Save.from_newer = false
	eq(SaveNotice.dialog(), null, "nothing to say")
	Save.recovered_from_backup = true
	var d := SaveNotice.dialog()
	check(d != null and d.title.contains("repaired"), "says it was repaired")
	d.free()
	eq(SaveNotice.dialog(), null, "only once")
	SaveNotice.reset()
	Save.recovered_from_backup = was[0]
	Save.lost = was[1]
	Save.from_newer = was[2]


func test_results_pause_and_loading_ends() -> void:
	Loading.begin("Somewhere")
	Loading.progress(0.4)
	await _frames(3)
	check(is_instance_valid(Loading.instance), "up")
	Loading.done()
	for i in 600:
		if not is_instance_valid(Loading.instance):
			break
		Loading.instance._process(0.05)
	check(not is_instance_valid(Loading.instance), "gone once done")


func test_notices_do_not_pile_up() -> void:
	var o := UiOverlays.new()
	add_child(o)
	await _frames(1)
	for i in 6:
		o.notice("Message %d" % i, ["info", "gold", "danger"][i % 3], 0.1)
	eq(o._notices.get_child_count(), 3, "three at most")


func test_filter_follows_settings() -> void:
	var o := UiOverlays.new()
	add_child(o)
	check(not o._filter_layer.visible, "off costs nothing")
	Settings.set_v("colour_filter", 5)
	check(o._filter_layer.visible, "on")
	Settings.set_v("colour_filter", 0)
	check(not o._filter_layer.visible, "off again")


func test_an_old_driver_is_told_once() -> void:
	CardNotice.reset()
	eq(CardNotice.dialog("forward_plus"), null, "nothing to say")
	var d := CardNotice.dialog("gl_compatibility")
	check(d != null and d.message.contains("driver"), "says what to do")
	d.free()
	eq(CardNotice.dialog("gl_compatibility"), null, "only once")
	CardNotice.reset()
