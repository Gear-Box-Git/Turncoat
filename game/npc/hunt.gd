class_name Hunt
extends RefCounted
## What all wardens of the city share while they look for a coat: where it was
## last seen, its drips, who does what, and what happens on a catch.

const COLD := 26.0 ## seconds without a sighting before they give up
const UNKNOWN := 120.0 ## older than this, no hunt was ever really on
const ALOFT := 55.0 ## seconds of looking up at a roof nobody manages to climb
const STREAK := 90.0 ## catches this close together: nobody is caught at one corner for ever,
const CONTENT := 20.0 ## for each after the first its warden looks no further for so many seconds more
const POINTING := 40.0 ## seconds townsfolk alone can keep a hunt warm
const SLIPPED := 5.0 ## seconds to be gone after a near miss
const DRIP_LIFE := 45.0
const DRIP_JUMP := 9.0
const WALL := 1.1 ## drips higher than this aren't followed from the street
const MAX_CLIMBERS := 2

class Drip:
	var pos := Vector3.ZERO
	var dye := 0
	var at := 0.0
	var high := false

enum Phase { NONE, HELD, SOAKED }

var crowd: Crowd
var last_pos := Vector3.ZERO
var last_vel := Vector3.ZERO
var last_at := -999.0
var high := false ## last seen on a roof
var looked_there := false
var questions := 0 ## asked since the last sighting
var player_edge := -1
var roof_node := -1
var drips: Array[Drip] = []

var slips := 0 ## grabs that miss before one holds: for the first job, and for gentle
var dousing := false
var _firm_at := -999.0 ## last sighting by a warden, or a change of coat that was seen
var _roles_in := 0.0
var _aloft := 0.0
var _in_a_row := 0
var _caught_at := -999.0
var _phase: int = Phase.NONE
var _phase_t := 0.0
var _catcher: Warden
var _thrown := false


func _init(owner_crowd: Crowd) -> void:
	crowd = owner_crowd


func age() -> float:
	return crowd.now - last_at


func dye() -> int:
	var s := Game.suspicion
	if s.level == Suspicion.Level.WANTED:
		return s.wanted_dye
	return crowd.player_dye if s.level == Suspicion.Level.WASHED else -1


## Someone who knows what to look for has the coat in view. Townsfolk only point:
## when no warden has come to see for himself in all that time, it blows over.
func sighting(pointed := false) -> void:
	if not pointed:
		_firm_at = crowd.now
	elif crowd.now - _firm_at > POINTING:
		return
	last_pos = crowd.player_pos
	last_vel = crowd.player_vel
	last_at = crowd.now
	high = crowd.player_high
	looked_there = false
	questions = 0


## A rumour gives a place but not a chase.
func tip(at: Vector3) -> void:
	if age() > 10.0:
		last_pos = at
		last_vel = Vector3.ZERO
		high = false


func guess() -> Vector3:
	return last_pos + last_vel * clampf(age(), 0.0, 1.0)


func add_drip(pos: Vector3, colour: int, at: float) -> void:
	var d := Drip.new()
	d.pos = pos
	d.dye = colour
	d.at = at
	d.high = crowd.height_above_street(pos) > WALL ## half way up a ladder is no place to walk to
	drips.append(d)
	if drips.size() > 160:
		drips.pop_front()


## The next drip to walk to. Without `after`, where the trail starts.
func next_drip(w: Warden, after: Drip) -> Drip:
	var want := dye()
	if want < 0:
		return null
	var best: Drip = null
	for d in drips:
		if d.dye != want or d.high != w.on_roof:
			continue
		if after == null:
			if d.at < last_at - 1.5 or minf(d.pos.distance_to(w.position), d.pos.distance_to(last_pos)) > DRIP_JUMP:
				continue
			if best == null or d.at < best.at:
				best = d
		elif d.at > after.at:
			var gap := d.pos.distance_to(after.pos)
			if gap > DRIP_JUMP:
				continue
			## skip along dense drips, but never cut a corner
			if best == null or (gap < 3.5 and d.at > best.at):
				best = d
	return best


