class_name CrowdMass
extends Node3D
## A full square on the cheap: bystanders who only stand in knots, look one way
## and get out of a runner's path. They have no body, no eyes and no memory, so
## a hundred of them cost less than a dozen Npcs. Crowd steps them.

const CLIPS: Array[StringName] = [&"idle", &"stare", &"talk_a", &"talk_b", &"idle_look"]
const BUMP := 0.55
const LANE := 1.15 ## the middle of a runner's path to the nearest shoulder
const REACH := 2.6 ## people this far to the side still shuffle up
const AHEAD := 1.15 ## seconds of warning they take
const CLOSE_AFTER := 0.7 ## seconds before they step back
const STEP_ASIDE := 3.6 ## m/s
const STEP_BACK := 1.5
const LOOK_FOR := 2.8 ## seconds they look after a runner
const LOADING := 1.0 ## seconds in which nobody can be looking yet
const TRIES := 14 ## places tried a tick
const FAR := 25.0 ## walkers beyond this move every third tick

class Bystander:
	var i := 0
	var look: NpcLook
	var pos := Vector3.ZERO
	var home := Vector3.ZERO
	var goal := Vector3.ZERO
	var yaw := 0.0
	var home_yaw := 0.0
	var quarter := 0
	var wears := 0
	var pace := 2.0
	var side := 0.0 ## of the lane, while someone runs by
	var hold := -1.0 ## time to step back
	var look_until := -1.0
	var awake := false
	var leaving := false
	var walking := false
	var path := PackedVector3Array()
	var leg := 0
	var clip: StringName = &"idle"

var crowd: Crowd
var part_for_player := false
var figures := true: ## false: nothing to see, for runs without pictures
	set(on):
		figures = on
		for b in people:
			if not on and b.look:
				b.look.queue_free()
				b.look = null
			elif on and b.look == null:
				_dress(b)
var keep_clear: Array = [] ## [[centre, radius], ...] where nobody is put
var knots: CrowdKnots
var people: Array[Bystander] = []
var last_ms := 0.0

var _centre := Vector3.ZERO
var _bound := 0.0 ## everybody who is standing is within this of the centre
var _want := 0
var _rng := RandomNumberGenerator.new()
var _awake: Array[Bystander] = []
var _at := PackedVector3Array() ## positions, by Bystander.i
var _misses := 0
var _entry := Vector3.INF
var _clip_i := 0
var _warden_i := 0
var _now := 0.0
var _ticks := 0
var _next_id := 1
var _dyes: Array[Array] = [] ## [time, Bystander, dye]


func _init(owner_crowd: Crowd = null) -> void:
	crowd = owner_crowd
	knots = CrowdKnots.new(self, _rng)


func count() -> int:
	return people.size()


## People already there stay, those too far off walk over, the rest are added:
## at once where nobody looks, on foot from round a corner otherwise.
func gather(centre: Vector3, radius: float, number: int, quarters: Array) -> void:
	if people.is_empty():
		_rng.seed = hash([crowd.seed_value, number])
	_centre = centre
	_bound = radius + 4.0
	_want = number
	_misses = 0
	crowd.prepare()
	knots.begin(centre, radius, quarters)
	for b in people:
		if not b.leaving and _flat(b.home - centre) <= radius:
			knots.book(b.home)
	for b in people:
		if b.leaving or _flat(b.home - centre) > radius:
			var home := knots.find(20)
			if home != Vector3.INF:
				b.leaving = false
				_settle(b, home)
				_send(b, home)
	if crowd.now < LOADING:
		for attempt in number * 6:
			if people.size() >= _want or not _add(false):
				break


## Everybody leaves, unseen or on foot. Counts as wanting nobody.
func disperse() -> void:
	_want = 0
	knots.clear()
	for b in people:
		b.leaving = true
		b.walking = false
		_wake(b)


## Everyone from `quarter` changes into `dye`, in a ripple from the player outward.
func recolour(quarter: int, dye: int) -> void:
	for b in people:
		if b.quarter == quarter and b.wears != dye:
			_dyes.append([_now + minf(b.pos.distance_to(crowd.player_pos) * 0.08, 2.0) + _rng.randf() * 0.3, b, dye])
	_dyes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## How much the people about p are in the way, 0..1.
