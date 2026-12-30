class_name SettingsScreen
extends UiScreen
## Every setting, in five tabs. Changes apply at once and are saved on leaving.

const TABS := ["Game", "Picture", "Sound", "Controls", "Accessibility"]
const PAGES := [
	["difficulty", "hold_run", "hold_slide", "look_sens", "invert_y", "vibration", "hud_labels", "route_lines"],
	["fullscreen", "vsync", "quality", "render_scale", "hold_60", "fov", "brightness", "shake"],
	["vol_master", "vol_music", "vol_sfx", "vol_voice", "run_notes", "subtitles"],
	[], # the controls have rows of their own
	["text_scale", "subtitles", "patterns_boost", "colour_filter", "filter_strength", "timing_assist", "hold_run", "hold_slide", "shake"],
]
const FILTERS := [[0, "Off"], [1, "Adjust: red-weak"], [2, "Adjust: green-weak"], [3, "Adjust: blue-weak"],
	[4, "Preview: red-blind"], [5, "Preview: green-blind"], [6, "Preview: blue-blind"]]
const HOLD := [[true, "Hold"], [false, "Toggle"]]

const BENCH := "res://bench/benchmark.gd"

var from_title := false ## nothing is running that measuring would throw away
var tab := 0
var _tabs: Array[Button] = []
var _scroll: UiScroll
var _list: VBoxContainer
var _help_title: Label
var _help: Label
var _swatches: Control


func _init() -> void:
	scrim = 0.78


func build() -> void:
	var v := UiKit.vbox(18)
	body.add_child(v)
	var bar := UiKit.hbox(8)
	v.add_child(bar)
	bar.add_child(KeyCap.new("ui_prev"))
	for i in TABS.size():
		var b := UiKit.button(TABS[i], show_tab.bind(i), "Tab")
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		bar.add_child(b)
		_tabs.append(b)
	bar.add_child(KeyCap.new("ui_next"))
	var h := UiKit.hbox(24)
	v.add_child(UiKit.grow(h))
	var left := UiKit.panel()
	left.size_flags_stretch_ratio = 2.1
	h.add_child(UiKit.grow(left))
	_scroll = UiKit.scroll()
	left.add_child(_scroll)
	_list = UiKit.vbox(10)
	_scroll.add_child(UiKit.grow(_list, true, false))
	var right := UiKit.panel()
	h.add_child(UiKit.grow(right))
	var rs := UiKit.scroll()
	right.add_child(rs)
	var rv := UiKit.vbox(16)
	rs.add_child(UiKit.grow(rv, true, false))
	_help_title = UiKit.label("", "Head")
	_help = UiKit.label("")
	rv.add_child(_help_title)
	rv.add_child(_help)
	_swatches = _make_swatches()
	rv.add_child(_swatches)
	v.add_child(footer([["ui_accept", "Change"], ["ui_cancel", "Done"]]))
	show_tab(0)


func first() -> Control:
	for c in _list.get_children():
		if c is Control and c.focus_mode == FOCUS_ALL:
			return c
		if c is HBoxContainer and c.get_child_count() > 1:
			return c.get_child(1)
	return _tabs[tab]


func _unhandled_input(e: InputEvent) -> void:
	if awake():
		var d := 0
		if e is InputEventKey and e.pressed and not e.echo:
			d = -1 if e.physical_keycode == KEY_Q else (1 if e.physical_keycode == KEY_E else 0)
		elif e is InputEventJoypadButton and e.pressed:
			d = -1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
		if d != 0:
			show_tab(posmod(tab + d, TABS.size()))
			first().grab_focus()
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(e)


func back() -> void:
	Settings.save_file()
	super.back()


func show_tab(i: int) -> void:
	tab = i
	for k in _tabs.size():
		_tabs[k].set_meta("normal", "TabOn" if k == i else "Tab")
		if not _tabs[k].has_focus():
			_tabs[k].theme_type_variation = _tabs[k].get_meta("normal")
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	if i == 3:
		_controls()
	for key: String in PAGES[i]:
		if Settings.DEFAULTS.has(key):
			_row(key)
	if i == 1 and from_title and ResourceLoader.exists(BENCH):
		var b := UiKit.button("Measure this computer", _measure)
		b.focus_entered.connect(_about.bind(b.text, "A minute and a half through the busiest places of the city, then the numbers and the quality that suits this computer."))
		_list.add_child(b)
	_list.add_child(UiKit.button("Put this page back to normal", _reset_tab))
	_about(TABS[i], ["How the game plays.", "Window and picture quality.", "How loud each thing is.",
		"Pick a box, then press the new key or button. A clash is always asked about, never made silently.",
		"Everything here can be changed at any time, also in the middle of a job."][i])
	_swatches.visible = i == 4


func _about(t: String, h: String) -> void:
	_help_title.text = t
	_help.text = h


func _add(key: String, r: OptionRow) -> void:
	r.set_meta("key", key)
	r.value_changed.connect(func(v: Variant) -> void: Settings.set_v(key, v))
	r.focus_entered.connect(func() -> void: _about(r.title, r.help))
	_list.add_child(r)


func _choice(key: String, t: String, h: String, opts: Array) -> void:
	_add(key, OptionRow.choice(t, h, opts, Settings.get_v(key)))


func _toggle(key: String, t: String, h: String) -> void:
	_add(key, OptionRow.toggle(t, h, Settings.get_v(key)))


