class_name Results
extends UiScreen
## After a job. Results.open(self, {...}) with any of:
##   job_id, day (name), time (s), best_before (s, 0 for none),
##   improved {best, unseen, route} (from Save.record_job), unseen: bool,
##   route (name), delivered: bool, unlocked: [text, ...]

var data := {}
var layer: CanvasLayer
var _home: Button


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
	var job := JobBook.find(str(data.get("job_id", Game.job_id)))
	var rec: Dictionary = Save.data.jobs.get(job.get("id", ""), {})
	var better: Dictionary = data.get("improved", {})
	var v := UiKit.vbox(18)
	body.add_child(v)
	var card := UiKit.panel()
	card.custom_minimum_size.x = 1240
	card.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(UiKit.grow(card, false, true))
	var outer := UiKit.vbox(18)
	card.add_child(outer)
	outer.add_child(UiKit.label("Job done", "Gold"))
	outer.add_child(UiKit.label(job.get("title", "The job"), "Huge"))
	var sc := UiKit.scroll()
	outer.add_child(sc)
	var list := UiKit.vbox(16)
	sc.add_child(UiKit.grow(list, true, false))
	if data.get("delivered", false):
		list.add_child(_row("The letter", "Delivered", true))
	var t := float(data.get("time", 0.0))
	list.add_child(_row("Time" + (", " + str(data.day) if data.has("day") else ""), UiKit.clock(t), better.get("best", false), "New best" ))
	var before := float(data.get("best_before", 0.0))
	if before > 0.0:
		list.add_child(_row("Best before", UiKit.clock(before)))
	list.add_child(_row("Never seen changing", "Yes" if data.get("unseen", false) else "Somebody saw", better.get("unseen", false), "First time"))
	var found: int = rec.get("routes", []).size()
	var total: int = maxi(found, job.get("routes", []).size())
	list.add_child(_row("Way in", str(data.get("route", "Your own")), better.get("route", false), "New"))
	if total > 0:
		list.add_child(_row("Ways found", "%d of %d" % [found, total]))
	for u: Variant in data.get("unlocked", []):
		var p := PanelContainer.new()
		p.theme_type_variation = "RowOn"
		p.add_child(UiKit.label(str(u), "Gold"))
		list.add_child(p)
	var b := UiKit.hbox(16)
	outer.add_child(b)
	_home = UiKit.button("Back to the laundry", _go.bind("res://hub/laundry.tscn", "The laundry"))
	b.add_child(_home)
	b.add_child(UiKit.button("Do it again", _go.bind(Laundry.PLAY, job.get("title", ""))))
	v.add_child(footer([["ui_accept", "Choose"]]))


func first() -> Control:
	return _home


func _row(what: String, value: String, star := false, badge := "") -> Control:
	var h := UiKit.hbox(18)
	var a := UiKit.label(what, "Sub")
	h.add_child(a)
	var cell := UiKit.hbox(18)
	cell.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(cell)
	cell.add_child(UiKit.label(value, "Gold" if star else "Strong"))
	if star and badge != "":
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(UiKit.YELLOW, 8, Vector2(12, 2)))
		p.size_flags_vertical = SIZE_SHRINK_CENTER
		p.add_child(UiKit.label(badge, "Ink", false))
		cell.add_child(p)
	return h


func _go(path: String, title: String) -> void:
	get_tree().paused = false
	Loading.go(path, title)
	if layer != null:
		layer.queue_free()
