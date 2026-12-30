class_name HudCallouts
extends Control
## Signs that point at things in the world: a rounded label, a leader line and
## a dot. Labels keep on screen, off the fixed panels and off each other; when
## there is no room left, the least important one waits.

const PRIORITY := {"danger": 0, "gold": 1, "info": 2}
const MOST := 6
const PAD := 26.0
const DIRS := [Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]
const REACH := [46.0, 110.0, 190.0]

class Sign:
	var node: Node3D
	var text := ""
	var kind := "info"
	var left := 0.0
	var forever := false
	var lesson := false ## put up once for a moment, not renewed all the time
	var born := 0
	var prefer := -1
	var spot := -1 ## index of the last chosen place
	var panel: Control
	var label: Label
	var dot := Vector2.ZERO
	var seen := false ## the thing itself is on screen
	var at := Vector2.INF
	var alpha := 0.0
	var want := Rect2()
	var shown := false

var blocked: Array[Rect2] = []
var signs: Array[Sign] = []
var _spare: Array[Control] = [] ## hidden panels to use again: a new one costs a third of a millisecond

static var _boxes := {} ## kind -> StyleBox


func _ready() -> void:
	Settings.changed.connect(func(k: String) -> void:
		if k == "text_scale":
			for s in signs:
				_size(s))


func add(node: Node3D, text: String, kind := "info", seconds := 3.0) -> void:
	if not is_instance_valid(node):
		if text != "" and UiOverlays.instance != null:
			UiOverlays.instance.notice(text, kind, maxf(2.0, seconds))
		return
	var s := _find(node)
	if text == "":
		if s != null:
			_drop(s)
		return
	if s == null:
		s = Sign.new()
		s.node = node
		s.panel = _spare.pop_back() if not _spare.is_empty() else _panel()
		s.label = s.panel.get_child(0)
		s.panel.modulate.a = 0.0
		s.panel.show()
		s.born = Time.get_ticks_msec()
		signs.append(s)
	s.lesson = seconds >= 1.0
	s.left = seconds
	s.forever = seconds <= 0.0
	if not PRIORITY.has(kind):
		kind = "info"
	if s.text == text and s.kind == kind:
		return # only renewed, as the goal is several times a second
	s.text = text
	s.kind = kind
	s.label.text = text
	s.label.theme_type_variation = "Ink" if s.kind == "gold" else "Strong"
	s.panel.add_theme_stylebox_override("panel", _box(s.kind))
	_size(s)


func _find(node: Node3D) -> Sign:
	for s in signs:
		if s.node == node:
			return s
	return null


func _drop(s: Sign) -> void:
	signs.erase(s)
	if _spare.size() >= MOST:
		s.panel.queue_free()
		return
	s.panel.hide()
	_spare.append(s.panel)


func _panel() -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(UiKit.label("", "Strong", false))
	add_child(p)
	return p


static func _box(kind: String) -> StyleBox:
	if not _boxes.has(kind):
		_boxes[kind] = UiKit.box(_color(kind), 10, Vector2(20, 11))
	return _boxes[kind]


func _size(s: Sign) -> void:
	var w := UiKit.display().get_string_size(s.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(32)).x
	var wrap := w > 620.0
	s.label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	s.label.custom_minimum_size.x = 620.0 if wrap else 0.0
	s.panel.reset_size()


static func _color(kind: String) -> Color:
	return {"gold": UiKit.YELLOW, "danger": UiKit.RED}.get(kind, UiKit.NAVY)


func _process(dt: float) -> void:
	if get_tree().paused:
		return
	for s: Sign in signs.duplicate():
		s.left -= dt
		if not is_instance_valid(s.node) or not s.node.is_inside_tree() or (not s.forever and s.left < -0.3):
			_drop(s)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		for s in signs:
			s.shown = false
			s.panel.modulate.a = 0.0
		queue_redraw()
		return
	var inside := Rect2(Vector2.ZERO, size).grow(-PAD)
	var labels: bool = Settings.get_v("hud_labels")
	var use: Array[Sign] = []
	for s in signs:
		var r := Hud.project(cam, Hud.anchor(s.node), inside)
		s.dot = r[0]
		s.seen = r[1]
		# goals and dangers point off the screen; a lesson about something out of view helps nobody
		s.shown = (s.seen or s.kind == "danger" or (s.kind == "gold" and not s.lesson)) and (labels or s.kind != "info") and (s.forever or s.left > 0.0)
		if s.shown:
			use.append(s)
	use.sort_custom(func(a: Sign, b: Sign) -> bool:
		if PRIORITY[a.kind] != PRIORITY[b.kind]:
			return PRIORITY[a.kind] < PRIORITY[b.kind]
		return a.get_instance_id() < b.get_instance_id())
	_one_gold(use)
	arrange(use, inside, blocked)
	for i in use.size():
		if i >= MOST:
			use[i].shown = false
	for s in signs:
		if s.shown:
			if s.at == Vector2.INF or s.at.distance_to(s.want.position) > 700.0:
				s.at = s.want.position
			else:
				s.at = s.at.lerp(s.want.position, 1.0 - exp(-14.0 * dt))
			s.panel.position = s.at.round()
			s.panel.size = s.panel.get_combined_minimum_size()
		elif s.alpha <= 0.0:
			s.at = Vector2.INF
			s.spot = -1
		s.alpha = move_toward(s.alpha, 1.0 if s.shown else 0.0, dt * 6.0)
		s.panel.modulate.a = s.alpha
	queue_redraw()


