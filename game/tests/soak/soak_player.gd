extends Node
## Plays Turncoat as a restless person would: title, laundry, a job by a random
## way, pauses, retries, giving up, leaving while it loads, the yard, a time
## trial, and wild button presses. It stays on the root while scenes change.
## Writes <out>.csv, a line each time it is back in the laundry (a like place
## to compare), and <out>.json with every error and the totals.

const TITLE := "res://ui/title.tscn"
const HUB := "res://hub/laundry.tscn"
const PLAY := "res://missions/play.tscn"
const PATIENCE := 60 * 60 * 3 ## frames for a scene to come up
const LONGEST := 1200.0 ## seconds of one job
const LONGEST_DRAWN := 25.0 ## the same when a processor does the drawing
## When a job is left to be taken up again, and the jobs that have such a moment (none: any).
const WHEN := {"any": [], "carrying": ["first_wash", "before_noon", "hidden_book", "high_wind", "letter_writer", "running_orange"],
	"following": ["first_wash", "running_orange", "under_glass", "purple_room", "everyones_colours"], "gathering": [], "helmet": [], "cloth": ["everyones_colours"],
	"handed": ["first_wash", "before_noon", "hidden_book"]} # in high_wind it ends the job
const COLUMNS := ["round", "played_s", "wall_s", "what", "job", "mem_mb", "rss_mb", "objects", "nodes", "orphans", "resources",
	"links", "video_mb", "frame_p50_ms", "frame_p95_ms", "frame_max_ms", "errors"]


class Errors extends Logger:
	var seen := {} ## text -> how often
	var _lock := Mutex.new()

	func _log_error(_f: String, file: String, line: int, code: String, why: String, _n: bool, type: int, bt: Array[ScriptBacktrace]) -> void:
		var at := ""
		for b in bt:
			if b.get_frame_count() > 0:
				at = " from %s:%d" % [b.get_frame_file(0), b.get_frame_line(0)]
		var s := "%s%s (%s:%d)%s" % ["warning: " if type == Logger.ERROR_TYPE_WARNING else "", why if why != "" else code, file, line, at]
		_lock.lock()
		seen[s] = int(seen.get(s, 0)) + 1
		_lock.unlock()

	func total() -> int:
		var n := 0
		for k: String in seen.keys():
			if not k.begins_with("warning: "):
				n += int(seen[k])
		return n


var rng := RandomNumberGenerator.new()
var limit := 7200.0
var wall := INF ## seconds by the clock
var out := "user://soak"
var only := "" ## one kind of round, to hunt a leak
var same_job := "" ## and always this job (not --job, which Play itself reads)
var moments: Array = WHEN.keys() ## at which a job is left, each kind in turn
var saves := "" ## a folder of saves to take up instead, each once
var draw := 0 ## with a picture: draws the city in one frame out of so many
var played := 0.0
var returns := 0
var returns_tried := 0
var left := {} ## kind of moment -> how often left there
var grades := {} ## difficulty -> seconds played
var jobs := {} ## what was really played -> seconds
var _job_played := ""
var lost_s := 0.0 ## the most play anybody had to do again
var rounds := 0
var counts := {}
var problems: Array[String] = []
var _errors := Errors.new()
var _t0 := Time.get_ticks_msec()
var _last := 0
var _said := 0
var _times: PackedFloat32Array = []
var _csv: FileAccess
var _held: Array[StringName] = []
var _hands: StringName = &"" ## what was carried a moment ago


func _ready() -> void:
	OS.add_logger(_errors)
	process_mode = PROCESS_MODE_ALWAYS
	name = "SoakPlayer"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--seconds": limit = float(v)
			"--seed": rng.seed = int(v)
			"--out": out = v
			"--wall": wall = float(v)
			"--only": only = v
			"--always": same_job = v
			"--saves": saves = v
			"--when": moments = Array(v.split(","))
			"--draw": draw = int(v)
	## never the player's own files
	Save.dir = "user://soak_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Save.dir)
	Settings.path = Save.dir + "settings.cfg"
	Save.load_game()
	Save.data.unlocked = Save.JOBS
	Save.data.tools = ["flask", "hook", "wax"]
	Save.save_game()
	Settings.set_v("set_up", true)
	if draw > 0:
		Settings.set_v("quality", 1) # the lowest with a city behind the title
		Settings.set_v("render_scale", 0.5)
	_csv = FileAccess.open(out + ".csv", FileAccess.WRITE)
	_csv.store_line(",".join(COLUMNS))
	_run()


