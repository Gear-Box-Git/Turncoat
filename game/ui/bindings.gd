class_name Bindings
extends RefCounted
## Input actions, their default bindings and the text form they are saved in.
## A token is "key:<physical keycode>", "mouse:<button>", "joy:<button>" or
## "axis:<axis>:<+|->". Each action has one keyboard/mouse and one pad token.

enum { KB, PAD }

## [action, label, keyboard/mouse, pad, group]
const LIST := [
	["move_forward", "Move forward", "key:87", "axis:1:-", "Moving"],
	["move_back", "Move back", "key:83", "axis:1:+", "Moving"],
	["move_left", "Move left", "key:65", "axis:0:-", "Moving"],
	["move_right", "Move right", "key:68", "axis:0:+", "Moving"],
	["run", "Run and climb", "key:4194325", "axis:5:+", "Moving"],
	["jump", "Jump", "key:32", "joy:0", "Moving"],
	["slide", "Slide", "key:4194326", "axis:4:+", "Moving"],
	["let_go", "Let go / bow", "key:81", "joy:1", "Moving"],
	["walk", "Walk gently", "key:4194328", "", "Moving"],
	["interact", "Use / cut a line", "key:69", "joy:2", "Doing"],
	["look_closer", "Look closer", "mouse:2", "axis:4:+", "Doing"],
	["mark", "Mark a cloth", "key:70", "joy:3", "Doing"],
	["look_back", "Look back", "key:67", "joy:9", "Doing"],
	["tool_flask", "Dye flask", "key:49", "joy:11", "Doing"],
	["tool_hook", "Line hook", "key:50", "joy:13", "Doing"],
	["tool_wax", "Rain wax", "key:51", "joy:14", "Doing"],
	["look_up", "Look up", "key:4194320", "axis:3:-", "Looking"],
	["look_down", "Look down", "key:4194322", "axis:3:+", "Looking"],
	["look_left", "Look left", "key:4194319", "axis:2:-", "Looking"],
	["look_right", "Look right", "key:4194321", "axis:2:+", "Looking"],
	["pause", "Pause", "key:4194305", "joy:6", "Looking"],
]
## Pairs that never apply at the same moment, so they may share a button.
const SHARED := [["slide", "look_closer"]]
const DEADZONE := 0.2


static func actions() -> Array[String]:
	var out: Array[String] = []
	for r: Array in LIST:
		out.append(r[0])
	return out


static func row(action: String) -> Array:
	for r: Array in LIST:
		if r[0] == action:
			return r
	return []


static func default_token(action: String, dev: int) -> String:
	var r := row(action)
	return "" if r.is_empty() else str(r[2 + dev])


## `custom` is the saved dictionary: {action: [kb_token, pad_token]}.
static func token(custom: Dictionary, action: String, dev: int) -> String:
	var c: Variant = custom.get(action)
	if c is Array and c.size() == 2 and c[dev] is String:
		return c[dev]
	return default_token(action, dev)


static func with_token(custom: Dictionary, action: String, dev: int, tok: String) -> Dictionary:
	var out := custom.duplicate(true)
	var pair := [token(custom, action, KB), token(custom, action, PAD)]
	pair[dev] = tok
	if pair[KB] == default_token(action, KB) and pair[PAD] == default_token(action, PAD):
		out.erase(action)
	else:
		out[action] = pair
	return out


static func may_share(a: String, b: String) -> bool:
	for p: Array in SHARED:
		if p.has(a) and p.has(b):
			return true
	return false


## Other actions already using `tok` that would clash with `action`.
static func conflicts(custom: Dictionary, action: String, dev: int, tok: String) -> Array[String]:
	var out: Array[String] = []
	if tok == "":
		return out
	for a in actions():
		if a != action and token(custom, a, dev) == tok and not may_share(a, action):
			out.append(a)
	return out