func blocks(p: Vector3) -> float:
	if people.is_empty() or _flat(p - _centre) > _bound:
		return 0.0
	var sum := 0.0
	for q in _at:
		var x := q.x - p.x
		var z := q.z - p.z
		var d := x * x + z * z
		if d < 2.6 and absf(q.y - p.y) < 1.5:
			sum += 1.0 - d / 2.6
	return minf(1.0, sum * 0.7)


## Which way an Npc at p should sway so as not to walk through anybody.
func push(p: Vector3, ahead: Vector3, radius: float) -> Vector3:
	if people.is_empty() or _flat(p - _centre) > _bound:
		return Vector3.ZERO
	var out := Vector3.ZERO
	for q in _at:
		var d := Vector3(q.x - p.x, 0.0, q.z - p.z)
		if absf(d.x) < radius and absf(d.z) < radius and absf(q.y - p.y) < 1.5:
			var l := maxf(d.length(), 0.05)
			if l < radius:
				var side := ahead.cross(Vector3.UP)
				out += (side if side.dot(d) <= 0.0 else -side) * (1.0 - l / radius) * 1.1
				if l < 0.5:
					out -= d / l * 0.5
	return out


## --- each tick ---------------------------------------------------------------

func step(dt: float) -> void:
	if people.is_empty() and _want == 0:
		return
	var t0 := Time.get_ticks_usec()
	_now += dt
	_ticks += 1
	if people.size() < _want and _misses < 40:
		_add(true)
	if crowd.player:
		_part(dt)
		_wardens()
	for i in range(_awake.size() - 1, -1, -1):
		var b := _awake[i]
		if b.walking or b.leaving:
			_walk(b, dt)
		else:
			_shuffle(b, dt)
		if not b.awake:
			_awake.remove_at(i)
	_fidget()
	while not _dyes.is_empty() and _dyes[0][0] <= _now:
		var d: Array = _dyes.pop_front()
		_redye(d[1], d[2])
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0


## The lane opens ahead of a runner and lets nobody be walked over.
func _part(_dt: float) -> void:
	var p := crowd.player_pos
	if _flat(p - _centre) > _bound + 12.0:
		return
	var v := crowd.player_vel * Vector3(1, 0, 1)
	var speed := v.length()
	var runs := part_for_player and speed > 2.0
	var dir := v / speed if speed > 0.5 else Vector3.ZERO
	var side := dir.cross(Vector3.UP)
	var ahead := clampf(speed * AHEAD, 3.0, 9.5)
	var near := ahead * ahead + 7.0
	for i in _at.size():
		var x := _at[i].x - p.x
		var z := _at[i].z - p.z
		var d := x * x + z * z
		if d > near or absf(_at[i].y - p.y) > 2.0:
			continue
		var b := people[i]
		if b.walking:
			continue
		if runs:
			var along := x * dir.x + z * dir.z
			if along > -0.8 and along < ahead:
				var now_at := x * side.x + z * side.z
				if absf(now_at) > 0.12:
					b.side = signf(now_at)
				_make_way(b, (b.home.x - p.x) * side.x + (b.home.z - p.z) * side.z, side)
		if d < 0.8:
			var off := (Vector3(x, 0, z) if d > 0.001 else side + Vector3(0.01, 0, 0)).normalized()
			if not runs:
				_aim_at(b, p + off * 0.95)
			elif d < BUMP * BUMP and _clear_step(b.pos, p + off * BUMP):
				b.pos = p + off * BUMP ## too late to step: shouldered aside
				_at[i] = b.pos


