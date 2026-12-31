class_name MissionCast
extends RefCounted
## The people a job brings: guards, talkers, companions, and parties that walk
## a round together and can be walked with.
##
## people: {id, model, name, at, face (marker, Vector3 or yaw), wears,
##          turns [[face, seconds], ...] looks about in this order for ever,
##          act (animation while standing), hidden}
## parties: {id, name, count, wears, path [Vector3 or marker, ...], wait (s at
##          the ends), pace, model, load (their hands are full, true),
##          mood, holds (a kit piece), held (waits for the job), once (does not come back)}

const BESIDE := 2.6

class Party:
	var id := ""
	var folk: Array[Npc] = []
	var path := PackedVector3Array()
	var wait := 6.0
	var rest := 0.0
	var way := 1 ## 1 there, -1 back
	var held := false ## the job stops them
	var once := false ## does not come back
	var fresh := true ## has not set off yet
	var gone := 0.0
	var length := 0.0
	var pace := 1.35

	## The point s metres along the round; past the ends it goes on straight.
	func at(s: float) -> Vector3:
		if s <= 0.0:
			return path[0] + (path[0] - path[1]).normalized() * -s
		for i in path.size() - 1:
			var d := path[i].distance_to(path[i + 1])
			if s <= d:
				return path[i].lerp(path[i + 1], s / d)
			s -= d
		return path[-1]

	## Metres along the round of the place nearest to p.
	func along(p: Vector3) -> float:
		var best := INF
		var out := 0.0
		var s := 0.0
		for i in path.size() - 1:
			var q := Geometry3D.get_closest_point_to_segment(p, path[i], path[i + 1])
			var d := q.distance_to(p)
			if d < best:
				best = d
				out = s + q.distance_to(path[i])
			s += path[i].distance_to(path[i + 1])
		return out

var crowd: Crowd
var city: City
var people := {} ## id -> Npc
var info := {} ## id -> dictionary
var parties := {} ## id -> Party
var beside := "" ## the party Ilo is walking with
var _turn := {} ## id -> [index, seconds left]
var _blind := {} ## Npc id -> until


func _init(p_crowd: Crowd, p_city: City) -> void:
	crowd = p_crowd
	city = p_city
	Events.line_cut.connect(_on_cut)


func close() -> void:
	if Events.line_cut.is_connected(_on_cut):
		Events.line_cut.disconnect(_on_cut)


func place(v: Variant) -> Vector3:
	return v if v is Vector3 else city.marker(str(v)).origin


func add(d: Dictionary) -> Npc:
	var at := place(d.at)
	var n := crowd.spawner.add_special(d.get("model", "folk_a"), d.get("name", "Local"), at, d.get("wears", Dye.NONE))
	n.quarter = d.get("quarter", Quarter.at(at))
	n.look.number = _number(n.person_name)
	people[d.id] = n
	info[d.id] = d
	n.set_meta(&"home", at)
	if d.has("face"):
		face(n, d.face, true)
	elif d.at is String:
		n.yaw = city.marker(d.at).basis.get_euler().y
		n.place(at)
	if d.has("act"):
		n.gesture = StringName(d.act)
	if d.has("mood"):
		n.look.mood(StringName(d.mood)) ## see Acting.MOODS
	if d.get("model", "") == "oda":
		n.sight_range = 0.01 # she is on your side: she never saw a thing
	elif d.has("sight"):
		n.sight_range = d.sight
	if d.has("turns"):
		_turn[d.id] = [0, 0.0]
	return n


## The same face, hat and clothes whenever somebody of this name comes along, on
## any day and in any job; two of a name in one place differ.
func _number(who: String) -> int:
	var k := hash(who) % 4096
	while people.values().any(func(o: Variant) -> bool: return is_instance_valid(o) and (o as Npc).look.number == k):
		k += 1
	return k


func person(id: String) -> Npc:
	var n: Variant = people.get(id)
	if n == null and parties.has(id):
		n = (parties[id] as Party).folk[0]
	return n if is_instance_valid(n) else null


func face(n: Npc, to: Variant, now := false) -> void:
	var at: Vector3
	if to is float or to is int:
		at = n.position + Vector3.FORWARD.rotated(Vector3.UP, float(to)) * 4.0
	else:
		at = place(to)
	n.gaze = at
	if now:
		var d := at - n.position
		n.yaw = atan2(-d.x, -d.z)
		n.place(n.position)
		n.gaze = at


func is_blind(n: Npc) -> bool:
	return float(_blind.get(n.id, -1.0)) > crowd.now


## Under a sheet: sees nothing for a while.
func blind(n: Npc, seconds: float) -> void:
	_blind[n.id] = crowd.now + seconds


func _on_cut(cloth: Node3D) -> void:
	if cloth == null:
		return
	for id: String in people:
		var n := person(id)
		if n != null and Vector2(n.position.x - cloth.global_position.x, n.position.z - cloth.global_position.z).length() < 3.6:
			blind(n, 7.0)
			crowd.bark(n, &"w_buried")