## A warden stands on a drip: the trail is warm, though nobody sees the coat.
func trail(d: Drip) -> void:
	if d == null:
		return
	last_pos = d.pos
	last_vel = Vector3.ZERO
	last_at = maxf(last_at, crowd.now - Warden.LOSE_AFTER - 0.5)
	looked_there = false


## The first to arrive takes the spot itself, the others the ways out of it.
func search_point(w: Warden) -> Vector3:
	var near := crowd.graph.nearest_on(last_pos)
	var spot: Vector3 = near.pos if high and not w.on_roof else last_pos
	var ahead := 0
	for other in crowd.wardens:
		if other != w and other.state in [Warden.State.SEARCH, Warden.State.FOLLOW] \
				and other.position.distance_to(spot) < w.position.distance_to(spot):
			ahead += 1
	if ahead == 0 or int(near.edge) < 0:
		return spot
	var e: int = near.edge
	return crowd.graph.pos[crowd.graph.edge_a[e] if ahead % 2 == 1 else crowd.graph.edge_b[e]]


func looked(w: Warden) -> void:
	if w.position.distance_to(last_pos) < 12.0 or high:
		looked_there = true


func asked(_w: Warden) -> void:
	questions += 1


func tick(dt: float) -> void:
	while not drips.is_empty() and crowd.now - drips[0].at > DRIP_LIFE:
		drips.pop_front()
	if _phase != Phase.NONE:
		_caught(dt)
		return
	_roles_in -= dt
	if _roles_in <= 0.0:
		_roles_in = 0.4
		if age() < Warden.LOSE_AFTER:
			_give_roles()
	if Game.suspicion.level == Suspicion.Level.WANTED:
		if age() > UNKNOWN:
			_take_up()
		var cold := COLD / Game.tune("reaction")
		_aloft = _aloft + dt if high and not crowd.wardens.any(func(w: Warden) -> bool: return w.on_roof) else 0.0
		if (age() > cold and (looked_there or age() > cold * 1.8)) or _aloft > ALOFT / Game.tune("reaction"):
			give_up()


## Wanted by a loaded game or a mission, with nobody told yet: the nearest
## warden gets the description and comes to look.
func _take_up() -> void:
	last_pos = crowd.player_pos
	last_vel = Vector3.ZERO
	last_at = crowd.now - Warden.LOSE_AFTER
	looked_there = false
	var w := crowd.nearest_warden(last_pos)
	if w:
		crowd.net.tell(w.id, dye())


func give_up() -> void:
	_aloft = 0.0
	var near := crowd.nearest_warden(last_pos)
	if near:
		crowd.bark(near, &"w_giveup", "talk", dye())
	Game.suspicion.hunt_lost()
	crowd.net.forget_all()


func _give_roles() -> void:
	var hunters: Array[Warden] = []
	for w in crowd.wardens:
		if w.state == Warden.State.CHASE:
			hunters.append(w)
	if hunters.is_empty():
		return
	hunters.sort_custom(func(a: Warden, b: Warden) -> bool:
		return a.position.distance_squared_to(last_pos) < b.position.distance_squared_to(last_pos))
	var g := crowd.graph
	player_edge = g.nearest_on(last_pos).edge
	roof_node = g.nearest_node(last_pos, true) if high else -1
	if high:
		for i in hunters.size():
			var up := roof_node >= 0 and (hunters[i].on_roof or i < MAX_CLIMBERS)
			hunters[i].role = Warden.Role.CLIMB if up else Warden.Role.BELOW
		return
	## the end of the street the coat is running towards, then the corners beyond
	var ends: Array[int] = []
	if player_edge >= 0:
		var a := g.edge_a[player_edge]
		var b := g.edge_b[player_edge]
		var along := g.pos[b] - g.pos[a]
		var front := b if along.dot(last_vel) >= 0.0 else a
		ends.append(front)
		for e in g.links[front]:
			if e != player_edge and g.kind[e] == StreetGraph.Kind.STREET:
				ends.append(g.other_end(e, front))
	for i in hunters.size():
		if i == 0 or ends.is_empty():
			hunters[i].role = Warden.Role.LEAD
		else:
			hunters[i].role = Warden.Role.FLANK
			hunters[i].flank_node = ends[(i - 1) % ends.size()]


