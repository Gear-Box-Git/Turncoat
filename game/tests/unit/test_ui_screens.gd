extends TestCase
## Every screen at several shapes and text sizes: nothing runs off the page or
## is cut short, and every control can be reached by arrow keys alone.

const SIZES := [Vector2i(1920, 1080), Vector2i(2520, 1080), Vector2i(1920, 1200)]
const SCALES := [1.0, 1.3, 1.6, 2.0]

var _keep: Dictionary
var _view: SubViewport


func _enter_tree() -> void:
	_keep = Save.data
	Save.data = Save.FRESH.duplicate(true)
	Save.data.unlocked = 6
	Save.data.mixes = [Dye.ORANGE, Dye.PURPLE]
	Save.data.tools = ["flask", "wax"]
	var id: String = JobBook.all()[0].id
	Save.data.jobs = {id: {"best": {"Monday": 3661.5}, "unseen": true, "routes": ["roof"], "done": true}}
	Game.job_id = id
	Game.day_index = 1
	Game.mode = Game.Mode.STORY


func _exit_tree() -> void:
	Save.data = _keep
	Settings.set_v("text_scale", 1.0)
	get_tree().paused = false


func _screens() -> Dictionary:
	var long := "A rather long line about something new that somebody left on the shelf for you"
	return {
		"boot": func() -> Control:
			var b := Boot.new()
			b.auto = false
			return b,
		"title": func() -> Control: return Title.Page.new(),
		"slots": func() -> Control: return Slots.new(),
		"slots new": func() -> Control:
			var s := Slots.new()
			s.fresh = true
			return s,
		"settings": func() -> Control: return SettingsScreen.new(),
		"pause": func() -> Control: return PauseMenu.Page.new(),
		"results": func() -> Control:
			var r := Results.new()
			r.data = {"day": "Wednesday", "time": 3725.4, "best_before": 3800.0, "improved": {"best": true, "unseen": true, "route": true},
				"unseen": true, "route": "Through the glasshouse and over the long wall", "delivered": true, "unlocked": [long, long]}
			return r,
		"benchmark": func() -> Control:
			var b := BenchmarkPage.new()
			b.data = _bench()
			return b,
		"map": func() -> Control: return JobMap.new(),
		"credits": func() -> Control: return Credits.new(),
		"controller lost": func() -> Control: return ControllerLost.new(),
		"timetable": func() -> Control: return Timetable.new(),
		"vats": func() -> Control: return VatPick.new(),
		"flask": func() -> Control: return VatPick.for_flask(),
		"shelf": func() -> Control: return ToolShelf.new(),
		"first run 1": func() -> Control: return _first_run(0),
		"first run 2": func() -> Control: return _first_run(1),
		"first run 3": func() -> Control: return _first_run(2),
		"talk": func() -> Control:
			var t := Talk.new()
			t.lines = [["Oda", long + ". " + long + ". " + long + "."]]
			return t,
		"list": func() -> Control: return InfoList.make("Mixes", [[[Dye.RED], long, long], [[], "Flask", long, "tool_flask"]]),
		"dialog": func() -> Control: return UiDialog.make(long, long, [[long, Callable()], ["No", Callable()]]),
		"bind": func() -> Control: return BindDialog.new("jump", 1),
	}


static func _bench() -> Dictionary:
	var parts: Array = []
	for n: String in ["Market", "Over the roofs", "Harbour", "Rain", "Lanterns at night", "The Red Dome"]:
		parts.append({"name": n, "fps_avg": 143.2, "fps_low": 58.7, "worst_ms": 31.0})
	return {"fps_avg": 120.4, "fps_low": 55.2, "worst_ms": 40.0, "parts": parts, "gpu": "A graphics card with quite a long name, 16 GB", "cpu": "A processor with 16 cores",
		"width": 2560, "height": 1440, "scale": 1.0, "load_s": 6.4, "suggest_quality": 1, "suggest_scale": 0.8, "saved_to": "benchmark.txt",
		"suggest_text": "Medium with sharpness at 80% should come closest to 60 frames a second."}


