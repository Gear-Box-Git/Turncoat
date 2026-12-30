class_name HubUi
extends UiScreen
## The signs, panels and prompts laid over the laundry.

var hub: Laundry
var selected := ""
var _signs: Array[HudCallouts.Sign] = []
var _place: HudPlace
var _day: Label
var _day_panel: PanelContainer
var _coat: DyeSwatch
var _prompts: PromptBar
var _lines: Control


func _init() -> void:
	can_back = false
	side = 0.0


func build() -> void:
	body.mouse_filter = MOUSE_FILTER_IGNORE
	var all := Control.new()
	all.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(all)
	body.add_theme_constant_override("margin_top", 0)
	body.add_theme_constant_override("margin_bottom", 0)
	_lines = Control.new()
	_lines.mouse_filter = MOUSE_FILTER_IGNORE
	_lines.set_anchors_preset(PRESET_FULL_RECT)
	_lines.draw.connect(_draw_lines)
	all.add_child(_lines)
	for r: Array in Laundry.STATIONS:
		if useful(r[0]):
			all.add_child(_sign(r[0], r[1], r[3]))
	_place = HudPlace.new()
	all.add_child(_place)
	_place.objective("The laundry", "Home, between jobs")
	_day_panel = PanelContainer.new()
	_day_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_day_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY, 14, Vector2(24, 12)))
	var h := UiKit.hbox(16)
	_day_panel.add_child(h)
	_day = UiKit.label("", "Head", false)
	h.add_child(_day)
	_coat = DyeSwatch.new(0, Vector2(44, 44))
	h.add_child(_coat)
	all.add_child(_day_panel)
	_prompts = PromptBar.new()
	all.add_child(_prompts)
	refresh()
	_link()


## Before the first job there is one day, one coat and nothing on the shelves.
static func newcomer() -> bool:
	return Save.count_done(Save.data) == 0


static func useful(id: String) -> bool:
	match id:
		"mixes": return not Save.data.mixes.is_empty()
		"tools": return not Save.data.tools.is_empty()
		"days", "vats": return not newcomer()
	return true


func _sign(id: String, text: String, prefer: int) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	UiKit.show_focus(b, "Sign", "SignFocus")
	b.pressed.connect(use.bind(id))
	b.focus_entered.connect(_select.bind(id))
	var s := HudCallouts.Sign.new()
	s.panel = b
	s.text = id
	s.prefer = prefer
	_signs.append(s)
	return b


## Left and right walk the signs in room order and wrap round; up and down
## are left to where the signs are on screen.
func _link() -> void:
	for i in _signs.size():
		var b := _signs[i].panel
		b.focus_neighbor_left = b.get_path_to(_signs[posmod(i - 1, _signs.size())].panel)
		b.focus_neighbor_right = b.get_path_to(_signs[(i + 1) % _signs.size()].panel)


func first() -> Control:
	var want := "map"
	if not Save.data.heard.has("welcome"):
		want = "oda"
	return button(want)


func button(id: String) -> Button:
	for s in _signs:
		if s.text == id:
			return s.panel
	return null


func _select(id: String) -> void:
	selected = id
	_update_prompts()


func _update_prompts() -> void:
	var words := "Choose"
	for r: Array in Laundry.STATIONS:
		if r[0] == selected:
			words = r[2]
	var a := [["ui_accept", words]]
	if selected != "vats" and useful("vats"):
		a.append(["interact", "Dye your coat"])
	a.append(["pause", "More"])
	_prompts.set_actions(a)


func refresh() -> void:
	var job := JobBook.find(Game.job_id)
	var map := button("map")
	if job.is_empty():
		map.text = "Next job"
		_day_panel.visible = false
	else:
		map.text = ("Next job: " if not JobBook.is_done(job.id) else "Again: ") + job.title
		var day: Dictionary = job.days[clampi(Game.day_index, 0, job.days.size() - 1)]
		_day.text = "%s: %s" % [day.name, JobBook.wet_words(day.wet).to_lower()]
	_coat.set_dye(Game.start_dye)
	button("oda").text = "Oda has something to say" if Talk.news() else "Oda"
	for s in _signs:
		s.panel.reset_size()