func _slide(key: String, t: String, h: String, step: float, unit := "%") -> void:
	var r: Array = Settings.RANGES[key]
	_add(key, OptionRow.slider(t, h, r[0], r[1], step, unit, Settings.get_v(key)))


## One row by its settings key. Every row is written down once, here.
func _row(key: String) -> void:
	match key:
		"difficulty": _choice(key, "Difficulty", "Gentle: cloth stays wet longer and wardens are slower. Standard: as designed. Sharp: quicker eyes, shorter dye.",
				[[0, "Gentle"], [1, "Standard"], [2, "Sharp"]])
		"hold_run": _choice(key, "Run", "Hold the run button, or press once to start and again to stop.", HOLD)
		"hold_slide": _choice(key, "Slide", "Hold the slide button, or press once to start and again to stop.", HOLD)
		"look_sens": _slide(key, "Look speed", "How fast the view turns.", 0.1)
		"invert_y": _toggle(key, "Turn up and down around", "Pushing up looks down.")
		"vibration": _toggle(key, "Vibration", "The controller shakes on landings and when somebody shouts.")
		"hud_labels": _toggle(key, "Labels in the world", "The small signs with a line to what they mean. Warnings always show.")
		"route_lines": _toggle(key, "Show the ways in", "Stand still on a high roof and dotted lines show each way into the job.")
		"fullscreen": _toggle(key, "Full screen", "Use the whole screen.")
		"vsync": _toggle(key, "Wait for the screen", "Stops the picture tearing. Off can feel a little quicker.")
		"quality": _choice(key, "Quality", "Shadows and smooth edges. Lower it if the game stutters.",
				[[0, "Low"], [1, "Medium"], [2, "High"], [3, "Very high"]])
		"render_scale": _slide(key, "Sharpness", "Draws the city smaller and stretches it. The text stays sharp.", 0.05)
		"hold_60": _toggle(key, "Keep it at 60", "Lowers the sharpness for a moment when the picture falls behind 60 frames a second.")
		"fov": _slide(key, "Width of view", "How much you see to the sides.", 5.0, "°")
		"brightness": _slide(key, "Brightness", "Set it so that you can still tell the dark coats apart in the shade.", 0.05)
		"shake": _slide(key, "Camera shake", "0% keeps the camera still on landings.", 0.1)
		"vol_master": _slide(key, "All sound", "Music, sounds and voices together.", 0.05)
		"vol_music": _slide(key, "Music", "", 0.05)
		"vol_sfx": _slide(key, "Sounds", "Steps, cloth, rain and the city.", 0.05)
		"vol_voice": _slide(key, "Voices", "What people say, whisper and shout.", 0.05)
		"run_notes": _toggle(key, "Notes while running", "A clean run plucks a tune. Off leaves only the moves themselves.")
		"subtitles": _toggle(key, "Subtitles", "Who speaks, what they say, and an arrow when they are out of view.")
		"text_scale": _slide(key, "Text size", "Makes every word in the game bigger.", 0.1)
		"patterns_boost": _toggle(key, "Bold patterns", "Every dye has its own pattern. This makes them strong enough to read without the colour.")
		"colour_filter": _choice(key, "Colour filter", "Adjust shifts colours you may mix up further apart. Preview shows roughly what somebody with that sight sees.", FILTERS)
		"filter_strength": _slide(key, "Filter strength", "How much the filter changes the picture.", 0.1)
		"timing_assist": _choice(key, "Timing help", "More time to press for jumps, catches and wet-on-wet mixes.",
				[[0, "Off"], [1, "Some"], [2, "Plenty"]])
		"pad_glyphs": _choice(key, "Button names", "Which controller the prompts are drawn for.",
				[[0, "Automatic"], [1, "Xbox"], [2, "PlayStation"]])


func _measure() -> void:
	Settings.save_file()
	(load(BENCH) as GDScript).call(&"start", "res://ui/title.tscn")


func _controls() -> void:
	_row("pad_glyphs")
	var group := ""
	for r: Array in Bindings.LIST:
		if r[4] != group:
			group = r[4]
			_list.add_child(UiKit.label(group, "Gold"))
		var h := UiKit.hbox(12)
		var l := UiKit.label(r[1], "Strong")
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_stretch_ratio = 1.3
		h.add_child(l)
		for dev in 2:
			var b := BindButton.new(r[0], dev)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_rebind.bind(r[0], dev))
			b.focus_entered.connect(_about.bind(r[1], "For the controller." if dev == Bindings.PAD else "For the keyboard and mouse."))
			h.add_child(b)
		_list.add_child(h)


func _rebind(action: String, dev: int) -> void:
	open_child(BindDialog.new(action, dev), false)


func _reset_tab() -> void:
	if tab == 3:
		Settings.reset_all(["bindings", "pad_glyphs"])
	else:
		var keys: Array = []
		for c in _list.get_children():
			if c.has_meta("key"):
				keys.append(c.get_meta("key"))
		Settings.reset_all(keys)
	show_tab(tab)
	refocus.call_deferred()


func _make_swatches() -> Control:
	var v := UiKit.vbox(10)
	for d: int in Dye.ALL:
		var h := UiKit.hbox(16)
		h.add_child(DyeSwatch.new(d, Vector2(150, 40)))
		h.add_child(UiKit.label(UiKit.cap(Dye.label(d)), "Strong", false))
		v.add_child(h)
	return v
