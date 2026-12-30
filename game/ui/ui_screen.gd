class_name UiScreen
extends Control
## Base of every full screen. Handles the shared theme, going back, nested
## screens, never being without a focused control, and what a controller needs
## beyond single presses: a steady stick, repeats while held, and scrolling.

signal closed

const GROUP := &"ui_screen"
const STICK_ON := 0.6 ## a push starts here
const STICK_OFF := 0.4 ## and ends here, so a wobble is not a second push
const DELAY := 0.42 ## seconds held before it repeats
const EVERY := 0.11
const SCROLL_SPEED := 1100.0
const DPAD := {JOY_BUTTON_DPAD_UP: &"ui_up", JOY_BUTTON_DPAD_DOWN: &"ui_down",
	JOY_BUTTON_DPAD_LEFT: &"ui_left", JOY_BUTTON_DPAD_RIGHT: &"ui_right"}

static var modal: UiScreen ## while set, every other screen sleeps
static var repeating := false ## true while a held direction is being repeated
static var _held := &"" ## direction being held, and by what
static var _held_pad := 0
static var _held_button := -1 ## -1 for the stick
static var _wait := INF ## seconds to the next repeat
static var _counted := -1 ## frame in which that was last counted down

var body: MarginContainer
var child: UiScreen
var can_back := true
var scrim := 0.0 ## darkness laid over whatever is behind
var side := 80.0 ## margins
var _last_focus: Control
var _mouse := -1


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP if scrim > 0.0 else Control.MOUSE_FILTER_PASS
	body = UiKit.margin(side, 44, side, 36)
	add_child(body)
	add_to_group(GROUP)
	set_process_internal(true)
	ignore_held(Settings.pad_id) # what is held now belonged to the screen before
	build()
	refocus.call_deferred()


## The camera holds the mouse during play; a menu needs it back for a while.
func _enter_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _exit_tree() -> void:
	if modal == self:
		set_modal(null)
	if _mouse >= 0:
		Input.mouse_mode = _mouse as Input.MouseMode
		_mouse = -1


## Override: fill `body`.
func build() -> void:
	pass


## Override to choose what is selected first.
func first() -> Control:
	return find_next_valid_focus()


func refocus() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	if child != null:
		child.refocus()
		return
	var c := _last_focus if is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree() else first()
	if c != null and c.focus_mode != FOCUS_NONE:
		c.grab_focus()


## Show another screen in place of this one until it closes.
func open_child(s: UiScreen, hide_body := true) -> UiScreen:
	if child != null:
		return child
	var f := get_viewport().gui_get_focus_owner()
	_last_focus = f if f != null and is_ancestor_of(f) else null
	child = s
	body.visible = not hide_body
	if not hide_body:
		_set_focusable(body, false)
	s.closed.connect(_child_closed.bind(not hide_body))
	add_child(s)
	return s


func _child_closed(was_modal: bool) -> void:
	if child != null:
		child.queue_free()
		remove_child(child)
	child = null
	body.visible = true
	if was_modal:
		_set_focusable(body, true)
	refocus.call_deferred()


## Keep arrow keys inside a modal by switching the page behind it off.
func _set_focusable(c: Control, on: bool) -> void:
	c.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if on else Control.FOCUS_BEHAVIOR_DISABLED


func back() -> void:
	if can_back:
		_say("back")
		closed.emit()


func _say(id: String) -> void:
	Events.mission_event.emit(&"ui", {"sound": id})


## The one screen that listens: the innermost, unless a modal one is up.
func awake() -> bool:
	return child == null and is_visible_in_tree() and (modal == null or modal == self or modal.is_ancestor_of(self))


## Put every screen but `s` to sleep; null wakes them again.
func set_modal(s: UiScreen) -> void:
	modal = s
	for n in get_tree().get_nodes_in_group(GROUP):
		var other := n as UiScreen
		if other != s and not other.is_queued_for_deletion() and not (other.get_parent() is UiScreen):
			_set_focusable(other, s == null)
			if s == null:
				other.refocus.call_deferred()


