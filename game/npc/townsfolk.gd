class_name Townsfolk
extends Npc
## Someone who lives here: always busy with something, always ready to look up.

enum Act { STROLL, SHOP, GROUP, SWEEP, SIT, CARRY }
enum React { NONE, GLANCE, STARE, WHISPER, ASIDE, LOOK_UP, POINT, GASP }

const ACT_FOR := {&"stall": Act.SHOP, &"group": Act.GROUP, &"sweep": Act.SWEEP, &"sit": Act.SIT}
const GESTURE := {Act.SHOP: &"browse", Act.GROUP: &"talk", Act.SWEEP: &"sweep", Act.SIT: &"sit"}
const REACT_GESTURE := {React.STARE: &"stare", React.WHISPER: &"whisper", React.LOOK_UP: &"look_up", React.POINT: &"point", React.GASP: &"gasp"}
const REACT_TIME := {React.GLANCE: 1.0, React.STARE: 2.4, React.WHISPER: 1.8, React.ASIDE: 0.8, React.LOOK_UP: 2.2, React.POINT: 1.8, React.GASP: 1.3}

var act: int = Act.STROLL
var spot: CrowdSpot
var slot := -1
var dwell := 0.0
var reacting: int = React.NONE
var react_left := 0.0
var _calm_until: Dictionary = {} ## reaction -> time it may happen again
var _dodge := Vector3.ZERO
var _whisper_to: Npc
var _settled := false


func settle_in(in_quarter: int) -> void:
	quarter = in_quarter
	wears = Quarter.dye(in_quarter)
	sight_range = 26.0 if in_quarter == Quarter.GREEN else 18.0
	sight_cos = 0.26 if in_quarter == Quarter.GREEN else 0.42


## Moved out of sight and dressed again: from here on somebody new, who has
## heard nothing and seen nothing.
func become(in_quarter: int) -> void:
	var before := wears
	leave_spot()
	settle_in(in_quarter)
	if before != wears and look:
		dress(look, before, wears)
		look.settle(in_quarter)
	reacting = React.NONE
	react_left = 0.0
	_calm_until.clear()
	_whisper_to = null
	act = Act.STROLL
	dwell = 0.0
	halt = 0.0
	stuck_tries = 0
	stuck_for = 0.0
	on_roof = false
	sees = false
	seen_at = -99.0
	lane = rng.randf_range(0.15, 0.85)
	look.carry(false)
	if has_meta(&"eyes"):
		remove_meta(&"eyes") ## a job noted how far the last one saw
	crowd.net.remove(id)
	if not extra:
		crowd.net.add(id, position)


static func dress(look_of: NpcLook, from: int, to: int) -> void:
	if look_of.has_method(&"set_dye"):
		look_of.call(&"set_dye", maxi(from, 0), maxi(to, 0), 1.0)
	elif look_of.get(&"actor") != null:
		(look_of.get(&"actor") as Node3D).call(&"set_dye", maxi(from, 0), maxi(to, 0), 1.0)


func is_nosy() -> bool:
	return quarter == Quarter.GREEN


func think(dt: float) -> void:
	_react(dt)
	if halt > 0.0:
		return
	if walking():
		return
	if spot and not _settled:
		_settle()
	if _settled and reacting != React.ASIDE and position.distance_to(spot.place(slot)) > 0.5:
		walk_to(spot.place(slot)) ## stepped aside for someone; go back
		return
	dwell -= dt
	if dwell > 0.0:
		if reacting == React.NONE and spot:
			_business()
		return
	## a talking circle never falls below three, so there is always one to join
	if spot and spot.kind == &"group" and spot.who.size() <= 3 and spot.quarter == quarter:
		dwell = rng.randf_range(10.0, 30.0)
		return
	next_thing()


func next_thing() -> void:
	leave_spot()
	pace = rng.randf_range(1.15, 1.5)
	var roll := rng.randf()
	if roll < 0.55:
		var s := crowd.spawner.free_spot(self)
		if s:
			take_spot(s)
			return
	act = Act.CARRY if roll > 0.88 else Act.STROLL
	look.carry(act == Act.CARRY)
	dwell = rng.randf_range(0.5, 4.0)
	var n := crowd.spawner.stroll_target(self)
	if n >= 0:
		stroll_to(n)


func stroll_to(node: int) -> void:
	walk_to(graph.pos[node] + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)))


func take_spot(s: CrowdSpot, at_once := false) -> void:
	leave_spot()
	slot = s.join(self)
	if slot < 0:
		return
	spot = s
	act = ACT_FOR.get(s.kind, Act.STROLL)
	look.carry(false)
	dwell = rng.randf_range(20.0, 60.0)
	if at_once:
		place(s.place(slot))
		var to := s.looks_at(slot) - position
		yaw = atan2(-to.x, -to.z)
		_settle()
	else:
		walk_to(s.place(slot))


