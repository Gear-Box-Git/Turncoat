class_name WayBadge
extends Control
## The sign of a way in, the same on the map, in its list and after a job: an
## open ring with a letter, or gold with a tick once it has been used.

var letter := ""
var found := false


static func make(p_letter: String, p_found: bool) -> WayBadge:
	var b := WayBadge.new()
	b.letter = p_letter
	b.found = p_found
	b.custom_minimum_size = Vector2.ONE * (UiKit.fs(22) * 1.55 + 12.0)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.mouse_filter = MOUSE_FILTER_IGNORE
	return b


static func letter_of(i: int) -> String:
	return char(65 + i)


func _draw() -> void:
	mark(self, size * 0.5, letter, found)


static func mark(on: Control, at: Vector2, text: String, used: bool) -> void:
	var fs := UiKit.fs(22)
	var r := fs * 0.76
	on.draw_circle(at, r + 2.5, UiKit.NAVY_DEEP, true, -1, true)
	on.draw_circle(at, r, UiKit.YELLOW if used else UiKit.NAVY, true, -1, true)
	if not used:
		on.draw_circle(at, r - 1.5, UiKit.CREAM, false, 3.0, true)
	var font := UiKit.bold()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	on.draw_string(font, at + Vector2(-w * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.NAVY if used else UiKit.CREAM)
	if used:
		var c := at + Vector2(r, -r) * 0.8
		var k := r * 0.55
		on.draw_circle(c, k + 2.0, UiKit.NAVY_DEEP, true, -1, true)
		on.draw_circle(c, k, UiKit.CREAM, true, -1, true)
		on.draw_polyline(PackedVector2Array([c + Vector2(-0.5, 0.0) * k, c + Vector2(-0.12, 0.42) * k, c + Vector2(0.55, -0.42) * k]), UiKit.NAVY, maxf(2.5, k * 0.3), true)