func _input(e: InputEvent) -> void:
	if not awake():
		return
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		_stick(e.device)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and e.pressed and DPAD.has(e.button_index):
		_begin_hold(DPAD[e.button_index], e.device, e.button_index)
	if get_viewport().gui_get_focus_owner() == null:
		for a: String in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_focus_next"]:
			if e.is_action_pressed(a):
				refocus()
				get_viewport().set_input_as_handled()
				return


func _unhandled_input(e: InputEvent) -> void:
	if not awake():
		return
	if can_back and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
	elif e.is_action_pressed("ui_up", true) or e.is_action_pressed("ui_down", true):
		## nothing further that way to select, but perhaps more to read
		var s := _page()
		if s != null:
			s.scroll_vertical += UiScroll.STEP * (-1 if e.is_action_pressed("ui_up", true) else 1)
			get_viewport().set_input_as_handled()


# --- Controller --------------------------------------------------------------

## The stick as four directions. The engine would take each of the many events
## in one push for a push of its own.
func _stick(pad: int) -> void:
	var v := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
	if _held != &"" and _held_button < 0 and _along(v, _held) > maxf(STICK_OFF, v.length() * 0.5):
		return
	if _held_button < 0:
		_held = &""
	if maxf(absf(v.x), absf(v.y)) < STICK_ON:
		return
	if absf(v.x) > absf(v.y):
		_begin_hold(&"ui_right" if v.x > 0.0 else &"ui_left", pad, -1)
	else:
		_begin_hold(&"ui_down" if v.y > 0.0 else &"ui_up", pad, -1)
	_send(_held)


static func _along(v: Vector2, dir: StringName) -> float:
	match dir:
		&"ui_up": return -v.y
		&"ui_down": return v.y
		&"ui_left": return -v.x
	return v.x


static func _begin_hold(dir: StringName, pad: int, button: int) -> void:
	_held = dir
	_held_pad = pad
	_held_button = button
	_wait = DELAY


## A stick already pushed when this is called must come back to rest first.
static func ignore_held(pad: int) -> void:
	for d: StringName in DPAD.values():
		if _along(Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y)), d) > STICK_OFF:
			_begin_hold(d, pad, -1)
	_wait = INF


func _send(dir: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = dir
		e.pressed = down
		get_viewport().push_input(e)


func _notification(what: int) -> void:
	if what == NOTIFICATION_INTERNAL_PROCESS and awake():
		_repeat(get_process_delta_time())
		_read_on(get_process_delta_time())


func _repeat(dt: float) -> void:
	if _held == &"" or _counted == Engine.get_process_frames():
		return
	_counted = Engine.get_process_frames() # more than one screen may be awake
	if _held_button >= 0 and not Input.is_joy_button_pressed(_held_pad, _held_button as JoyButton) \
			or _held_button < 0 and _along(Vector2(Input.get_joy_axis(_held_pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(_held_pad, JOY_AXIS_LEFT_Y)), _held) <= STICK_OFF:
		_held = &""
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = EVERY
		repeating = true
		_send(_held)
		repeating = false


## The right stick scrolls, whatever is selected.
func _read_on(dt: float) -> void:
	if not Settings.using_pad():
		return
	var v := Input.get_joy_axis(Settings.pad_id, JOY_AXIS_RIGHT_Y)
	if absf(v) > 0.25:
		var s := _page()
		if s != null:
			s.scroll_vertical += roundi(v * SCROLL_SPEED * dt)


## The scroll area the selection is in, or else the first that has more to show.
func _page() -> UiScroll:
	var f := get_viewport().gui_get_focus_owner()
	var out: UiScroll = null
	for s: UiScroll in body.find_children("*", "UiScroll", true, false):
		if s.is_visible_in_tree() and s.overflows() and (out == null or (f != null and s.is_ancestor_of(f))):
			out = s
	return out


func _draw() -> void:
	if scrim > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.NAVY_DEEP, scrim))


## Bottom row: prompts, centred.
func footer(actions: Array) -> Control:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(PromptBar.new(actions))
	return c