func _process(_dt: float) -> void:
	if draw > 0:
		get_window().disable_3d = Engine.get_process_frames() % draw != 0
		if Time.get_ticks_msec() > _said:
			_said = Time.get_ticks_msec() + 10000
			print("%6.0f s  after %.0f s: %s, %d frames, %d drawn, %.0f MB, %.0f MB of video" % [played, (Time.get_ticks_msec() - _t0) / 1000.0, get_tree().current_scene,
				Engine.get_process_frames(), Engine.get_frames_drawn(), rss(), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	var now := Time.get_ticks_usec()
	if _last > 0:
		_times.append((now - _last) / 1000.0)
	_last = now


func _physics_process(dt: float) -> void:
	if not get_tree().paused and get_tree().current_scene is Play:
		played += dt
		var p: Play = get_tree().current_scene
		if p.runner != null and p.ready_to_play:
			_job_played = "%s/%d" % [p.def.id, Game.day_index]
			jobs[_job_played] = float(jobs.get(_job_played, 0.0)) + dt
			var grade := str(Settings.get_v("difficulty"))
			grades[grade] = float(grades.get(grade, 0.0)) + dt


func _run() -> void:
	get_tree().change_scene_to_file(TITLE)
	await _arrive(TITLE)
	if saves != "":
		await _old_saves()
		_finish()
		return
	while played < limit and Time.get_ticks_msec() - _t0 < wall * 1000.0:
		var what := only if only != "" else _choose()
		_job_played = ""
		counts[what] = int(counts.get(what, 0)) + 1
		print("%6.0f s  round %d: %s" % [played, rounds, what])
		await _home()
		await call("_" + what)
		await _home()
		await frames(20)
		_measure(what)
		rounds += 1
	_finish()


func _choose() -> String:
	var bag := ["job", "job", "job", "job", "job", "trial", "practice", "wild", "retry", "return", "return", "return", "return", "return", "return", "leave_early", "again", "title", "menus", "settings"]
	return bag[rng.randi() % bag.size()]


# --- rounds ------------------------------------------------------------------

func _job(mode := Game.Mode.REPLAY) -> Play:
	var p := await _set_out(mode)
	if p == null:
		return null
	_drive(p)
	await _watch(p, true)
	return p


## Out and straight back: many days built in little time.
func _quick() -> void:
	var p := await _set_out(Game.Mode.REPLAY)
	if p != null:
		await frames(60)
		await _give_up()


func _trial() -> void:
	await _job(Game.Mode.TIME_TRIAL)


func _practice() -> void:
	var p := await _set_out(Game.Mode.PRACTICE)
	if p == null:
		return
	var plan := RoutePlanner.new(p.city).to_dye(p.player.global_position, [Dye.ORANGE, Dye.GREEN, Dye.PURPLE][rng.randi() % 3])
	if plan.ok:
		p.player.driver = BotDriver.along(plan.steps)
	await frames(rng.randi_range(200, 2400))
	await _give_up()


## The same job over and over from the safe point, a few times at a run.
func _retry() -> void:
	var p := await _set_out(Game.Mode.STORY)
	if p == null:
		return
	_drive(p)
	for i in rng.randi_range(2, 6):
		await frames(rng.randi_range(30, 900))
		if _over(p):
			return
		Events.mission_event.emit(&"restart_checkpoint", {})
		await frames(3)
	await _give_up()


## Left at any moment of any part, by the safe point or by closing the game, and
## taken up again. It must come back as it was saved, and still be possible to finish.
func _return() -> void:
	var when: String = moments[returns_tried % moments.size()]
	returns_tried += 1
	var p := await _set_out(Game.Mode.STORY, WHEN[when])
	if p == null:
		return
	_drive(p)
	for turn in rng.randi_range(1, 4):
		if when == "any":
			if not await _to_part(p, rng.randi_range(p.runner.index, p.def.stages.size() - 1)):
				break
			await frames(rng.randi_range(0, [1500, 7200][rng.randi() % 2]))
		elif not await _to_moment(p, when):
			break
		if _over(p):
			break
		var c: Dictionary = Save.data.checkpoint.duplicate(true)
		var again: float = p.runner.time - float(c.time)
		lost_s = maxf(lost_s, again)
		var part := "%s day %d, part %s, %s" % [Game.job_id, Game.day_index, p.runner.stage().id, p.player.state]
		if rng.randf() < 0.4:
			Events.mission_event.emit(&"restart_checkpoint", {})
			await frames(3)
			part += ", safe point"
		else:
			p = await _from_file()
			if p == null:
				return
			await frames(3)
			part += ", closed"
		returns += 1
		left[when] = int(left.get(when, 0)) + 1
		part += ", " + when
		_same(c, Save.data.checkpoint, part)
		if _over(p):
			_problem("over on coming back: " + part)
			return
		_drive(p)
		print("       back: %s, %.0f s of play again" % [part, again])
	await _watch(p, false)


## Somebody's own save from an older version, taken up from the title and played to the end.
func _old_saves() -> void:
	for f in DirAccess.get_files_at(saves):
		if not f.ends_with(".json"):
			continue
		var copy := FileAccess.open(Save.dir + "save.json", FileAccess.WRITE)
		copy.store_string(FileAccess.get_file_as_string(saves.path_join(f)))
		copy.close()
		DirAccess.remove_absolute(Save.dir + "save.json.bak")
		var p := await _from_file()
		if p == null:
			_problem(f + ": did not start")
			continue
		var c: Dictionary = Save.data.checkpoint
		var far := p.player.global_position.distance_to((c.at as Transform3D).origin)
		if far > 2.0 or p.def.id != c.job:
			_problem("%s: %s, %.1f m from where it was left" % [f, p.def.id, far])
		var part: String = p.runner.stage().get("id", "")
		_drive(p)
		await _watch(p, false)
		if not p.runner.finished:
			_problem("%s: taken up in %s and not finished" % [f, part])
		print("       %s: taken up in %s, finished %s" % [f, part, p.runner.finished])
		rounds += 1
		await _home()
		_measure("old save")


## The game closed and opened again: only the file is left.
func _from_file() -> Play:
	Save.data = Save.FRESH.duplicate(true)
	Save.load_game()
	Game.goto_scene(TITLE)
	await _arrive(TITLE)
	Game.job_id = ""
	Game.day_index = 0
	await frames(5)
	(get_tree().current_scene.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_method(&"_continue"))[0]).call(&"_continue")
	return await _playing(null)


## Plays on until the player is in the middle of just that.
func _to_moment(p: Play, when: String) -> bool:
	var part: int = p.runner.index + 1 if when == "helmet" and rng.randf() < 0.7 else 0
	if part > 0 and not await _to_part(p, mini(part, p.def.stages.size() - 1)):
		return false
	_hands = &""
	while not _over(p) and not _is_now(p, when):
		if p.bot.gave_up != "" or p.runner.time > LONGEST:
			return false
		await get_tree().physics_frame
	if _over(p):
		return false
	if when == "helmet": # a sheet comes down on the nearest warden: off it goes, and he fetches it again
		p.crowd.nearest_warden(p.player.global_position).bury(1.0)
	await frames(rng.randi_range(0, 60) if when == "handed" else rng.randi_range(5, 240))
	return not _over(p)


func _is_now(p: Play, when: String) -> bool:
	match when:
		"carrying":
			return p.player.carrying != &""
		"handed": # out of the hands because somebody has it now, not because it was dropped
			var had := _hands
			_hands = p.player.carrying
			return had != &"" and _hands == &"" and p.runner.things.values().any(func(t: MissionThing) -> bool: return t.done and str(t.data.get("needs", {}).get("carry", "")) == String(had))
		"following":
			var b: RouteBot = p.bot
			return b._going and b._gi < b._goals.size() and (b._goals[b._gi].has("follow") or b._goals[b._gi].has("tail"))
		"gathering":
			return p.runner.stage().type == "gather" and p.runner.gathered() > 0
		"cloth":
			return p.runner.stage().id in ["print", "rag", "chase", "climb", "tie"] and p.runner._stage_t > 2.0 and rng.randf() < 0.002
	return true


## Plays on until that part has begun.
func _to_part(p: Play, i: int) -> bool:
	while not _over(p) and p.runner.index < i:
		if p.bot.gave_up != "" or p.runner.time > LONGEST:
			return false
		await frames(10)
	return not _over(p)


func _same(was: Dictionary, now: Dictionary, part: String) -> void:
	for k: String in ["job", "day", "mode", "stage", "carrying", "way", "unseen", "caught", "moments", "noted", "got", "gates", "flags", "tools", "weather"]:
		if str(was.get(k)) != str(now.get(k)): # a number may lose its last digit in the file
			_problem("%s: %s was %s, is %s" % [part, k, was.get(k), now.get(k)])
	if was.coat.get("dye") != now.coat.get("dye"):
		_problem("%s: coat was %s, is %s" % [part, was.coat, now.coat])
	var far: float = (was.at as Transform3D).origin.distance_to((now.at as Transform3D).origin)
	if far > 1.5:
		_problem("%s: %.1f m from where it was saved, %s" % [part, far, was.at.origin])


## Away again before the city is ready, at any step of the loading.
func _leave_early() -> void:
	for i in 3:
		var hub := get_tree().current_scene as Laundry
		if hub == null:
			return
		Game.job_id = MissionDef.IDS[rng.randi() % MissionDef.IDS.size()]
		hub.set_out(Game.Mode.REPLAY)
		await frames(rng.randi_range(1, 24))
		Game.goto_scene(HUB if rng.randf() < 0.5 else TITLE)
		await frames(rng.randi_range(1, 6))
		await _home()


## From the results straight into the job again.
func _again() -> void:
	var p := await _job()
	if p == null:
		return
	var r := _find_results()
	if r != null:
		r._go(PLAY, "Again")
		p = await _playing(p)
		if p != null:
			_drive(p)
			await _watch(p, false)


func _title() -> void:
	Save.save_game()
	Game.goto_scene(TITLE)
	await _arrive(TITLE)
	await frames([2, 30, 200, 1500][rng.randi() % 4])


func _menus() -> void:
	var hub := get_tree().current_scene as Laundry
	if hub == null:
		return
	for id: String in ["map", "days", "vats", "oda", "mixes", "tools", "yard"]:
		hub.ui.use(id)
		await frames(rng.randi_range(2, 20))
		await _close(hub.ui)
	for q: int in [rng.randi_range(0, 3), rng.randi_range(0, 3), 2]:
		Settings.set_v("quality", q)
		if not _late():
			Settings.set_v("text_scale", [1.0, 1.2, 1.4, 1.6][rng.randi() % 4])
		hub.ui.open_child(SettingsScreen.new())
		await frames(5)
		await _close(hub.ui)
	Settings.set_v("text_scale", 1.0)


## Growth is judged in the second half, and there new text sizes would look like
## it: their letters stay in memory, some 50 MB for all of them, and then no more.
func _late() -> bool:
	return played > limit / 2.0 or Time.get_ticks_msec() - _t0 > wall * 500.0


## Every setting to any value it may have, while a job is being played.
func _settings() -> void:
	var was: Dictionary = Settings.values.duplicate(true)
	var p := await _set_out(Game.Mode.REPLAY)
	if p == null:
		return
	_drive(p)
	var keys: Array = Settings.DEFAULTS.keys().filter(func(k: String) -> bool: return not k in Settings.KEEP and k != "bindings")
	for turn in 3:
		for i in range(keys.size() - 1, 0, -1): # shuffled by our own dice, so that a seed repeats
			var j := rng.randi_range(0, i)
			var k: String = keys[i]
			keys[i] = keys[j]
			keys[j] = k
		for k: String in keys:
			if _over(p) or p.bot.gave_up != "":
				break
			var d: Variant = Settings.DEFAULTS[k]
			if d is bool:
				Settings.set_v(k, rng.randf() < 0.5)
			elif k == "text_scale": # as the slider has it: every new size keeps its letters in memory
				if not _late():
					Settings.set_v(k, 1.0 + 0.1 * rng.randi_range(0, 10))
			elif Settings.RANGES.has(k):
				var r: Array = Settings.RANGES[k]
				Settings.set_v(k, rng.randi_range(r[0], r[1]) if d is int else [r[0], r[1], lerpf(r[0], r[1], rng.randf())][rng.randi() % 3])
			await frames(rng.randi_range(1, 12))
	for a: String in ["jump", "run", "interact"]:
		Settings.bind(a, 0, "key:%d" % rng.randi_range(65, 90))
	for k: String in was:
		Settings.set_v(k, was[k])
	Settings.save_file()
	await _give_up()


## Nobody sensible: any button at any time, with the keyboard driver.
func _wild() -> void:
	var p := await _set_out(Game.Mode.REPLAY)
	if p == null:
		return
	var a: Array = Bindings.actions()
	a.append_array([&"move_forward", &"run", &"jump", &"run", &"move_forward"])
	for i in rng.randi_range(300, 1500):
		if not is_instance_valid(p) or not p.is_inside_tree():
			break
		var act: StringName = a[rng.randi() % a.size()]
		_press(act, not Input.is_action_pressed(act))
		if get_tree().paused and rng.randf() < 0.1:
			_press(&"ui_cancel", true)
			_press(&"ui_cancel", false)
		await frames(rng.randi_range(1, 8))
	for act: StringName in a:
		Input.action_release(act)
	if is_instance_valid(p) and p.is_inside_tree():
		await _give_up()


func _press(act: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = act
	e.pressed = down
	Input.parse_input_event(e)


# --- a job -------------------------------------------------------------------

func _set_out(mode: int, among: Array = []) -> Play:
	var hub := get_tree().current_scene as Laundry
	if hub == null:
		return null
	if among.is_empty():
		among = MissionDef.IDS
	Game.job_id = same_job if same_job != "" else among[rng.randi() % among.size()]
	Game.day_index = rng.randi() % 3
	Settings.set_v("difficulty", rng.randi() % 3)
	hub.dye_coat([Dye.NONE, Dye.RED, Dye.YELLOW, Dye.BLUE][rng.randi() % 4])
	hub.set_out(mode)
	return await _playing(null)


func _playing(old: Play) -> Play:
	var asked := [Game.job_id, Game.day_index]
	for i in PATIENCE:
		var p := get_tree().current_scene as Play
		if p != null and p != old and p.ready_to_play:
			if p.runner != null and [p.def.id, Game.day_index] != asked:
				_problem("asked for %s, got %s day %d" % [asked, p.def.id, Game.day_index])
			return p
		await get_tree().process_frame
	_problem("the job never started: %s day %d" % [Game.job_id, Game.day_index])
	return null


func _drive(p: Play) -> void:
	var routes: Array = p.def.routes
	p.bot = RouteBot.new(p, str(routes[rng.randi() % routes.size()].id))
	p.player.driver = p.bot


func _over(p: Variant) -> bool:
	return not is_instance_valid(p) or not (p as Play).is_inside_tree() or p.runner == null or p.runner.finished


## Until the job is done, stuck or long enough, with the odd pause on the way.
func _watch(p: Play, restless: bool) -> void:
	while not _over(p) and p.bot.gave_up == "" and p.runner.time < (LONGEST if draw == 0 else LONGEST_DRAWN):
		await frames(60)
		if not restless or _over(p):
			continue
		if rng.randf() < 0.02:
			await _pause()
		elif rng.randf() < 0.004:
			UiOverlays.instance.controller_lost()
			await frames(10)
			UiOverlays.instance._resume()
		elif rng.randf() < 0.002:
			await _give_up()
			return
	if _over(p):
		for i in 60 * 60:
			if _find_results() != null:
				await frames(30)
				return
			await get_tree().process_frame
		_problem("no results after %s" % Game.job_id)
	else:
		counts["unfinished"] = int(counts.get("unfinished", 0)) + 1
		print("       unfinished: %s day %d %s, part %s, %.0f s: %s\n         %s" % [Game.job_id, Game.day_index, p.bot.route.id, p.runner.stage().get("id", ""),
			p.runner.time, p.bot.gave_up, "\n         ".join(p.bot.trace.slice(-10))])
		await _give_up()


func _pause() -> void:
	var m := PauseMenu.open(self)
	await frames(rng.randi_range(2, 40))
	if is_instance_valid(m) and m.page != null and m.page.child == null:
		m.page.back()
	await frames(8)
	if get_tree().paused:
		_problem("still paused after the menu closed")
		get_tree().paused = false


func _give_up() -> void:
	var p := get_tree().current_scene as Play
	if p == null:
		return
	if p.runner == null:
		Loading.go(HUB, "The laundry")
	else:
		Events.mission_event.emit(&"give_up", {})
	await _arrive(HUB)


func _find_results() -> Results:
	var here := get_tree().current_scene
	var a := here.find_children("*", "Results", true, false) if here != null else []
	return a[0] if not a.is_empty() else null


# --- getting about -----------------------------------------------------------

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _close(s: UiScreen) -> void:
	for i in 5:
		if s.child == null:
			return
		s.child.closed.emit()
		await frames(2)


func _arrive(path: String) -> bool:
	for i in PATIENCE:
		var c := get_tree().current_scene
		if c != null and c.scene_file_path == path and c.is_node_ready() and not is_instance_valid(Loading.instance):
			return true
		await get_tree().process_frame
	_problem("never arrived at %s" % path)
	return false


## To the laundry by whatever way a player has from here.
func _home() -> void:
	for i in 20:
		await frames(4)
		if is_instance_valid(PauseMenu.instance):
			PauseMenu.instance.resume()
		var c := get_tree().current_scene
		if c == null or is_instance_valid(Loading.instance):
			await frames(20)
		elif c is Laundry:
			return
		elif c is Play and _find_results() != null:
			_find_results()._go(HUB, "The laundry")
			await _arrive(HUB)
		elif c is Play and c.ready_to_play and (c.runner == null or not c.runner.finished):
			await _give_up()
		elif c is Title:
			Loading.go(HUB, "The laundry")
			await _arrive(HUB)
		else:
			await frames(30)
	_problem("lost in %s" % [get_tree().current_scene])
	Game.goto_scene(HUB)
	await _arrive(HUB)


# --- what it cost ------------------------------------------------------------

func _measure(what: String) -> void:
	_times.sort()
	var n := _times.size()
	var row := [rounds, "%.0f" % played, "%.0f" % ((Time.get_ticks_msec() - _t0) / 1000.0), what, _job_played,
		"%.2f" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), "%.1f" % rss(),
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		links(), "%.1f" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), "%.2f" % _times[n / 2], "%.2f" % _times[n * 95 / 100], "%.1f" % _times[n - 1], _errors.total()]
	_csv.store_line(",".join(row.map(func(v: Variant) -> String: return str(v))))
	_csv.flush()
	_times.clear()


