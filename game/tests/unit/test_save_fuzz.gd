extends TestCase
## Whatever happens to the files, a good save is never lost in silence.

const DIR := "user://test_save_fuzz"
const FILE := DIR + "/save.json"
const ROUNDS := 400
var s: Node
var rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	rng.seed = 20
	_clear()
	DirAccess.make_dir_recursive_absolute(DIR)
	s = _copy()


func _exit_tree() -> void:
	SaveNotice.reset()
	_clear()


## Another running copy of the game, as far as saves go.
func _copy() -> Node:
	var n: Node = load("res://autoload/save.gd").new()
	n.set_process(false)
	add_child(n)
	n.dir = DIR
	n.slot = 0
	n.load_game()
	return n


func _clear() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
		DirAccess.remove_absolute(DIR)


func _put(p: String, raw: PackedByteArray) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(raw)
	f.close()


func _files(part: String) -> int:
	return Array(DirAccess.get_files_at(DIR)).filter(func(f: String) -> bool: return f.contains(part)).size()


func _damage(raw: PackedByteArray) -> PackedByteArray:
	raw = raw.duplicate()
	match rng.randi() % 5:
		0: raw.resize(rng.randi() % raw.size()) # cut short
		1:
			for i in rng.randi_range(1, 8):
				raw[rng.randi() % raw.size()] = rng.randi() % 256
		2: # a block of nothing, as after a power cut
			var at := rng.randi() % raw.size()
			for i in range(at, mini(raw.size(), at + 64)):
				raw[i] = 0
		3: raw = raw.slice(rng.randi_range(1, raw.size() - 1)) # the beginning is gone
		4: raw.append_array(raw.slice(rng.randi() % raw.size())) # longer than it was
	return raw


func test_any_damage_is_noticed() -> void:
	s.data.checkpoint = {"job": "first_wash", "day": 0, "at": Transform3D(Basis(), Vector3(1, 2, 3)), "stage": 1}
	s.data.unlocked = 4
	s.save_game()
	s.data.unlocked = 5
	s.save_game()
	var good := FileAccess.get_file_as_bytes(FILE)
	var older := FileAccess.get_file_as_bytes(FILE + ".bak")
	var silent := 0
	for i in ROUNDS:
		var both := i % 4 == 0
		var raw := _damage(good)
		_put(FILE, raw)
		_put(FILE + ".bak", _damage(older) if both else older)
		s.load_game()
		var whole: bool = s.data.unlocked == 5
		var told: bool = (s.recovered_from_backup and s.data.unlocked == 4) or s.lost
		if not whole and not told or (not both and s.lost):
			silent += 1
	eq(silent, 0, "damage that went unsaid")


## Dies after any number of steps of a save: what was there before, or after.
func test_death_at_every_step_of_a_save() -> void:
	s.data.unlocked = 2
	s.save_game()
	s.data.unlocked = 3
	s.save_game()
	var a := FileAccess.get_file_as_bytes(FILE + ".bak")
	var b := FileAccess.get_file_as_bytes(FILE)
	s.data.unlocked = 4
	s.save_game()
	var c := FileAccess.get_file_as_bytes(FILE)
	var tmp := SafeFile.temp(FILE)
	var btmp := SafeFile.temp(FILE + ".bak")
	var half := func(r: PackedByteArray) -> PackedByteArray: return r.slice(0, r.size() / 2)
	var none := PackedByteArray()
	## [main, backup, temporary, temporary backup, unlocked]
	for w: Array in [[b, a, none, none, 3], [b, a, half.call(c), none, 3], [b, a, c, none, 3], [b, a, c, half.call(b), 3],
			[b, a, c, b, 3], [b, b, c, none, 3], [c, b, none, none, 4]]:
		_clear()
		DirAccess.make_dir_recursive_absolute(DIR)
		for i in 4:
			if not w[i].is_empty():
				_put([FILE, FILE + ".bak", tmp, btmp][i], w[i])
		s.load_game()
		eq([s.data.unlocked, s.lost, s.recovered_from_backup], [w[4], false, false], "step")
		s.data.unlocked = 9
		check(s.save_game(), "and saves again")
		s.load_game()
		eq(s.data.unlocked, 9, "over what was left")


func test_two_copies_do_not_overwrite_each_other() -> void:
	s.data.unlocked = 2
	s.save_game()
	var other := _copy()
	other.data.unlocked = 6
	check(other.save_game(), "the other copy goes on")
	var said := [""]
	s.save_failed.connect(func(why: String) -> void: said[0] = why)
	s.data.unlocked = 3
	check(not s.save_game(), "this one is behind and holds back")
	check(s.overtaken and said[0].contains("Another copy"), "and says why")
	check(other.save_game(), "the other one still may")
	s.load_game()
	eq([s.data.unlocked, s.overtaken], [6, false], "loading again takes up its progress")
	s.data.unlocked = 7
	check(s.save_game(), "and may save from there")
	check(not other.save_game(), "now the other is behind")
	other.wipe()
	other.load_game()
	eq(other.data.unlocked, 1, "a new game was asked for")


