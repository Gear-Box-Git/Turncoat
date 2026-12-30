class_name PauseMenu
extends CanvasLayer
## Pauses the tree while open. PauseMenu.open(self) from anywhere; Hud does it
## on the pause button. Restart and give up go out as mission events; without a
## running mission, giving up goes straight home.

static var instance: PauseMenu

var page: Page


static func open(from: Node) -> PauseMenu:
	if is_instance_valid(instance):
		return instance
	var p: PauseMenu = load("res://ui/pause.tscn").instantiate()
	from.get_tree().root.add_child(p)
	return p


func _init() -> void:
	instance = self
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	get_tree().paused = true
	page = Page.new()
	page.closed.connect(_shut)
	add_child(page)


## The press that closes the menu must not also be a bow or a fall in play, so
## the city waits until it is no longer news.
func _shut() -> void:
	if not page.leaving:
		page.visible = false
		for i in 2:
			await get_tree().physics_frame
	resume()


func resume() -> void:
	get_tree().paused = false
	instance = null
	queue_free()


class Page extends UiScreen:
	var leaving := false ## for good: a mission event follows at once

	func _init() -> void:
		scrim = 0.62

	func build() -> void:
		var h := UiKit.hbox(40)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		var v := UiKit.vbox(20)
		body.add_child(v)
		v.add_child(UiKit.grow(h))
		var card := UiKit.panel()
		card.custom_minimum_size.x = 700
		card.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(card)
		var list := UiKit.vbox(14)
		card.add_child(list)
		list.add_child(UiKit.label("Paused", "Title"))
		list.add_child(UiKit.button("Carry on", back))
		if Game.mode != Game.Mode.PRACTICE:
			list.add_child(UiKit.button("Go back to the last safe point", _ask_restart))
		if Game.mode == Game.Mode.TIME_TRIAL:
			list.add_child(UiKit.button("Start the job again", _again))
		list.add_child(UiKit.button("Settings", func() -> void: open_child(SettingsScreen.new())))
		list.add_child(UiKit.button("Leave the yard" if Game.mode == Game.Mode.PRACTICE else "Give up the job", _ask_leave))
		var info := _about_job()
		if info != null:
			h.add_child(info)
		v.add_child(footer([["ui_accept", "Choose"], ["ui_cancel", "Carry on"]]))

	func _about_job() -> Control:
		var job := JobBook.find(Game.job_id)
		if job.is_empty() or Game.mode == Game.Mode.PRACTICE:
			return null
		var c := UiKit.panel()
		c.size_flags_vertical = SIZE_SHRINK_CENTER
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		var v := UiKit.vbox(12)
		c.add_child(v)
		v.add_child(UiKit.label(job.title, "Head"))
		v.add_child(UiKit.label(job.blurb))
		var day: Dictionary = job.days[clampi(Game.day_index, 0, job.days.size() - 1)]
		v.add_child(UiKit.label("%s. %s." % [day.name, JobBook.wet_words(day.wet)], "Sub"))
		return c

	func _unhandled_input(e: InputEvent) -> void:
		if awake() and e.is_action_pressed("pause") and not e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			back()
			return
		super._unhandled_input(e)

	func _ask_restart() -> void:
		open_child(UiDialog.make("Go back?", "You return to the last safe point with the coat you had there.",
			[["Go back", func() -> void: _leave(&"restart_checkpoint")], ["Stay here", Callable()]]), false)

	func _ask_leave() -> void:
		var practice: bool = Game.mode == Game.Mode.PRACTICE
		open_child(UiDialog.make("Go home?" if practice else "Give up the job?",
			"" if practice else "You go back to the laundry. What you have learned stays with you.",
			[["Go home", func() -> void: _leave(&"give_up")], ["Stay here", Callable()]]), false)

	## Against the clock a bad start is best thrown away at once.
	func _again() -> void:
		leaving = true
		closed.emit()
		Save.data.checkpoint = {}
		Loading.go(Laundry.PLAY, JobBook.find(Game.job_id).get("title", ""))

	func _leave(id: StringName) -> void:
		leaving = true
		closed.emit()
		var alone := not is_instance_valid(Game.mission)
		Events.mission_event.emit(id, {})
		if alone and id == &"give_up":
			Loading.go("res://hub/laundry.tscn", "The laundry")