func test_benchmark_page_takes_over_what_suits() -> void:
	var was := [Settings.get_v("quality"), Settings.get_v("render_scale")]
	var path := Settings.path
	Settings.path = "user://test_bench_settings.cfg"
	Settings.set_v("quality", 2)
	var b: BenchmarkPage = await _open(func() -> Control:
		var x := BenchmarkPage.new()
		x.data = _bench()
		return x, SIZES[0])
	eq(b._first.text, "Use this quality", "offered first")
	Settings.set_v("quality", 1)
	Settings.set_v("render_scale", 0.8)
	check(b._fits(), "nothing to offer once it is set")
	await _close()
	BenchReport._latest = {} # another test may have left some
	b = await _open(func() -> Control: return BenchmarkPage.new(), SIZES[0])
	eq(b._first.text, "To the title", "without numbers there is only the way out")
	await _close()
	DirAccess.remove_absolute(Settings.path)
	Settings.path = path
	Settings.set_v("quality", was[0])
	Settings.set_v("render_scale", was[1])


func _first_run(step: int) -> FirstRun:
	var f := FirstRun.new()
	f.auto = false
	f.step = step
	return f


func _open(make: Callable, size: Vector2i) -> Control:
	_view = SubViewport.new()
	_view.size = size
	add_child(_view)
	var c: Control = make.call()
	_view.add_child(c)
	for i in 5:
		await get_tree().process_frame
	return c


func _close() -> void:
	_view.queue_free()
	await get_tree().process_frame


func test_nothing_overflows() -> void:
	var all := _screens()
	for scale: float in SCALES:
		Settings.set_v("text_scale", scale)
		for size: Vector2i in SIZES:
			for k: String in all:
				var c: Control = await _open(all[k], size)
				_inside(c, Rect2(Vector2.ZERO, size), "%s %s x%.1f" % [k, size, scale])
				if c is SettingsScreen:
					for t in range(1, 5):
						c.show_tab(t)
						for i in 3:
							await get_tree().process_frame
						_inside(c, Rect2(Vector2.ZERO, size), "settings %d %s x%.1f" % [t, size, scale])
				if c is Timetable:
					var at := _view.gui_get_focus_owner().get_global_rect()
					for s: UiScroll in c.find_children("*", "UiScroll", true, false):
						check(s.get_global_rect().grow(1.5).encloses(at), "%s %s x%.1f: the selected day is cut off, %s in %s" % [k, size, scale, at, s.get_global_rect()])
				await _close()


## `room` is the page, or the visible width of the scroll area around it.
func _inside(c: Control, room: Rect2, where: String) -> void:
	if not c.is_visible_in_tree():
		return
	var r := c.get_global_rect()
	var in_scroll := c.get_parent() is ScrollContainer
	if in_scroll:
		var p := (c.get_parent() as Control).get_global_rect()
		room = Rect2(p.position.x, -1e6, p.size.x, 2e6)
	if c is ScrollBar:
		return
	if c is Label or c is BaseButton or c is PanelContainer or c is KeyCap or c is DyeSwatch:
		check(room.grow(1.5).encloses(r), "%s: %s %s leaves %s" % [where, _name(c), r, room])
		var m := c.get_combined_minimum_size()
		check(c.size.x + 1.0 >= m.x and c.size.y + 1.0 >= m.y, "%s: %s is squeezed, %s < %s" % [where, _name(c), c.size, m])
	if c is UiScroll and c.overflows():
		check(c.size.y >= 300.0, "%s: only %d high to read in" % [where, c.size.y])
	if c is Label and c.text != "":
		check(c.get_visible_line_count() >= c.get_line_count(), "%s: %s is cut short" % [where, _name(c)])
	for k in c.get_children():
		if k is Control and not k.top_level:
			_inside(k, room, where)


func _name(c: Control) -> String:
	var t: Variant = c.get("text")
	return "%s '%s'" % [c.get_class(), str(t).left(30) if t is String else c.name]


func test_arrow_keys_reach_everything() -> void:
	var all := _screens()
	for scale: float in [1.0, 2.0]:
		Settings.set_v("text_scale", scale)
		for k: String in all:
			if k in ["boot", "bind"]:
				continue
			var c: UiScreen = await _open(all[k], SIZES[0])
			for tab in (5 if c is SettingsScreen else 1):
				if c is SettingsScreen:
					c.show_tab(tab)
					for i in 3:
						await get_tree().process_frame
				_reach(c, "%s x%.1f tab %d" % [k, scale, tab])
			await _close()


