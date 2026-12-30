class_name MissionTools
extends CanvasLayer
## What Oda lends once it has been earned: a flask with one splash of dye, a
## hook that reaches washing lines, and wax that keeps rain off the coat.
## Counts are for one job; the flask can be filled again at any vat on a roof.

const HOOKS := 3
const HOOK_REACH := 1.5
const HOOK_OUT := 1.4 ## seconds

var player: Player
var left := {"flask": 1, "hook": HOOKS, "wax": 1}
var flask: int = Dye.YELLOW
var vats: Array = [] ## [position, dye]
var _out := 0.0
var _look := 0.0


func setup(p: Player, city: City) -> void:
	player = p
	layer = 9
	flask = Game.flask_dye
	for l in city.layouts:
		for e: Dictionary in l.props:
			if e.kind == "vat":
				vats.append([e.pos, int(e.dye)])


func owned(t: String) -> bool:
	return Save.data.tools.has(t) or (Game.mode == Game.Mode.PRACTICE and Save.count_done(Save.data) > 0) # one thing at a time


func _ready() -> void:
	Game.tools = self # the HUD shows what is left


func _exit_tree() -> void:
	if Game.tools == self:
		Game.tools = null


func _physics_process(dt: float) -> void:
	if player == null:
		return
	if _out > 0.0:
		_out -= dt
		if player.line_reach <= 0.0 and player.state == &"swing":
			_out = 0.0
			left.hook -= 1
		elif _out <= 0.0:
			player.line_reach = 0.0
	_look -= dt
	if _look <= 0.0 and owned("flask") and left.flask < 1:
		_look = 0.4
		for v: Array in vats:
			if (v[0] as Vector3).distance_to(player.global_position) < 2.3:
				flask = v[1]
				left.flask = 1
				Events.callout.emit(player, "Flask filled: %s" % Dye.label(flask), "gold", 2.5)
				Events.mission_event.emit(&"sound", {"name": "soak", "pos": player.global_position})


func _unhandled_input(e: InputEvent) -> void:
	if player == null or not player.has_control():
		return
	for t: String in left:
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
	return true


func to_dict() -> Dictionary:
	return {"left": left.duplicate(), "flask": flask}


func from_dict(d: Dictionary) -> void:
	left.merge(d.get("left", {}), true)
	flask = int(d.get("flask", flask))