func add_party(d: Dictionary) -> Party:
	var p := Party.new()
	p.id = d.id
	p.wait = d.get("wait", 6.0)
	for v: Variant in d.path:
		p.path.append(place(v))
	for i in int(d.get("count", 4)):
		var n := crowd.spawner.add_special(d.get("model", NpcLook.FOLK[(i * 2 + hash(d.id)) % NpcLook.FOLK.size()]), d.get("name", "Porter"), p.path[0] + _slot(i), d.get("wears", Dye.NONE))
		n.wears = d.get("wears", Dye.NONE)
		p.folk.append(n)
		if d.has("name"):
			n.look.number = _number(n.person_name) + i
		if d.has("holds"): # his own thing, not a basket
			n.look.sheet = true
			var held := KitNode.make(d.holds)
			held.position = Vector3(0, 1.1, -0.4)
			n.add_child(held)
		if d.get("load", true) and n.look != null:
			n.look.carry(true)
		if d.has("mood") and n.look != null:
			n.look.mood(StringName(d.mood))
	p.pace = d.get("pace", 1.35)
	p.held = d.get("held", false)
	p.once = d.get("once", false)
	for i in p.path.size() - 1:
		p.length += p.path[i].distance_to(p.path[i + 1])
	p.rest = 2.0
	parties[d.id] = p
	return p


static func _slot(i: int) -> Vector3:
	return Vector3((i % 2) * 0.9 - 0.45, 0, (i / 2) * 0.9 - 0.45)


func lead(id: String) -> Npc:
	return (parties[id] as Party).folk[0]


func resting(id: String) -> int: ## -1 at the start, 1 at the far end, 0 walking
	var p: Party = parties[id]
	return 0 if p.rest <= 0.0 else -p.way


func tick(dt: float, player: Player) -> void:
	for id: String in _turn:
		var n := person(id)
		if n == null:
			continue
		var t: Array = _turn[id]
		t[1] -= dt
		if t[1] <= 0.0 and not is_blind(n) and Game.suspicion.level < Suspicion.Level.WANTED:
			var list: Array = info[id].turns
			var e: Array = list[t[0] % list.size()]
			t[0] = (t[0] + 1) % list.size()
			t[1] = float(e[1])
			face(n, e[0])
	var was := beside
	beside = ""
	for id: String in parties:
		var p: Party = parties[id]
		_walk(p, dt)
		var near := 0
		for n in p.folk:
			if n.position.distance_to(player.global_position) < BESIDE:
				near += 1
		if near >= 2 and not player.is_running():
			beside = id
	if beside != "":
		player.set_group_blend(true)
		if Game.suspicion.level < Suspicion.Level.WANTED: # one of the party, whatever the coat
			crowd.immune_until = maxf(crowd.immune_until, crowd.now + 0.3)
	elif was != "":
		player.set_group_blend(crowd.in_group)


## Straight to the far end, for a job taken up again after they have gone there.
func arrive(id: String) -> void:
	var p: Party = parties[id]
	p.held = false
	p.fresh = false
	p.gone = 0.0
	p.way = -1
	p.rest = INF if p.once else p.wait
	for i in p.folk.size():
		p.folk[i].place(p.at(p.length - (i / 2) * 1.0))


## They go hand in hand along the line, whatever stands about: a round that a
## player can rely on.
func _walk(p: Party, dt: float) -> void:
	if p.held:
		if p.rest <= 0.0 and p.folk[0].gesture == &"walk": # stopped on the way, not walking on the spot
			for n in p.folk:
				n.velocity = Vector3.ZERO
				n.gesture = &"look_around"
		return
	if p.rest > 0.0:
		p.rest -= dt
	else:
		p.gone += p.pace * dt
		if p.gone >= p.length:
			p.rest = INF if p.once else p.wait
			p.way = -p.way
			p.gone = 0.0
	for i in p.folk.size():
		var n := p.folk[i]
		var back := (i / 2) * 1.0
		var on := p.length if p.rest > 0.0 else p.gone - back
		if p.rest > 0.0: # in the order they came
			on = p.length - back
			if p.way > 0 and p.fresh:
				on = -back
		var s := on if (p.way > 0) != (p.rest > 0.0) else p.length - on
		if p.rest > 0.0 and p.fresh:
			s = back
		var at := p.at(s)
		var way := p.at(s + 0.4 * p.way) - p.at(s - 0.4 * p.way)
		way.y = 0.0
		if way.length() > 0.05:
			way = way.normalized()
			at += way.cross(Vector3.UP) * (0.36 if i % 2 else -0.36)
		var old := n.position
		var to := old.move_toward(at, p.pace * 1.8 * dt)
		var moving := to.distance_to(old) > 0.2 * dt
		n.velocity = (to - old) / maxf(dt, 0.001)
		if moving:
			var d := to - old
			if absf(d.x) + absf(d.z) > 0.001:
				n.yaw = lerp_angle(n.yaw, atan2(-d.x, -d.z), minf(1.0, dt * 7.0))
		n.gesture = &"walk" if moving else &"talk"
		n.gaze = Vector3.INF
		n.transform = Transform3D(Basis(Vector3.UP, n.yaw), to)
	if p.rest <= 0.0:
		p.fresh = false