## Listeners on the signals that outlive every scene.
static func links() -> int:
	var n := 0
	for o: Object in [Events, Settings, Save, Input]:
		for s in o.get_signal_list():
			n += o.get_signal_connection_list(s.name).size()
	return n


## Memory the system has given us, in MB (Linux only).
static func rss() -> float:
	var f := FileAccess.open("/proc/self/statm", FileAccess.READ)
	return 0.0 if f == null else float(f.get_line().get_slice(" ", 1)) * 4096.0 / 1048576.0


func _problem(s: String) -> void:
	problems.append("%.0f s, round %d: %s" % [played, rounds, s])
	print("PROBLEM ", problems[-1])


func _finish() -> void:
	var f := FileAccess.open(out + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"done": true, "played": played, "rounds": rounds, "returns": returns, "left": left, "grades": grades, "jobs": jobs, "again_s": lost_s, "counts": counts,
		"problems": problems, "errors": _errors.seen}, "\t"))
	f.close()
	for n in Node.get_orphan_node_ids().slice(0, 10):
		var o := instance_from_id(n)
		print("orphan ", o, " ", o.get_script().resource_path if o.get_script() != null else "")
	for x in DirAccess.get_files_at(Save.dir):
		DirAccess.remove_absolute(Save.dir.path_join(x))
	DirAccess.remove_absolute(Save.dir)
	get_tree().quit()
