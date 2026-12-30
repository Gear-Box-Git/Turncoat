class_name BenchmarkPage
extends UiScreen
## What measuring this computer found: frames a second in each part of the city,
## and the quality that suits it, ready to be taken over.

const REPORT := "res://bench/bench_report.gd"
const BENCH := "res://bench/benchmark.gd"
const NEXT := "res://ui/title.tscn"

var data := {} ## as BenchReport.latest() gives it
var _first: Button


func _init() -> void:
	scrim = 1.0
	can_back = false


static func latest() -> Dictionary:
	return (load(REPORT) as GDScript).call(&"latest") if ResourceLoader.exists(REPORT) else {}


func build() -> void:
	if data.is_empty():
		data = latest()
	var big := UiKit.scale() > 1.3
	var v := UiKit.vbox(18)
	body.add_child(v)
	var card := UiKit.panel()
	card.custom_minimum_size.x = 1740 if big else 1480
	card.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(UiKit.grow(card, false, true))
	var outer := UiKit.vbox(18)
	card.add_child(outer)
	outer.add_child(UiKit.label("This computer", "Title"))
	var sc := UiKit.scroll()
	outer.add_child(sc)
	var list := UiKit.vbox(18)
	sc.add_child(UiKit.grow(list, true, false))
	var b := UiKit.hbox(16)
	if data.is_empty():
		list.add_child(UiKit.label("There are no numbers yet."))
	else:
		list.add_child(UiKit.label(str(data.get("suggest_text", "")), "Gold"))
		list.add_child(_table(big))
		list.add_child(_hardware())
		if not _fits():
			_first = UiKit.button("Use this quality", _use)
			b.add_child(_first)
	var done := UiKit.button("To the title", _leave)
	b.add_child(done)
	if _first == null:
		_first = done
	if ResourceLoader.exists(BENCH):
		b.add_child(UiKit.button("Measure again", func() -> void: (load(BENCH) as GDScript).call(&"start", NEXT)))
	outer.add_child(b)
	v.add_child(footer([["ui_accept", "Choose"]]))


func first() -> Control:
	return _first


## Is what suits this computer already set?
func _fits() -> bool:
	return int(data.get("suggest_quality", Settings.get_v("quality"))) == int(Settings.get_v("quality")) \
			and is_equal_approx(float(data.get("suggest_scale", 1.0)), float(Settings.get_v("render_scale")))


## Frames a second: usual, and in the slowest hundredth, which is what a stutter feels like.
func _table(big: bool) -> Control:
	var p := UiKit.panel("Inset")
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 6)
	p.add_child(UiKit.grow(g, true, false))
	for t: String in ["", "Usual" if big else "Frames a second", "Slowest" if big else "In the slowest moments"]:
		g.add_child(_cell(t, "Sub", t != ""))
	var all: Dictionary = data.merged({"name": "All together"}, true)
	for r: Dictionary in (data.get("parts", []) as Array) + [all]:
		var kind := "Strong" if r.name == all.name else "Body"
		g.add_child(_cell(str(r.get("name", "")), kind, false))
		for k: String in ["fps_avg", "fps_low"]:
			g.add_child(_cell("%d" % roundi(float(r.get(k, 0.0))), kind, true))
	return p


func _cell(text: String, kind: String, number: bool) -> Label:
	var l := UiKit.label(text, kind)
	if number:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _hardware() -> Control:
	var out := PackedStringArray([str(data.get("gpu", "")), str(data.get("cpu", "")),
		"%d by %d, sharpness %d%%. Loading took %.1f s." % [data.get("width", 0), data.get("height", 0), roundi(float(data.get("scale", 1.0)) * 100.0), data.get("load_s", 0.0)]])
	if str(data.get("saved_to", "")) != "":
		out.append("Saved as %s in the game's own folder." % data.saved_to)
	return UiKit.label("\n".join(out), "Small")


func _use() -> void:
	Settings.set_v("quality", int(data.suggest_quality))
	Settings.set_v("render_scale", float(data.get("suggest_scale", 1.0)))
	Settings.save_file()
	_leave()


func _leave() -> void:
	Game.goto_scene(NEXT)
