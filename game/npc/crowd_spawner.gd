class_name CrowdSpawner
extends RefCounted
## Puts people in the city and keeps their number up: circles and stalls first,
## then strollers along the flows. Where they are wanted is up to CrowdRefill.

const MIN_PEOPLE := 60
const MAX_PEOPLE := 220
const FULLER := 2.4 ## a day in the city has this many townsfolk for each one asked for
const FAR_AWAY := 68.0
const HIDDEN_NEAR := 30.0 ## nobody pops up closer than this
const WANDER := 45.0

var crowd: Crowd
var spots: Array[CrowdSpot] = []
var flows: Array[Dictionary] = [] ## {from: Vector3, to: Vector3, quarter, weight}
var target := 80
var asked := 80 ## how many the job was balanced for; sight goes by this
var recycling := true
var _next_id := 1


func _init(owner_crowd: Crowd) -> void:
	crowd = owner_crowd


func populate(count: int, warden_count: int) -> void:
	asked = count
	if crowd.quarter_override < 0 and recycling and count >= MIN_PEOPLE:
		count = mini(roundi(count * FULLER), MAX_PEOPLE)
	target = count
	crowd.prepare()
	for s in spots:
		if s.kind == &"group":
			_make_room(s)
	var rounds := spots.filter(func(s: CrowdSpot) -> bool: return s.kind == &"patrol")
	for i in warden_count:
		var home: CrowdSpot = rounds[i % rounds.size()] if not rounds.is_empty() else null
		add_warden(home.pos if home else _street_point(), home)
	if recycling:
		crowd.refill.first_fill(count)
	var circles := spots.filter(func(s: CrowdSpot) -> bool: return s.kind == &"group" and s.who.is_empty())
	for s: CrowdSpot in circles:
		for i in mini(3, s.size):
			if crowd.people.size() < count:
				add_folk(s.pos, s.quarter).take_spot(s, true)
	while crowd.people.size() < count:
		var at := _street_point()
		var n := add_folk(at, quarter_of(at))
		if n.rng.randf() < 0.45:
			var s := free_spot(n)
			if s:
				n.take_spot(s, true)
	crowd.scenes.begin(count)


## Turns or shifts a circle whose places are taken up by a bench or a wall.
func _make_room(s: CrowdSpot) -> void:
	var at := s.pos
	var yaw := s.yaw
	for shift in 9:
		s.pos = at + (Vector3(0.45, 0, 0).rotated(Vector3.UP, TAU * shift / 8.0) if shift > 0 else Vector3.ZERO)
		for turn in 6:
			s.yaw = yaw + TAU * turn / 6.0 / s.size
			if range(s.size).all(func(i: int) -> bool: return crowd.refill.is_free(s.place(i))):
				return
	s.pos = at
	s.yaw = yaw


func add_folk(at: Vector3, quarter: int, model := "") -> Townsfolk:
	var n := Townsfolk.new()
	n.extra = _one_too_many()
	n.settle_in(quarter)
	var m := model if model != "" else NpcLook.FOLK[_next_id % NpcLook.FOLK.size()]
	_enter(n, at, quarter, m)
	return n


## Somebody on top of the number, for CrowdScenes.
func add_extra(at: Vector3, model: String) -> Townsfolk:
	var n := Townsfolk.new()
	n.extra = true
	n.settle_in(quarter_of(at))
	_enter(n, at, n.quarter, model)
	return n


## Those the job counts on and those who only fill the street, evenly mixed.
func _one_too_many() -> bool:
	if target <= asked:
		return false
	var all := 1
	var counted := 0
	for n in crowd.people:
		if n is Townsfolk:
			all += 1
			counted += int(not n.extra)
	var wardens := crowd.wardens.size()
	return counted * (target - wardens) >= all * (asked - wardens)


func add_warden(at: Vector3, home: CrowdSpot = null) -> Warden:
	var w := Warden.new()
	w.wears = Dye.NONE
	w.person_name = "Warden"
	var q := crowd.quarter_override if crowd.quarter_override >= 0 else Quarter.at(at)
	_enter(w, at, home.quarter if home else q, "warden")
	w.home = home
	crowd.wardens.append(w)
	return w


