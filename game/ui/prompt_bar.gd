class_name PromptBar
extends PanelContainer
## The navy strip of key caps at the bottom. Wraps to a second row rather than
## running off a narrow screen or large text.

var max_width := 1500.0: set = set_max_width
var _actions: Array = []
var _rows := UiKit.vbox(8)


func _init(actions: Array = []) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = "PanelContainer"
	_rows.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_rows)
	_actions = actions


func _ready() -> void:
	var again := func() -> void: _build.call_deferred()
	Settings.device_changed.connect(again.unbind(1))
	Settings.changed.connect(func(k: String) -> void:
		if k in ["text_scale", "bindings", "pad_glyphs"]:
			_build.call_deferred())
	_build()


func set_actions(actions: Array) -> void:
	if actions == _actions:
		return
	_actions = actions
	if is_inside_tree():
		_build()


func set_max_width(w: float) -> void:
	if absf(w - max_width) > 1.0:
		max_width = w
		if is_inside_tree():
			_build.call_deferred()


func _build() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	visible = not _actions.is_empty()
	var row: HBoxContainer
	var used := INF
	for a: Variant in _actions:
		if not (a is Array and a.size() >= 2):
			continue
		var pair := UiKit.hbox(12)
		var cap := KeyCap.new(str(a[0]))
		var l := UiKit.label(str(a[1]), "Strong", false)
		pair.add_child(cap)
		pair.add_child(l)
		if row == null or used > 0.0:
			var w := _measure(str(a[0]), str(a[1]))
			if row == null or used + w + 24.0 > max_width - 48.0:
				row = UiKit.hbox(24)
				row.alignment = BoxContainer.ALIGNMENT_CENTER
				_rows.add_child(row)
				used = 0.0
			used += w + 24.0
			if w > max_width - 48.0:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size.x = maxf(200.0, max_width - 48.0 - (w - _text_w(str(a[1]))))
		row.add_child(pair)
	reset_size()


func _text_w(s: String) -> float:
	return UiKit.display().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(32)).x


func _measure(spec: String, s: String) -> float:
	var cap := KeyCap.new(spec)
	cap._pieces = KeyCap.pieces(spec, Settings.device, Settings.get_v("bindings"))
	var w := cap._get_minimum_size().x
	cap.free()
	return w + 12.0 + _text_w(s)