## `lat`: how far to the side of the runner's line this one's place is. The
## whole band is squeezed outward in order, so nobody ends up in a neighbour.
func _make_way(b: Bystander, lat: float, side: Vector3) -> void:
	if absf(lat) >= REACH:
		return
	b.look_until = _now + LOOK_FOR
	b.hold = _now + CLOSE_AFTER
	if b.side == 0.0:
		b.side = signf(lat) if absf(lat) > 0.02 else (1.0 if b.i % 2 else -1.0)
	var out := maxf(b.side * lat, 0.0)
	var goal := b.home + side * (b.side * (LANE + out * (REACH - LANE) / REACH) - lat)
	if b.goal.distance_squared_to(goal) < 0.04:
		_wake(b)
		return
	if not _clear_step(b.pos, goal):
		b.side = -b.side
		out = maxf(b.side * lat, 0.0)
		goal = b.home + side * (b.side * (LANE + out * (REACH - LANE) / REACH) - lat)
		if not _clear_step(b.pos, goal):
			_wake(b)
			return
	b.goal = goal
	_wake(b)


func _aim_at(b: Bystander, goal: Vector3) -> void:
	b.hold = _now + CLOSE_AFTER
	b.look_until = _now + 1.0
	if b.goal.distance_squared_to(goal) > 0.01 and _clear_step(b.pos, goal):
		b.goal = Vector3(goal.x, b.home.y, goal.z)
	_wake(b)


func _clear_step(from: Vector3, to: Vector3) -> bool:
	var way := to - from
	return crowd.ray(from + Vector3.UP * 0.8, to + Vector3.UP * 0.8 + way.normalized() * 0.3, Npc.MASK_SOLID).is_empty()


## Wardens shove through; three of them a tick.
func _wardens() -> void:
	var n := crowd.wardens.size()
	for k in mini(3, n):
		_warden_i = (_warden_i + 1) % n
		var p := crowd.wardens[_warden_i].position
		if _flat(p - _centre) > _bound:
			continue
		for i in _at.size():
			var x := _at[i].x - p.x
			var z := _at[i].z - p.z
			var d := x * x + z * z
			if d < 0.3 and d > 0.0001 and not people[i].walking:
				_aim_at(people[i], p + Vector3(x, 0, z).normalized() * 0.6)


func _shuffle(b: Bystander, dt: float) -> void:
	var back := _now > b.hold
	if back:
		b.goal = b.home
		b.side = 0.0
	var to := b.goal - b.pos
	var d := to.length()
	var speed := 0.0
	if d > 0.02:
		speed = minf(STEP_BACK if back else STEP_ASIDE, d / dt)
		b.pos += to / d * speed * dt
		_at[b.i] = b.pos
	var watching := _now < b.look_until
	var want := b.home_yaw
	if watching:
		want = atan2(b.pos.x - crowd.player_pos.x, b.pos.z - crowd.player_pos.z)
	b.yaw = lerp_angle(b.yaw, want, minf(1.0, dt * 6.0))
	if back and d <= 0.02 and not watching and absf(angle_difference(b.yaw, want)) < 0.03:
		b.awake = false
	if b.look:
		b.look.transform = Transform3D(Basis(Vector3.UP, b.yaw), b.pos)
		if speed > 0.4 and d > 0.06:
			b.look.walk(speed)
		else:
			b.look.play(&"stare" if watching else b.clip)


## In from round a corner, or away.
func _walk(b: Bystander, dt: float) -> void:
	var far := b.pos.distance_squared_to(crowd.player_pos) > FAR * FAR
	if far:
		if (_ticks + b.i) % 3 != 0:
			return
		dt *= 3.0
	if b.leaving and (b.i + _ticks) % 30 == 0 and not crowd.in_view(b.pos):
		_remove(b)
		return
	if b.leg >= b.path.size():
		if not b.leaving:
			b.walking = false
			b.goal = b.home
		elif (b.i + _ticks) % 10 == 0:
			if b.pos.distance_to(_entry) < 1.0:
				_entry = Vector3.INF ## not such a good corner after all
			var away := _hidden_place(b.pos)
			if away != Vector3.INF:
				b.path = _route(b.pos, away)
				b.leg = 0
				b.walking = true
		return
	var to := b.path[b.leg] - b.pos
	var d := to.length()
	if d < (0.05 if b.leg == b.path.size() - 1 else 0.35):
		b.leg += 1
		if d > 0.05:
			return
	b.pos += to.normalized() * minf(d, b.pace * dt)
	_at[b.i] = b.pos
	b.yaw = lerp_angle(b.yaw, atan2(-to.x, -to.z), minf(1.0, dt * 6.0))
	if b.look:
		b.look.transform = Transform3D(Basis(Vector3.UP, b.yaw), b.pos)
		b.look.walk(b.pace)


