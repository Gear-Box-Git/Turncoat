class_name Timetable
extends UiScreen
## The three washing days of the chosen job, side by side, and the way out.

signal day_changed
signal set_out(mode: int)
signal dyed(dye: int)
signal filled(dye: int)

var _go: Button
var _cards: Array[ChoiceCard] = []
var _vats := {} ## "coat" and "flask" -> ChoiceCard
var _mode: int = Game.Mode.STORY


func _init() -> void:
	scrim = 0.72


func build() -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	_cards.clear()
	var job := JobBook.find(Game.job_id)
	var v := UiKit.vbox(16)
	body.add_child(v)
	if job.is_empty():
		v.add_child(UiKit.label("There is no job to choose a day for.", "Title"))
		v.add_child(UiKit.button("Back", back))
		return
	var card := UiKit.panel()
	v.add_child(UiKit.grow(card))
	var cv := UiKit.vbox(18)
	card.add_child(cv)
	cv.add_child(UiKit.label("Washing days: %s" % job.title, "Title"))
	var sc := UiKit.scroll()
	cv.add_child(sc)
	var inner := UiKit.vbox(18)
	sc.add_child(UiKit.grow(inner))
	var big := UiKit.scale() > 1.3 # the days then go below each other, so that each fits the page
	var row: BoxContainer = UiKit.vbox(14) if big else UiKit.hbox(20)
	inner.add_child(UiKit.grow(row))
	var best: Dictionary = Save.data.jobs.get(job.id, {}).get("best", {})
	for i in mini(3, job.days.size()):
		var d: Dictionary = job.days[i]
		var text := "%s.\n%s, %s.\n%s." % [JobBook.wet_words(d.wet), d.weather.trim_suffix("."), d.wind, d.patrols.trim_suffix(".")]
		for k: String in [d.name, str(i)]:
			if best.has(k):
				text += "\nBest time %s" % UiKit.clock(best[k])
				break
		var c := ChoiceCard.make(d.wet, d.name, text, _pick.bind(i), i == Game.day_index, not big)
		row.add_child(c)
		_cards.append(c)
	for i in (0 if big else _cards.size()):
		_cards[i].focus_neighbor_left = _cards[i].get_path_to(_cards[posmod(i - 1, _cards.size())])
		_cards[i].focus_neighbor_right = _cards[i].get_path_to(_cards[(i + 1) % _cards.size()])
	var done := JobBook.is_done(job.id)
	if done:
		if _mode == Game.Mode.STORY:
			_mode = Game.Mode.TIME_TRIAL if Game.mode == Game.Mode.TIME_TRIAL else Game.Mode.REPLAY
		var m := OptionRow.choice("How to play", "", [[Game.Mode.REPLAY, "Play it again"], [Game.Mode.TIME_TRIAL, "Against the clock"]], _mode)
		m.value_changed.connect(func(x: Variant) -> void: _mode = x)
		inner.add_child(m)
	else:
		_mode = Game.Mode.STORY
	var dip := UiKit.hbox(20)
	inner.add_child(dip)
	_vats = {"coat": _vat(Game.start_dye, "You start %s" % ("undyed" if Game.start_dye == Dye.NONE else "in " + Dye.label(Game.start_dye)), false)}
	if "flask" in Save.data.tools:
		_vats["flask"] = _vat(Game.flask_dye, "%s in the flask" % UiKit.cap(Dye.label(Game.flask_dye)), true)
	for c: ChoiceCard in _vats.values():
		dip.add_child(c)
	if _vats.has("flask"):
		_vats.coat.focus_neighbor_right = _vats.coat.get_path_to(_vats.flask)
		_vats.flask.focus_neighbor_left = _vats.flask.get_path_to(_vats.coat)
	_go = UiKit.button("Set out", func() -> void: set_out.emit(_mode))
	cv.add_child(_go)
	v.add_child(footer([["ui_accept", "Choose"], ["ui_cancel", "Back"]]))


## A small card that shows a choice made at the vats and lets it be changed here.
func _vat(d: int, words: String, flask: bool) -> ChoiceCard:
	return ChoiceCard.make([d], words, "", func() -> void:
		var v := VatPick.for_flask() if flask else VatPick.new()
		v.picked.connect(func(to: int) -> void:
			(filled if flask else dyed).emit(to)
			build()
			_last_focus = _vats["flask" if flask else "coat"]
			v.closed.emit())
		open_child(v))


func first() -> Control:
	return _cards[clampi(Game.day_index, 0, _cards.size() - 1)] if not _cards.is_empty() else super.first()


func _pick(i: int) -> void:
	Game.day_index = i
	day_changed.emit()
	build()
	_go.grab_focus.call_deferred()