## Two gold signs would be two next things to do. A passing one is about right
## now and goes before the goal; of two alike, the one on screen, then the newer.
static func _one_gold(use: Array[Sign]) -> void:
	var gold := use.filter(func(s: Sign) -> bool: return s.kind == "gold")
	if gold.size() < 2:
		return
	var best: Sign = gold[0]
	for s: Sign in gold:
		if [s.lesson, s.seen, s.born] > [best.lesson, best.seen, best.born]:
			best = s
	for s: Sign in gold:
		if s != best:
			s.shown = false
			use.erase(s)


## Give each sign a place, best first. Sets `want`, or `shown = false` when
## every place would cover something more important.
static func arrange(use: Array[Sign], inside: Rect2, taken: Array[Rect2]) -> void:
	var solid := taken.duplicate()
	for s in use:
		var dims := s.panel.size
		var best := INF
		var pick := -1
		for i in DIRS.size() * REACH.size():
			var r := spot_rect(i, s.dot, dims, inside)
			var cost := float(i) * 6.0 + (0.0 if i == s.spot else 60.0)
			if i == s.prefer:
				cost -= 400.0
			if r.grow(6.0).has_point(s.dot):
				cost += 500.0
			var hit := false
			for t: Rect2 in solid:
				hit = hit or r.intersects(t)
			if hit:
				continue
			for o in use:
				if o != s and r.grow(10.0).has_point(o.dot):
					cost += 250.0
			if cost < best:
				best = cost
				pick = i
		if pick < 0:
			s.shown = false
			continue
		s.spot = pick
		s.want = spot_rect(pick, s.dot, dims, inside)
		solid.append(s.want.grow(8.0))


static func spot_rect(i: int, dot: Vector2, dims: Vector2, inside: Rect2) -> Rect2:
	var d: Vector2 = DIRS[i % DIRS.size()]
	var reach: float = REACH[i / DIRS.size()]
	## diagonal labels start a little inward of the dot, as on the mock-ups
	var c := dot + d * (dims * 0.5 + Vector2(reach, reach) * (Vector2(0.5, 1.0) if d.x * d.y != 0.0 else Vector2.ONE))
	var p := c - dims * 0.5
	p.x = clampf(p.x, inside.position.x, maxf(inside.position.x, inside.end.x - dims.x))
	p.y = clampf(p.y, inside.position.y, maxf(inside.position.y, inside.end.y - dims.y))
	return Rect2(p, dims)


func _draw() -> void:
	for s in signs:
		if s.alpha > 0.01 and s.at != Vector2.INF:
			leader(self, Rect2(s.panel.position, s.panel.size), s.dot, s.alpha, s.seen, _color(s.kind))


## Cream line with a navy edge from the label to the dot.
static func leader(c: CanvasItem, r: Rect2, dot: Vector2, a := 1.0, seen := true, col := UiKit.NAVY) -> void:
	var near := dot.clamp(r.position + Vector2(24, 8), r.end - Vector2(24, 8))
	var navy := Color(UiKit.NAVY, a)
	var cream := Color(UiKit.CREAM, a)
	c.draw_line(near, dot, navy, 9.0, true)
	c.draw_line(near, dot, cream, 4.5, true)
	if seen:
		c.draw_circle(dot, 11.5, navy, true, -1, true)
		c.draw_circle(dot, 7.5, cream, true, -1, true)
	else:
		var d := (dot - r.get_center()).normalized()
		var n := d.orthogonal()
		c.draw_colored_polygon(PackedVector2Array([dot + d * 20.0, dot - d * 8.0 + n * 18.0, dot - d * 8.0 - n * 18.0]), cream)
		c.draw_colored_polygon(PackedVector2Array([dot + d * 12.0, dot - d * 4.0 + n * 11.0, dot - d * 4.0 - n * 11.0]), Color(col, a))
