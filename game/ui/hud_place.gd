class_name HudPlace
extends PanelContainer
## Top left: where you are, and what to do there.

const MAX_W := 760.0

var _title: Label
var _sub: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY, 14, Vector2(28, 16)))
	position = Vector2(UiKit.MARGIN, 36)
	var v := UiKit.vbox(0)
	add_child(v)
	_title = UiKit.label("", "Title")
	_sub = UiKit.label("", "Sub")
	v.add_child(_title)
	v.add_child(_sub)
	visible = false


func _ready() -> void:
	Settings.changed.connect(func(k: String) -> void:
		if k == "text_scale":
			_fit.call_deferred())


func objective(title: String, text: String) -> void:
	if title != "":
		_title.text = title
	_sub.text = text
	_fit()


func quarter(q: int) -> void:
	_title.text = Quarter.NAMES[clampi(q, 0, 3)]
	_fit()


func _fit() -> void:
	visible = _title.text != "" or _sub.text != ""
	_title.visible = _title.text != ""
	_sub.visible = _sub.text != ""
	var w := 0.0
	for r: Array in [[_title, 46], [_sub, 30]]:
		w = maxf(w, UiKit.display().get_multiline_string_size(r[0].text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(r[1])).x)
	w = minf(ceilf(w) + 4.0, MAX_W)
	_title.custom_minimum_size.x = w
	_sub.custom_minimum_size.x = w


## Wrapped labels only know their height after a layout pass, so settle here.
func _process(_dt: float) -> void:
	if size != get_combined_minimum_size():
		size = get_combined_minimum_size()