func leave_spot() -> void:
	if spot:
		spot.leave(self)
	spot = null
	slot = -1
	_settled = false
	gesture = &""
	gaze = Vector3.INF


func _settle() -> void:
	_settled = true
	_business()


func _business() -> void:
	gaze = spot.looks_at(slot)
	gesture = GESTURE.get(act, &"")
	if selling():
		gaze = position * 2.0 - gaze
		gesture = &"call"
	elif act == Act.SWEEP and int(absf(spot.pos.x + spot.pos.z)) % 2: ## some doorsteps have washing to fold
		gesture = &"fold"


## The first at a stall keeps it: back to the goods, calling to the street.
func selling() -> bool:
	return act == Act.SHOP and slot == 0 and spot.size > 1


## --- reactions -------------------------------------------------------------

func react(kind: int, situation: StringName = &"", dye := -1, bark_kind := "talk") -> bool:
	if kind < reacting or crowd.now < float(_calm_until.get(kind, -1.0)):
		return false
	reacting = kind
	react_left = REACT_TIME[kind]
	_calm_until[kind] = crowd.now + react_left + rng.randf_range(4.0, 9.0)
	gesture = REACT_GESTURE.get(kind, gesture)
	if kind != React.GLANCE and kind != React.ASIDE:
		halt = react_left
	if situation != &"":
		crowd.bark(self, situation, bark_kind, dye)
	return true


func heard(dye: int, from: Npc) -> void:
	_whisper_to = from
	if lod == Lod.NEAR and react(React.WHISPER, &"heard" if rng.randf() < 0.4 else &"whisper", dye, "whisper") and from:
		gaze = from.position


## Lean over to the nearest neighbour and tell them.
func whisper(dye: int) -> void:
	var other := crowd.neighbour(self, RumourNet.HEAR_RADIUS)
	if react(React.WHISPER, &"whisper", dye, "whisper") and other:
		gaze = other.position


func _react(dt: float) -> void:
	if reacting != React.NONE:
		react_left -= dt
		if reacting != React.WHISPER and reacting != React.ASIDE and crowd.player and sees:
			gaze = crowd.player_pos
		if react_left <= 0.0:
			reacting = React.NONE
			gesture = &""
			if _settled:
				_business()
	if lod != Lod.NEAR or crowd.player == null:
		return
	var to := crowd.player_pos - position
	if crowd.player_running and absf(to.y) < 1.5 and to.length() < 5.0:
		_step_aside(to)
	if not sees:
		if busy and crowd.conspic > 0.0:
			_look_up_briefly(to)
		return
	if crowd.is_hunted_by(self):
		react(React.POINT, &"point", crowd.player_dye, "shout")
	elif crowd.player_climbing and to.y > 1.5:
		react(React.LOOK_UP, &"climber" if rng.randf() < 0.5 else &"")
	elif crowd.conspic > 0.0 and Game.suspicion.level < Suspicion.Level.WANTED:
		if Game.suspicion.level == Suspicion.Level.NOTICED:
			react(React.STARE, &"stare_undyed" if crowd.player_dye == Dye.NONE else &"stare", crowd.player_dye)
		elif to.length() < 12.0:
			react(React.GLANCE, &"glance" if rng.randf() < 0.25 else &"")
	elif to.length() < 3.5 and crowd.player_dye == Dye.PURPLE:
		react(React.GLANCE, &"judge" if rng.randf() < 0.4 else &"")


## Busy people do notice a stranger; they only make nothing of it.
func _look_up_briefly(to: Vector3) -> void:
	if reacting != React.NONE or to.length() > 12.0 or crowd.now < float(_calm_until.get(React.GLANCE, -1.0)):
		return
	var flat := to * Vector3(1, 0, 1)
	if (-transform.basis.z).dot(flat) < sight_cos * flat.length():
		return
	if crowd.ray(position + Vector3.UP * EYE, crowd.player_pos + Vector3.UP * 1.5, MASK_SOLID).is_empty():
		gaze = crowd.player_pos
		react(React.GLANCE)


func _step_aside(to: Vector3) -> void:
	var v := crowd.player_vel
	v.y = 0.0
	to.y = 0.0
	if v.length() < 3.0 or v.dot(to) > 0.0:
		return
	var run := v.normalized()
	var off := -to - run * run.dot(-to)
	if off.length() > 1.3:
		return
	var side := run.cross(Vector3.UP)
	_dodge = side * (1.0 if side.dot(off) >= 0.0 else -1.0)
	react(React.ASIDE, &"messenger" if crowd.player_dye == Dye.ORANGE else &"aside")


func _sense(dt: float) -> void:
	super(dt)
	if reacting != React.ASIDE:
		return
	var chest := position + Vector3.UP
	if crowd.ray(chest, chest + _dodge * 0.7, MASK_SOLID).is_empty():
		_nudge = _dodge * 1.8