## --- the catch -------------------------------------------------------------

func catching() -> bool:
	return _phase != Phase.NONE


## Who has hold of the coat, or null.
func catcher() -> Warden:
	return _catcher if catching() else null


func try_catch(w: Warden) -> void:
	if _phase != Phase.NONE or crowd.player == null or crowd.now < crowd.immune_until:
		return
	var d := crowd.player_pos - w.position
	if absf(d.y) > 1.3 or Vector2(d.x, d.z).length() > Warden.CATCH_RADIUS:
		return
	if not crowd.is_hunted_by(w) or crowd.player_climbing:
		return
	if slips > 0:
		_slip(w)
		return
	_phase = Phase.HELD
	_phase_t = 0.0
	_thrown = false
	_catcher = w
	crowd.bark(w, &"w_caught", "shout", crowd.player_dye)
	if crowd.player.has_method(&"set_control"):
		crowd.player.call(&"set_control", false)
	if crowd.player.has_method(&"be_caught"):
		crowd.player.call(&"be_caught", 3.0)
	Events.player_caught.emit()


## A near miss: the sleeve was wet. A moment to be gone, and the warden stands
## there with his hands dripping.
func _slip(w: Warden) -> void:
	slips -= 1
	crowd.immune_until = crowd.now + SLIPPED
	w.content_until = crowd.now + SLIPPED * 2.0
	w.stumble_left = 1.2
	crowd.bark(w, &"w_slipped", "shout", crowd.player_dye)
	Events.callout.emit(crowd.player, "Slipped away! Lose them, or lose the colour", "danger", 3.5)


func _caught(dt: float) -> void:
	_phase_t += dt
	if _phase == Phase.HELD:
		if not _thrown and _phase_t > 0.6:
			_thrown = true
			crowd.throw_bucket(_catcher, true)
		if _phase_t > 1.8:
			soaked()
	elif _phase_t > 1.4:
		_phase = Phase.NONE
		release_player()


## Water landed. During a catch this also ends the hold.
func soaked() -> void:
	douse_player()
	if _phase == Phase.HELD:
		_phase = Phase.SOAKED
		_phase_t = 0.0


func douse_player() -> void:
	if crowd.player == null:
		return
	var coat: CoatState = crowd.player.get(&"coat")
	if coat:
		dousing = true
		coat.douse()
		dousing = false


## Out at the edge of the quarter, dripping, with everything forgotten.
func release_player() -> void:
	crowd.immune_until = crowd.now + 4.0
	_in_a_row = _in_a_row + 1 if crowd.now - _caught_at < STREAK else 1
	_caught_at = crowd.now
	if is_instance_valid(_catcher):
		_catcher.content_until = crowd.now + CONTENT * mini(_in_a_row - 1, 3)
	Game.suspicion.reset()
	crowd.net.forget_all()
	last_at = -999.0
	drips.clear()
	if crowd.player == null:
		return
	if crowd.auto_throw_out:
		var out := throw_out_point()
		if crowd.player.has_method(&"warp"):
			crowd.player.call(&"warp", Transform3D(Basis.IDENTITY, out))
		else:
			crowd.player.global_position = out
		crowd.player_pos = out
		crowd.player_vel = Vector3.ZERO
	if crowd.player.has_method(&"set_control"):
		crowd.player.call(&"set_control", true)
	Events.player_thrown_out.emit(crowd.player.global_position)


func throw_out_point() -> Vector3:
	var q := crowd.quarter_here()
	if crowd.exits.has(q):
		return crowd.exits[q]
	var best := Vector3.INF
	var best_d := INF
	for pass_i in 2:
		for i in crowd.graph.node_count():
			if crowd.graph.roof[i]:
				continue
			var p := crowd.graph.pos[i]
			var d := p.distance_to(crowd.player_pos)
			## the nearest street of another quarter, or failing that a fair way off
			var ok := Quarter.at(p) != q if pass_i == 0 and crowd.quarter_override < 0 else d > 25.0
			if ok and d < best_d:
				best_d = d
				best = p
		if best != Vector3.INF:
			return best
	return crowd.player_pos
