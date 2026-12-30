class_name Title
extends Node3D
## Title: the first choices, over the live city. It opens at once on washing on
## a line, a handful of cloths; the city is built meanwhile and takes over
## behind a navy cover. On low quality, or if the city fails, the washing stays.

const HUB := "res://hub/laundry.tscn"
const ORDER := [Dye.YELLOW, Dye.ORANGE, Dye.RED, Dye.NONE, Dye.PURPLE, Dye.BLUE, Dye.GREEN]

const COVER := 0.7 ## seconds to close the cover, and to open it again

var page: Page
var live: TitleCity
var maker := Callable() ## builds the city; tests put a broken one here
var _cam: Camera3D
var _line: Node3D ## the washing line
var _cover: ColorRect
var _t := 0.0


func _ready() -> void:
	get_tree().paused = false
	Game.player = null
	Game.mission = null
	_line = Node3D.new()
	add_child(_line)
	_scene()
	var l := CanvasLayer.new()
	add_child(l)
	_cover = ColorRect.new()
	_cover.color = Color(UiKit.NAVY_DEEP, 0.0)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(_cover)
	page = Page.new()
	page.leave.connect(Loading.Builder.quit) # once no city is being built
	l.add_child(page)
	_go_live()


func _go_live() -> void:
	if live != null or not TitleCity.wanted():
		return
	live = TitleCity.new()
	if maker.is_valid():
		live.maker = maker
	live.ready_to_show.connect(_swap)
	live.cut_wanted.connect(_cut)
	add_child(live)
	live.start()


func _swap() -> void:
	await _fade(1.0)
	_line.queue_free()
	_line = null
	live.show_city()
	await live.shown
	_fade(0.0)


func _cut() -> void:
	await _fade(1.0)
	live.next_shot()
	await get_tree().process_frame
	_fade(0.0)


func _fade(to: float) -> void:
	var t := create_tween()
	t.tween_property(_cover, "color:a", to, COVER).set_trans(Tween.TRANS_SINE)
	await t.finished


func _scene() -> void:
	_line.add_child(RoomKit.environment(Color("6aa3dd"), Color("f0dfc0"), 0.75))
	_line.add_child(RoomKit.sun(Vector3(-0.55, -0.75, -0.8), 1.5))
	var wall := RoomKit.mat(RoomKit.Tile.PLASTER, Color("f0cfa0"), 2.8, {"under": RoomKit.Tile.BRICK, "worn": 0.34})
	var stone := RoomKit.mat(RoomKit.Tile.CEMENT, Color("f4e8d4"), 1.8)
	RoomKit.add(_line, RoomKit.block(Vector3(30, 9, 0.4)), wall, Vector3(0, 3.5, -1.6))
	RoomKit.add(_line, RoomKit.block(Vector3(30, 0.4, 0.3), 0.03), stone, Vector3(0, 0.2, -1.35))
	RoomKit.add(_line, RoomKit.block(Vector3(30, 0.22, 0.4), 0.04), stone, Vector3(0, 5.0, -1.35))
	RoomKit.add(_line, RoomKit.block(Vector3(30, 0.2, 12)), RoomKit.mat(RoomKit.Tile.FLAG, Color("e9d8b8"), 2.4), Vector3(0, -0.1, 4))
	RoomKit.add(_line, RoomKit.rod(0.014, 24.0), RoomKit.plain(Color("cdb68a"), 0.95), Vector3(2, 3.92, -0.3), Vector3(0, 0, 90))
	for i in ORDER.size():
		var c := RoomKit.cloth(ORDER[i], Vector2(1.5, 2.75), 0.45, 0.8, i * 1.3)
		c.position = Vector3(-1.75 + i * 1.6, 3.92, -0.3)
		_line.add_child(c)
		for s: float in [-0.68, 0.0, 0.68]:
			RoomKit.add(_line, RoomKit.block(Vector3(0.035, 0.12, 0.05), 0.008), RoomKit.plain(Color("b98d5a"), 0.8), c.position + Vector3(s, 0.02, 0))
	var ilo := HubFigure.make("ilo", Dye.color(Dye.NONE), 1.7)
	ilo.position = Vector3(3.1, 0, 0.6)
	ilo.rotation_degrees.y = 200
	_line.add_child(ilo)
	ilo.set_dye(Dye.NONE)
	RoomKit.done_cutting()
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_line.add_child(_cam)
	_cam.look_at_from_position(Vector3(1.0, 1.75, 6.6), Vector3(1.0, 2.0, 0))
	_cam.make_current()


