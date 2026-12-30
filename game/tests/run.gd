extends SceneTree
## Headless test runner.
##   godot --headless --path game -s res://tests/run.gd -- [filter] [--shard=i/n]
## Finds tests/unit and tests/sim `test_*.gd`; each is a Node with test_* methods.
## A method may be async. Failures are recorded through check()/eq() on TestCase.

## Counts GDScript errors: a test that stops half way must not pass.
class ScriptErrors extends Logger:
	var seen: Array[String] = []

	func _log_error(_f: String, file: String, line: int, code: String, why: String, _n: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
		if type == Logger.ERROR_TYPE_SCRIPT:
			seen.append("script error: %s (%s:%d)" % [why if why != "" else code, file, line])

var _errors := ScriptErrors.new()


func _initialize() -> void:
	OS.add_logger(_errors)
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var filter := ""
	var shard := [0, 1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shard="):
			var s := a.trim_prefix("--shard=").split("/")
			shard = [int(s[0]), int(s[1])]
		else:
			filter = a
	var jobs := []
	for dir: String in ["res://tests/unit", "res://tests/sim"]:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for f in DirAccess.get_files_at(dir):
			if f.begins_with("test_") and f.ends_with(".gd"):
				jobs.append(dir + "/" + f)
	jobs.sort()
	var passed := 0
	var failed := 0
	var idx := -1
	for path: String in jobs:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			printerr("FAIL load ", path)
			failed += 1
			continue
		for m in script.get_script_method_list():
			var n: String = m.name
			if not n.begins_with("test_"):
				continue
			if filter != "" and not (path + "::" + n).contains(filter):
				continue
			idx += 1
			if idx % int(shard[1]) != int(shard[0]):
				continue
			_clean()
			var t: TestCase = script.new()
			root.add_child(t)
			var t0 := Time.get_ticks_msec()
			_errors.seen.clear()
			await t.call(n)
			t.failures.append_array(_errors.seen.duplicate())
			var ms := Time.get_ticks_msec() - t0
			if t.failures.is_empty() and t.checks > 0:
				passed += 1
				print("ok   ", path.get_file(), "::", n, " (", ms, " ms)")
			else:
				failed += 1
				print("FAIL ", path.get_file(), "::", n, " (", ms, " ms)")
				for x in t.failures:
					print("     ", x)
				if t.checks == 0:
					print("     no checks ran")
			t.queue_free()
			await process_frame
	print("\n", passed, " passed, ", failed, " failed")
	quit(1 if failed > 0 or passed == 0 else 0)


## Shared state from one test must not reach the next.
func _clean() -> void:
	var game := root.get_node("Game")
	for k: String in ["player", "city", "mission", "tools"]:
		game.set(k, null)
	game.set("raining", false)
	game.set("suspicion", Suspicion.new())
	var settings := root.get_node("Settings")
	settings.set("pad_id", 0)
	settings.call("_set_device", 0) # the keyboard
	Engine.time_scale = 1.0
	paused = false