func _process(dt: float) -> void:
	if not body.is_visible_in_tree() or hub == null or hub.cam == null:
		return
	var inside := Rect2(Vector2.ZERO, size).grow(-24)
	_day_panel.size = _day_panel.get_combined_minimum_size()
	_day_panel.position = Vector2(size.x - UiKit.MARGIN - _day_panel.size.x, 36)
	_prompts.max_width = size.x - 200.0
	_prompts.size = _prompts.get_combined_minimum_size()
	_prompts.position = Vector2((size.x - _prompts.size.x) * 0.5, size.y - 34 - _prompts.size.y)
	for s in _signs:
		var r := Hud.project(hub.cam, hub.room.spots[s.text], inside)
		s.dot = r[0]
		s.panel.size = s.panel.get_combined_minimum_size()
	HudCallouts.arrange(_signs, inside, [_place.get_rect().grow(6), _day_panel.get_rect().grow(6), _prompts.get_rect().grow(6)] as Array[Rect2])
	for s in _signs:
		s.at = s.want.position if s.at == Vector2.INF else s.at.lerp(s.want.position, 1.0 - exp(-12.0 * dt))
		s.panel.position = s.at.round()
	_lines.queue_redraw()


func _draw_lines() -> void:
	for s in _signs:
		if s.at != Vector2.INF:
			HudCallouts.leader(_lines, s.panel.get_rect(), s.dot, 1.0, true, UiKit.NAVY)


func _unhandled_input(e: InputEvent) -> void:
	if not awake():
		return
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_menu()
	elif e.is_action_pressed("interact") and useful("vats"):
		get_viewport().set_input_as_handled()
		_vats()


func use(id: String) -> void:
	match id:
		"map": _map()
		"days": _days()
		"go": _set_out()
		"vats": _vats()
		"oda": _talk()
		"mixes": _mixes()
		"tools": _tools()
		"yard":
			open_child(UiDialog.make("The practice yard", "Dry lines, wet lines, a few low roofs and nobody watching.",
				[["Go and practise", func() -> void: hub.set_out(Game.Mode.PRACTICE)], ["Stay here", Callable()]]))


func _menu() -> void:
	open_child(UiDialog.make("The laundry", "", [
		["Settings", func() -> void: open_child(SettingsScreen.new())],
		["Save and go to the title", func() -> void:
			Save.save_game()
			Game.goto_scene("res://ui/title.tscn")],
		["Stay here", Callable()]]))


func _map() -> void:
	var m := JobMap.new()
	m.chosen.connect(func(id: String) -> void:
		hub.choose_job(id)
		refresh()
		m.closed.emit()
		_set_out.call_deferred())
	open_child(m)


## The first time there is nothing to weigh up yet, so the door is a door.
func _set_out() -> void:
	if newcomer():
		Game.day_index = 0
		hub.set_out(Game.Mode.STORY)
	else:
		_days()


func _days() -> void:
	var t := Timetable.new()
	t.day_changed.connect(func() -> void:
		hub.room.refresh()
		refresh())
	t.dyed.connect(func(d: int) -> void:
		hub.dye_coat(d)
		refresh())
	t.filled.connect(func(d: int) -> void: hub.fill_flask(d))
	t.set_out.connect(func(mode: int) -> void:
		t.closed.emit()
		hub.set_out(mode))
	open_child(t)


func _vats() -> void:
	var v := VatPick.new()
	v.picked.connect(func(d: int) -> void:
		hub.dye_coat(d)
		refresh()
		v.closed.emit())
	open_child(v)


func _talk() -> void:
	var meeting: bool = not Save.data.heard.has("welcome")
	var t := open_child(Talk.next())
	if meeting:
		t.closed.connect(func() -> void: _last_focus = button("go"))
	t.closed.connect(refresh)


func _mixes() -> void:
	var list: Array = []
	for r: Array in [[Dye.ORANGE, Dye.RED, Dye.YELLOW, "Messengers wear orange. Run, and nobody asks why."],
			[Dye.GREEN, Dye.YELLOW, Dye.BLUE, "The gardens. No cloth hangs there in green, so bring your own."],
			[Dye.PURPLE, Dye.RED, Dye.BLUE, "Opens sealed rooms. Never hangs outside."]]:
		if Save.data.mixes.has(r[0]):
			list.append([[r[0]], "%s: %s on %s, while it is wet" % [UiKit.cap(Dye.label(r[0])), Dye.label(r[2]), Dye.label(r[1])], r[3]])
		else:
			list.append([[], "Not learned yet", "Put a second colour on a coat that is still wet, and see."])
	open_child(InfoList.make("Mixes you have learned", list))


func _tools() -> void:
	var t := ToolShelf.new()
	t.fill_wanted.connect(func() -> void:
		t.closed.emit()
		_fill.call_deferred())
	open_child(t)


func _fill() -> void:
	var v := VatPick.for_flask()
	v.picked.connect(func(d: int) -> void:
		hub.fill_flask(d)
		v.closed.emit())
	open_child(v)