func _process(dt: float) -> void:
	if _line == null:
		return
	_t += dt * minf(1.0, float(Settings.get_v("shake")))
	var k := Vector3(sin(_t * 0.13) * 0.25, sin(_t * 0.17) * 0.06, 0)
	_cam.look_at_from_position(Vector3(1.0, 1.75, 6.6) + k, Vector3(1.0, 2.0, 0))


class Page extends UiScreen:
	signal leave ## the game

	var _begin: Button

	func _init() -> void:
		can_back = false

	func build() -> void:
		body.mouse_filter = MOUSE_FILTER_IGNORE
		var v := UiKit.vbox(18)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = MOUSE_FILTER_IGNORE
		v.size_flags_horizontal = SIZE_SHRINK_BEGIN
		var big := UiKit.scale() > 1.3
		v.custom_minimum_size.x = 1040 if big else 620
		body.add_child(v)
		var name_card := UiKit.panel()
		name_card.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(name_card)
		var n := UiKit.vbox(0)
		name_card.add_child(n)
		n.add_child(UiKit.label("Turncoat", "Huge"))
		n.add_child(UiKit.label("Be whoever the washing says you are", "Sub"))
		var card := UiKit.panel()
		v.add_child(card)
		var list := GridContainer.new()
		list.columns = 2 if big else 1 # six rows of large text would not fit
		list.add_theme_constant_override("h_separation", 12)
		list.add_theme_constant_override("v_separation", 12)
		card.add_child(list)
		var used := Save.slot_info(Save.slot)
		if used.used:
			_begin = UiKit.button("Carry on", _continue)
			list.add_child(_begin)
		var any := false
		for i in Save.SLOTS:
			any = any or Save.slot_info(i).used
		list.add_child(UiKit.button("New game", _slots.bind(true)))
		if any:
			list.add_child(UiKit.button("Load a game", _slots.bind(false)))
		list.add_child(UiKit.button("Settings", _settings))
		list.add_child(UiKit.button("Credits", func() -> void: open_child(Credits.new())))
		if not OS.has_feature("web"):
			list.add_child(UiKit.button("Leave the game", leave.emit))
		_notice.call_deferred()

	func _settings() -> void:
		var s := SettingsScreen.new()
		s.from_title = true
		open_child(s)

	func _notice() -> void:
		var d := CardNotice.dialog(RenderingServer.get_current_rendering_method(), func() -> void: _notice.call_deferred())
		if d == null:
			d = SaveNotice.dialog()
		if d != null and child == null:
			open_child(d, false)

	func _continue() -> void:
		if Save.overtaken:
			Save.load_game()
		var c: Dictionary = Save.data.checkpoint
		var job := MissionDef.find(str(c.get("job", "")))
		if not job.is_empty() and c.get("at") is Transform3D: # left in the middle of a job
			Game.job_id = job.id
			Game.day_index = clampi(int(c.get("day", 0)), 0, 2)
			Game.mode = int(c.get("mode", Game.Mode.STORY))
			Laundry.recall()
			Loading.go("res://missions/play.tscn", job.title)
			return
		Loading.go(Title.HUB, "The laundry", "Home, between jobs")

	func _slots(fresh: bool) -> void:
		if fresh and range(Save.SLOTS).all(func(i: int) -> bool: return not Save.slot_info(i).used and not Save.slot_info(i).lost):
			_chosen(0, true) # nothing to choose between
			return
		var s := Slots.new()
		s.fresh = fresh
		s.chosen.connect(_chosen)
		open_child(s)

	func _chosen(slot: int, fresh: bool) -> void:
		Save.use_slot(slot)
		if fresh:
			Save.wipe()
		Game.job_id = "" # that was another game's
		Game.mode = Game.Mode.STORY
		Game.day_index = 0
		if not fresh:
			var d := SaveNotice.dialog(_continue)
			if d != null:
				child.open_child(d, false)
				return
		_continue()
