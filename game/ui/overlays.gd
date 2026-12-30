class_name UiOverlays
extends Node
## Things that sit above every scene: the picture filter, short notices, and
## the "controller lost" screen. Settings adds one to the root at start.

static var instance: UiOverlays

var _filter_layer: CanvasLayer
var _filter: ColorRect
var _top: CanvasLayer
var _lost: UiScreen
var _notices: VBoxContainer
var _was_paused := false


func _init() -> void:
	name = "UiOverlays"
	process_mode = Node.PROCESS_MODE_ALWAYS
	instance = self


func _ready() -> void:
	_top = CanvasLayer.new()
	_top.layer = 90
	add_child(_top)
	var m := UiKit.margin(0, 170, 0, 0)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.theme = UiKit.theme()
	_top.add_child(m)
	_notices = UiKit.vbox(12)
	_notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(_notices)

	_filter_layer = CanvasLayer.new()
	_filter_layer.layer = 120
	add_child(_filter_layer)
	_filter = ColorRect.new()
	_filter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/shaders/filter.gdshader")
	_filter.material = mat
	_filter_layer.add_child(_filter)
	_apply_filter()

	Settings.changed.connect(func(k: String) -> void:
		if k in ["colour_filter", "filter_strength", "brightness"]:
			_apply_filter())
	Input.joy_connection_changed.connect(_joy)
	for s: Node in [Save, Settings]:
		s.connect(&"save_failed", func(why: String) -> void: notice(why, "danger", 6.0))


func _apply_filter() -> void:
	var mode := int(Settings.get_v("colour_filter"))
	var b := float(Settings.get_v("brightness"))
	_filter_layer.visible = mode != 0 or absf(b - 1.0) > 0.01
	var mat: ShaderMaterial = _filter.material
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("strength", Settings.get_v("filter_strength"))
	mat.set_shader_parameter("brightness", b)


## A short message near the top of the screen. kind: info, gold, danger.
func notice(text: String, kind := "info", seconds := 4.0) -> void:
	while _notices.get_child_count() >= 3:
		var old := _notices.get_child(0)
		_notices.remove_child(old)
		old.queue_free()
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := UiKit.panel("PanelContainer")
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiKit.box({"gold": UiKit.YELLOW, "danger": UiKit.RED}.get(kind, UiKit.NAVY)))
	var l := UiKit.label(text, "Ink" if kind == "gold" else "Strong", false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if UiKit.display().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(32)).x > 1100.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 1100
	p.add_child(l)
	c.add_child(p)
	_notices.add_child(c)
	var t := create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.2).from(0.0)
	t.tween_interval(seconds)
	t.tween_property(p, "modulate:a", 0.0, 0.4)
	t.tween_callback(c.queue_free)


func _joy(id: int, connected: bool) -> void:
	if not connected and Settings.using_pad() and id == Settings.pad_id:
		controller_lost()
	elif connected and _lost != null:
		Settings.pad_id = id
		_resume()


func controller_lost() -> void:
	if _lost != null:
		return
	_was_paused = get_tree().paused
	get_tree().paused = true
	_lost = preload("res://ui/controller_lost.tscn").instantiate()
	_lost.closed.connect(_resume)
	_top.add_child(_lost)
	_lost.set_modal(_lost)


## The game stays paused behind the pause menu if one is wanted; here it only
## goes back to how it was.
func _resume() -> void:
	if _lost == null:
		return
	_lost.set_modal(null)
	_top.remove_child(_lost)
	_lost.queue_free()
	_lost = null
	get_tree().paused = _was_paused
