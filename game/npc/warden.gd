class_name Warden
extends Npc
## Hunts a description. Quick on the street, hopeless on a roof, never cruel.

enum State { PATROL, NOTICE, SHOUT, CHASE, SEARCH, FOLLOW, RETURN, BURIED, HOLD }
enum Role { LEAD, FLANK, CLIMB, BELOW }
enum Seek { GO, LOOK, ASK, ANSWER }

const CHASE_SPEED := 5.6 ## jog 4.6, sprint 7.4
const SEARCH_SPEED := 3.0
const ROOF_SPEED := 2.0
const JOIN_RANGE := 70.0
const LOSE_AFTER := 2.5 ## seconds without anyone seeing the coat
const CATCH_RADIUS := 0.95
const THROW_RANGE := 9.0
const STOOP := 0.5 ## metres from the helmet where he squats for it
const DON_TIME := 2.5
const FETCH_MOST := 4.0 ## seconds he walks for it; then it is within reach, or near enough
const HELD_UP := 0.75 ## speed lost in a crowd that has closed again

var state: int = State.PATROL
var role: int = Role.LEAD
var _fetch := -1.0 ## seconds since he got out from under the sheet, bareheaded
var _don := -1.0 ## seconds into putting the helmet on
var home: CrowdSpot
var home_pos := Vector3.ZERO
var patrol_i := 0
var state_t := 0.0
var buried_left := 0.0
var stumble_left := 0.0
var curious_until := -1.0
var content_until := -1.0 ## has just caught somebody and writes it up
var flank_node := -1

var _seek: int = Seek.GO
var _seek_t := 0.0
var _asked: Dictionary = {}
var _asking: Townsfolk
var _drip: Hunt.Drip
var _repath := 0.0
var _direct := false
var _throw_in := 0.0
var _windup := -1.0
var _next_stumble := 3.0
var _no_direct_until := -1.0
var _slow_for := 0.0


func setup(owner_crowd: Crowd, new_id: int, at: Vector3, in_quarter: int, model: String) -> void:
	super(owner_crowd, new_id, at, in_quarter, model)
	add_to_group(&"warden")
	sight_range = 26.0
	home_pos = at
	pace = 1.3


func hunting() -> bool:
	return crowd.is_hunting(self)


func wants_player() -> bool:
	return state == State.CHASE


func set_state(s: int) -> void:
	if state == s:
		return
	state = s
	state_t = 0.0
	gesture = &""
	gaze = Vector3.INF
	_direct = false
	_repath = 0.0
	_windup = -1.0
	look.armed = false
	sight_cos = 0.17 if s in [State.CHASE, State.SEARCH, State.FOLLOW, State.SHOUT] else 0.42
	match s:
		State.SEARCH:
			_seek = Seek.GO
			_seek_t = 0.0
			_asked.clear()
			_go_search(crowd.hunt.search_point(self))
		State.RETURN:
			walk_to(home_pos, on_roof)
		State.NOTICE, State.HOLD, State.SHOUT:
			stop()


func speed_now() -> float:
	var s := pace
	match state:
		State.CHASE:
			s = CHASE_SPEED
		State.SEARCH, State.FOLLOW:
			s = SEARCH_SPEED
		State.RETURN, State.BURIED:
			s = 1.7
	if state != State.PATROL:
		s *= Game.tune("warden_speed")
		if crowd.mass.part_for_player:
			s *= 1.0 - HELD_UP * crowd.mass.blocks(position)
	return minf(s, ROOF_SPEED) if on_roof else s


func walk_to(target: Vector3, roofs := false, avoid := -1) -> void:
	## orders can change halfway up a ladder, so look rather than remember
	on_roof = crowd.height_above_street(position) > Crowd.HIGH
	super(target, roofs or on_roof, avoid)


func climb_speed() -> float:
	return 0.7


func tick(dt: float) -> void:
	state_t += dt
	if state == State.BURIED:
		_struggle(dt)
		return
	if stumble_left > 0.0:
		stumble_left -= dt
		look.play(&"stumble")
		return
	_throw_in -= dt
	if state == State.CHASE and _windup < 0.0:
		crowd.hunt.try_catch(self)
		if _direct and lod == Lod.NEAR:
			_think_in -= dt
			_think_dt += dt
			if _think_in <= 0.0:
				_think_in = THINK[Lod.NEAR]
				var step := _think_dt
				_think_dt = 0.0
				think(step)
			if _direct:
				_run_at(crowd.hunt.guess(), dt)
				return
	super(dt)


