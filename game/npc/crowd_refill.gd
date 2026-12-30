class_name CrowdRefill
extends RefCounted
## Keeps the streets round the player full: people left far behind are brought
## round the next corner as somebody new. One place is tried a tick, so the cost
## stays the same however fast the player runs.

const NEAR := 45.0
const SHARE := 0.76 ## of the free townsfolk who should be near
const THIN := 0.07 ## of all townsfolk: this many of those near mind strangers from afar
const LEAD := 18.0 ## the full part lies this far ahead of a runner
const LEAVE := 50.0 ## nobody nearer than this is taken away
const COME_IN := 14.0 ## nobody comes in nearer than this
const UNSEEN := 3.0 ## seconds out of view before anyone goes
const CIRCLE_NEAR := 62.0 ## circles this near keep their three
const IN_CIRCLES := 0.36 ## of those near, at most
const STROLL_NEAR := 0.8 ## of the walks that stay near the player
const TO_VIEW := 0.85 ## of those, how many lead to where the player can see
const COUNTED_TO_VIEW := 0.3 ## the same for people who matter to a hunt: jobs were balanced with few in sight
const HEART := 28.0 ## streets this near the full part count more
const HEART_SHARE := 4.0
const WIDE := 4.0 ## walks into view lead to streets at least this wide
const LOOKS := 3 ## street corners looked at a tick
const VIEW_FROM := 6.0
const VIEW_TO := 42.0

signal moved(n: Npc, from: Vector3, to: Vector3) ## anyone who didn't walk there

var crowd: Crowd
var near_count := 0
var wanted := 0
var heading := Vector3.ZERO
var _slow_in := 0.0
var _edges := PackedInt32Array() ## streets near the player
var _sums := PackedFloat32Array() ## running total of the room on them
var _corners := PackedInt32Array() ## ends of those streets
var _corner_i := 0
var _shown: Dictionary = {} ## corner -> when it was last in view
var _in_view := PackedInt32Array()
var _circles: Array[CrowdSpot] = [] ## near, and short of people
var _seated := 0
var _places: Array[CrowdSpot] = [] ## other free spots near
var _shape: CylinderShape3D
var _query: PhysicsShapeQueryParameters3D


func _init(owner_crowd: Crowd) -> void:
	crowd = owner_crowd


func active() -> bool:
	return crowd.spawner.recycling and crowd.player != null and crowd.graph != null


func centre() -> Vector3:
	return crowd.player_pos + heading * LEAD


## Before anybody looks: fills the part of town the player starts in.
func first_fill(count: int) -> void:
	if not active() or crowd.graph.nearest_on(crowd.player_pos).dist > NEAR:
		return
	_survey()
	var goal := crowd.people.size() + roundi((count - crowd.people.size()) * SHARE)
	for attempt in goal * 12:
		if crowd.people.size() >= goal:
			break
		var s := _pick_spot()
		if s:
			_join(crowd.spawner.add_folk(s.pos, s.quarter), s)
		else:
			var at := _pick_place()
			if at != Vector3.INF:
				crowd.spawner.add_folk(at, crowd.spawner.quarter_of(at))
	_survey()


func step(dt: float) -> void:
	if not active():
		return
	var v := crowd.player_vel * Vector3(1, 0, 1)
	heading = heading.lerp(v.normalized() if v.length() > 1.0 else Vector3.ZERO, minf(1.0, dt * 1.5))
	_slow_in -= dt
	if _slow_in <= 0.0:
		_slow_in = 0.5
		_survey()
	_look_about()
	if near_count >= wanted:
		return
	var s := _pick_spot()
	var at := _pick_place() if s == null else s.place(_free_slot(s))
	if at == Vector3.INF or crowd.in_view(at):
		return
	var n := _pick_leaver()
	if n == null:
		return
	var from := n.position
	n.become(s.quarter if s else crowd.spawner.quarter_of(at))
	if s:
		_join(n, s)
	else:
		n.place(at)
		var to := _corner_in_view(n)
		if to >= 0 and n.rng.randf() < (TO_VIEW if n.extra else COUNTED_TO_VIEW): ## round the corner and into the picture
			n.stroll_to(to)
	n.lod = Npc.Lod.NEAR if n.distance_to_player() < Crowd.NEAR else Npc.Lod.MID
	n.shown_at = -99.0
	near_count += 1
	moved.emit(n, from, n.position)


