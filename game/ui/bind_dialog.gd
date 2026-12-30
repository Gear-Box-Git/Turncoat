class_name BindDialog
extends UiScreen
## Waits for a key or button for one action, then settles any clash.

const WAIT := 6.0

var action := ""
var dev := 0
var _left := WAIT
var _taken := ""
var _clash: Array[String] = []
var _count: Label
var _v: VBoxContainer
var _armed := false


func _init(a := "", d := 0) -> void:
	action = a
	dev = d
	scrim = 0.6
	can_back = false


func build() -> void:
	var mid := CenterContainer.new()
	body.add_child(mid)
	var card := UiKit.panel()
	card.custom_minimum_size.x = 860
	mid.add_child(card)
	_v = UiKit.vbox(20)
	card.add_child(_v)
	_v.add_child(UiKit.label(Bindings.row(action)[1], "Title"))
	_v.add_child(UiKit.label("Press a button or move a stick on the controller. Wait, and the old one stays." if dev == Bindings.PAD
			else "Press a key or a mouse button. Esc keeps the old one."))
	_count = UiKit.label("", "Gold")
	_v.add_child(_count)
	## the press that opened this must not become the binding
	await get_tree().process_frame
	await get_tree().process_frame
	_armed = true


func refocus() -> void:
	if _taken != "":
		super.refocus()
	else:
		var f := get_viewport().gui_get_focus_owner()
		if f != null:
			f.release_focus()


func _process(dt: float) -> void:
	if _taken != "":
		return
	_left -= dt
	_count.text = "Waiting: %d" % ceili(_left)
	if _left <= 0.0:
		closed.emit()


func _input(e: InputEvent) -> void:
	if _taken != "":
		super._input(e)
		return
	if e is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if not _armed:
		return
	var tok := Bindings.from_event(e)
	if tok == "":
		return
	if e is InputEventJoypadMotion:
		ignore_held(e.device)
	if tok == "key:%d" % KEY_ESCAPE and not (action == "pause" and dev == Bindings.KB):
		closed.emit()
	elif Bindings.is_for(tok, dev):
		take(tok)


func take(tok: String) -> void:
	_clash = Bindings.conflicts(Settings.get_v("bindings"), action, dev, tok)
	if _clash.is_empty():
		Settings.bind(action, dev, tok)
		closed.emit()
		return
	_taken = tok
	_count.visible = false
	var names: Array[String] = []
	for a in _clash:
		names.append(Bindings.row(a)[1])
	_v.add_child(UiKit.label("That is already used for: %s." % ", ".join(names)))
	if can_swap():
		_v.add_child(UiKit.button("Swap them", swap))
	if not _clash.has("pause"):
		_v.add_child(UiKit.button("Use it here and leave the other empty", steal))
	_v.add_child(UiKit.button("Keep the old one", func() -> void: closed.emit()))
	can_back = true
	refocus.call_deferred()


## The old button may itself be shared (LT slides and looks closer); handing it
## on would then make a new clash.
func can_swap() -> bool:
	if _clash.size() != 1:
		return false
	var old := Settings.token(action, dev)
	if old == "":
		return false
	var after := Bindings.with_token(Settings.get_v("bindings"), action, dev, _taken)
	return Bindings.conflicts(after, _clash[0], dev, old).is_empty()


func swap() -> void:
	var old := Settings.token(action, dev)
	Settings.bind(action, dev, _taken)
	Settings.bind(_clash[0], dev, old)
	closed.emit()


func steal() -> void:
	Settings.bind(action, dev, _taken)
	for a in _clash:
		Settings.bind(a, dev, "")
	closed.emit()