func think(dt: float) -> void:
	_decide()
	match state:
		State.PATROL:
			_patrol(dt)
		State.NOTICE:
			gaze = crowd.player_pos if sees else gaze
			gesture = &"stare"
		State.SHOUT:
			gaze = crowd.hunt.last_pos
			gesture = &"shout"
		State.CHASE:
			_chase(dt)
		State.SEARCH:
			_search(dt)
		State.FOLLOW:
			_follow()
		State.HOLD:
			gaze = crowd.player_pos
			gesture = &"collar" if crowd.hunt.catcher() == self else &"stare"
	if on_roof and walking():
		_next_stumble -= dt
		if _next_stumble <= 0.0:
			_next_stumble = rng.randf_range(2.5, 5.0)
			stumble_left = rng.randf_range(0.8, 1.4)
			crowd.bark(self, &"w_stumble" if rng.randf() < 0.6 else &"w_climb", "talk", -1)


## --- choosing what to do ---------------------------------------------------

func _decide() -> void:
	var hunt := crowd.hunt
	if hunt.catching():
		if position.distance_to(crowd.player_pos) < 12.0:
			set_state(State.HOLD)
		return
	if state == State.HOLD:
		set_state(State.RETURN)
	if state == State.SHOUT:
		if state_t < 0.7:
			return
		set_state(State.CHASE)
	if hunting():
		if hunt.age() < LOSE_AFTER and position.distance_to(hunt.last_pos) < JOIN_RANGE:
			if state != State.CHASE:
				set_state(State.CHASE)
				crowd.bark(self, &"w_washed" if Game.suspicion.level == Suspicion.Level.WASHED else &"w_chase", "shout")
		elif state == State.CHASE:
			set_state(State.SEARCH)
			crowd.bark(self, &"w_lost", "talk")
		elif state in [State.PATROL, State.NOTICE, State.RETURN]:
			if Game.suspicion.level == Suspicion.Level.WANTED and position.distance_to(hunt.last_pos) < JOIN_RANGE:
				set_state(State.SEARCH)
		elif state == State.SEARCH and state_t > 40.0 and Game.suspicion.level == Suspicion.Level.WASHED:
			set_state(State.RETURN) ## still washed, but back to the round until seen
		return
	if crowd.now < curious_until:
		if state in [State.PATROL, State.RETURN]:
			set_state(State.SEARCH)
		elif state == State.CHASE:
			set_state(State.RETURN)
		return
	match state:
		State.CHASE, State.SEARCH, State.FOLLOW:
			set_state(State.RETURN)
		State.PATROL, State.RETURN:
			if sees and crowd.conspic > 0.0 and Game.suspicion.level == Suspicion.Level.NOTICED:
				set_state(State.NOTICE)
				crowd.bark(self, &"w_notice", "talk", crowd.player_dye)
			elif state == State.RETURN and not walking():
				set_state(State.PATROL)
		State.NOTICE:
			if crowd.now - seen_at > 3.0 or crowd.conspic <= 0.0:
				set_state(State.PATROL)


## The description goes out. Crowd decides when this is allowed.
func shout_out(dye: int) -> void:
	set_state(State.SHOUT)
	crowd.raise_hunt(self, dye)


func heard(dye: int, _from: Npc) -> void:
	if Game.suspicion.level < Suspicion.Level.WANTED and state in [State.PATROL, State.RETURN]:
		curious_until = crowd.now + 16.0
		crowd.bark(self, &"w_curious", "talk", dye)


func _patrol(dt: float) -> void:
	if walking():
		return
	_seek_t -= dt
	if _seek_t > 0.0:
		return
	_seek_t = rng.randf_range(1.0, 4.0)
	gesture = &"shade_eyes" if (id + patrol_i) % 2 else &"" ## seen at the next halt
	if home and home.points.size() > 1:
		patrol_i = (patrol_i + 1) % home.points.size()
		walk_to(home.points[patrol_i], on_roof)
	else:
		var n := graph.random_street_node(rng, home_pos, 40.0)
		if n >= 0:
			walk_to(graph.pos[n], on_roof)
	if rng.randf() < 0.3:
		crowd.bark(self, &"w_patrol", "talk", -1)


