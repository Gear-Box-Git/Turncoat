class_name UiKit
extends RefCounted
## Colours, type and the one shared theme. Sizes are in a 1080-line canvas.
## The theme is changed in place when the text scale changes, so every open
## control follows without being rebuilt.

const NAVY := Color("10264d")
const NAVY_DEEP := Color("0a1a37")
const NAVY_SOFT := Color("24427a")
const CREAM := Color("fff8e9")
const CREAM_DIM := Color("d5d9e2")
const YELLOW := Color("ffb81f")
const RED := Color("c8202f")
const TRACK := Color("6f7b93")

const RADIUS := 12
const MARGIN := 40.0 ## HUD distance from the screen edge

## type variation -> [display face?, size, colour]
const TYPE := {
	"Huge": [true, 84, CREAM], "Title": [true, 46, CREAM], "Head": [true, 36, CREAM],
	"Strong": [true, 32, CREAM], "Sub": [true, 30, CREAM_DIM], "Body": [false, 28, CREAM],
	"Small": [false, 24, CREAM_DIM], "Gold": [true, 34, YELLOW], "Ink": [true, 32, NAVY],
}

static var _theme: Theme
static var _display: Font
static var _text: Font
static var _bold: Font


static func display() -> Font:
	if _display == null:
		_display = _font("lilita-one-latin-400-normal", "lilita-one-latin-ext-400-normal")
	return _display


static func text() -> Font:
	if _text == null:
		_text = _font("rubik-latin-500-normal", "rubik-latin-ext-500-normal")
	return _text


static func bold() -> Font:
	if _bold == null:
		_bold = _font("rubik-latin-700-normal", "rubik-latin-ext-700-normal")
	return _bold


static func _font(main: String, ext: String) -> Font:
	var path := "res://assets/fonts/%s.woff2"
	if not ResourceLoader.exists(path % main):
		return ThemeDB.fallback_font
	var f: FontFile = load(path % main)
	if ResourceLoader.exists(path % ext):
		f.fallbacks = [load(path % ext)]
	return f


static func scale() -> float:
	return float(Settings.get_v("text_scale"))


## Font size after the player's text scale.
static func fs(size: float) -> int:
	return roundi(size * scale())


static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_fill(_theme)
		Settings.changed.connect(func(k: String) -> void:
			if k == "text_scale":
				_fill(_theme))
	return _theme


static func box(bg: Color, radius := RADIUS, pad := Vector2(24, 16), border := 0, border_color := CREAM) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	s.set_border_width_all(border)
	s.border_color = border_color
	return s


static func _fill(t: Theme) -> void:
	t.default_font = text()
	t.default_font_size = fs(28)
	t.set_color("font_color", "Label", CREAM)
	for k: String in TYPE:
		var r: Array = TYPE[k]
		t.set_type_variation(k, "Label")
		t.set_font("font", k, display() if r[0] else text())
		t.set_font_size("font_size", k, fs(r[1]))
		t.set_color("font_color", k, r[2])
		t.set_constant("line_spacing", k, 2)

	t.set_stylebox("panel", "PanelContainer", box(NAVY))
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", box(NAVY, 18, Vector2(36, 28)))
	t.set_type_variation("Inset", "PanelContainer")
	t.set_stylebox("panel", "Inset", box(NAVY_DEEP, RADIUS, Vector2(24, 20)))
	t.set_type_variation("Clear", "PanelContainer")
	t.set_stylebox("panel", "Clear", StyleBoxEmpty.new())
	t.set_type_variation("Row", "PanelContainer")
	t.set_stylebox("panel", "Row", box(NAVY_SOFT * Color(1, 1, 1, 0.45), RADIUS, Vector2(22, 12), 4, Color.TRANSPARENT))
	t.set_type_variation("RowFocus", "PanelContainer")
	t.set_stylebox("panel", "RowFocus", box(NAVY_SOFT, RADIUS, Vector2(22, 12), 4, YELLOW))

	t.set_type_variation("RowOn", "PanelContainer")
	t.set_stylebox("panel", "RowOn", box(NAVY_SOFT * Color(1, 1, 1, 0.45), RADIUS, Vector2(22, 12), 4, CREAM))

	## Focus is shown by swapping to the *Focus variation, so it stays visible
	## for mouse users too. See UiKit.button().
	_button(t, "Button", NAVY_SOFT, CREAM, 0)
	_button(t, "ButtonFocus", YELLOW, NAVY, 0)
	_button(t, "Tab", Color.TRANSPARENT, CREAM_DIM, 0)
	_button(t, "TabFocus", YELLOW, NAVY, 0)
	_button(t, "TabOn", CREAM, NAVY, 0)
	_button(t, "Sign", NAVY, CREAM, 0)
	_button(t, "SignFocus", YELLOW, NAVY, 0)
	_button(t, "Pin", NAVY, CREAM, 4)
	_button(t, "PinShut", TRACK, CREAM_DIM, 0)
	_button(t, "PinFocus", YELLOW, NAVY, 5)
	for s: String in ["VScrollBar"]:
		var track := box(NAVY_DEEP, 6, Vector2(6, 6))
		t.set_stylebox("scroll", s, track)
		t.set_stylebox("scroll_focus", s, track)
		for g: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(g, s, box(TRACK if g == "grabber" else YELLOW, 6, Vector2(6, 6)))


