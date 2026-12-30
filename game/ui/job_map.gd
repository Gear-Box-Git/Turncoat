class_name JobMap
extends UiScreen
## The city as Oda paints it: four quarters of little roofs round the dome,
## a pin for every job, and what is known about the one selected.

signal chosen(job_id: String)

var _pins: Array[Button] = []
var _board: Control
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
	_board.draw.connect(_draw_board)
	_board.resized.connect(_place)
	frame.add_child(_board)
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


## Jobs of one quarter sit in a loose zigzag inside it.
static func pin_spot(i: int) -> Vector2:
	var jobs := JobBook.all()
	var quarter: int = jobs[i].quarter
	var nth := 0
	for k in i:
		if jobs[k].quarter == quarter:
			nth += 1
	var row := nth / 2
	var at := Vector2(0.11 + 0.20 * (nth % 2) + 0.05 * (row % 2), 0.13 + 0.125 * row)
	if quarter in [Quarter.YELLOW, Quarter.GREEN]:
		at.x = 1.0 - at.x
	if quarter in [Quarter.YELLOW, Quarter.RED]:
		at.y = 1.0 - at.y
	return at


func _place() -> void:
	for i in _pins.size():
		var b := _pins[i]
		b.reset_size()
		b.size = Vector2.ONE * maxf(b.get_combined_minimum_size().x, b.get_combined_minimum_size().y)
		b.position = (pin_spot(i) * _board.size - b.size * 0.5).clamp(Vector2.ZERO, _board.size - b.size)
	_board.queue_redraw()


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
		for r: Dictionary in job.routes:
			_ways.add_child(_way(r, found.has(r.id)))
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
	_board.queue_redraw()


## One way in: a tick once it has been used, its name, what it asks of you.
func _way(r: Dictionary, found: bool) -> Control:
	var p := UiKit.panel("Inset")
	var h := UiKit.hbox(16)
	p.add_child(h)
	var tick := Control.new()
	tick.custom_minimum_size = Vector2(34, 34)
	tick.size_flags_vertical = SIZE_SHRINK_CENTER
	tick.draw.connect(func() -> void:
		tick.draw_arc(Vector2(17, 17), 14, 0, TAU, 40, UiKit.YELLOW if found else UiKit.TRACK, 3.5, true)
		if found:
			tick.draw_polyline(PackedVector2Array([Vector2(10, 17), Vector2(15.5, 23), Vector2(25, 11)]), UiKit.YELLOW, 4.5, true))
	h.add_child(tick)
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


func _draw_board() -> void:
	var s := _board.size
	_board.draw_style_box(UiKit.box(Color("f6e8cb"), 6, Vector2.ZERO), Rect2(Vector2.ZERO, s))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cols := 5
	var rows := 5
	for q in 4:
		var c := Dye.color(Quarter.dye(q))
		var right := q in [Quarter.YELLOW, Quarter.GREEN]
		var low := q in [Quarter.YELLOW, Quarter.RED]
		var area := Rect2(s.x * (0.55 if right else 0.03), s.y * (0.55 if low else 0.04), s.x * 0.42, s.y * 0.41)
		for i in cols:
			for k in rows:
				var cell := Vector2(area.size.x / cols, area.size.y / rows)
				var dims := cell * Vector2(rng.randf_range(0.62, 0.84), rng.randf_range(0.55, 0.74))
				var at := area.position + Vector2(i, k) * cell + Vector2(rng.randf_range(2, 10), rng.randf_range(2, 8))
				if (at + dims * 0.5).distance_to(s * 0.5) < s.y * 0.2:
					continue
				var tint := c.lerp(Color("f6e8cb"), 0.30 + rng.randf() * 0.16)
				_board.draw_style_box(UiKit.box(Color(0.35, 0.22, 0.1, 0.22), 4, Vector2.ZERO), Rect2(at + Vector2(3, 5), dims))
				_board.draw_style_box(UiKit.box(tint, 4, Vector2.ZERO), Rect2(at, dims))
				_board.draw_line(at + Vector2(4, dims.y * 0.5), at + Vector2(dims.x - 4, dims.y * 0.5), tint.darkened(0.14), 2.0)
	var r := s.y * 0.105
	_board.draw_circle(s * 0.5 + Vector2(4, 7), r, Color(0.35, 0.22, 0.1, 0.25), true, -1, true)
	_board.draw_circle(s * 0.5, r, Dye.color(Dye.RED), true, -1, true)
	_board.draw_circle(s * 0.5 - Vector2(r, r) * 0.25, r * 0.55, Dye.color(Dye.RED).lightened(0.18), true, -1, true)
	_board.draw_circle(s * 0.5, r * 0.14, UiKit.YELLOW, true, -1, true)