## Counts, streets and spots round the player; and who is too busy to mind. With
## more people about, no more of them than before look up at a passer-by.
func _survey() -> void:
	var here := crowd.player_pos
	var pool := 0
	var folk := 0
	var close: Array[Townsfolk] = []
	near_count = 0
	_seated = 0
	for n in crowd.people:
		var t := n as Townsfolk
		if t == null:
			continue
		t.busy = t.extra
		if not t.extra:
			folk += 1
			if t.position.distance_to(here) < NEAR:
				close.append(t)
		if t.scripted != null:
			continue
		pool += 1
		if t.position.distance_to(here) < NEAR:
			near_count += 1
			_seated += int(t.spot != null and t.spot.kind == &"group")
	wanted = roundi(pool * SHARE)
	var minding := folk * THIN / maxf(close.size(), 1.0)
	for t in close:
		t.busy = fposmod(t.id * 0.618034, 1.0) > minding or t.selling() ## eyes on customers, not on coats
	_circles.clear()
	_places.clear()
	for s in crowd.spawner.spots:
		if s.kind == &"patrol" or s.pos.distance_to(here) > NEAR or not s.room():
			continue
		if s.kind != &"group":
			_places.append(s)
		elif s.who.size() < 3:
			_circles.append(s)
	_edges.clear()
	_sums.clear()
	var ends := {}
	var g := crowd.graph
	var mid := centre()
	var total := 0.0
	for e in g.edge_count():
		if g.kind[e] != StreetGraph.Kind.STREET:
			continue
		var p := g.pos[g.edge_a[e]].lerp(g.pos[g.edge_b[e]], 0.5)
		if p.distance_to(here) > NEAR or p.distance_to(mid) > NEAR:
			continue
		## streets fill up and back lanes stay quiet: a coat has to change colour somewhere
		total += g.pos[g.edge_a[e]].distance_to(g.pos[g.edge_b[e]]) * clampf(pow(g.width[e] / 4.5, 3.0), 0.05, 3.0) \
				* (HEART_SHARE if p.distance_to(mid) < HEART else 1.0)
		_edges.append(e)
		_sums.append(total)
		if g.width[e] >= WIDE:
			ends[g.edge_a[e]] = true
			ends[g.edge_b[e]] = true
	_corners = PackedInt32Array(ends.keys())
	_in_view.clear()
	for i: int in _shown.keys():
		if crowd.now - float(_shown[i]) > 2.0:
			_shown.erase(i)
		else:
			_in_view.append(i)


## A few corners a tick: which of them can the player see?
func _look_about() -> void:
	for k in mini(LOOKS, _corners.size()):
		_corner_i = (_corner_i + 1) % _corners.size()
		var i := _corners[_corner_i]
		var d := crowd.graph.pos[i].distance_to(crowd.player_pos)
		if d > VIEW_FROM and d < VIEW_TO and crowd.in_view(crowd.graph.pos[i]):
			_shown[i] = crowd.now


## One of those, for somebody of this quarter; -1 when there is none.
func _corner_in_view(n: Npc) -> int:
	for attempt in mini(5, _in_view.size()):
		var i := _in_view[n.rng.randi_range(0, _in_view.size() - 1)]
		if crowd.graph.pos[i].distance_to(n.position) > 5.0 and crowd.spawner.quarter_of(crowd.graph.pos[i]) == n.quarter:
			return i
	return -1


## Has the player this place before them, roughly?
func on_show(p: Vector3) -> bool:
	for i in _in_view:
		if crowd.graph.pos[i].distance_squared_to(p) < 64.0:
			return true
	return false


## A circle that has begun is finished first, then a new one or a stall.
func _pick_spot() -> CrowdSpot:
	var rng := crowd.rng
	if not _circles.is_empty() and _seated < maxi(near_count, wanted / 2) * IN_CIRCLES:
		var s: CrowdSpot = _circles[rng.randi_range(0, _circles.size() - 1)]
		for other in _circles:
			if other.who.size() in [1, 2] and rng.randf() < 0.7:
				s = other
		if s.who.size() < 3 and _allowed(s.pos):
			return s
	if not _places.is_empty() and rng.randf() < 0.25:
		var s: CrowdSpot = _places[rng.randi_range(0, _places.size() - 1)]
		if s.room() and _allowed(s.pos):
			return s
	return null


## Any point of a near street, the emptier its surroundings the likelier.
func _pick_place() -> Vector3:
	if _edges.is_empty():
		return Vector3.INF
	var rng := crowd.rng
	var g := crowd.graph
	var i := mini(_sums.bsearch(rng.randf() * _sums[_sums.size() - 1]), _edges.size() - 1)
	var a := g.pos[g.edge_a[_edges[i]]]
	var b := g.pos[g.edge_b[_edges[i]]]
	var at := a.lerp(b, rng.randf())
	at += (b - a).cross(Vector3.UP).normalized() * rng.randf_range(-1.0, 1.0) * maxf(0.0, g.width[_edges[i]] * 0.5 - 0.6)
	if not _allowed(at):
		return Vector3.INF
	var around := 0
	for n in crowd.people:
		var d := n.position.distance_squared_to(at)
		if d < 2.6:
			return Vector3.INF
		around += int(d < 64.0)
	if rng.randf() * (1.0 + around) > 1.0 or not is_free(at):
		return Vector3.INF
	return at