## Judges, Mordant and others that only do what a mission tells them.
func add_special(model: String, display_name: String, at: Vector3, wears := Dye.PURPLE) -> Npc:
	var n := Npc.new()
	n.wears = wears
	n.person_name = display_name
	_enter(n, at, Quarter.at(at), model)
	n.hold_script()
	return n


func remove(n: Npc) -> void:
	if n is Townsfolk:
		n.leave_spot()
	if n is Warden:
		crowd.wardens.erase(n)
	crowd.people.erase(n)
	crowd.by_id.erase(n.id)
	crowd.net.remove(n.id)
	n.queue_free()


func free_spot(n: Npc) -> CrowdSpot:
	var best: CrowdSpot = null
	var best_score := INF
	for s in spots:
		if s.kind == &"patrol" or s.quarter != n.quarter or not s.room():
			continue
		var score := s.pos.distance_to(n.position) + n.rng.randf() * 40.0
		if s.kind == &"group" and s.who.size() < 3:
			score -= 60.0
		if crowd.refill.on_show(s.pos):
			score -= 25.0
		if score < best_score and s.pos.distance_to(n.position) > 2.0:
			best_score = score
			best = s
	return best


## A street node to stroll to: along a flow of the quarter, or anywhere close.
func stroll_target(n: Npc) -> int:
	var g := crowd.graph
	var here := crowd.refill.stroll_near(n)
	if here >= 0:
		return here
	if not flows.is_empty() and n.rng.randf() < 0.6:
		var f := _flow(n.rng, n.quarter)
		if not f.is_empty():
			var to: Vector3 = f.to if n.position.distance_to(f.to) > n.position.distance_to(f.from) else f.from
			return g.nearest_node(to)
	for attempt in 8:
		var i := g.random_street_node(n.rng, n.position, WANDER)
		if i >= 0 and g.pos[i].distance_to(n.position) > 5.0 \
				and (crowd.quarter_override >= 0 or Quarter.at(g.pos[i]) == n.quarter):
			return i
	return g.random_street_node(n.rng, n.position, WANDER)


## Twice a second: make up the numbers. CrowdRefill moves those we have.
func tick() -> void:
	if recycling and crowd.people.size() < clampi(target, 1, MAX_PEOPLE):
		var at := _hidden_point()
		if at != Vector3.INF:
			add_folk(at, quarter_of(at))


func quarter_of(at: Vector3) -> int:
	return crowd.quarter_override if crowd.quarter_override >= 0 else Quarter.at(at)


func _hidden_point() -> Vector3:
	for attempt in 8:
		var at := _street_point(crowd.player_pos if crowd.player else Vector3.INF, FAR_AWAY)
		if crowd.player == null or (at.distance_to(crowd.player_pos) > HIDDEN_NEAR and not crowd.in_view(at)):
			return at
	return Vector3.INF


## Somewhere in the street, and not in a pillar or a stall that stands there.
func _street_point(near := Vector3.INF, radius := INF) -> Vector3:
	var at := _along_street(near, radius)
	for attempt in 7:
		if crowd.refill.is_free(at):
			break
		at = _along_street(near, radius)
	return at


func _along_street(near: Vector3, radius: float) -> Vector3:
	var g := crowd.graph
	var i := g.random_street_node(crowd.rng, near, radius)
	if i < 0:
		return Vector3.ZERO
	for e in g.links[i]:
		if g.kind[e] == StreetGraph.Kind.STREET and crowd.rng.randf() < 0.7:
			return g.pos[i].lerp(g.pos[g.other_end(e, i)], crowd.rng.randf())
	return g.pos[i]


func _flow(rng: RandomNumberGenerator, quarter: int) -> Dictionary:
	var total := 0.0
	for f in flows:
		if int(f.quarter) == quarter:
			total += float(f.get("weight", 1.0))
	var pick := rng.randf() * total
	for f in flows:
		if int(f.quarter) == quarter:
			pick -= float(f.get("weight", 1.0))
			if pick <= 0.0:
				return f
	return {}


func _enter(n: Npc, at: Vector3, quarter: int, model: String) -> void:
	crowd.add_child(n)
	n.setup(crowd, _next_id, at, quarter, model)
	n._slot = crowd.people.size()
	crowd.people.append(n)
	crowd.by_id[n.id] = n
	if not n.extra:
		crowd.net.add(n.id, at)
	_next_id += 1