## --- the chase -------------------------------------------------------------

func _chase(dt: float) -> void:
	var hunt := crowd.hunt
	look.armed = Game.suspicion.level == Suspicion.Level.WASHED ## when they throw from afar
	var target := hunt.guess()
	var flat := Vector2(target.x - position.x, target.z - position.z).length()
	if Game.suspicion.level == Suspicion.Level.WASHED and _throwing(flat, dt):
		return
	var level_ground := absf(target.y - position.y) < 1.2
	_direct = sees and level_ground and flat < 14.0 and crowd.now > _no_direct_until and _clear_run(target)
	if _direct:
		stop()
		_repath = 0.0
		return
	_repath -= dt
	if _repath > 0.0 and walking():
		return
	if leg_kind() == StreetGraph.Kind.CLIMB and walking():
		return ## finish the ladder before thinking again
	_repath = 0.5
	match role:
		Role.FLANK:
			if flank_node >= 0 and flat > 7.0:
				walk_to(graph.pos[flank_node], on_roof, hunt.player_edge)
				return
		Role.CLIMB:
			walk_to(graph.pos[hunt.roof_node] if hunt.roof_node >= 0 else target, true)
			return
	if hunt.high and not on_roof:
		target = graph.nearest_on(target).pos
	if position.distance_to(target) > 0.8:
		walk_to(target, on_roof)


func _clear_run(target: Vector3) -> bool:
	var a := position + Vector3.UP * 0.6
	var b := target + Vector3.UP * 0.6
	return crowd.ray(a, b, MASK_SOLID).is_empty()


## Straight at the coat, sliding along whatever is in the way.
func _run_at(target: Vector3, dt: float) -> void:
	var to := target - position
	to.y = 0.0
	velocity = velocity.lerp(to.normalized() * speed_now(), minf(1.0, dt * 6.0))
	if to.length() < 0.5:
		velocity *= 0.5
	var ahead := position + velocity * dt
	var g := crowd.ray(ahead + Vector3.UP, ahead + Vector3.DOWN * 1.3, MASK_SOLID)
	if g.is_empty():
		_give_up_direct() ## an edge: wardens don't jump
		return
	_turn(velocity, dt * 1.4)
	rotation.y = yaw
	var before := position
	var hit := move_and_collide(velocity * dt)
	if hit:
		move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	position.y = lerpf(position.y, g.position.y, minf(1.0, dt * 14.0))
	_animate(velocity.length())
	_slow_for = _slow_for + dt if hit and position.distance_to(before) < speed_now() * dt * 0.25 else 0.0
	if _slow_for > 0.6:
		_give_up_direct()


func _give_up_direct() -> void:
	_direct = false
	_slow_for = 0.0
	velocity = Vector3.ZERO
	_no_direct_until = crowd.now + 2.0


func _throwing(flat: float, dt: float) -> bool:
	if _windup >= 0.0:
		_windup -= dt
		gaze = crowd.player_pos
		if _windup < 0.0:
			crowd.throw_bucket(self, false)
			_throw_in = 3.5
			gesture = &""
		return true
	if sees and _throw_in <= 0.0 and flat > 2.0 and flat < THROW_RANGE:
		stop()
		_direct = false
		_windup = 0.4
		gesture = &"throw"
		crowd.bark(self, &"w_throw", "shout")
		return true
	return false


## --- looking for someone who isn't there -----------------------------------

func _go_search(at: Vector3) -> void:
	walk_to(at, on_roof)


