class_name UiScroll
extends ScrollContainer
## Vertical scroll area that follows focus. When it holds nothing focusable
## but overflows, it takes focus itself so a pad can still read to the end.

const STEP := 90


func _init() -> void:
	follow_focus = true
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	get_v_scroll_bar().custom_minimum_size.x = 12
	get_v_scroll_bar().changed.connect(_check)


func overflows() -> bool:
	var b := get_v_scroll_bar()
	return b.max_value > b.page + 1.0


func _check() -> void:
	var want := Control.FOCUS_ALL if overflows() and not _has_focusable(self) else Control.FOCUS_NONE
	if focus_mode != want:
		focus_mode = want


func _has_focusable(n: Node) -> bool:
	for c in n.get_children():
		if c is Control and c.visible and (c.focus_mode == Control.FOCUS_ALL or _has_focusable(c)):
			return true
	return false


func _gui_input(e: InputEvent) -> void:
	if not has_focus():
		return
	var b := get_v_scroll_bar()
	if e.is_action_pressed("ui_down", true) and scroll_vertical + b.page < b.max_value - 1.0:
		scroll_vertical += STEP
		accept_event()
	elif e.is_action_pressed("ui_up", true) and scroll_vertical > 0:
		scroll_vertical -= STEP
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW and has_focus():
		draw_style_box(UiKit.box(Color.TRANSPARENT, 8, Vector2.ZERO, 4, UiKit.YELLOW), Rect2(Vector2.ZERO, size))
	elif what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()
