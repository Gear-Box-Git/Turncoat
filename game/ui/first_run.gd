class_name FirstRun
extends SettingsScreen
## Shown once, before the first title: can you read it, can you see it, how do
## you want to play. Three short pages of rows from the settings screen, which
## keeps them all for later.

const NEXT := "res://ui/title.tscn"
const STEPS := [
	["Can you read this?", "Set the words so that they are easy to read. You can change all of this later, under Settings.",
		["text_scale", "subtitles", "patterns_boost", "colour_filter"]],
	["Can you see the colours?", "The bars on the right are the seven coats. Set the brightness so that you can tell each one from the next.",
		["brightness", "fullscreen", "quality", "vol_master"]],
	["How do you like to play?", "Pick what suits you. Nothing here is for good.",
		["difficulty", "timing_assist", "hold_run", "shake"]],
]

var step := 0
var auto := true ## tests keep the scene
var _title: Label
var _intro: Label
var _next: Button
var _back: Button


## Only on a machine where nobody has played or saved a setting yet.
static func needed() -> bool:
	if Settings.get_v("set_up"):
		return false
	for i in Save.SLOTS:
		if Save.slot_info(i).used:
			return false
	return true


## A first guess from the kind of graphics card. The player has the last word.
static func suggest_quality(kind: int) -> int:
	match kind:
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: return 2
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: return 1
		RenderingDevice.DEVICE_TYPE_CPU: return 0
	return int(Settings.DEFAULTS.quality)


func _init() -> void:
	super._init()
	scrim = 1.0
	can_back = false


func build() -> void:
	if auto and DisplayServer.get_name() != "headless":
		Settings.set_v("quality", suggest_quality(RenderingServer.get_video_adapter_type()))
	var v := UiKit.vbox(18)
	body.add_child(v)
	_title = UiKit.label("", "Title")
	v.add_child(_title)
	_intro = UiKit.label("")
	v.add_child(_intro)
	var h := UiKit.hbox(24)
	v.add_child(UiKit.grow(h))
	var left := UiKit.panel()
	left.size_flags_stretch_ratio = 1.6
	h.add_child(UiKit.grow(left))
	var lv := UiKit.vbox(18)
	left.add_child(lv)
	_scroll = UiKit.scroll()
	lv.add_child(_scroll)
	_list = UiKit.vbox(12)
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
	var b := UiKit.hbox(16)
	lv.add_child(b)
	_back = UiKit.button("Back", show_step.bind(-1))
	b.add_child(_back)
	_next = UiKit.button("Next", show_step.bind(1))
	b.add_child(_next)
	v.add_child(footer([["arrows", "Choose and change"], ["ui_accept", "Press"]]))
	_fill()


func show_step(by: int) -> void:
	step += by
	if step >= STEPS.size():
		step = STEPS.size() - 1
		finish()
		return
	_fill()
	first().grab_focus()


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var s: Array = STEPS[step]
	_title.text = "%d of %d.  %s" % [step + 1, STEPS.size(), s[0]]
	for key: String in s[2]:
		_row(key)
	_intro.text = s[1]
	_scroll.scroll_vertical = 0
	_back.disabled = step == 0
	_back.focus_mode = FOCUS_NONE if step == 0 else FOCUS_ALL
	_next.text = "Next" if step < STEPS.size() - 1 else "Start"
	_swatches.visible = step < 2


## Pressing on is always right; the rows are for whoever wants them.
func first() -> Control:
	return _next


## B and Esc go a page back; there is nothing behind the first one.
func _unhandled_input(e: InputEvent) -> void:
	if awake() and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if step > 0:
			_say("back")
			show_step(-1)


func finish() -> void:
	Settings.set_v("set_up", true)
	Settings.save_file()
	closed.emit()
	if auto and get_tree().current_scene == self:
		get_tree().change_scene_to_file.call_deferred(NEXT)
