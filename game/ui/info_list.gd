class_name InfoList
extends UiScreen
## A plain list to read: [[dyes], heading, text, optional action], ...

var title := ""
var rows: Array = []


static func make(t: String, r: Array) -> InfoList:
	var i := InfoList.new()
	i.title = t
	i.rows = r
	return i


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
	list.add_child(UiKit.label(title, "Title"))
	for r: Array in rows:
		var h := UiKit.hbox(22)
		for d: int in r[0]:
			h.add_child(DyeSwatch.new(d, Vector2(120, 64)))
		var t := UiKit.vbox(2)
		h.add_child(UiKit.grow(t, true, false))
		t.add_child(UiKit.label(r[1], "Head"))
		t.add_child(UiKit.label(r[2]))
		if r.size() > 3:
			h.add_child(KeyCap.new(r[3]))
		list.add_child(h)
	list.add_child(UiKit.button("Back", back))
