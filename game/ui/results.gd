class_name Results
extends UiScreen
## After a job, on one page: the time against your best, which ways in are
## found, whether anybody saw you change, the letter, what is new, and where to
## go next. Results.open(self, {...}) with any of:
##   job_id, day (name), time (s), best_before (s, 0 for none),
##   improved {best, unseen, route} (from Save.record_job), unseen: bool,
##   route (name), delivered: bool, unlocked: [text, ...]

const SETTLE := 0.6 ## seconds before the page answers

var data := {}
var layer: CanvasLayer
var _next: Button
var _job := {}
var _leaving := false
var _age := 0.0


static func open(from: Node, d: Dictionary) -> Results:
	var l := CanvasLayer.new()
	l.layer = 60
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	var r: Results = load("res://ui/results.tscn").instantiate()
	r.data = d
	r.layer = l
	l.add_child(r)
	from.get_tree().current_scene.add_child(l)
	from.get_tree().paused = true
	return r


func _init() -> void:
	scrim = 0.72
	can_back = false


func build() -> void:
	_job = JobBook.find(str(data.get("job_id", Game.job_id)))
	var big := UiKit.scale() > 1.3 # one column, and headings that leave room to read
	var v := UiKit.vbox(18)
	body.add_child(v)
	var card := UiKit.panel()
	card.custom_minimum_size.x = 1740 if big else 1480
	card.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(UiKit.grow(card, false, true))
	var outer := UiKit.vbox(18)
	card.add_child(outer)
	var sc := UiKit.scroll()
	outer.add_child(sc)
	var list := UiKit.vbox(18)
	sc.add_child(UiKit.grow(list, true, false))
	var head := UiKit.vbox(0)
	list.add_child(head)
	head.add_child(UiKit.label({Game.Mode.TIME_TRIAL: "Done, against the clock", Game.Mode.REPLAY: "Done again"}.get(Game.mode, "Job done"), "Gold"))
	head.add_child(UiKit.label(_job.get("title", "The job"), "Title" if big else "Huge"))
	var grid := GridContainer.new()
	grid.columns = 1 if big else 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	list.add_child(UiKit.grow(grid, true, false))
	grid.add_child(_times(big))
	grid.add_child(_marks())
	for u: Variant in data.get("unlocked", []):
		if str(u).begins_with("New job: ") and _onward().begins_with("Next job: "):
			continue # the button names it
		var p := PanelContainer.new()
		p.theme_type_variation = "RowOn"
		p.add_child(UiKit.label(str(u), "Gold"))
		list.add_child(p)
	var home := UiKit.button(_onward(), _go.bind(Laundry.HOME, "The laundry"))
	var again := UiKit.button("Try again" if Game.mode == Game.Mode.TIME_TRIAL else "Do it again", retry)
	var b := UiKit.hbox(16)
	outer.add_child(b)
	_next = again if Game.mode == Game.Mode.TIME_TRIAL else home
	b.add_child(_next)
	b.add_child(home if _next == again else again)
	v.add_child(footer([["ui_accept", "Choose"], ["interact", again.text]]))


func first() -> Control:
	return _next


## Where going home leads: the laundry has the next job laid out already.
func _onward() -> String:
	var next := JobBook.find(JobBook.next_id())
	if Game.mode != Game.Mode.STORY or next.is_empty() or JobBook.is_done(next.id):
		return "Back to the laundry"
	return "Next job: %s" % next.title


# --- the time ----------------------------------------------------------------

func _times(big: bool) -> Control:
	var better: Dictionary = data.get("improved", {})
	var t := float(data.get("time", 0.0))
	var p := UiKit.panel("Inset")
	var v := UiKit.vbox(6)
	p.add_child(UiKit.grow(v))
	UiKit.grow(p)
	v.add_child(UiKit.label("Your time", "Sub"))
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 20)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(h)
	h.add_child(UiKit.label(UiKit.clock(t), "Title" if big else "Huge", false))
	if better.get("best", false):
		h.add_child(_new("New best"))
	v.add_child(UiKit.label(against(t, float(data.get("best_before", 0.0))), "Body"))
	var best: Dictionary = Save.data.jobs.get(_job.get("id", ""), {}).get("best", {})
	var days := UiKit.vbox(4)
	v.add_child(days)
	days.add_child(UiKit.label("Best on each washing day", "Sub"))
	for d: Dictionary in _job.get("days", []):
		var today: bool = d.name == str(data.get("day", ""))
		var row := UiKit.hbox(18)
		row.add_child(UiKit.label(d.name + (" (this one)" if today else ""), "Strong" if today else "Body"))
		var l := UiKit.label(UiKit.clock(best[d.name]) if best.has(d.name) else "Not yet", "Strong" if today else "Body", false)
		row.add_child(l)
		days.add_child(row)
	return p


