class_name ToolIcon
extends Control
## The flask, the line hook and the wax pot, drawn. The flask shows its dye by
## colour and by pattern.

var tool_id := ""
var dye := 0
var full := true ## false: only the outline, for used up or not yet given
var _chip: DyeSwatch


func _init(id := "flask", d := 0, p_full := true, side := 44.0) -> void:
	tool_id = id
	dye = d
	full = p_full
	custom_minimum_size = Vector2(side, side)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if id == "flask":
		_chip = DyeSwatch.new(d, Vector2(side * 0.72, side * 0.52))
		_chip.position = Vector2(side * 0.14, side * 0.44)
		_chip.size = _chip.custom_minimum_size
		_chip.radius = side * 0.16
		_chip.border = maxf(2.5, side * 0.06)
		add_child(_chip)
	show_state(d, p_full)


func show_state(d: int, p_full: bool) -> void:
	dye = d
	full = p_full
	if _chip != null:
		if _chip.dye != d:
			_chip.set_dye(d)
		if _chip.visible != p_full:
			_chip.visible = p_full
	queue_redraw()


func _draw() -> void:
	var s := size.x
	var ink := UiKit.CREAM if full else UiKit.TRACK
	var w := maxf(2.5, s * 0.065)
	match tool_id:
		"flask":
			draw_line(Vector2(s * 0.36, s * 0.12), Vector2(s * 0.64, s * 0.12), ink, w * 1.6, true)
			draw_line(Vector2(s * 0.42, s * 0.14), Vector2(s * 0.42, s * 0.48), ink, w, true)
			draw_line(Vector2(s * 0.58, s * 0.14), Vector2(s * 0.58, s * 0.48), ink, w, true)
			if not full:
				var b := UiKit.box(Color.TRANSPARENT, int(s * 0.16), Vector2.ZERO, int(w), ink)
				draw_style_box(b, Rect2(s * 0.14, s * 0.44, s * 0.72, s * 0.52))
		"hook":
			draw_arc(Vector2(s * 0.5, s * 0.22), s * 0.13, 0, TAU, 24, ink, w, true)
			draw_line(Vector2(s * 0.5, s * 0.35), Vector2(s * 0.5, s * 0.66), ink, w * 1.3, true)
			draw_arc(Vector2(s * 0.32, s * 0.66), s * 0.18, 0, PI * 1.08, 24, ink, w * 1.3, true)
			draw_line(Vector2(s * 0.14, s * 0.64), Vector2(s * 0.27, s * 0.56), ink, w * 1.3, true)
		"wax":
			var r := Rect2(s * 0.14, s * 0.44, s * 0.72, s * 0.44)
			draw_style_box(UiKit.box(UiKit.YELLOW if full else Color.TRANSPARENT, int(s * 0.1), Vector2.ZERO, int(w), ink), r)
			draw_line(Vector2(s * 0.08, s * 0.4), Vector2(s * 0.92, s * 0.4), ink, w * 1.8, true)
			draw_line(Vector2(s * 0.4, s * 0.28), Vector2(s * 0.6, s * 0.28), ink, w * 1.6, true)
