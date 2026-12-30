class_name JobMap
extends UiScreen
## The city as Oda prints it, from the real plan: a pin where every job is, the
## ways in to the one selected at their places, and what is known about it.

signal chosen(job_id: String)

const TOWARDS := {SIDE_LEFT: Vector2.LEFT, SIDE_TOP: Vector2.UP, SIDE_RIGHT: Vector2.RIGHT, SIDE_BOTTOM: Vector2.DOWN}

var _pins: Array[Button] = []
var _board: Control
var _city: CityMap
var _over: Control ## tips of the pins, start and ways
var _marks: Array[Dictionary] = [] ## {spot, rect, letter or "", found} on the board
var _title: Label
var _where: Label
var _swatch: DyeSwatch
var _blurb: Label
var _facts: Label
var _ways: VBoxContainer
var _selected := 0


func _init() -> void:
	scrim = 0.72


func build() -> void:
	var v := UiKit.vbox(18)
	body.add_child(v)
	var h := UiKit.hbox(26)
	v.add_child(UiKit.grow(h))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(Color("6b4329"), 14, Vector2(16, 16)))
	frame.size_flags_stretch_ratio = 1.55
	h.add_child(UiKit.grow(frame))
	_board = Control.new()
	_board.clip_contents = true
	_board.custom_minimum_size = Vector2(600, 400)
	frame.add_child(_board)
	_city = CityMap.new()
	_over = Control.new()
	_over.mouse_filter = MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	for c: Control in [_city, _over]:
		_board.add_child(c)
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_board.resized.connect(_place)
	var card := UiKit.panel()
	h.add_child(UiKit.grow(card))
	var sc := UiKit.scroll()
	card.add_child(sc)
	var d := UiKit.vbox(16)
	sc.add_child(UiKit.grow(d, true, false))
	_title = UiKit.label("", "Title")
	var q := UiKit.hbox(14)
	_swatch = DyeSwatch.new(0, Vector2(64, 40))
	_where = UiKit.label("", "Sub")
	q.add_child(_swatch)
	q.add_child(_where)
	_blurb = UiKit.label("")
	_facts = UiKit.label("")
	_ways = UiKit.vbox(12)
	for c: Control in [_title, q, _blurb, _ways, _facts]:
		d.add_child(c)
	for i in JobBook.all().size():
		_board.add_child(_pin(i))
	v.add_child(footer([["ui_accept", "Take this job"], ["ui_cancel", "Back"]]))
	_show(maxi(0, JobBook.index_of(Game.job_id)))


func _pin(i: int) -> Button:
	var job: Dictionary = JobBook.all()[i]
	var b := Button.new()
	b.text = str(i + 1)
	b.accessibility_name = job.title
	UiKit.show_focus(b, "Pin" if JobBook.is_open(i) else "PinShut", "PinFocus")
	b.focus_entered.connect(_show.bind(i))
	b.pressed.connect(_choose.bind(i))
	_pins.append(b)
	return b


func first() -> Control:
	return _pins[_selected] if not _pins.is_empty() else null


## Each pin stands over its place, or beside it where another is in the way.
func _place() -> void:
	if _city.zoom() < 0.1:
		return
	var taken: Array[Rect2] = []
	for i in _pins.size():
		var b := _pins[i]
		b.reset_size()
		var side_px := maxf(b.get_combined_minimum_size().x, b.get_combined_minimum_size().y)
		b.size = Vector2.ONE * side_px
		var want := _spot(i) - Vector2(0, side_px * 0.5 + 12.0)
		var r := CityMap.clear_near(want, b.size + Vector2.ONE * 6.0, taken, _city.field().grow(-4.0))
		b.position = r.get_center() - b.size * 0.5
		taken.append(r)
	_city.keep_clear = taken
	_city.redraw()
	_link()
	_mark()


func _spot(i: int) -> Vector2:
	return _city.to_board(CityMap.target(JobBook.all()[i].id))


## Arrows go to the nearest pin that way, as the eye would.
func _link() -> void:
	for b in _pins:
		for to: int in TOWARDS:
			var best: Button = null
			var least := INF
			for o in _pins:
				var d := o.get_rect().get_center() - b.get_rect().get_center()
				var along := d.dot(TOWARDS[to])
				var across := absf(d.cross(TOWARDS[to]))
				if o != b and along > 0.0 and across <= along * 1.2 and along + across * 1.6 < least:
					least = along + across * 1.6
					best = o
			b.set_focus_neighbor(to, b.get_path_to(best) if best != null else NodePath())


## Lay out the start and the ways in of the selected job round their places.
func _mark() -> void:
	_marks.clear()
	_over.queue_redraw()
	if not JobBook.is_open(_selected) or _city.zoom() < 0.1:
		return
	var job: Dictionary = JobBook.all()[_selected]
	var found: Array = Save.data.jobs.get(job.id, {}).get("routes", [])
	var taken := _city.keep_clear.duplicate()
	taken.append_array(_city.labels)
	var box := Vector2.ONE * (UiKit.fs(22) * 1.55 + 4.0)
	for i in job.routes.size():
		var id: String = job.routes[i].id
		_add_mark(_city.to_board(CityMap.way(job.id, id)), box, taken, WayBadge.letter_of(i), found.has(id))
	_add_mark(_city.to_board(CityMap.start(job.id)), box, taken, "", false)


