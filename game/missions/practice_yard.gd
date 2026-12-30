class_name PracticeYard
extends Node
## The market on a quiet morning: every colour hangs wet, nobody minds, and
## falling puts you back at once. Six small things to try, in any order.

const DAY := {"name": "Practice", "wet": [Dye.RED, Dye.YELLOW, Dye.BLUE], "weather": "Clear", "wind": 0.3, "wardens": 0}
const START := "yellow_dyers"
const TRIES := [
	["wet", "Run through a wet sheet"], ["mix", "Mix two colours before the first one dries"],
	["swing", "Catch a line and let fly"], ["banner", "Slide down a banner"],
	["climb", "Climb a trellis"], ["beam", "Cross a beam"],
]

var play: Play
var done := {}


func setup(p: Play) -> void:
	play = p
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
	_show()


func _show() -> void:
	for t: Array in TRIES:
		if not done.has(t[0]):
			Events.objective_changed.emit("Practice yard", t[1])
			return
	Events.objective_changed.emit("Practice yard", "That is everything. Stay as long as you like.")
