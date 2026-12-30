class_name OptionRow
extends PanelContainer
## One setting: a label and a value changed with left and right, by clicking
## the arrows, or by dragging a slider.

signal value_changed(v: Variant)

var title := ""
var help := ""
var choices: Array = [] ## [[value, words], ...]; empty for a slider
var lo := 0.0
var hi := 1.0
var step := 0.1
var unit := "%"
var value: Variant
var _value_label: Label
var _bar: Control
var _left: Label
var _right: Label


static func choice(t: String, h: String, opts: Array, v: Variant) -> OptionRow:
	var r := OptionRow.new()
	r.title = t
	r.help = h
	r.choices = opts
	r.value = v
	return r


static func toggle(t: String, h: String, v: bool) -> OptionRow:
	return choice(t, h, [[false, "Off"], [true, "On"]], v)


static func slider(t: String, h: String, a: float, b: float, s: float, u: String, v: float) -> OptionRow:
	var r := OptionRow.new()
	r.title = t
	r.help = h
	r.lo = a
	r.hi = b
	r.step = s
	r.unit = u
	r.value = v
	return r


func _ready() -> void:
	UiKit.show_focus(self, "Row", "RowFocus")
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accessibility_name = title
	var h := UiKit.hbox(20)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	var l := UiKit.label(title, "Strong")
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_stretch_ratio = 1.15
	h.add_child(l)
	var right := UiKit.hbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(right)
	_left = _arrow("‹", -1)
	_right = _arrow("›", 1)
	_value_label = UiKit.label("", "Strong")
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right.add_child(_left)
	if choices.is_empty():
		_bar = Control.new()
		_bar.custom_minimum_size = Vector2(120, 30)
		_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_bar.draw.connect(_draw_bar)
		_bar.gui_input.connect(_drag)
		right.add_child(_bar)
		_value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_value_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(_value_label)
	right.add_child(_right)
	focus_entered.connect(refresh)
	focus_exited.connect(refresh)
	refresh()


func _arrow(t: String, dir: int) -> Label:
	var a := UiKit.label(t, "Title", false)
	a.mouse_filter = Control.MOUSE_FILTER_STOP
	a.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	a.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			nudge(dir)
			accept_event())
	return a


func nudge(dir: int) -> void:
	if choices.is_empty():
		_change(clampf(snappedf(float(value) + dir * step, step), lo, hi))
	else:
		_change(choices[posmod(_index() + dir, choices.size())][0])


func _index() -> int:
	for i in choices.size():
		if choices[i][0] == value:
			return i
	return 0


func _change(v: Variant) -> void:
	if v != value:
		value = v
		refresh()
		value_changed.emit(v)
		Events.mission_event.emit(&"ui", {"sound": "change"})


func value_text() -> String:
	if not choices.is_empty():
		return str(choices[_index()][1])
	if unit == "%":
		return "%d%%" % roundi(float(value) * 100.0)
	return "%d%s" % [roundi(float(value)), unit]


func refresh() -> void:
	if _value_label == null:
		return
	_value_label.text = value_text()
	accessibility_description = value_text()
	var c := UiKit.YELLOW if has_focus() else UiKit.CREAM_DIM
	for a: Label in [_left, _right]:
		a.add_theme_color_override("font_color", c)
	if _bar != null:
		_bar.queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var dir := int(e.is_action_pressed("ui_right", true)) - int(e.is_action_pressed("ui_left", true))
	if dir != 0:
		## held down, a slider runs on but a choice does not spin
		if choices.is_empty() or not (UiScreen.repeating or e.is_echo()):
			nudge(dir)
		accept_event()
	elif e.is_action_pressed("ui_accept") and not choices.is_empty():
		nudge(1)
		accept_event()


func _drag(e: InputEvent) -> void:
	var down: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) \
			or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT)
	if down:
		var t := clampf(e.position.x / maxf(1.0, _bar.size.x), 0.0, 1.0)
		_change(snappedf(lerpf(lo, hi, t), step))
		_bar.accept_event()


func _draw_bar() -> void:
	var r := Rect2(0, _bar.size.y * 0.5 - 9, _bar.size.x, 18)
	_bar.draw_style_box(UiKit.box(UiKit.TRACK, 9, Vector2.ZERO), r)
	var t := inverse_lerp(lo, hi, float(value))
	var fg := UiKit.YELLOW if has_focus() else UiKit.CREAM
	_bar.draw_style_box(UiKit.box(fg, 9, Vector2.ZERO), Rect2(r.position, Vector2(maxf(18, r.size.x * t), 18)))
	_bar.draw_circle(Vector2(lerpf(12, r.size.x - 12, t), _bar.size.y * 0.5), 15, UiKit.NAVY, true, -1, true)
	_bar.draw_circle(Vector2(lerpf(12, r.size.x - 12, t), _bar.size.y * 0.5), 11, fg, true, -1, true)
