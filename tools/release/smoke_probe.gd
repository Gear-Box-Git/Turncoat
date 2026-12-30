extends Node
## Rides along with an exported game and tries it out. smoke.py starts it by
## putting an override.cfg beside a copy of the game, so the build that ships
## carries no test code. Writes what it found to --out as JSON.
##   --phase=boot | again | files | job | picture   --out=<file>

const TITLE := "res://ui/title.tscn"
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
		_: problems.append("no such phase")
	for e in _errors.seen:
		problems.append("error: " + e)
	var f := FileAccess.open(opt.out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"ok": problems.is_empty(), "problems": problems.slice(0, 40), "facts": facts}, "\t"))
	f.close()
	get_tree().quit()


func _want(ok: bool, what: String) -> void:
	if not ok:
		problems.append(what)


func _title(limit := 60.0) -> void:
	var t0 := Time.get_ticks_msec()
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != TITLE:
		if Time.get_ticks_msec() - t0 > limit * 1000.0:
			problems.append("the title screen did not come up")
			return
		await get_tree().process_frame
	facts.title_ms = Time.get_ticks_msec()
	for i in 30:
		await get_tree().process_frame


func _save() -> Node:
	return get_node("/root/Save")


## First start on a computer that never had the game.
func _boot() -> void:
	await _title()
	_want(not _save().data.started, "a new player already has a save")
	_save().data.unlocked = 3
	_want(_save().save_game(), "could not save: " + _save().last_error)


## Second start: what was saved is there.
func _again() -> void:
	await _title()
	_want(int(_save().data.unlocked) == 3, "the save from the first start was not read back")
	_want(not _save().recovered_from_backup and not _save().lost, "the save was damaged")


## Everything in the pack opens.
func _files() -> void:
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
	var def: Dictionary = load("res://missions/mission_def.gd").all()[0]
	var p: Node = load("res://missions/play.gd").new()
	p.cfg = {"job": def.id, "day": 0, "quiet": true, "bot": true, "route": def.routes[0].id}.merged(more)
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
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