func _search(dt: float) -> void:
	var hunt := crowd.hunt
	var d := hunt.next_drip(self, null)
	if d and hunting():
		_drip = d
		set_state(State.FOLLOW)
		walk_to(d.pos, on_roof)
		crowd.bark(self, &"w_drips", "talk", d.dye)
		return
	_seek_t -= dt
	match _seek:
		Seek.GO:
			if not walking():
				_seek = Seek.LOOK
				_seek_t = 2.6
				gesture = &"look_about"
		Seek.LOOK:
			gaze = position + Vector3.FORWARD.rotated(Vector3.UP, yaw + 1.2)
			if _seek_t <= 0.0:
				hunt.looked(self)
				gesture = &""
				gaze = Vector3.INF
				_asking = _someone_to_ask()
				if _asking:
					_asked[_asking.id] = true
					_seek = Seek.ASK
					_seek_t = 6.0
					walk_to(position + (_asking.position - position).limit_length(maxf(0.0, position.distance_to(_asking.position) - 1.5)))
				else:
					_wander()
		Seek.ASK:
			if not is_instance_valid(_asking):
				_wander()
			elif not walking() or _seek_t <= 0.0:
				stop()
				gaze = _asking.position
				gesture = &"talk"
				_asking.halt = 3.0
				_asking.gaze = position
				crowd.bark(self, &"w_ask", "talk")
				_seek = Seek.ANSWER
				_seek_t = 1.8
		Seek.ANSWER:
			if _seek_t <= 0.0:
				if is_instance_valid(_asking):
					crowd.bark(_asking, &"answer", "talk", hunt.dye())
					hunt.asked(self)
				gesture = &""
				gaze = Vector3.INF
				_wander()


func _someone_to_ask() -> Townsfolk:
	var best: Townsfolk = null
	var best_d := 14.0
	for n in crowd.people:
		if n is Townsfolk and not _asked.has(n.id) and absf(n.position.y - position.y) < 1.5:
			var d := n.position.distance_to(position)
			if d < best_d:
				best_d = d
				best = n
	return best


## Is this the one being asked right now?
func is_asking(n: Npc) -> bool:
	return state == State.SEARCH and _seek in [Seek.ASK, Seek.ANSWER] and is_instance_valid(_asking) and _asking == n


func _wander() -> void:
	_seek = Seek.GO
	var n := graph.random_street_node(rng, crowd.hunt.last_pos, 22.0)
	if n >= 0:
		walk_to(graph.pos[n], on_roof)


func _follow() -> void:
	if walking():
		return
	crowd.hunt.trail(_drip)
	var d := crowd.hunt.next_drip(self, _drip)
	if d:
		_drip = d
		walk_to(d.pos, on_roof)
	else:
		_drip = null
		set_state(State.SEARCH)
		stop()


## --- comedy ----------------------------------------------------------------

## A sheet came down on top.
func bury(seconds: float) -> void:
	if state == State.BURIED and _fetch < 0.0:
		buried_left = maxf(buried_left, seconds)
		return
	_fetch = -1.0
	_don = -1.0
	set_state(State.BURIED)
	stop()
	velocity = Vector3.ZERO
	buried_left = seconds
	sees = false
	look.helmet_off()
	look.lump(true)
	crowd.bark(self, &"w_buried", "shout", -1)


func _struggle(dt: float) -> void:
	if _fetch >= 0.0:
		_fetch_helmet(dt)
		return
	buried_left -= dt
	look.tick(dt, position.y)
	if buried_left > 0.0:
		return
	look.lump(false)
	look.tick(0.0, position.y)
	crowd.bark(self, &"w_unburied", "talk", -1)
	_fetch = 0.0


## Nobody hunts bareheaded: over to the helmet, down, and on with it.
func _fetch_helmet(dt: float) -> void:
	_fetch += dt
	if _don >= 0.0:
		_don += dt
		if _don >= DON_TIME:
			_dressed()
		return
	if _fetch < 0.6:
		look.play(&"stumble")
		return
	var at := look.helmet_at()
	if at == Vector3.INF:
		_dressed()
		return
	var to := at - position
	to.y = 0.0
	if to.length() > STOOP + 0.08 and _fetch < FETCH_MOST and _clear_run(at):
		_run_at(at, dt)
		return
	velocity = Vector3.ZERO
	# the hand comes down a little to the right of straight ahead
	var ahead := to.rotated(Vector3.UP, 0.25)
	_turn(ahead, dt * 1.6)
	rotation.y = yaw
	if absf(angle_difference(yaw, atan2(-ahead.x, -ahead.z))) < 0.12 or to.length() < 0.15:
		_don = 0.0
		look.don()
	else:
		look.play(&"idle")


func _dressed() -> void:
	_fetch = -1.0
	_don = -1.0
	look.helmet_on()
	set_state(State.RETURN)
