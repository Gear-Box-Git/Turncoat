extends TestCase
## Settings survive bad files, and bindings settle clashes.

const P := "user://test_settings.cfg"
var s: Node


func _enter_tree() -> void:
	_clear()
	s = load("res://autoload/settings.gd").new()
	s.path = P
	s.load_file()


func _exit_tree() -> void:
	s.free()
	_clear()


func _clear() -> void:
	for e: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(P + e):
			DirAccess.remove_absolute(P + e)


func _put(text: String, ext := "") -> void:
	var f := FileAccess.open(P + ext, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_round_trip() -> void:
	s.set_v("text_scale", 1.4)
	s.set_v("bindings", {"jump": ["key:74", "joy:3"]})
	check(s.save_file(), "saves")
	s.values = {}
	s.load_file()
	near(s.get_v("text_scale"), 1.4, 0.001, "scale")
	eq(s.token("jump", 0), "key:74", "binding")


func test_bad_values_fall_back() -> void:
	_put("[settings]\nfov=\"wide\"\ntext_scale=9.0\nquality=-3\nvsync=1\nvol_master=nan\ndifficulty=1.0\nbindings=[1,2]\nshake=inf\n")
	s.load_file()
	eq(s.get_v("fov"), 70.0, "wrong type")
	eq(s.get_v("text_scale"), 2.0, "too big")
	eq(s.get_v("quality"), 0, "too small")
	eq(s.get_v("vsync"), true, "number for a switch")
	eq(s.get_v("vol_master"), 0.9, "nan")
	eq(s.get_v("shake"), 1.0, "inf")
	eq(s.get_v("difficulty"), 1, "whole number")
	eq(typeof(s.get_v("difficulty")), TYPE_INT, "stays an int")
	eq(s.get_v("bindings"), {}, "bindings")


func test_broken_file_uses_backup_then_defaults() -> void:
	s.set_v("fov", 80.0)
	s.save_file()
	s.save_file()
	_put("[settings\nfov==")
	s.load_file()
	eq(s.get_v("fov"), 80.0, "backup")
	_put("junk", ".bak")
	s.load_file()
	eq(s.get_v("fov"), 70.0, "defaults")


func test_objects_in_the_file_are_refused() -> void:
	_put("[settings]\nfov=Object(Node,\"script\":null)\n")
	s.load_file()
	eq(s.get_v("fov"), 70.0, "not built")


func test_unwritable_path() -> void:
	s.path = "/proc/nowhere/settings.cfg"
	check(not s.save_file(), "reports it")


func test_every_default_binding_is_sound() -> void:
	for r: Array in Bindings.LIST:
		check(r[2] != "", "%s has a key" % r[0])
	for dev in 2:
		for a in Bindings.actions():
			var t := Bindings.default_token(a, dev)
			if t != "":
				check(Bindings.to_event(t) != null, a + " makes an event")
				check(Bindings.is_for(t, dev), a + " is on the right device")
			eq(Bindings.conflicts({}, a, dev, t), [] as Array[String], a + " clashes")


func test_bindings_reach_the_input_map() -> void:
	Bindings.apply({"jump": ["key:74", "axis:5:+"]})
	var e := InputEventKey.new()
	e.physical_keycode = KEY_J
	check(InputMap.event_is_action(e, "jump"), "new key")
	e.physical_keycode = KEY_SPACE
	check(not InputMap.event_is_action(e, "jump"), "old key gone")
	Bindings.apply(Settings.get_v("bindings"))
	check(InputMap.event_is_action(e, "jump"), "back again")
	check(InputMap.event_is_action(Bindings.to_event("joy:0"), "ui_accept"), "A says yes in menus")
	check(InputMap.event_is_action(Bindings.to_event("joy:1"), "ui_cancel"), "B says no in menus")


func test_tokens_round_trip_through_events() -> void:
	for t: String in ["key:74", "mouse:4", "joy:9", "axis:4:+", "axis:0:-"]:
		var e := Bindings.to_event(t)
		if e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton:
			e.pressed = true
		eq(Bindings.from_event(e), t, "token")
	for bad: String in ["", "key", "key:x", "key:-1", "joy:900", "axis:1", "axis:1:*", "mouse:0", "pen:1"]:
		eq(Bindings.to_event(bad), null, "refuses " + bad)


func test_damaged_bindings_cannot_lock_you_out() -> void:
	var b := Bindings.sanitise({"jump": ["joy:0", "joy:0"], "run": ["key:82"], "pause": ["", ""], "mark": ["key:71", ""], "dance": ["key:1", ""]})
	eq(b.keys(), ["mark"], "only the sound one stays")
	eq(Bindings.token(b, "pause", 0), "key:%d" % KEY_ESCAPE, "pause is always there")


func test_pad_families() -> void:
	eq(s.pad_family("Sony DualSense Wireless Controller"), s.Device.PLAYSTATION, "ps")
	eq(s.pad_family("Xbox Series Controller"), s.Device.XBOX, "xbox")
	eq(s.pad_family("Some pad"), s.Device.XBOX, "unknown")
	s.set_v("pad_glyphs", 2)
	eq(s.pad_family("Xbox Series Controller"), s.Device.PLAYSTATION, "chosen")