## The run in a sentence, next to the best one before it on the same day.
static func against(t: float, before: float) -> String:
	if before <= 0.0:
		return "Your first on this washing day."
	var d := absf(t - before)
	if d < 0.05:
		return "The same as your best."
	var by := UiKit.clock(d) if d >= 60.0 else "%.1f s" % d
	return ("%s faster than your old best, %s." if t < before else "%s slower than your best, %s.") % [by, UiKit.clock(before)]


# --- the rest of the marks ---------------------------------------------------

func _marks() -> Control:
	var better: Dictionary = data.get("improved", {})
	var rec: Dictionary = Save.data.jobs.get(_job.get("id", ""), {})
	var found: Array = rec.get("routes", [])
	var p := UiKit.panel("Inset")
	var v := UiKit.vbox(14)
	p.add_child(UiKit.grow(v))
	UiKit.grow(p)
	v.add_child(_mark("Your way in", str(data.get("route", "Your own")), true, "New" if better.get("route", false) else ""))
	var ways: Array = _job.get("routes", [])
	if not ways.is_empty():
		var n := ways.filter(func(r: Dictionary) -> bool: return found.has(r.id)).size()
		var m := _mark("Ways in found", "%d of %d" % [n, ways.size()], n == ways.size())
		var row := HFlowContainer.new()
		row.mouse_filter = MOUSE_FILTER_IGNORE
		for i in ways.size():
			row.add_child(WayBadge.make(WayBadge.letter_of(i), found.has(ways[i].id)))
		m.add_child(row)
		v.add_child(m)
	var unseen: bool = data.get("unseen", false)
	v.add_child(_mark("Never seen changing", "Yes" if unseen else ("Not this time, but before" if rec.get("unseen", false) else "Not this time"),
			unseen, "First time" if better.get("unseen", false) else ""))
	if data.get("delivered", false):
		v.add_child(_mark("The %s letter" % Dye.label(Quarter.dye(_job.letter)) if _job.get("letter", -1) >= 0 else "The letter", "Delivered", true))
	return p


func _mark(what: String, value: String, good: bool, badge := "") -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.add_child(UiKit.label(what, "Sub"))
	var h := UiKit.hbox(18)
	v.add_child(h)
	h.add_child(UiKit.label(value, "Gold" if good else "Strong"))
	if badge != "":
		h.add_child(_new(badge))
	return v


func _new(text: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(UiKit.YELLOW, 8, Vector2(12, 2)))
	p.size_flags_vertical = SIZE_SHRINK_CENTER
	p.add_child(UiKit.label(text, "Ink", false))
	return p


# --- and then ----------------------------------------------------------------

func _process(dt: float) -> void:
	_age += dt


## A jump or a grab still being pressed when the page opens must not turn it.
func _input(e: InputEvent) -> void:
	if _age < SETTLE and (e.is_action_pressed("ui_accept") or e.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		return
	super._input(e)


func _unhandled_input(e: InputEvent) -> void:
	if awake() and e.is_action_pressed("interact") and not e.is_echo():
		get_viewport().set_input_as_handled()
		retry()
		return
	super._unhandled_input(e)


## The same job, day and coat, from the start.
func retry() -> void:
	if Game.mode == Game.Mode.STORY:
		Game.mode = Game.Mode.REPLAY # the story has had this one
	_go(Laundry.PLAY, _job.get("title", ""))


func _go(path: String, title: String) -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().paused = false
	Loading.go(path, title)
	if layer != null:
		layer.queue_free()
