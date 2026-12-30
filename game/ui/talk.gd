class_name Talk
extends UiScreen
## Talking to Oda. Lines come from assets/ui/oda.json; each entry is
##   {"id", "when": {...}, "lines": [[speaker, text], ...]}
## `when` may hold done_min, done_max, tool, mix, next_job, done_job,
## and found: a secret, as kept in Save.data.heard. The first
## entry not yet heard that fits is used; after that, the `again` ones by turns.

const DATA := "res://assets/ui/oda.json"

static var _turn := 0

var lines: Array = []
var _i := 0
var _who: Label
var _text: Label
var _next: Button


static func next() -> Talk:
	var t := Talk.new()
	var fits: Array = []
	for e: Dictionary in entries():
		if not fit(e.get("when", {})):
			continue
		if e.get("again", false):
			fits.append(e)
		elif not Save.data.heard.has(e.id):
			Save.data.heard.append(e.id)
			t.lines = e.lines
			return t
	if not fits.is_empty():
		t.lines = fits[_turn % fits.size()].lines
		_turn += 1
	else:
		t.lines = [["Oda", "Mind the stairs."]]
	return t


## Does Oda have something to say that you have not heard?
static func news() -> bool:
	return entries().any(func(e: Dictionary) -> bool:
		return not e.get("again", false) and not Save.data.heard.has(e.id) and fit(e.get("when", {})))


static func entries() -> Array:
	if ResourceLoader.exists(DATA):
		var j: Variant = load(DATA)
		if j is JSON and j.data is Dictionary and j.data.get("entries") is Array:
			return j.data.entries
	return []


static func fit(w: Dictionary) -> bool:
	var done := Save.count_done(Save.data)
	if done < int(w.get("done_min", 0)) or done > int(w.get("done_max", 99)):
		return false
	if w.has("tool") and not Save.data.tools.has(w.tool):
		return false
	if w.has("mix") and not Save.data.mixes.has(Dye.from_name(w.mix)):
		return false
	if w.has("done_job") and not JobBook.is_done(w.done_job):
		return false
	if w.has("found") and not Save.data.heard.has(w.found):
		return false
	return not w.has("next_job") or Game.job_id == w.next_job


func _init() -> void:
	scrim = 0.0


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var v := UiKit.vbox(16)
	v.alignment = BoxContainer.ALIGNMENT_END
	body.add_child(v)
	var card := UiKit.panel()
	card.custom_minimum_size.x = 1300
	card.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(card)
	var c := UiKit.vbox(12)
	card.add_child(c)
	_who = UiKit.label("", "Gold")
	_text = UiKit.label("")
	_text.custom_minimum_size.y = 80
	c.add_child(_who)
	c.add_child(_text)
	_next = UiKit.button("Go on", _step)
	c.add_child(_next)
	_show()


func _show() -> void:
	_who.text = str(lines[_i][0])
	_text.text = str(lines[_i][1])
	_next.text = "Go on" if _i < lines.size() - 1 else "Back to work"


func _step() -> void:
	_i += 1
	if _i >= lines.size():
		back()
	else:
		_show()
