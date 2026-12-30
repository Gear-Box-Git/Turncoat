class_name UiScreen
extends Control
## Base of every full screen. Handles the shared theme, going back, nested
## screens, and never being without a focused control.

signal closed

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
	build()
	refocus.call_deferred()


## The camera holds the mouse during play; a menu needs it back for a while.
func _enter_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _exit_tree() -> void:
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


func _input(e: InputEvent) -> void:
	if child != null or not is_visible_in_tree():
		return
	if get_viewport().gui_get_focus_owner() == null:
		for a: String in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_focus_next"]:
			if e.is_action_pressed(a):
				refocus()
				get_viewport().set_input_as_handled()
				return


func _unhandled_input(e: InputEvent) -> void:
	if child == null and is_visible_in_tree() and can_back and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func _draw() -> void:
	if scrim > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.NAVY_DEEP, scrim))


## Bottom row: prompts, centred.
func footer(actions: Array) -> Control:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(PromptBar.new(actions))
	return c
