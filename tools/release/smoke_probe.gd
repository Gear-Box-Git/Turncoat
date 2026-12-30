extends Node
## Rides along with an exported game and tries it out. smoke.py starts it by
## putting an override.cfg beside a copy of the game, so the build that ships
## carries no test code. Writes what it found to --out as JSON.
##   --phase=boot | again | files | job | picture | quit   --out=<file>

const TITLE := "res://ui/title.tscn"
const FIRST_RUN := "res://ui/first_run.tscn"
const SKIP := ["override.cfg"]


class Errors extends Logger:
	var seen: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(_f: String, file: String, line: int, code: String, why: String, _n: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
		if type != Logger.ERROR_TYPE_WARNING:
			_lock.lock()
			seen.append("%s (%s:%d)" % [why if why != "" else code, file, line])
			_lock.unlock()

var opt := {}
var problems: Array[String] = []
var facts := {}
var _errors := Errors.new()


func _init() -> void:
	OS.add_logger(_errors)


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		opt[a.trim_prefix("--").get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_run.call_deferred()


func _run() -> void:
	facts = {"version": ProjectSettings.get_setting("application/config/version"), "template": OS.has_feature("template"),
		"debug": OS.is_debug_build(), "user_dir": OS.get_user_data_dir(), "os": OS.get_name(), "arch": Engine.get_architecture_name()}
	match opt.phase:
		"boot": await _boot()
		"again": await _again()
		"files": await _files()
		"job": await _job()
		"picture": await _picture()
		"quit": await _quit()
		_: problems.append("no such phase")
	for e in _errors.seen:
		problems.append("error: " + e)
	var f := FileAccess.open(opt.out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"ok": problems.is_empty(), "problems": problems.slice(0, 40), "facts": facts}, "\t"))
	f.close()
	print("PROBE LEAVES") # smoke.py reads what the log says after this
	_leave()


func _want(ok: bool, what: String) -> void:
	if not ok:
		problems.append(what)


func _scene() -> String:
	return get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""


## Waits for the title. The first-run pages may come before it only on a new
## computer, and there they must.
func _title(limit := 60.0, new_computer := false) -> void:
	var t0 := Time.get_ticks_msec()
	var asked := false
	while _scene() != TITLE:
		if _scene() == FIRST_RUN and not asked:
			asked = true
			_want(new_computer, "the first-run pages came back")
			facts.first_run_ms = Time.get_ticks_msec()
			await _first_run()
		if Time.get_ticks_msec() - t0 > limit * 1000.0:
			problems.append("the title screen did not come up; stopped at " + _scene())
			return
		await get_tree().process_frame
	_want(asked or not new_computer, "a new computer was not shown the first-run pages")
	if not asked:
		facts.title_ms = Time.get_ticks_msec()
	if opt.phase != "quit": # the builder may be done by then
		await _frames(30)


## Through the pages by keyboard, as a new player would: Next is ready to press,
## so up to the size, make the words one step bigger, then down again on each page.
func _first_run() -> void:
	await _frames(10)
	_want(_focused() == "Next", "the first page does not start on Next")
	for i in 4: # the size is the top row
		await _key(KEY_UP)
	await _key(KEY_RIGHT)
	_want(_text_scale() != _settings().DEFAULTS.text_scale, "the right arrow did not change the text size")
	var pages := 0
	while _scene() == FIRST_RUN and pages < 10:
		var on := ""
		for i in 40:
			on = _focused()
			if on in ["Next", "Start"]:
				break
			await _key(KEY_RIGHT if on == "Back" else KEY_DOWN)
		if on not in ["Next", "Start"]:
			problems.append("page %d of the first run: the arrow keys do not reach Next" % (pages + 1))
			return
		pages += 1
		await _key(KEY_ENTER)
		await _frames(5)
	facts.first_run_pages = pages
	_want(_scene() != FIRST_RUN, "the first-run pages do not end")


func _focused() -> String:
	var b := get_viewport().gui_get_focus_owner() as Button
	return b.text if b != null else ""


func _key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _settings() -> Node:
	return get_node("/root/Settings")


func _text_scale() -> float:
	return float(_settings().get_v("text_scale"))


func _save() -> Node:
	return get_node("/root/Save")