## Drop anything malformed, so a damaged settings file cannot unbind the game.
static func sanitise(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for a in actions():
		var c: Variant = raw.get(a)
		if not c is Array or c.size() != 2:
			continue
		var ok := true
		for dev in 2:
			var t: Variant = c[dev]
			ok = ok and t is String and (t == "" or (to_event(t) != null and is_for(t, dev)))
		if ok:
			out[a] = [c[0], c[1]]
	## leaving the game must always be possible
	for dev in 2:
		if token(out, "pause", dev) == "":
			out.erase("pause")
	return out


static func is_for(tok: String, dev: int) -> bool:
	var pad := tok.begins_with("joy:") or tok.begins_with("axis:")
	return pad == (dev == PAD)


static func to_event(tok: String) -> InputEvent:
	var p := tok.split(":")
	if p.size() < 2 or not p[1].is_valid_int():
		return null
	var n := int(p[1])
	match p[0]:
		"key":
			if n <= 0:
				return null
			var k := InputEventKey.new()
			k.physical_keycode = n as Key
			return k
		"mouse":
			if n < 1 or n > 9:
				return null
			var m := InputEventMouseButton.new()
			m.button_index = n as MouseButton
			return m
		"joy":
			if n < 0 or n >= JOY_BUTTON_MAX:
				return null
			var j := InputEventJoypadButton.new()
			j.button_index = n as JoyButton
			j.device = -1
			return j
		"axis":
			if p.size() != 3 or n < 0 or n >= JOY_AXIS_MAX or not p[2] in ["+", "-"]:
				return null
			var x := InputEventJoypadMotion.new()
			x.axis = n as JoyAxis
			x.axis_value = 1.0 if p[2] == "+" else -1.0
			x.device = -1
			return x
	return null


## Token for a real event, or "" when it is not a deliberate press.
static func from_event(e: InputEvent) -> String:
	if e is InputEventKey and e.pressed and not e.echo:
		var code: int = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
		return "key:%d" % code if code > 0 else ""
	if e is InputEventMouseButton and e.pressed:
		return "mouse:%d" % e.button_index
	if e is InputEventJoypadButton and e.pressed:
		return "joy:%d" % e.button_index
	if e is InputEventJoypadMotion and absf(e.axis_value) > 0.6:
		return "axis:%d:%s" % [e.axis, "+" if e.axis_value > 0.0 else "-"]
	return ""


## Write everything into the InputMap.
static func apply(custom: Dictionary) -> void:
	for a in actions():
		if not InputMap.has_action(a):
			InputMap.add_action(a, DEADZONE)
		InputMap.action_erase_events(a)
		for dev in 2:
			var e := to_event(token(custom, a, dev))
			if e != null:
				InputMap.action_add_event(a, e)
	## Godot's own menu actions come without a pad button for yes and no
	for r: Array in [["ui_accept", "joy:0"], ["ui_cancel", "joy:1"]]:
		var e := to_event(r[1])
		if not InputMap.action_has_event(r[0], e):
			InputMap.action_add_event(r[0], e)


## Words for a key or mouse button. Pad buttons are drawn by KeyCap.
static func key_text(tok: String) -> String:
	var p := tok.split(":")
	if p.size() < 2:
		return "None"
	var n := int(p[1])
	if p[0] == "mouse":
		match n:
			1: return "Left click"
			2: return "Right click"
			3: return "Middle click"
			4: return "Wheel up"
			5: return "Wheel down"
		return "Mouse %d" % n
	if p[0] != "key":
		return tok
	var shown := n
	if DisplayServer.get_name() != "headless" and n < KEY_SPECIAL:
		var here := DisplayServer.keyboard_get_keycode_from_physical(n as Key)
		if here != KEY_NONE:
			shown = here
	match shown:
		KEY_ESCAPE: return "Esc"
		KEY_CTRL: return "Ctrl"
		KEY_SPACE: return "Space"
		KEY_UP: return "Up arrow"
		KEY_DOWN: return "Down arrow"
		KEY_LEFT: return "Left arrow"
		KEY_RIGHT: return "Right arrow"
	return OS.get_keycode_string(shown as Key)