func _reach(c: UiScreen, where: String) -> void:
	var start := c.first()
	check(start != null, where + ": something is selected first")
	if start == null:
		return
	var seen := {start: true}
	var todo: Array[Control] = [start]
	while not todo.is_empty():
		var at: Control = todo.pop_back()
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var n := at.find_valid_focus_neighbor(side)
			if n != null and not seen.has(n):
				seen[n] = true
				todo.append(n)
	for f in _focusable(c):
		check(seen.has(f), "%s: %s cannot be reached" % [where, _name(f)])


func _focusable(n: Node) -> Array[Control]:
	var out: Array[Control] = []
	for k in n.get_children():
		if k is Control:
			if not k.visible:
				continue
			if k.focus_mode == Control.FOCUS_ALL and k.is_visible_in_tree():
				out.append(k)
		out.append_array(_focusable(k))
	return out


func test_focus_is_visible_and_returns() -> void:
	var c: UiScreen = await _open(func() -> Control: return PauseMenu.Page.new(), SIZES[0])
	var f := _view.gui_get_focus_owner()
	check(f != null, "focus on opening")
	eq(f.theme_type_variation, &"ButtonFocus", "drawn as selected")
	var third := _focusable(c)[2]
	third.grab_focus()
	eq(f.theme_type_variation, &"Button", "old one is plain again")
	c.open_child(SettingsScreen.new())
	for i in 3:
		await get_tree().process_frame
	check(not c.body.visible, "page hidden")
	check(c.child.is_ancestor_of(_view.gui_get_focus_owner()), "focus moved into settings")
	c.child.back()
	for i in 3:
		await get_tree().process_frame
	eq(_view.gui_get_focus_owner(), third, "focus came back")
	await _close()


func test_modal_keeps_focus_inside() -> void:
	var c: UiScreen = await _open(func() -> Control: return PauseMenu.Page.new(), SIZES[0])
	c.open_child(UiDialog.make("Sure?", "", [["Yes", Callable()], ["No", Callable()]]), false)
	for i in 3:
		await get_tree().process_frame
	var at := _view.gui_get_focus_owner()
	check(c.child.is_ancestor_of(at), "in the dialog")
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		var n := at.find_valid_focus_neighbor(side)
		check(n == null or c.child.is_ancestor_of(n), "arrows stay in the dialog")
	await _close()


func test_rebinding_settles_clashes() -> void:
	var before: Dictionary = Settings.get_v("bindings")
	Settings.set_v("bindings", {})
	var c: BindDialog = await _open(func() -> Control: return BindDialog.new("jump", 1), SIZES[0])
	c.take("joy:2")
	check(c.can_swap(), "swap is offered")
	c.swap()
	eq(Settings.token("jump", 1), "joy:2", "taken")
	eq(Settings.token("interact", 1), "joy:0", "the other gets the old one")
	await _close()
	c = await _open(func() -> Control: return BindDialog.new("look_closer", 1), SIZES[0])
	c.take("joy:3")
	check(not c.can_swap(), "no swap when the old button is still shared")
	c.steal()
	eq(Settings.token("mark", 1), "", "left empty")
	await _close()
	c = await _open(func() -> Control: return BindDialog.new("slide", 1), SIZES[0])
	c.take("joy:3")
	eq(Settings.token("slide", 1), "joy:3", "sharing pair is allowed")
	await _close()
	Settings.set_v("bindings", before)


func test_option_rows_change_values() -> void:
	var r := OptionRow.choice("a", "", [[1, "One"], [2, "Two"]], 1)
	var s := OptionRow.slider("b", "", 1.0, 1.6, 0.1, "%", 1.0)
	add_child(r)
	add_child(s)
	r.nudge(-1)
	eq(r.value, 2, "wraps round")
	for i in 9:
		s.nudge(1)
	near(s.value, 1.6, 0.001, "stops at the end")
	eq(s.value_text(), "160%", "words")