## First start on a computer that never had the game.
func _boot() -> void:
	await _title(60.0, true)
	_want(not _save().data.started, "a new player already has a save")
	_save().data.unlocked = 3
	_want(_save().save_game(), "could not save: " + _save().last_error)


## Second start: straight to the title, and what was saved is there.
func _again() -> void:
	await _title()
	_want(_text_scale() != _settings().DEFAULTS.text_scale, "the text size from the first start was not kept")
	_want(int(_save().data.unlocked) == 3, "the save from the first start was not read back")
	_want(not _save().recovered_from_backup and not _save().lost, "the save was damaged")


## The title builds its city on a thread and waits for it when it goes. Nothing
## here may load meanwhile: headless Godot breaks when two threads make
## textures, meshes or materials at once.
func _leave_title() -> void:
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
	await _frames(3)


## Everything in the pack opens.
func _files() -> void:
	await _title()
	await _leave_title()
	var todo: Array[String] = ["res://"]
	var n := 0
	while not todo.is_empty():
		var dir: String = todo.pop_back()
		for f in ResourceLoader.list_directory(dir):
			var p := dir.path_join(f)
			if f.ends_with("/"):
				todo.append(p.trim_suffix("/"))
				_want(p != "res://tests/", "the tests were packed")
			elif f not in SKIP and ResourceLoader.exists(p):
				n += 1
				_want(ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE) != null, "cannot open " + p)
		await get_tree().process_frame
	facts.files = n
	_want(n > 300, "only %d files in the pack" % n)


func _play(more := {}) -> Node:
	await _leave_title()
	var def: Dictionary = load("res://missions/mission_def.gd").all()[0]
	var p: Node = load("res://missions/play.gd").new()
	p.cfg = {"job": def.id, "day": 0, "quiet": true, "bot": true, "route": def.routes[0].id}.merged(more)
	get_tree().root.add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	return p


## The first job from beginning to end, played by the route bot.
func _job() -> void:
	await _title()
	var p: Node = await _play({"light": true})
	while not p.runner.finished and p.bot.gave_up == "" and p.runner.time < 700.0:
		await get_tree().physics_frame
	facts.job = p.def.id
	facts.job_seconds = snappedf(p.runner.time, 0.1)
	_want(p.runner.finished, "the first job was not finished: %s %s" % [p.bot.gave_up, " / ".join(p.bot.trace.slice(-6))])
	p.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## The title and the city are drawn, not blank.
func _picture() -> void:
	await _title(180.0)
	facts.gpu = RenderingServer.get_video_adapter_name()
	await _shot("title")
	var p: Node = await _play({"bot": false})
	for i in 8:
		await get_tree().process_frame
	await _shot("city")
	p.queue_free()
	await get_tree().process_frame


## Leave the game while the title's builder thread is at work, which it only is
## in a window. --way: the menu's own "button", the "window" being closed, or the
## "engine" stopping. smoke.py reads how that went from the log.
func _quit() -> void:
	await _title(180.0)
	facts.gpu = RenderingServer.get_video_adapter_name()
	facts.driver = RenderingServer.get_current_rendering_driver_name()
	var t0 := Time.get_ticks_msec()
	while not _building() and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	_want(_building(), "the title never built its city on a thread, so quitting then was not tried")


func _leave() -> void:
	match opt.get("way", "engine"):
		"button": _builder().quit()
		"window":
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
			if get_tree().auto_accept_quit:
				get_tree().quit()
		_: get_tree().quit()


## Loading.Builder where there is one, or else the title's own.
func _builder() -> Object:
	var shared: Variant = load("res://ui/loading.gd").get_script_constant_map().get("Builder")
	return shared if shared != null else get_tree().current_scene.live


func _building() -> bool:
	var b: Variant = _builder()
	if b is GDScript:
		return b.busy() and b.line[0].at_work()
	return b != null and b._at_work()


func _shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png(str(opt.out).get_base_dir().path_join(what + ".png"))
	im.resize(64, 36, Image.INTERPOLATE_BILINEAR)
	var seen := {}
	for y in 36:
		for x in 64:
			var c := im.get_pixel(x, y)
			seen[Vector3i(int(c.r * 16), int(c.g * 16), int(c.b * 16))] = true
	facts[what + "_colours"] = seen.size()
	_want(seen.size() > 12, "the %s picture is blank" % what)
