class_name MissionTools
extends CanvasLayer
## What Oda lends once it has been earned: a flask with one splash of dye, a
## hook that reaches washing lines, and wax that keeps rain off the coat.
## Counts are for one job; the flask can be filled again at any vat on a roof.

const HOOKS := 3
const HOOK_REACH := 1.5
const HOOK_OUT := 1.4 ## seconds
const TEXT := {"flask": "Flask", "hook": "Hook", "wax": "Wax"}

var player: Player
var left := {"flask": 1, "hook": HOOKS, "wax": 1}
var flask: int = Dye.YELLOW
var vats: Array = [] ## [position, dye]
var _out := 0.0
var _look := 0.0
var _root: Control
var _row: HBoxContainer
var _label := {}
var _chip: DyeSwatch


func setup(p: Player, city: City) -> void:
	player = p
	layer = 9
	flask = Game.flask_dye
	for l in city.layouts:
		for e: Dictionary in l.props:
			if e.kind == "vat":
				vats.append([e.pos, int(e.dye)])


func owned(t: String) -> bool:
	return Save.data.tools.has(t) or Game.mode == Game.Mode.PRACTICE


func _ready() -> void:
	if not (owned("flask") or owned("hook") or owned("wax")):
		return
	_root = Control.new()
	_root.theme = UiKit.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY, 14, Vector2(20, 10)))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_right = -36
	card.offset_bottom = -36
	_root.add_child(card)
	_row = UiKit.hbox(22)
	card.add_child(_row)
	for t: String in TEXT:
		if owned(t):
			_label[t] = UiKit.label("", "Strong", false)
			_row.add_child(_label[t])
			if t == "flask":
				_chip = DyeSwatch.new(flask, Vector2(34, 34))
				_row.add_child(_chip)
	_write()


func _write() -> void:
	for t: String in _label:
		_label[t].text = "%s %d" % [TEXT[t], left[t]]
		_label[t].modulate.a = 1.0 if left[t] > 0 else 0.45
	if _chip != null:
		_chip.set_dye(flask if left.flask > 0 else Dye.NONE)


func _process(_dt: float) -> void:
	if _root != null:
		_root.visible = not get_tree().paused


func _physics_process(dt: float) -> void:
	if player == null:
		return
	if _out > 0.0:
		_out -= dt
		if player.line_reach <= 0.0 and player.state == &"swing":
			_out = 0.0
			left.hook -= 1
			_write()
		elif _out <= 0.0:
			player.line_reach = 0.0
	_look -= dt
	if _look <= 0.0 and owned("flask") and left.flask < 1:
		_look = 0.4
		for v: Array in vats:
			if (v[0] as Vector3).distance_to(player.global_position) < 2.3:
				flask = v[1]
				left.flask = 1
				_write()
				Events.callout.emit(player, "Flask filled: %s" % Dye.label(flask), "gold", 2.5)
				Events.mission_event.emit(&"sound", {"name": "soak", "pos": player.global_position})


func _unhandled_input(e: InputEvent) -> void:
	if player == null or not player.has_control():
		return
	for t: String in TEXT:
		if e.is_action_pressed("tool_" + t):
			use(t)


func use(t: String) -> bool:
	if not owned(t) or left[t] < 1:
		return false
	match t:
		"flask":
			left.flask -= 1
			player.coat.touch(flask, -7)
			Events.mission_event.emit(&"sound", {"name": "splash", "pos": player.global_position})
		"hook":
			player.line_reach = HOOK_REACH
			_out = HOOK_OUT
			Events.mission_event.emit(&"sound", {"name": "rope_creak", "pos": player.global_position})
		"wax":
			left.wax -= 1
			player.coat.apply_wax()
			Events.callout.emit(player, "Waxed: rain runs off for a minute", "info", 3.0)
	_write()
	return true


func to_dict() -> Dictionary:
	return {"left": left.duplicate(), "flask": flask}


func from_dict(d: Dictionary) -> void:
	left.merge(d.get("left", {}), true)
	flask = int(d.get("flask", flask))
	_write()