func test_credits_match_the_repository() -> void:
	var src := ProjectSettings.globalize_path("res://").path_join("../CREDITS.md")
	if FileAccess.file_exists(src):
		eq(Credits.text(), FileAccess.get_file_as_string(src), "run `godot --headless --path game -s res://ui/pack_credits.gd`")
	check(Credits.lines("# A\n| x | y |\n|---|---|\n| Engine | Godot | MIT |\nText").size() == 6, "title, heading, three cells, text")


func test_job_data_is_tidied() -> void:
	var j: Dictionary = JobBook.tidy([{"id": "a", "quarter": "red", "days": [{"wet": ["red", 3, "mauve"], "patrols": 2}, 5]}, {"title": "no id"}, 7])[0]
	eq(j.quarter, Quarter.RED, "quarter by name")
	eq(j.days.size(), 3, "always three days")
	eq(j.days[0].wet, [Dye.RED, Dye.BLUE], "dyes by name or number")
	eq(j.days[0].patrols, "2 patrols", "patrols")
	eq(JobBook.wet_words([1, 2, 3]), "Red, yellow and blue hang wet", "words")
	eq(JobBook.all().size(), 10, "all ten jobs")
	for job: Dictionary in JobBook.all():
		check(job.blurb != "" and job.routes.size() >= 3, "%s has its words and ways" % job.id)
		check(job.routes.any(func(r: Dictionary) -> bool: return r.plain), "%s has a way for any colour" % job.id)
		for r: Dictionary in job.routes:
			check(r.name != "" and r.hint != "", "%s: way %s is told" % [job.id, r.id])
		check(Talk.entries().any(func(e: Dictionary) -> bool: return e.when.get("next_job", "") == job.id), "Oda knows about %s" % job.id)
	for t: String in Save.TOOLS:
		check(not JobBook.giver(t).is_empty(), t + " is earned somewhere")


func test_map_tells_the_truth_about_letters() -> void:
	Save.data.unlocked = 10
	Save.data.jobs.high_wind = {"best": {"Half a gale": 90.0, "Fresh breeze": 70.5}, "unseen": false, "routes": ["masts"], "done": true}
	var m: JobMap = await _open(func() -> Control: return JobMap.new(), SIZES[0])
	m._show(JobBook.index_of("first_wash"))
	check(not m._facts.text.contains("etter"), "no letter in the first job")
	m._show(JobBook.index_of("high_wind"))
	check(m._facts.text.contains("The blue letter: not delivered"), "letter named")
	check(m._facts.text.contains("1:10.5"), "best of all days")
	eq(m._ways.get_child_count(), 3, "ways listed")
	await _close()


func test_talk_moves_on() -> void:
	Save.data.heard = []
	eq(Talk.next().lines[0][0], "Oda", "speaks")
	check(Save.data.heard.has("welcome"), "remembered")
	var a := Talk.next().lines
	for i in 12:
		check(not Talk.next().lines.is_empty(), "never lost for words")
	check(a.size() > 0, "next topic")


func _click(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	_view.push_input(m)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		_view.push_input(e)
	for i in 2:
		await get_tree().process_frame


func test_mouse_alone_is_enough() -> void:
	var was: int = Settings.get_v("difficulty")
	Settings.set_v("difficulty", 1)
	var c: SettingsScreen = await _open(func() -> Control: return SettingsScreen.new(), SIZES[0])
	var r: OptionRow = c._list.get_child(0)
	await _click(r._right.get_global_rect().get_center())
	eq(Settings.get_v("difficulty"), 2, "arrow clicked")
	eq(_view.gui_get_focus_owner(), r, "and selected")
	await _click(c._tabs[2].get_global_rect().get_center())
	eq(c.tab, 2, "tab clicked")
	var s: OptionRow = c._list.get_child(0)
	var bar := s._bar.get_global_rect()
	await _click(Vector2(bar.position.x + 2, bar.get_center().y))
	near(s.value, 0.0, 0.06, "slider clicked")
	Settings.reset_all(["vol_master"])
	Settings.set_v("difficulty", was)
	await _close()
	var got := [-1]
	var v: VatPick = await _open(func() -> Control: return VatPick.new(), SIZES[0])
	v.picked.connect(func(d: int) -> void: got[0] = d)
	await _click(v.find_children("*", "ChoiceCard", true, false)[1].get_global_rect().get_center())
	eq(got[0], Dye.RED, "card clicked")
	await _close()
