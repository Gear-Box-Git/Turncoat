class_name HudSubtitles
extends VBoxContainer
## Who speaks and what they say, with an arrow when they are out of view.

const MOST := 2 ## more than two lines at once nobody reads while running

var max_width := 1200.0
var _box := UiKit.box(Color(UiKit.NAVY_DEEP, 0.82), 10, Vector2(20, 8))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_END
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func showing() -> bool:
	return get_child_count() > 0


## Is somebody telling the story? Those lines have no speaker in the street.
func story() -> bool:
	return get_children().any(func(c: Line) -> bool: return c.from == null and not c.chatter)


## `chatter` is talk that means nothing to the job; it keeps quiet for the story.
func say(who: String, text: String, seconds: float, from: Node3D = null, chatter := false) -> void:
	if text == "" or not Settings.get_v("subtitles") or (chatter and story()):
		return
	if from == null:
		for c: Line in get_children():
			if c.chatter:
				remove_child(c)
				c.queue_free()
	for c: Line in get_children():
		if c.key == who + text:
			c.left = seconds
			return
	while get_child_count() >= MOST:
		var old := get_child(0)
		remove_child(old)
		old.queue_free()
	var l := Line.new()
	l.key = who + text
	l.from = from
	l.chatter = chatter
	l.left = maxf(1.0, seconds)
	l.add_theme_stylebox_override("panel", _box)
	add_child(l)
	l.fill(who, text, max_width)


class Line extends PanelContainer:
	var key := ""
	var from: Node3D
	var chatter := false
	var left := 0.0
	var _arrow := Control.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	func fill(who: String, text: String, max_w: float) -> void:
		var h := UiKit.hbox(12)
		add_child(h)
		_arrow.custom_minimum_size = Vector2(30, 30)
		_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_arrow.visible = false
		_arrow.draw.connect(_draw_arrow)
		h.add_child(_arrow)
		var room := max_w - 90.0
		if who != "":
			var n := UiKit.label(who + ":", "Gold", false)
			n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(n)
			room -= UiKit.display().get_string_size(who + ":", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(34)).x + 12.0
		var l := UiKit.label(text, "Body", false)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_theme_font_override("font", UiKit.bold())
		var w := UiKit.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(28)).x
		if w > room:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var used := UiKit.bold().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, UiKit.fs(28)).x
			l.custom_minimum_size.x = clampf(ceilf(used) + 4.0, 240.0, room)
		h.add_child(l)

	func _process(dt: float) -> void:
		if get_tree().paused:
			return
		left -= dt
		modulate.a = clampf(left * 4.0, 0.0, 1.0)
		if left <= 0.0:
			queue_free()
			return
		var cam := get_viewport().get_camera_3d()
		_arrow.visible = false
		if cam != null and is_instance_valid(from) and from.is_inside_tree():
			var at := Hud.anchor(from)
			_arrow.visible = cam.is_position_behind(at) or not get_viewport_rect().has_point(cam.unproject_position(at))
			var local := cam.global_transform.affine_inverse() * at
			_arrow.rotation = Vector2(local.x, local.z).angle()
			_arrow.pivot_offset = _arrow.size * 0.5
			_arrow.queue_redraw()

	func _draw_arrow() -> void:
		var c := _arrow.size * 0.5
		_arrow.draw_colored_polygon(PackedVector2Array([c + Vector2(14, 0), c + Vector2(-9, -12), c + Vector2(-4, 0), c + Vector2(-9, 12)]), UiKit.YELLOW)
