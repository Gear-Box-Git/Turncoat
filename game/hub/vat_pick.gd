class_name VatPick
extends UiScreen
## Which vat to dip in before setting out: the coat, or the flask.

signal picked(dye: int)

const NOTES := {
	Dye.NONE: "Belongs nowhere, wanted by nobody.", Dye.RED: "At home in the courts.",
	Dye.YELLOW: "At home in the market.", Dye.BLUE: "At home in the harbour.",
}

var flask := false


static func for_flask() -> VatPick:
	var v := VatPick.new()
	v.flask = true
	return v


func _init() -> void:
	scrim = 0.6


func build() -> void:
	var v := UiKit.vbox(22)
	body.add_child(v)
	var sc := UiKit.scroll()
	v.add_child(sc)
	var mid := CenterContainer.new()
	sc.add_child(UiKit.grow(mid))
	var card := UiKit.panel()
	card.custom_minimum_size.x = 1100
	mid.add_child(card)
	var list := UiKit.vbox(14)
	card.add_child(list)
	list.add_child(UiKit.label("Fill the flask" if flask else "Pick your starting colour", "Title"))
	if flask:
		list.add_child(UiKit.label("One splash, wherever you are. Any vat on a roof fills it again."))
	var now: int = Game.flask_dye if flask else Game.start_dye
	for d: int in ([Dye.RED, Dye.YELLOW, Dye.BLUE] if flask else [Dye.NONE, Dye.RED, Dye.YELLOW, Dye.BLUE]):
		list.add_child(ChoiceCard.make([d], UiKit.cap(Dye.label(d)), flask_note(d) if flask else coat_note(d), func() -> void: picked.emit(d), now == d))
	v.add_child(footer([["ui_accept", "Fill it" if flask else "Dye your coat"], ["ui_cancel", "Back"]]))


static func _wet_today(d: int) -> bool:
	var job := JobBook.find(Game.job_id)
	return not job.is_empty() and d in job.days[clampi(Game.day_index, 0, 2)].wet


static func coat_note(d: int) -> String:
	return NOTES[d] + (" It also hangs wet that day." if _wet_today(d) else "")


## What a splash does, but only the mixes Ilo has already found out about.
static func flask_note(d: int) -> String:
	var out: Array[String] = []
	for other: int in Dye.PRIMARIES:
		var m := Dye.mix(other, d)
		if other != d and Save.data.mixes.has(m):
			out.append("%s on wet %s." % [UiKit.cap(Dye.label(m)), Dye.label(other)])
	if out.is_empty():
		out.append(UiKit.cap(Dye.label(d)) + " on a dry coat. On a wet one, try it and see.")
	if not _wet_today(d) and not JobBook.find(Game.job_id).is_empty():
		out.append("None hangs wet that day.")
	return " ".join(out)


func first() -> Control:
	for c in find_children("*", "ChoiceCard", true, false):
		if c.on:
			return c
	return super.first()
