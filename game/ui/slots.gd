class_name Slots
extends UiScreen
## The three save slots. `fresh` starts a new game in the one picked.

signal chosen(slot: int, new_game: bool)

var fresh := false


func _init() -> void:
	scrim = 0.72


func build() -> void:
	var v := UiKit.vbox(22)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(v)
	var card := UiKit.panel()
	card.size_flags_horizontal = SIZE_SHRINK_CENTER
	card.custom_minimum_size.x = 1300
	v.add_child(UiKit.grow(card, false, true))
	var cv := UiKit.vbox(20)
	card.add_child(cv)
	cv.add_child(UiKit.label("Start in which slot?" if fresh else "Load which game?", "Title"))
	var sc := UiKit.scroll()
	cv.add_child(sc)
	var list := UiKit.vbox(16)
	sc.add_child(UiKit.grow(list, true, false))
	for i in Save.SLOTS:
		list.add_child(_slot(Save.slot_info(i)))
	cv.add_child(UiKit.button("Back", back))
	v.add_child(footer([["ui_accept", "Choose"], ["ui_cancel", "Back"]]))


func _slot(info: Dictionary) -> Control:
	var h := UiKit.hbox(14)
	var text := "%d.  Empty" % (info.slot + 1)
	if info.lost:
		text = "%d.  Damaged, cannot be read" % (info.slot + 1)
	elif info.used:
		text = "%d.  %d of %d jobs done, %s played%s" % [info.slot + 1, info.jobs_done, JobBook.all().size(), hours(info.played),
			"\nLast played " + Time.get_date_string_from_unix_time(info.stamp) if info.stamp > 0 else ""]
	var b := UiKit.button(text, _pick.bind(info))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 110
	b.disabled = not fresh and not info.used
	if b.disabled:
		b.focus_mode = FOCUS_NONE
	h.add_child(b)
	if info.used or info.lost:
		var e := UiKit.button("Erase", _erase.bind(info.slot))
		e.size_flags_horizontal = SIZE_SHRINK_END
		e.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(e)
	return h


static func hours(s: float) -> String:
	var m := int(s / 60.0)
	return "%d min" % m if m < 60 else "%d h %d min" % [m / 60, m % 60]


func _pick(info: Dictionary) -> void:
	if fresh and info.used:
		open_child(UiDialog.make("Start over in slot %d?" % (info.slot + 1), "The game already in this slot will be replaced.",
			[["Start a new game", func() -> void: chosen.emit(info.slot, true)], ["Keep it", Callable()]]), false)
	else:
		chosen.emit(info.slot, fresh)


func _erase(s: int) -> void:
	open_child(UiDialog.make("Erase slot %d?" % (s + 1), "This cannot be undone.",
		[["Erase it", _really.bind(s)], ["Keep it", Callable()]]), false)


func _really(s: int) -> void:
	Save.erase_slot(s)
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	_last_focus = null
	build()
	refocus.call_deferred()