func _allowed(at: Vector3) -> bool:
	var to := at - crowd.player_pos
	if crowd.now > 0.0 and to.length() < COME_IN:
		return false
	## fewer behind a runner's back
	return crowd.rng.randf() < 1.0 + 0.7 * minf(0.0, heading.dot(to.normalized()))


## Nothing solid where a person would stand.
func is_free(at: Vector3) -> bool:
	if _shape == null:
		_shape = CylinderShape3D.new()
		_shape.radius = 0.36
		_shape.height = 1.3
		_query = PhysicsShapeQueryParameters3D.new()
		_query.shape = _shape
		_query.collision_mask = Npc.MASK_SOLID
	_query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.05)
	return crowd.space().intersect_shape(_query, 1).is_empty()


## Whoever is farthest off and can be spared.
func _pick_leaver() -> Townsfolk:
	var best: Townsfolk = null
	var best_d := LEAVE
	for n in crowd.people:
		var t := n as Townsfolk
		if t == null or t.scripted != null or t.reacting != Townsfolk.React.NONE or t.halt > 0.0:
			continue
		var to := t.position - crowd.player_pos
		var d := to.length()
		if d < LEAVE:
			continue
		d -= to.dot(heading) * 0.4
		if d <= best_d or crowd.now - t.shown_at < UNSEEN:
			continue
		if t.spot and t.spot.kind == &"group" and t.spot.who.size() <= 3 and t.spot.pos.distance_to(crowd.player_pos) < CIRCLE_NEAR:
			continue
		if crowd.wardens.any(func(w: Warden) -> bool: return w.is_asking(t)):
			continue
		best = t
		best_d = d
	if best and crowd.in_view(best.position):
		best.shown_at = crowd.now
		return null
	return best


func _join(n: Townsfolk, s: CrowdSpot) -> void:
	n.take_spot(s, true)
	_seated += int(s.kind == &"group")
	_circles = _circles.filter(func(c: CrowdSpot) -> bool: return c.who.size() < 3)
	_places = _places.filter(func(c: CrowdSpot) -> bool: return c.room())


func _free_slot(s: CrowdSpot) -> int:
	for i in s.size:
		if not s.who.has(i):
			return i
	return 0


## A street corner near the player for someone who may as well stroll there; -1
## when this walk goes elsewhere.
func stroll_near(n: Npc) -> int:
	if not active() or _edges.is_empty() or n.distance_to_player() > NEAR or n.rng.randf() > STROLL_NEAR:
		return -1
	if n.rng.randf() < (TO_VIEW if n.extra else COUNTED_TO_VIEW):
		var seen := _corner_in_view(n)
		if seen >= 0:
			return seen
	for attempt in 4:
		var one := n.rng.randi_range(0, _edges.size() - 1)
		if n.extra: ## they keep to the streets that should be full
			one = mini(_sums.bsearch(n.rng.randf() * _sums[_sums.size() - 1]), _edges.size() - 1)
		var e := _edges[one]
		var i := crowd.graph.edge_a[e]
		if crowd.graph.pos[i].distance_to(n.position) > 8.0 and crowd.spawner.quarter_of(crowd.graph.pos[i]) == n.quarter:
			return i
	return -1


## Called by a person who wants to walk and isn't getting anywhere.
func unstick(n: Npc) -> void:
	if n.stuck_tries == 1:
		n.lane = -n.lane
		n.walk_to(n.destination(), n.on_roof)
		return
	if n.stuck_tries >= 3 and not crowd.in_view(n.position):
		var near := crowd.graph.nearest_on(n.position, n.on_roof)
		var at: Vector3 = near.pos if int(near.edge) >= 0 else n.position
		if not crowd.in_view(at):
			var from := n.position
			var to := n.destination()
			n.place(at)
			n.stuck_tries = 0
			if not n is Townsfolk:
				n.walk_to(to, n.on_roof)
			moved.emit(n, from, at)
			return
	var e: int = crowd.graph.nearest_on(n.position, n.on_roof).edge
	if n is Townsfolk and n.scripted == null and n.stuck_tries > 2:
		n.next_thing()
	else:
		n.walk_to(n.destination(), n.on_roof, e)
