class_name CrowdSpawner
extends RefCounted
## Puts people in the city and keeps their number up: circles and stalls first,
## then strollers along the flows. Anyone moved is moved out of sight.

const MIN_PEOPLE := 60
const MAX_PEOPLE := 90
const FAR_AWAY := 85.0
const HIDDEN_NEAR := 30.0 ## nobody pops up closer than this
const WANDER := 45.0

var crowd: Crowd
var spots: Array[CrowdSpot] = []
var flows: Array[Dictionary] = [] ## {from: Vector3, to: Vector3, quarter, weight}
var target := 80
var recycling := true
var _next_id := 1


func _init(owner_crowd: Crowd) -> void:
	crowd = owner_crowd


func populate(count: int, warden_count: int) -> void:
	target = count
	var rounds := spots.filter(func(s: CrowdSpot) -> bool: return s.kind == &"patrol")
	for i in warden_count:
		var home: CrowdSpot = rounds[i % rounds.size()] if not rounds.is_empty() else null
		add_warden(home.pos if home else _street_point(), home)
	var circles := spots.filter(func(s: CrowdSpot) -> bool: return s.kind == &"group")
	for s: CrowdSpot in circles:
		for i in mini(3, s.size):
			if crowd.people.size() < count:
				add_folk(s.pos, s.quarter).take_spot(s, true)
	while crowd.people.size() < count:
		var at := _street_point()
		var n := add_folk(at, Quarter.at(at) if crowd.quarter_override < 0 else crowd.quarter_override)
		if n.rng.randf() < 0.45:
			var s := free_spot(n)
			if s:
				n.take_spot(s, true)


func add_folk(at: Vector3, quarter: int, model := "") -> Townsfolk:
	var n := Townsfolk.new()
	n.wears = Quarter.dye(quarter)
	var m := model if model != "" else NpcLook.FOLK[_next_id % NpcLook.FOLK.size()]
	_enter(n, at, quarter, m)
	if quarter == Quarter.GREEN:
		n.sight_range = 26.0
		n.sight_cos = 0.26
	return n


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
		if score < best_score and s.pos.distance_to(n.position) > 2.0:
			best_score = score
			best = s
	return best


## A street node to stroll to: along a flow of the quarter, or anywhere close.
func stroll_target(n: Npc) -> int:
	var g := crowd.graph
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


## Twice a second: refill, and bring someone from far away round the corner.
func tick() -> void:
	if crowd.people.size() < clampi(target, 1, MAX_PEOPLE) and recycling:
		var at := _hidden_point()
		if at != Vector3.INF:
			add_folk(at, Quarter.at(at) if crowd.quarter_override < 0 else crowd.quarter_override)
		return
	if not recycling or crowd.player == null:
		return
	for attempt in 6:
		var n := crowd.people[crowd.rng.randi_range(0, crowd.people.size() - 1)]
		if n is Townsfolk and n.spot == null and n.scripted == null and n.distance_to_player() > FAR_AWAY \
				and not crowd.in_view(n.position):
			var at := _hidden_point()
			if at != Vector3.INF and (crowd.quarter_override >= 0 or Quarter.at(at) == n.quarter):
				n.stop()
				n.place(at)
				n.dwell = 0.0
			return


func _hidden_point() -> Vector3:
	for attempt in 8:
		var at := _street_point(crowd.player_pos if crowd.player else Vector3.INF, FAR_AWAY * 0.8)
		if crowd.player == null or (at.distance_to(crowd.player_pos) > HIDDEN_NEAR and not crowd.in_view(at)):
			return at
	return Vector3.INF


func _street_point(near := Vector3.INF, radius := INF) -> Vector3:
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
	crowd.net.add(n.id, at)
	_next_id += 1