## Two at a time do something else with their hands.
func _fidget() -> void:
	for k in mini(2, people.size()):
		_clip_i = (_clip_i + 1) % people.size()
		if _rng.randf() < 0.15:
			var b := people[_clip_i]
			b.clip = CLIPS[_rng.randi_range(0, CLIPS.size() - 1)]
			if not b.awake and b.look:
				b.look.play(b.clip)


func _wake(b: Bystander) -> void:
	if not b.awake:
		b.awake = true
		_awake.append(b)


## --- coming and going --------------------------------------------------------

## False when no place was found this time.
func _add(may_see: bool) -> bool:
	var home := knots.find(TRIES if may_see else 60)
	if home == Vector3.INF:
		_misses += 1
		return false
	_misses = 0
	var from := home
	if may_see and crowd.in_view(home):
		from = _hidden_place(home)
		if from == Vector3.INF:
			knots.unbook(home)
			return true ## no way in just now
	var b := Bystander.new()
	b.i = people.size()
	b.quarter = knots.quarter
	b.wears = Quarter.dye(knots.quarter)
	b.pace = _rng.randf_range(1.8, 2.3)
	b.clip = CLIPS[_rng.randi_range(0, CLIPS.size() - 1)]
	b.pos = from
	people.append(b)
	_at.append(from)
	_settle(b, home)
	b.yaw = b.home_yaw
	if figures:
		_dress(b)
	if from != home:
		_send(b, home)
	return true


func _dress(b: Bystander) -> void:
	b.look = NpcLook.new()
	add_child(b.look)
	b.look.build(NpcLook.FOLK[_next_id % NpcLook.FOLK.size()], b.wears, _next_id)
	_next_id += 1
	b.look.transform = Transform3D(Basis(Vector3.UP, b.yaw), b.pos)
	b.look.reset_physics_interpolation()
	b.look.play(b.clip)


func _redye(b: Bystander, dye: int) -> void:
	if b.look:
		Townsfolk.dress(b.look, b.wears, dye)
	b.wears = dye


func _remove(b: Bystander) -> void:
	if b.look:
		b.look.queue_free()
	b.awake = false
	var last: Bystander = people.pop_back()
	if last != b:
		people[b.i] = last
		_at[b.i] = last.pos
		last.i = b.i
	_at.resize(people.size())


func _settle(b: Bystander, home: Vector3) -> void:
	b.home = home
	b.goal = home
	var to := _centre - home
	b.home_yaw = atan2(-to.x, -to.z) + _rng.randf_range(-0.45, 0.45)
	## some would rather face their friends
	if b.clip in [&"talk_a", &"talk_b"] and knots.middle.distance_to(home) > 0.3:
		b.home_yaw = lerp_angle(b.home_yaw, atan2(home.x - knots.middle.x, home.z - knots.middle.z), 0.6)


func _send(b: Bystander, to: Vector3) -> void:
	b.path = _route(b.pos, to)
	b.leg = 0
	b.walking = true
	_wake(b)


func _route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var g := crowd.graph
	var out := g.points(g.route(from, to), _rng.randf_range(-0.3, 0.6))
	var near := g.nearest_on(to)
	if int(near.edge) >= 0 and _flat(near.pos - to) > 0.5:
		out.append(near.pos)
	out.append(to)
	return out


## Somewhere on a street near p that nobody can see. One draw a call.
func _hidden_place(p: Vector3) -> Vector3:
	if _entry != Vector3.INF and _entry.distance_to(p) < 45.0 and not crowd.in_view(_entry):
		return _entry ## they come in from the same side for a while
	_entry = Vector3.INF
	var g := crowd.graph
	var i := g.random_street_node(_rng, p, 45.0)
	if i >= 0 and g.pos[i].distance_to(crowd.player_pos) > CrowdRefill.COME_IN and not crowd.in_view(g.pos[i]):
		_entry = g.pos[i]
	if _rng.randf() < 0.1:
		var away := _entry
		_entry = Vector3.INF
		return away
	return _entry


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
