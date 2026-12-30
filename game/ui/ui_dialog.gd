class_name UiDialog
extends UiScreen
## A question in the middle of the screen. `options` is [[text, Callable], ...];
## the last one is also what going back does.

var title := ""
var message := ""
var options: Array = []


static func make(t: String, m: String, opts: Array) -> UiDialog:
	var d := UiDialog.new()
	d.title = t
	d.message = m
	d.options = opts
	return d


func _init() -> void:
	scrim = 0.6


func build() -> void:
	var mid := CenterContainer.new()
	body.add_child(mid)
	var card := UiKit.panel()
	card.custom_minimum_size.x = minf(860.0 * UiKit.scale(), 1560.0)
	mid.add_child(card)
	var v := UiKit.vbox(20)
	card.add_child(v)
	v.add_child(UiKit.label(title, "Title"))
	if message != "":
		v.add_child(UiKit.label(message))
	for o: Array in options:
		v.add_child(UiKit.button(o[0], _pick.bind(o[1])))


func _pick(what: Callable) -> void:
	closed.emit()
	if what.is_valid():
		what.call()


func back() -> void:
	_pick(options[-1][1] if not options.is_empty() else Callable())