func test_every_newer_or_damaged_file_is_kept() -> void:
	for i in 3:
		var body := JSON.stringify({"version": 99, "unlocked": 3 + i})
		_put(FILE, JSON.stringify({"sum": body.sha256_text(), "body": body}).to_utf8_buffer())
		s.load_game()
		check(s.from_newer and s.kept, "kept")
		s.load_game()
		s.save_game()
	eq(_files(".newer"), 3, "one copy of each")
	for i in 12:
		_put(FILE, ("junk %d" % i).to_utf8_buffer())
		s.load_game()
		check(s.kept, "kept")
	eq(_files(".corrupt"), SafeFile.KEEPS, "but not without end")


## Cannot be tried as root, who may open anything.
func test_a_save_that_cannot_be_opened_is_put_aside() -> void:
	s.data.unlocked = 7
	s.save_game()
	s.save_game()
	for e: String in ["", ".bak"]:
		FileAccess.set_unix_permissions(FILE + e, 0)
	if not SafeFile.locked(FILE):
		check(true)
		return
	s.load_game()
	check(s.lost and not s.kept, "says so, and does not claim a copy")
	check(s.save_game(), "play goes on")
	eq(_files(".locked"), 2, "both old files are still there")
	FileAccess.set_unix_permissions(FILE + ".locked", 0x180)
	DirAccess.rename_absolute(FILE + ".locked", FILE)
	s.load_game()
	eq(s.data.unlocked, 7, "and good")


func test_leftovers_go_after_a_while() -> void:
	_put(FILE + ".999999.tmp", "x".to_utf8_buffer())
	_put(FILE + ".999998.tmp", "x".to_utf8_buffer())
	if OS.execute("touch", ["-d", "2 hours ago", ProjectSettings.globalize_path(FILE + ".999998.tmp")]) != 0:
		check(true)
		return
	s.load_game()
	check(FileAccess.file_exists(FILE + ".999999.tmp"), "somebody may still be writing this")
	check(not FileAccess.file_exists(FILE + ".999998.tmp"), "nobody this")


func test_ghosts_go_with_their_game() -> void:
	s.save_game()
	for f: String in ["ghost_0_first_wash_0.dat", "ghost_1_first_wash_0.dat"]:
		_put(DIR.path_join(f), "x".to_utf8_buffer())
	s.wipe()
	eq([_files("ghost_0"), _files("ghost_1")], [0, 1], "a new game has no rival from the old one")
	s.erase_slot(1)
	eq(_files("ghost_1"), 0, "nor has an erased one")


func test_closing_the_window_saves() -> void:
	var was := get_tree().current_scene
	var hub := Node.new()
	hub.scene_file_path = "res://hub/laundry.tscn"
	get_tree().root.add_child(hub)
	get_tree().current_scene = hub
	s.data.heard = ["welcome"]
	s.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	check(not FileAccess.file_exists(FILE), "no game begun, nothing to save")
	s.data.started = true
	s.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	s.load_game()
	eq(s.data.heard, ["welcome"], "kept")
	get_tree().current_scene = was
	hub.queue_free()


func test_notice_follows_the_slot() -> void:
	SaveNotice.reset()
	var was := [Save.dir, Save.slot, Save.data, Settings.path]
	Settings.path = DIR + "/settings.cfg"
	Save.dir = DIR
	s.slot = 1
	s.data.unlocked = 4
	s.save_game()
	s.save_game()
	_put(DIR + "/save_2.json", "{".to_utf8_buffer())
	var p := Title.Page.new()
	add_child(p)
	p._slots(false)
	await get_tree().process_frame
	p._chosen(1, false)
	check(p.child.child is UiDialog, "the repaired slot says so before play")
	check(not is_instance_valid(Loading.instance), "and waits to be read")
	p.queue_free()
	await get_tree().process_frame
	Save.dir = was[0]
	Save.slot = was[1]
	Save.data = was[2]
	Save.recovered_from_backup = false
	Settings.values.save_slot = was[1]
	Settings.path = was[3]


func test_settings_with_endless_brackets() -> void:
	var c: Node = load("res://autoload/settings.gd").new()
	c.path = DIR + "/deep.cfg"
	c.set_v("fov", 80.0)
	c.save_file()
	c.save_file()
	for open: String in ["[", "{1:", "Array("]:
		_put(c.path, ("[settings]\nbindings=" + open.repeat(100000)).to_utf8_buffer())
		c.load_file()
		eq(c.get_v("fov"), 80.0, "from the backup, and still running")
	c.free()


func test_settings_that_cannot_be_saved_say_so() -> void:
	var c: Node = load("res://autoload/settings.gd").new()
	c.path = "/proc/nowhere/settings.cfg"
	var said := [""]
	c.save_failed.connect(func(why: String) -> void: said[0] = why)
	check(not c.save_file() and said[0] != "", "told")
	c.free()


## Random files that a player could have: never a script error, always in range.
func test_settings_fuzz() -> void:
	var c: Node = load("res://autoload/settings.gd").new()
	c.path = DIR + "/fuzz.cfg"
	c.set_v("bindings", {"jump": ["key:74", "joy:3"]})
	c.save_file()
	var good := FileAccess.get_file_as_bytes(c.path)
	for i in 150:
		_put(c.path, _damage(good))
		c.load_file()
		for k: String in c.DEFAULTS:
			if typeof(c.values[k]) != typeof(c.DEFAULTS[k]) or c.clean(k, c.values[k]) != c.values[k]:
				check(false, "%s became %s" % [k, c.values[k]])
	check(c.values.size() == c.DEFAULTS.size(), "all there")
	c.free()
