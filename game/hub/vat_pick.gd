class_name VatPick
extends UiScreen
## Which vat to dip the coat in before setting out.

signal picked(dye: int)

const NOTES := {
	Dye.NONE: "Belongs nowhere, wanted by nobody.", Dye.RED: "At home in the courts.",
	Dye.YELLOW: "At home in the market.", Dye.BLUE: "At home in the harbour.",
}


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
	list.add_child(UiKit.label("Pick your starting colour", "Title"))
	for d: int in [Dye.NONE, Dye.RED, Dye.YELLOW, Dye.BLUE]:
		list.add_child(ChoiceCard.make([d], UiKit.cap(Dye.label(d)), NOTES[d], func() -> void: picked.emit(d), Game.start_dye == d))
	v.add_child(footer([["ui_accept", "Dye your coat"], ["ui_cancel", "Back"]]))


func first() -> Control:
	for c in find_children("*", "ChoiceCard", true, false):
		if c.on:
			return c
	return super.first()