func _add_mark(at: Vector2, box: Vector2, taken: Array[Rect2], letter: String, found: bool) -> void:
	var r := CityMap.clear_near(at, box, taken, _city.field().grow(-4.0))
	taken.append(r)
	_marks.append({"spot": at, "rect": r, "letter": letter, "found": found})


func _show(i: int) -> void:
	_selected = i
	var job: Dictionary = JobBook.all()[i]
	var open := JobBook.is_open(i)
	_title.text = "%d. %s" % [i + 1, job.title]
	_where.text = Quarter.NAMES[job.quarter]
	_swatch.set_dye(Quarter.dye(job.quarter))
	_blurb.text = job.blurb if open else "Not yet. Finish the jobs before it first."
	var facts: Array[String] = []
	for c in _ways.get_children():
		_ways.remove_child(c)
		c.queue_free()
	if open:
		var rec: Dictionary = Save.data.jobs.get(job.id, {})
		var found: Array = rec.get("routes", [])
		for k in job.routes.size():
			_ways.add_child(_way(job.routes[k], found.has(job.routes[k].id), WayBadge.letter_of(k)))
		if rec.get("done", false):
			var best := JobBook.best(job.id)
			facts.append("Done." + (" Best time %s." % UiKit.clock(best) if best > 0.0 else ""))
			facts.append("Never seen changing: %s." % ("yes" if rec.unseen else "not yet"))
			facts.append("Ways in found: %d of %d." % [found.size(), maxi(job.routes.size(), found.size())])
			if job.letter >= 0:
				facts.append("The %s letter: %s." % [Dye.label(Quarter.dye(job.letter)), "delivered" if Save.data.delivered.has(job.id) else "not delivered"])
		elif job.tool != "" and not Save.data.tools.has(job.tool):
			facts.append("From Oda, for this: %s." % job.reward.trim_suffix("."))
	_facts.text = "\n".join(facts)
	_facts.visible = _facts.text != ""
	_mark()


## One way in: the letter it has on the map, ticked once it has been used, its
## name, and what it asks of you.
func _way(r: Dictionary, found: bool, letter: String) -> Control:
	var p := UiKit.panel("Inset")
	p.accessibility_name = "%s, %s" % [r.name, "found" if found else "not found yet"]
	var h := UiKit.hbox(16)
	p.add_child(h)
	h.add_child(WayBadge.make(letter, found))
	var v := UiKit.vbox(0)
	h.add_child(UiKit.grow(v, true, false))
	v.add_child(UiKit.label(r.name, "Strong"))
	var hint: String = r.hint.trim_suffix(".") + "." if r.hint != "" else ""
	if r.plain:
		hint = (hint + " Any colour will do.").strip_edges()
	if hint != "":
		v.add_child(UiKit.label(hint, "Small"))
	return p


func _choose(i: int) -> void:
	if JobBook.is_open(i):
		chosen.emit(JobBook.all()[i].id)
	else:
		_say("no")


func _draw_over() -> void:
	for i in _pins.size():
		if i != _selected:
			_tip(_pins[i].get_rect().get_center(), _spot(i), UiKit.CREAM if JobBook.is_open(i) else UiKit.TRACK, UiKit.NAVY if JobBook.is_open(i) else UiKit.TRACK)
	_tip(_pins[_selected].get_rect().get_center(), _spot(_selected), UiKit.NAVY, UiKit.YELLOW)
	for m in _marks:
		var at: Vector2 = m.rect.get_center()
		if at.distance_to(m.spot) > m.rect.size.x * 0.4:
			_over.draw_line(at, m.spot, UiKit.CREAM, 7.0, true)
			_over.draw_line(at, m.spot, UiKit.NAVY_DEEP, 3.5, true)
			_over.draw_circle(m.spot, 6.5, UiKit.CREAM, true, -1, true)
			_over.draw_circle(m.spot, 4.5, UiKit.NAVY_DEEP, true, -1, true)
	for m in _marks:
		if m.letter != "":
			WayBadge.mark(_over, m.rect.get_center(), m.letter, m.found)
		else:
			_home(m.rect.get_center(), m.rect.size.x * 0.5 - 2.0)


## The foot of a pin, from its middle to the place it means.
func _tip(from: Vector2, to: Vector2, edge: Color, fill: Color) -> void:
	var side_by := from.direction_to(to).orthogonal()
	if from.distance_to(to) < 2.0:
		return
	var out := from.direction_to(to)
	for e: Array in [[15.0, edge, 5.0], [10.0, fill, 0.0]]:
		var pts := PackedVector2Array([from + side_by * e[0], to + out * e[2], from - side_by * e[0]])
		_over.draw_colored_polygon(pts, e[1])
		_over.draw_polyline(pts, e[1], 1.5, true)


## Where the job starts: a small house.
func _home(at: Vector2, r: float) -> void:
	_over.draw_circle(at, r, UiKit.NAVY_DEEP, true, -1, true)
	_over.draw_circle(at, r - 2.5, UiKit.CREAM, true, -1, true)
	var k := r * 0.62
	_over.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -k), at + Vector2(k, -k * 0.05), at + Vector2(k * 0.68, -k * 0.05), at + Vector2(k * 0.68, k * 0.8),
		at + Vector2(-k * 0.68, k * 0.8), at + Vector2(-k * 0.68, -k * 0.05), at + Vector2(-k, -k * 0.05)]), UiKit.NAVY)
	_over.draw_rect(Rect2(at + Vector2(-k * 0.18, k * 0.2), Vector2(k * 0.36, k * 0.6)), UiKit.CREAM)
