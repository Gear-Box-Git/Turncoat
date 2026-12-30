extends TestCase
## The flask and tools, at home and in the HUD, and the first-run page.

const CFG := "user://test_first_run.cfg"
var _keep: Dictionary
var _path: String
var _values: Dictionary


func _enter_tree() -> void:
	_keep = Save.data
	_path = Settings.path
	_values = Settings.values.duplicate(true)
	Settings.path = CFG
	Save.data = Save.FRESH.duplicate(true)
	Save.data.tools = ["flask", "hook"]
	Game.mode = Game.Mode.STORY
	Game.job_id = ""


func _exit_tree() -> void:
	Save.data = _keep
	Settings.path = _path
	for k: String in _values:
		Settings.set_v(k, _values[k])
	for e: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(CFG + e):
			DirAccess.remove_absolute(CFG + e)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _hub() -> Laundry:
	var hub: Laundry = load("res://hub/laundry.tscn").instantiate()
	add_child(hub)
	await _frames(4)
	return hub


func _card(s: UiScreen, title: String) -> ChoiceCard:
	for c: ChoiceCard in s.find_children("*", "ChoiceCard", true, false):
		if c.title == title:
			return c
	check(false, "no card " + title)
	return null


func test_secrets_leave_a_keepsake() -> void:
	var hub: Laundry = await _hub()
	check(hub.room.find_child("found_*", true, false) == null, "nothing before")
	Save.data.heard = ["welcome"]
	check(not Talk.fit({"found": "found_gull_nest"}), "Oda says nothing yet")
	for k: String in LaundryRoom.KEEPSAKES:
		Save.data.heard.append(k)
		hub.room.refresh()
		await _frames(2)
		check(hub.room._live.has_node(k), k + " is on the shelf")
		eq(Talk.next().lines.size() > 0 and Talk.entries().any(func(e: Dictionary) -> bool: return e.when.get("found", "") == k and Save.data.heard.has(e.id)), true, "and Oda notices " + k)
	hub.queue_free()
	await _frames(2)


func test_flask_is_filled_and_remembered() -> void:
	var hub: Laundry = await _hub()
	eq(Game.flask_dye, Dye.YELLOW, "as saved")
	hub.ui.use("tools")
	await _frames(3)
	(hub.ui.child as ToolShelf).fill_wanted.emit()
	await _frames(4)
	var v := hub.ui.child as VatPick
	check(v != null and v.flask, "the flask picker")
	eq(v.find_children("*", "ChoiceCard", true, false).size(), 3, "only what a vat holds")
	_card(v, "Blue").pressed.emit()
	await _frames(3)
	eq([Game.flask_dye, Save.data.flask, Game.start_dye], [Dye.BLUE, Dye.BLUE, Dye.NONE], "flask only")
	check(hub.ui.child == null, "back in the room")
	Game.flask_dye = Dye.YELLOW
	Laundry.recall()
	eq(Game.flask_dye, Dye.BLUE, "remembered")
	hub.queue_free()


func test_both_can_be_changed_beside_the_days() -> void:
	var hub: Laundry = await _hub()
	hub.ui.use("days")
	await _frames(3)
	var t := hub.ui.child as Timetable
	for r: Array in [["flask", "Red"], ["coat", "Undyed"]]:
		t._vats[r[0]].pressed.emit()
		await _frames(3)
		_card(t.child, r[1]).pressed.emit()
		await _frames(4)
		check(t.child == null, "back at the days")
		eq(get_viewport().gui_get_focus_owner(), t._vats[r[0]], "on the same card")
	eq([Game.flask_dye, Game.start_dye, Save.data.coat], [Dye.RED, Dye.NONE, Dye.NONE], "both chosen")
	hub.queue_free()


func test_flask_notes_keep_unlearned_mixes_quiet() -> void:
	check(not VatPick.flask_note(Dye.RED).contains("urple"), "not given away")
	Save.data.mixes = [Dye.PURPLE]
	check(VatPick.flask_note(Dye.RED).contains("Purple on wet blue"), "known: told")
	check(not VatPick.flask_note(Dye.RED).contains("range"), "the other one is still a secret")


func test_home_moves_on_to_the_next_job() -> void:
	Save.data.jobs.first_wash = {"best": {}, "unseen": false, "routes": [], "done": true}
	Save.data.unlocked = 2
	Game.job_id = "first_wash"
	var hub: Laundry = await _hub()
	eq(Game.job_id, "before_noon", "next in the story")
	hub.queue_free()
	Game.mode = Game.Mode.REPLAY
	Game.job_id = "first_wash"
	hub = await _hub()
	eq(Game.job_id, "first_wash", "a replay stays where it was")
	hub.queue_free()


func test_hud_shows_what_is_left() -> void:
	var hud: Hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	await _frames(3)
	var h := hud.status.tools
	check(not h.visible, "nothing without a job")
	var t := MissionTools.new()
	t.flask = Dye.BLUE
	add_child(t)
	await _frames(3)
	eq(Game.tools, t, "registered")
	check(h.visible, "shown")
	eq([h._items.flask.box.visible, h._items.hook.box.visible, h._items.wax.box.visible], [true, true, false], "only what is owned")
	eq(h._items.hook.count.text, "3", "count")
	eq(h._items.flask.icon.dye, Dye.BLUE, "dye in the flask")
	t.left.flask = 0
	await _frames(2)
	eq(h._items.flask.count.text, "0", "used")
	check(not h._items.flask.icon.full, "and drawn empty")
	for scale: float in [1.0, 1.6, 2.0]:
		Settings.set_v("text_scale", scale)
		await _frames(4)
		check(hud.root.get_global_rect().encloses(h.get_global_rect()), "on the page x%.1f" % scale)
	var other := MissionTools.new()
	add_child(other)
	t.queue_free()
	await _frames(3)
	eq(Game.tools, other, "an old one leaving does not clear the new one")
	other.queue_free()
	await _frames(3)
	check(Game.tools == null and not h.visible, "gone again")
	hud.queue_free()


func test_first_run_walks_through_and_is_not_seen_again() -> void:
	Settings.set_v("set_up", false)
	var f := FirstRun.new()
	f.auto = false
	add_child(f)
	await _frames(3)
	eq(get_viewport().gui_get_focus_owner(), f._next, "one press goes on")
	(f._list.get_child(0) as OptionRow).nudge(1)
	near(Settings.get_v("text_scale"), 1.1, 0.001, "applies at once")
	var ended := [false]
	f.closed.connect(func() -> void: ended[0] = true)
	f._next.pressed.emit()
	f._next.pressed.emit()
	eq(f._next.text, "Start", "last page")
	check(not ended[0] and not Settings.get_v("set_up"), "not over yet")
	f._next.pressed.emit()
	check(ended[0], "over")
	check(not FirstRun.needed(), "once is enough")
	Settings.reset_all()
	check(Settings.get_v("set_up"), "putting settings back does not bring it back")
	var fresh: Node = load("res://autoload/settings.gd").new()
	fresh.path = CFG
	fresh.load_file()
	check(fresh.get_v("set_up"), "kept on disk")
	fresh.free()
	f.queue_free()


func test_quality_is_guessed_from_the_card() -> void:
	eq(FirstRun.suggest_quality(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU), 2, "own card")
	eq(FirstRun.suggest_quality(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU), 1, "shared")
	eq(FirstRun.suggest_quality(RenderingDevice.DEVICE_TYPE_CPU), 0, "none")
	eq(FirstRun.suggest_quality(RenderingDevice.DEVICE_TYPE_OTHER), 2, "unknown")
