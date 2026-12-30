class_name ControllerLost
extends UiScreen
## The pad went away. Everything waits until it is back or the player carries
## on with the keyboard.


func _init() -> void:
	scrim = 0.8
	process_mode = Node.PROCESS_MODE_ALWAYS


func build() -> void:
	var mid := CenterContainer.new()
	body.add_child(mid)
	var card := UiKit.panel()
	card.custom_minimum_size.x = 900
	mid.add_child(card)
	var v := UiKit.vbox(20)
	card.add_child(v)
	v.add_child(UiKit.label("Controller lost", "Title"))
	v.add_child(UiKit.label("The game is waiting. Plug the controller back in or wake it up, and you carry on where you were."))
	v.add_child(UiKit.button("Carry on with keyboard and mouse", func() -> void: closed.emit()))


## The pause button counts as an answer too; it is what a player reaches for.
func _unhandled_input(e: InputEvent) -> void:
	if awake() and e.is_action_pressed("pause") and not e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	super._unhandled_input(e)
