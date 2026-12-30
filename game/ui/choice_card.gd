class_name ChoiceCard
extends PanelContainer
## A focusable row or tile: swatches, a heading, a line of text.

signal pressed

var on := false
var dyes: Array = []
var title := ""
var note := ""
var tall := false ## swatches on top, for tiles side by side


static func make(p_dyes: Array, p_title: String, p_note: String, act: Callable, p_on := false, p_tall := false) -> ChoiceCard:
	var c := ChoiceCard.new()
	c.dyes = p_dyes
	c.title = p_title
	c.note = p_note
	c.on = p_on
	c.tall = p_tall
	c.pressed.connect(act)
	return c


func _ready() -> void:
	UiKit.show_focus(self, "RowOn" if on else "Row", "RowFocus")
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	accessibility_name = title
	accessibility_description = note
	var outer: BoxContainer = UiKit.vbox(14) if tall else UiKit.hbox(22)
	outer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(outer)
	if not dyes.is_empty():
		var sw := UiKit.hbox(12)
		sw.mouse_filter = MOUSE_FILTER_IGNORE
		sw.size_flags_vertical = SIZE_EXPAND_FILL if tall else SIZE_SHRINK_CENTER
		outer.add_child(sw)
		for d: int in dyes:
			var s := DyeSwatch.new(d, Vector2(90, 96) if tall else Vector2(120, 64))
			if tall:
				s.size_flags_horizontal = SIZE_EXPAND_FILL
				s.size_flags_vertical = SIZE_EXPAND_FILL
				s.wet = 1.0
			sw.add_child(s)
	var v := UiKit.vbox(2)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_SHRINK_BEGIN if tall else SIZE_SHRINK_CENTER
	outer.add_child(v)
	v.add_child(UiKit.label(title, "Head"))
	if note != "":
		v.add_child(UiKit.label(note, "Body"))


func _gui_input(e: InputEvent) -> void:
	var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if click or e.is_action_pressed("ui_accept"):
		accept_event()
		Events.mission_event.emit(&"ui", {"sound": "accept"})
		pressed.emit()
