class_name PracticeYard
extends Node
## The market on a quiet morning: every colour hangs wet, nobody minds, and
## falling puts you back at once. Six small things to try, in any order; the next
## one is pointed out, with the key for it.

const DAY := {"name": "Practice", "wet": [Dye.RED, Dye.YELLOW, Dye.BLUE], "weather": "Clear", "wind": 0.3, "wardens": 0}
const START := "yellow_dyers"
const TRIES := [ ## id, task, sign on the nearest one, [key, word]
	["wet", "Run through a wet sheet", "Wet: run through it", ["move", "Walk"]],
	["mix", "Mix two colours before the first one dries", "", ["hold:run", "Run"]],
	["swing", "Catch a line and let fly", "Run off the edge towards this line", ["hold:jump", "Catch the line"]],
	["banner", "Slide down a long cloth", "Run off the roof over this cloth", ["hold:run", "Run"]],
	["climb", "Climb a trellis, a net or a ladder", "Climb this: just walk into it", ["move_forward", "Climb"]],
	["beam", "Cross a beam", "Walk across this", ["move", "Walk"]],
]
const EVERY := 0.25

var play: Play
var done := {}
var mark := Node3D.new() ## stands on the next thing to try
var _t := 0.0
var _seen := 0.0 ## the count is up; two signs would be one too many


func setup(p: Play) -> void:
	play = p
	add_child(mark)
	Events.player_state.connect(_on_state)
	Events.coat_changed.connect(func(_a: int, b: int, mixed: bool, _p: Vector3) -> void:
		if b != Dye.NONE and play.ready_to_play:
			_did("mix" if mixed else "wet"))
	_show.call_deferred()


func _on_state(s: StringName) -> void:
	match s:
		&"swing": _did("swing")
		&"banner": _did("banner")
		&"climb": _did("climb")
		&"balance": _did("beam")


func _did(id: String) -> void:
	if done.has(id):
		return
	done[id] = true
	Events.callout.emit(play.player, "%d of %d" % [done.size(), TRIES.size()], "gold", 2.0)
	_seen = 2.0
	_show()


func _show() -> void:
	var t := next()
	Events.objective_changed.emit("Practice yard", t[1] if not t.is_empty() else "That is everything. Stay as long as you like.")


func next() -> Array:
	for t: Array in TRIES:
		if not done.has(t[0]):
			return t
	return []


## The key for it, for Coach to show when nothing else is in reach.
func prompt() -> Array:
	var t := next()
	return [t[3]] if not t.is_empty() else []


func _physics_process(dt: float) -> void:
	_t -= dt
	_seen -= dt
	if _t > 0.0 or play == null or not play.ready_to_play or play.player == null:
		return
	_t = EVERY
	var t := next()
	if t.is_empty() or _seen > 0.0:
		return
	var words: String = t[2]
	if t[0] == "mix":
		var c := play.player.coat
		words = "Now this one, while you are wet" if c.is_wet() and c.dye in Dye.PRIMARIES else "First this one, then another colour at once"
	var at := nearest(t[0])
	if at.is_finite():
		mark.global_position = at
		Events.callout.emit(mark, words, "gold", EVERY * 2.0)


## Where the closest one is. Going up or down counts double: it is further than it looks.
func nearest(id: String) -> Vector3:
	var here := play.player.global_position
	var best := Vector3.INF
	var least := INF
	var group: StringName = {"wet": &"cloth", "mix": &"cloth", "swing": &"swing_line"}.get(id, StringName(id))
	for n: Node in get_tree().get_nodes_in_group(group):
		var p := Vector3.INF
		if n is Banner:
			p = n.top if id == "banner" else Vector3.INF
		elif n is Cloth:
			p = n.centre() if _suits(id, n) else Vector3.INF
		elif n is SwingLine:
			p = n.point(0.5) if play.coach.drop_under(n.point(0.5)) > 5.0 else Vector3.INF
		elif n is Beam:
			p = _onto(n)
		elif n is ClimbSurface:
			p = n.global_position + Vector3.UP
		if not p.is_finite():
			continue
		var d := (p - here) * Vector3(1, 2, 1)
		if d.length() < least:
			least = d.length()
			best = p
	return best


## The end of a beam that can be stepped on from a roof, if it has one.
func _onto(n: Beam) -> Vector3:
	var best := Vector3.INF
	for e: Array in [[n.a, n.b], [n.b, n.a]]:
		var off: Vector3 = e[0] + (e[0] - e[1]).normalized() * 0.7 + Vector3.UP * 0.5
		if play.coach.drop_under(off) < 1.3 and play.coach.drop_under((n.a + n.b) * 0.5 + Vector3.DOWN * 0.6) > 2.0 \
				and (not best.is_finite() or e[0].distance_to(play.player.global_position) < best.distance_to(play.player.global_position)):
			best = e[0]
	return best


func _suits(id: String, s: Cloth) -> bool:
	if s.gone or not s.wet or s.kind != "sheet" or s.size.x < 1.2:
		return false
	var c := play.player.coat
	return id == "wet" or not c.is_wet() or (s.dye != c.dye and s.dye in Dye.PRIMARIES)
