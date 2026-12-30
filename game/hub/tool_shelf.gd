class_name ToolShelf
extends UiScreen
## The three things Oda lends: what they do, how many go along, which button
## uses them. The flask can be filled from here.

signal fill_wanted

const TOOLS := [
	["flask", "Dye flask", "One splash of dye on yourself, wherever you are. Any vat on a roof fills it again."],
	["hook", "Line hook", "Catches a washing line your hands would miss, a long step further out, and swings it faster. Three to a job."],
	["wax", "Rain wax", "Rain does not touch the dye for one minute. One pot to a job."],
]


func _init() -> void:
	scrim = 0.6


func build() -> void:
	var v := UiKit.vbox(20)
	body.add_child(v)
	var sc := UiKit.scroll()
	v.add_child(sc)
	var mid := CenterContainer.new()
	sc.add_child(UiKit.grow(mid))
	var card := UiKit.panel()
	card.custom_minimum_size.x = 1200
	mid.add_child(card)
	var list := UiKit.vbox(24)
	card.add_child(list)
	list.add_child(UiKit.label("The tools shelf", "Title"))
	for t: Array in TOOLS:
		list.add_child(_line(t))
	list.add_child(UiKit.button("Back", back))
	v.add_child(footer([["ui_accept", "Choose"], ["ui_cancel", "Back"]]))


func _line(t: Array) -> Control:
	var own: bool = t[0] in Save.data.tools
	var h := UiKit.hbox(22)
	h.add_child(ToolIcon.new(t[0], Game.flask_dye, own, 76))
	var v := UiKit.vbox(2)
	h.add_child(UiKit.grow(v, true, false))
	if not own:
		v.add_child(UiKit.label("An empty place on the shelf", "Head"))
		var job := JobBook.giver(t[0])
		v.add_child(UiKit.label("Oda keeps something here for later." if job.is_empty() else "Oda has something for you after job %d." % (JobBook.index_of(job.id) + 1)))
		return h
	v.add_child(UiKit.label(t[1], "Head"))
	v.add_child(UiKit.label(t[2]))
	if t[0] == "flask":
		v.add_child(UiKit.button("Filled with %s. Change it" % Dye.label(Game.flask_dye), func() -> void: fill_wanted.emit()))
	h.add_child(KeyCap.new("tool_" + t[0]))
	return h


func first() -> Control:
	for b in find_children("*", "Button", true, false):
		return b
	return super.first()