static func _pad(variation: String) -> Vector2:
	if variation.begins_with("Sign"):
		return Vector2(20, 11)
	return Vector2(16, 8) if variation.begins_with("Pin") else Vector2(26, 12)


static func _button(t: Theme, variation: String, bg: Color, fg: Color, border: int) -> void:
	if variation != "Button":
		t.set_type_variation(variation, "Button")
	t.set_font("font", variation, display())
	t.set_font_size("font_size", variation, fs(32))
	for s: String in ["normal", "hover", "pressed", "hover_pressed"]:
		t.set_stylebox(s, variation, box(bg.darkened(0.12) if s.contains("pressed") else bg, RADIUS, _pad(variation), border, NAVY if variation == "PinFocus" else CREAM))
	t.set_stylebox("disabled", variation, box(NAVY_SOFT * Color(1, 1, 1, 0.35), RADIUS, Vector2(26, 12)))
	t.set_stylebox("focus", variation, StyleBoxEmpty.new())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, variation, fg)
	t.set_color("font_disabled_color", variation, TRACK)


# --- Small builders ----------------------------------------------------------

static func label(txt: String, variation := "Body", wrap := true) -> Label:
	var l := Label.new()
	l.text = txt
	l.theme_type_variation = variation
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(txt: String, on_press: Callable, normal := "Button") -> Button:
	var b := Button.new()
	b.text = txt
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on_press.is_valid():
		b.pressed.connect(on_press)
	show_focus(b, normal, "ButtonFocus" if normal == "Button" else "TabFocus")
	return b


## Swap theme variations on focus and let the mouse move the focus, so one
## highlight serves every device.
static func show_focus(c: Control, normal: String, focused: String) -> void:
	c.focus_mode = Control.FOCUS_ALL
	c.set_meta("normal", normal)
	c.theme_type_variation = normal
	c.focus_entered.connect(func() -> void: c.theme_type_variation = focused)
	c.focus_exited.connect(func() -> void: c.theme_type_variation = c.get_meta("normal"))
	c.mouse_entered.connect(func() -> void:
		if not (c is Button and c.disabled):
			c.grab_focus())


static func vbox(sep := 12) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


static func hbox(sep := 16) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


static func panel(variation := "Card") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variation
	return p


static func margin(l: float, t: float, r: float, b: float) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for x: Array in [["left", l], ["top", t], ["right", r], ["bottom", b]]:
		m.add_theme_constant_override("margin_" + x[0], int(x[1]))
	return m


static func scroll() -> UiScroll:
	return UiScroll.new()


static func grow(c: Control, h := true, v := true) -> Control:
	if h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if v:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func clock(s: float) -> String:
	return "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]


static func cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)
