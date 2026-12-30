class_name KeyCap
extends Control
## A white key cap for an action, in the words or shapes of the device last
## used. `spec` is an action, "hold:action", or "run+jump".

## Things drawn rather than written.
const SHAPES := [&"cross", &"circle", &"square", &"triangle", &"up", &"down", &"left", &"right"]
const PAD_XBOX := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 5: "Guide", 6: "Menu",
	7: "LS", 8: "RS", 9: "LB", 10: "RB", 11: &"up", 12: &"down", 13: &"left", 14: &"right"}
const PAD_PS := {0: &"cross", 1: &"circle", 2: &"square", 3: &"triangle", 4: "Create", 5: "PS",
	6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1", 11: &"up", 12: &"down", 13: &"left", 14: &"right"}
const FIXED := {"ui_accept": ["Enter", 0], "ui_cancel": ["Esc", 1], "ui_prev": ["Q", 9], "ui_next": ["E", 10]}
const SCROLL := ["Up, Down", "Left stick"]

var spec := ""
var fixed_token := "" ## show this token instead of an action
var fixed_device := -1
var base_size := 32.0
var _pieces: Array = []


func _init(s := "", tok := "", dev := -1) -> void:
	spec = s
	fixed_token = tok
	fixed_device = dev
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _ready() -> void:
	Settings.device_changed.connect(func(_d: int) -> void: refresh())
	Settings.changed.connect(func(k: String) -> void:
		if k in ["text_scale", "bindings", "pad_glyphs"]:
			refresh())
	refresh()


func refresh() -> void:
	var dev: int = fixed_device if fixed_device >= 0 else Settings.device
	_pieces = token_pieces(fixed_token, dev) if spec == "" else pieces(spec, dev, Settings.get_v("bindings"))
	update_minimum_size()
	queue_redraw()


## Strings and shape names, in reading order.
static func pieces(s: String, dev: int, custom: Dictionary) -> Array:
	var hold := s.begins_with("hold:")
	var out: Array = ["Hold "] if hold else []
	var parts := s.trim_prefix("hold:").split("+")
	for i in parts.size():
		if i > 0:
			out.append(" + ")
		out.append_array(_action(parts[i], dev, custom))
	return _merge(out)


static func _action(a: String, dev: int, custom: Dictionary) -> Array:
	var pad := dev != Settings.Device.KEYBOARD
	if FIXED.has(a):
		return token_pieces("joy:%d" % FIXED[a][1], dev) if pad else [FIXED[a][0]]
	match a:
		"scroll":
			return [SCROLL[1] if pad else SCROLL[0]]
		"arrows":
			return ["Left stick"] if pad else ["Arrow keys"]
		"move":
			if pad:
				return ["Left stick"]
			var words: Array[String] = []
			for m: String in ["move_forward", "move_left", "move_back", "move_right"]:
				words.append(Bindings.key_text(Bindings.token(custom, m, Bindings.KB)))
			return [" ".join(words)]
		"walk":
			if pad:
				return ["Left stick, gently"]
		"look":
			return ["Right stick"] if pad else ["Mouse"]
	return token_pieces(Bindings.token(custom, a, Bindings.PAD if pad else Bindings.KB), dev)


static func token_pieces(tok: String, dev: int) -> Array:
	var p := tok.split(":")
	if p.size() < 2:
		return ["None"]
	var ps := dev == Settings.Device.PLAYSTATION
	var n := int(p[1])
	if p[0] == "joy":
		return [(PAD_PS if ps else PAD_XBOX).get(n, "Button %d" % n)]
	if p[0] == "axis":
		if n == JOY_AXIS_TRIGGER_LEFT:
			return ["L2" if ps else "LT"]
		if n == JOY_AXIS_TRIGGER_RIGHT:
			return ["R2" if ps else "RT"]
		var plus: bool = p.size() > 2 and p[2] == "+"
		var arrow: StringName = (&"right" if plus else &"left") if n % 2 == 0 else (&"down" if plus else &"up")
		return ["L stick " if n < 2 else "R stick ", arrow]
	return [Bindings.key_text(tok)]


static func _merge(a: Array) -> Array:
	var out: Array = []
	for x: Variant in a:
		if x is String and not out.is_empty() and out[-1] is String:
			out[-1] += x
		else:
			out.append(x)
	return out


func words() -> String:
	var s := ""
	for x: Variant in _pieces:
		s += str(x)
	return s


func _get_minimum_size() -> Vector2:
	var f := UiKit.display()
	var fs := UiKit.fs(base_size)
	var w := 0.0
	for x: Variant in _pieces:
		w += fs * 0.86 if x is StringName else f.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var h := fs * 1.36
	return Vector2(maxf(h, w + fs * 0.72), h).ceil()


func _draw() -> void:
	var fs := UiKit.fs(base_size)
	var f := UiKit.display()
	draw_style_box(UiKit.box(UiKit.CREAM, roundi(fs * 0.25), Vector2.ZERO), Rect2(Vector2.ZERO, size))
	var w := get_minimum_size().x
	var text_w := 0.0
	for x: Variant in _pieces:
		text_w += fs * 0.86 if x is StringName else f.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := (maxf(size.x, w) - text_w) * 0.5
	var base := (size.y - f.get_height(fs)) * 0.5 + f.get_ascent(fs)
	for x: Variant in _pieces:
		if x is StringName:
			_shape(x, Vector2(at + fs * 0.43, size.y * 0.5), fs * 0.34)
			at += fs * 0.86
		else:
			draw_string(f, Vector2(at, base), x, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.NAVY)
			at += f.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _shape(s: StringName, c: Vector2, r: float) -> void:
	var ink := UiKit.NAVY
	var w := r * 0.36
	match s:
		&"cross":
			var k := r * 0.82
			draw_line(c + Vector2(-k, -k), c + Vector2(k, k), ink, w, true)
			draw_line(c + Vector2(-k, k), c + Vector2(k, -k), ink, w, true)
		&"circle":
			draw_arc(c, r * 0.9, 0, TAU, 40, ink, w, true)
		&"square":
			var k := r * 0.8
			draw_rect(Rect2(c - Vector2(k, k), Vector2(k, k) * 2), ink, false, w)
		&"triangle":
			var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.75), c + Vector2(-r, r * 0.75), c + Vector2(0, -r), c + Vector2(r, r * 0.75)])
			draw_polyline(pts, ink, w, true)
		_:
			_dpad(s, c, r, w)


## A small cross with the pressed arm solid.
func _dpad(s: StringName, c: Vector2, r: float, _w: float) -> void:
	var dirs := {&"up": Vector2.UP, &"down": Vector2.DOWN, &"left": Vector2.LEFT, &"right": Vector2.RIGHT}
	var d: Vector2 = dirs[s]
	var n := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([c + d * r, c - d * r * 0.1 + n * r * 0.85, c - d * r * 0.1 - n * r * 0.85]), UiKit.NAVY)
	draw_line(c, c - d * r * 0.95, UiKit.NAVY, r * 0.5)
