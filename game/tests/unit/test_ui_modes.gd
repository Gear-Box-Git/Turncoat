extends TestCase
## Story, replay, time trial and practice as the menus see them: what the last
## page of a job says and does, and that no game shows another one's progress.

var _keep := {}
var _dir := ""
var _slot := 0
var _was := []


func _enter_tree() -> void:
	_keep = Save.data
	_dir = Save.dir
	_slot = Save.slot
	_was = [Game.mode, Game.job_id, Game.day_index]
	Save.dir = "user://test_modes_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Save.dir)
	Save.slot = 0
	Save.data = Save.FRESH.duplicate(true)


func _exit_tree() -> void:
	for f in DirAccess.get_files_at(Save.dir):
		DirAccess.remove_absolute(Save.dir.path_join(f))
	DirAccess.remove_absolute(Save.dir)
	Save.dir = _dir
	Save.use_slot(_slot)
	Save.data = _keep
	Game.mode = _was[0]
	Game.job_id = _was[1]
	Game.day_index = _was[2]
	get_tree().paused = false
	Loading._trip += 1 # nobody goes anywhere
	if is_instance_valid(Loading.instance):
		Loading.instance.queue_free()
	Loading.instance = null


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


func _words(n: Node) -> String:
	var out: Array[String] = []
	for c in n.find_children("*", "", true, false):
		if (c is Label or c is Button) and c.is_visible_in_tree():
			out.append(c.text)
	return "\n".join(out)


func _done(i: int, routes := ["hatch"]) -> void:
	Save.data.jobs[MissionDef.IDS[i]] = {"best": {JobBook.all()[i].days[0].name: 60.0}, "unseen": true, "routes": routes, "done": true}
	Save.data.unlocked = maxi(Save.data.unlocked, i + 2)


func _results(mode: int, more := {}) -> Results:
	Game.mode = mode
	Game.job_id = MissionDef.IDS[0]
	var r := Results.new()
	r.data = {"job_id": MissionDef.IDS[0], "day": JobBook.all()[0].days[0].name, "time": 60.0, "best_before": 72.5,
		"improved": {"best": true}, "route": "Somewhere"}.merged(more, true)
	add_child(r)
	return r


func test_the_time_in_words() -> void:
	eq(Results.against(60.0, 0.0), "Your first on this washing day.", "first")
	eq(Results.against(60.0, 72.5), "12.5 s faster than your old best, 1:12.5.", "faster")
	eq(Results.against(200.0, 72.5), "2:07.5 slower than your best, 1:12.5.", "much slower")
	eq(Results.against(72.5, 72.5), "The same as your best.", "the same")


func test_the_last_page_leads_on() -> void:
	_done(0)
	var r := _results(Game.Mode.STORY)
	await _frames(3)
	var second: String = JobBook.all()[1].title
	eq(r._next.text, "Next job: " + second, "the story goes on")
	eq(get_viewport().gui_get_focus_owner(), r._next, "and is selected")
	check(_words(r).contains("1 of 3"), "ways counted")
	check(_words(r).contains("Not this time, but before"), "never seen: told apart from the record")
	r.free()
	r = _results(Game.Mode.REPLAY)
	eq(r._next.text, "Back to the laundry", "a replay does not push the story")
	check(not _words(r).contains(second), "nor name the next job")
	r.free()
	r = _results(Game.Mode.TIME_TRIAL)
	eq(r._next.text, "Try again", "against the clock, again")
	r.free()
	for i in MissionDef.IDS.size():
		_done(i)
	r = _results(Game.Mode.STORY)
	eq(r._next.text, "Back to the laundry", "after the last job there is no next one")
	r.free()


func test_a_held_jump_does_not_turn_the_page() -> void:
	_done(0)
	var r := _results(Game.Mode.STORY)
	await _frames(2)
	await _action("ui_accept")
	await _action("interact")
	check(not r._leaving, "too soon")
	await _frames(40)
	await _action("interact")
	check(r._leaving, "one press tries again")
	eq(Game.mode, Game.Mode.REPLAY, "as a replay: the story has had it")
	eq(Game.job_id, MissionDef.IDS[0], "the same job")
	r.free()


func test_one_game_does_not_open_jobs_in_another() -> void:
	_done(7)
	Save.save_game()
	Save.use_slot(1)
	Save.save_game()
	Save.use_slot(0)
	Game.job_id = MissionDef.IDS[8]
	Game.mode = Game.Mode.REPLAY
	var p := Title.Page.new()
	add_child(p)
	p._chosen(1, false)
	eq([Game.job_id, Game.mode, Game.day_index], ["", Game.Mode.STORY, 0], "the other game's job is forgotten")
	p.free()
	Game.job_id = MissionDef.IDS[8] # and should it get there some other way
	var hub: Laundry = load("res://hub/laundry.tscn").instantiate()
	add_child(hub)
	eq(Game.job_id, MissionDef.IDS[0], "a shut job is never laid out")
	hub.free()


func test_practice_keeps_the_chosen_job() -> void:
	_done(0)
	_done(1)
	Game.mode = Game.Mode.PRACTICE
	Game.job_id = MissionDef.IDS[1]
	Game.day_index = 2
	var hub: Laundry = load("res://hub/laundry.tscn").instantiate()
	add_child(hub)
	eq([Game.job_id, Game.day_index], [MissionDef.IDS[1], 2], "still laid out")
	hub.free()


func test_pause_fits_the_mode() -> void:
	Game.job_id = MissionDef.IDS[0]
	var title: String = JobBook.all()[0].title
	for m: int in Game.Mode.values():
		Game.mode = m
		var p := PauseMenu.Page.new()
		add_child(p)
		var w := _words(p)
		eq(w.contains("Start the job again"), m == Game.Mode.TIME_TRIAL, "start again, mode %d" % m)
		eq(w.contains(title), m != Game.Mode.PRACTICE, "the yard is not a job, mode %d" % m)
		eq(w.contains("safe point"), m != Game.Mode.PRACTICE, "safe points, mode %d" % m)
		p.free()


func test_time_trial_stays_chosen() -> void:
	_done(0)
	Game.job_id = MissionDef.IDS[0]
	for m: int in [Game.Mode.STORY, Game.Mode.TIME_TRIAL]:
		Game.mode = m
		var t := Timetable.new()
		add_child(t)
		eq(t._mode, Game.Mode.TIME_TRIAL if m == Game.Mode.TIME_TRIAL else Game.Mode.REPLAY, "how to play")
		t.free()


func test_ghosts_go_with_their_game() -> void:
	for f: String in ["ghost_0_a_0.dat", "ghost_0_b_2.dat", "ghost_1_a_0.dat"]:
		FileAccess.open(Save.dir.path_join(f), FileAccess.WRITE).store_var(PackedVector3Array())
	var left := func() -> Array:
		return Array(DirAccess.get_files_at(Save.dir)).filter(func(f: String) -> bool: return f.begins_with("ghost"))
	Save.wipe()
	eq(left.call(), ["ghost_1_a_0.dat"], "a new game starts without them")
	Save.erase_slot(1)
	eq(left.call(), [], "erased with the slot")
