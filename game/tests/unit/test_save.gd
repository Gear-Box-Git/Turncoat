extends TestCase
## Saves: atomic, checked, backed up, migrated, and never fatal.

const DIR := "user://test_save"
var s: Node


func _enter_tree() -> void:
	_clear(DIR)
	DirAccess.make_dir_recursive_absolute(DIR)
	s = load("res://autoload/save.gd").new()
	s.set_process(false)
	add_child(s)
	s.dir = DIR
	s.slot = 0
	s.load_game()


func _exit_tree() -> void:
	_clear(DIR)


func _clear(d: String) -> void:
	if DirAccess.dir_exists_absolute(d):
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(f))
		DirAccess.remove_absolute(d)


func _put(file: String, text: String) -> void:
	var f := FileAccess.open(DIR.path_join(file), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _wrap(body: Dictionary) -> String:
	var b := JSON.stringify(body)
	return JSON.stringify({"sum": b.sha256_text(), "body": b})


func test_round_trip() -> void:
	s.data.unlocked = 4
	s.data.tools = ["flask"]
	s.data.mixes = [Dye.PURPLE]
	s.data.checkpoint = {"pos": Vector3(1.5, 2, -3), "at": Transform3D.IDENTITY, "coat": {"dye": 3}, "step": 2}
	s.record_job("purple_room", "Monday", 61.25, true, "roof")
	check(s.save_game(), "saves")
	s.data = s.FRESH.duplicate(true)
	s.load_game()
	eq(s.data.unlocked, 4, "unlocked")
	eq(s.data.mixes, [Dye.PURPLE], "mixes stay whole numbers")
	eq(s.data.checkpoint.pos, Vector3(1.5, 2, -3), "vectors survive")
	eq(typeof(s.data.checkpoint.step), TYPE_INT, "ints survive")
	near(s.data.jobs.purple_room.best.Monday, 61.25, 0.001, "best")
	check(s.data.jobs.purple_room.unseen, "unseen")
	check(not s.recovered_from_backup and not s.lost, "clean")


func test_corrupt_file_uses_backup() -> void:
	s.data.unlocked = 2
	s.save_game()
	s.data.unlocked = 3
	s.save_game()
	for bad: String in ["", "{", "[]", "{\"sum\":\"x\",\"body\":\"{}\"}", "{\"sum\":3,\"body\":\"{}\"}", "\u0001\u0002 nonsense"]:
		_put("save.json", bad)
		s.load_game()
		check(s.recovered_from_backup, "recovered from %s" % bad.c_escape())
		eq(s.data.unlocked, 2, "older progress")
	check(FileAccess.file_exists(DIR + "/save.json.corrupt"), "damaged file kept")
	s.data.unlocked = 5
	check(s.save_game(), "saves over the damage")
	s.load_game()
	eq(s.data.unlocked, 5, "healthy again")
	_put("save.json", "{")
	s.load_game()
	eq(s.data.unlocked, 2, "damage never replaced the good backup")


func test_flipped_byte_is_noticed() -> void:
	s.data.unlocked = 7
	s.save_game()
	s.save_game()
	var t := FileAccess.get_file_as_string(DIR + "/save.json")
	_put("save.json", t.replace("\\\"unlocked\\\":7", "\\\"unlocked\\\":9"))
	check(FileAccess.get_file_as_string(DIR + "/save.json") != t, "changed")
	s.load_game()
	eq(s.data.unlocked, 7, "tampered file refused")
	check(s.recovered_from_backup, "from backup")


func test_missing_main_file_uses_backup() -> void:
	s.data.unlocked = 6
	s.save_game()
	s.save_game()
	DirAccess.remove_absolute(DIR + "/save.json")
	s.load_game()
	eq(s.data.unlocked, 6, "backup found")


func test_both_copies_gone_bad() -> void:
	s.save_game()
	s.save_game()
	_put("save.json", "x")
	_put("save.json.bak", "y")
	s.load_game()
	check(s.lost, "says so")
	eq(s.data.unlocked, 1, "fresh")
	check(s.save_game(), "can go on")


func test_bad_types_and_ranges() -> void:
	_put("save.json", _wrap({"version": 2, "unlocked": "many", "delivered": "all", "tools": ["flask", 4, "crown"],
		"mixes": ["purple", 5.0, 1, 99, null], "jobs": {"a": 3, "b": {"best": {"Monday": -4, "Tuesday": 12.5}, "done": 1, "routes": [1, "roof", "roof"]}},
		"checkpoint": [1], "seen_intro": "yes", "played": -5, "extra": true}))
	s.load_game()
	eq(s.data.unlocked, 1, "unlocked")
	eq(s.data.delivered, [], "delivered")
	eq(s.data.tools, ["flask"], "tools")
	eq(s.data.mixes, [Dye.PURPLE, Dye.GREEN], "mixes")
	eq(s.data.jobs.keys(), ["b"], "jobs")
	eq(s.data.jobs.b, {"best": {"Tuesday": 12.5}, "unseen": false, "routes": ["roof"], "done": false}, "job")
	eq(s.data.checkpoint, {}, "checkpoint")
	eq(s.data.seen_intro, false, "flag")
	eq(s.data.played, 0.0, "played")
	check(not s.data.has("extra"), "unknown keys dropped")
	_put("save.json", _wrap({"version": 2, "unlocked": 1e300}))
	s.load_game()
	eq(s.data.unlocked, 10, "clamped")


func test_version_one_is_migrated() -> void:
	_put("save.json", _wrap({"version": 1, "unlocked": 3, "seen_intro": true, "delivered": ["first"], "tools": [], "mixes": [],
		"jobs": {"first": {"best": {"Monday": 80}, "unseen": false, "routes": [], "done": true}}, "checkpoint": {"step": 2}, "coat_lesson": true}))
	s.load_game()
	eq(s.data.version, s.VERSION, "version")
	eq(s.data.unlocked, 3, "progress kept")
	check(s.data.started, "counts as begun")
	eq(int(s.data.checkpoint.step), 2, "checkpoint kept")
	check(s.save_game(), "saves as new")
	s.load_game()
	eq(int(s.data.checkpoint.step), 2, "and reads back")


## A file exactly as version 2 wrote it, before the coat and flask were kept.
func test_version_two_is_migrated() -> void:
	_put("save.json", _wrap({"version": 2, "unlocked": 4, "seen_intro": false, "delivered": ["before_noon"], "tools": ["flask"], "mixes": [5],
		"jobs": {"before_noon": {"best": {"Thursday": 95.5}, "unseen": true, "routes": ["over"], "done": true}},
		"checkpoint": JSON.from_native({"job": "swinging_crane", "at": Transform3D(Basis(), Vector3(1, 2, 3))}),
		"coat_lesson": false, "played": 812.5, "stamp": 1700000000, "started": true, "heard": ["welcome"]}))
	s.load_game()
	check(not s.lost and not s.recovered_from_backup and not s.from_newer, "read as it is")
	eq(s.data.version, s.VERSION, "version")
	eq([s.data.unlocked, s.data.tools, s.data.mixes, s.data.heard], [4, ["flask"], [Dye.GREEN], ["welcome"]], "progress kept")
	eq(s.data.jobs.before_noon.best, {"Thursday": 95.5}, "times kept")
	eq(s.data.checkpoint.at, Transform3D(Basis(), Vector3(1, 2, 3)), "safe point kept")
	eq([s.data.coat, s.data.flask], [Dye.YELLOW, Dye.YELLOW], "first values")
	s.data.coat = Dye.NONE
	s.data.flask = Dye.BLUE
	check(s.save_game(), "saves as new")
	s.load_game()
	eq([s.data.coat, s.data.flask], [Dye.NONE, Dye.BLUE], "and reads back")


func test_bad_coat_or_flask_still_loads() -> void:
	for bad: Variant in [null, "blue", -1, 99, Dye.PURPLE, [], {}, true]:
		_put("save.json", _wrap({"version": 3, "unlocked": 5, "coat": bad, "flask": bad}))
		s.load_game()
		eq([s.data.unlocked, s.data.coat, s.data.flask], [5, Dye.YELLOW, Dye.YELLOW], "with %s" % [bad])
	_put("save.json", _wrap({"version": 3, "unlocked": 5, "flask": Dye.NONE}))
	s.load_game()
	eq([s.data.unlocked, s.data.coat, s.data.flask], [5, Dye.YELLOW, Dye.YELLOW], "missing, or an empty flask")


func test_newer_version_is_kept_aside() -> void:
	_put("save.json", _wrap({"version": 99, "unlocked": 8, "future": 1}))
	s.load_game()
	check(s.from_newer, "noticed")
	eq(s.data.unlocked, 8, "what is known is used")
	check(FileAccess.file_exists(DIR + "/save.json.newer"), "copy kept")


func test_no_folder_to_write_to() -> void:
	var said := [""]
	s.save_failed.connect(func(why: String) -> void: said[0] = why)
	s.dir = "/proc/no_such_place"
	check(not s.save_game(), "reports failure")
	check(said[0] != "", "says why")
	s.dir = DIR.path_join("missing")
	check(not s.save_game(), "missing folder")
	s.data.unlocked = 4
	eq(s.data.unlocked, 4, "play goes on")


func test_full_disk_keeps_the_old_save() -> void:
	s.data.unlocked = 3
	s.save_game()
	if not FileAccess.file_exists("/dev/full"):
		check(true)
		return
	## every write to /dev/full fails the way a full disk does
	var real := ProjectSettings.globalize_path(DIR)
	OS.execute("ln", ["-sf", "/dev/full", SafeFile.temp(real.path_join("save.json"))])
	s.data.unlocked = 9
	check(not s.save_game(), "reports failure")
	s.load_game()
	eq(s.data.unlocked, 3, "old save untouched")
	check(s.save_game(), "works once there is room")
	OS.execute("ln", ["-sf", "/dev/full", SafeFile.temp(real.path_join("save.json.bak"))])
	s.data.unlocked = 9
	check(not s.save_game(), "backup step can fail too")
	s.load_game()
	eq(s.data.unlocked, 3, "still untouched")


func test_leftover_half_written_file_is_ignored() -> void:
	s.data.unlocked = 5
	s.save_game()
	_put("save.json.tmp", "{\"sum\":\"")
	s.load_game()
	eq(s.data.unlocked, 5, "main file wins")
	check(not s.recovered_from_backup, "nothing to report")


func test_slots_are_separate() -> void:
	s.data.unlocked = 2
	s.save_game()
	s.slot = 1
	s.load_game()
	eq(s.data.unlocked, 1, "slot 2 is fresh")
	check(not s.slot_info(1).used, "and unused")
	s.data.unlocked = 7
	s.save_game()
	eq(s.slot_info(0).unlocked, 2, "slot 1 kept")
	eq(s.slot_info(1).unlocked, 7, "slot 2 kept")
	s.erase_slot(1)
	check(not s.slot_info(1).used, "erased")
	check(s.slot_info(0).used, "only that one")


func test_record_job_reports_bests() -> void:
	eq(s.record_job("a", "Monday", 50.0, false, "roof"), {"best": true, "unseen": false, "route": true}, "first")
	eq(s.record_job("a", "Monday", 60.0, true, "roof"), {"best": false, "unseen": true, "route": false}, "second")
	near(s.data.jobs.a.best.Monday, 50.0, 0.001, "keeps the best")
