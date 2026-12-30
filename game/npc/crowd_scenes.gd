class_name CrowdScenes
extends RefCounted
## Small life among the crowd: two carry a sheet home, a child chases another,
## somebody sees to the washing, a warden buys an apple. The few people in them
## come on top of the crowd's number, matter to no hunt, and like everybody else
## come and go only where the player cannot see it. Nothing here bars a way.

const LEAST := 60 ## no scenes in a thin crowd, or in tests of a single street
const AWAY := 55.0 ## left this far behind, a scene moves on
const NEAREST := 14.0
const FARTHEST := 38.0
const UNSEEN := 3.0
const APART := 1.45 ## between those who carry the sheet
const WIDE := 5.5 ## streets for the sheet and for the chase
const RUN := 3.0
const CATCH := 1.2
const RACKS := 14
const RACK_GAP := 18.0 ## between two racks
const APPLE_EVERY := 25.0
const APPLE_REACH := 9.0 ## from a warden's round to the stall

class Rack:
	var pos := Vector3.ZERO
	var out := Vector3.FORWARD ## off the wall, into the street
	var node: MeshInstance3D

var crowd: Crowd
var cast: Array[Townsfolk] = [] ## front, beside, runner, chaser, washer
var racks: Array[Rack] = []
var sheet: MeshInstance3D
var buyer: Warden
var _seen: Dictionary = {} ## first of a scene -> when it was last in view
var _slow_in := 0.0
var _side := 1.0
var _file := 0.0 ## seconds left of walking one behind the other
var _tag_at := 0.0
var _doors := PackedVector3Array()
var _rack := -1
var _apple_in := 8.0


func _init(owner_crowd: Crowd) -> void:
	crowd = owner_crowd


func begin(count: int) -> void:
	if not cast.is_empty() or count < LEAST or not crowd.refill.active() or crowd.quarter_override >= 0:
		return
	_find_racks()
	for model: String in ["folk_b", "folk_c", "folk_a:child", "folk_c:child", "folk_d"]:
		var n := crowd.spawner.add_extra(crowd.graph.pos[0], model)
		n.hold_script()
		cast.append(n)
	for child: Townsfolk in [cast[2], cast[3]]:
		child.collision_layer = 0 ## they slip through anywhere
	cast[0].pace = 1.15
	cast[0].look.sheet = true
	cast[1].look.sheet = true
	cast[0].look.carry(true)
	sheet = MeshInstance3D.new()
	sheet.mesh = _sheet_mesh()
	sheet.top_level = true
	sheet.visibility_range_end = 70.0
	sheet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	crowd.add_child(sheet)
	for i: int in [0, 2, 4]:
		_seen[i] = -99.0
		_move_on(i, true)


func step(dt: float) -> void:
	if cast.is_empty():
		return
	_carry(dt)
	_slow_in -= dt
	if _slow_in > 0.0:
		return
	_slow_in = 0.4
	for i: int in [0, 2, 4]:
		var n := cast[i]
		if crowd.in_view(n.position) or (i < 4 and crowd.in_view(cast[i + 1].position)):
			_seen[i] = crowd.now
		elif n.distance_to_player() > AWAY and crowd.now - float(_seen[i]) > UNSEEN:
			_move_on(i)
	if not cast[0].walking():
		_send(cast[0])
	_chase()
	_apple(0.4)


## --- coming and going ------------------------------------------------------

## Take a scene to somewhere near the player and out of sight.
func _move_on(i: int, at_once := false) -> void:
	if i == 4:
		_to_rack(at_once)
		return
	for attempt in 6:
		var at := _hidden_place(at_once)
		if at == Vector3.INF:
			continue
		for k in 2:
			var n := cast[i + k]
			var from := n.position
			n.become(crowd.spawner.quarter_of(at))
			n.place(at + (Vector3.RIGHT * 0.9 if k == 1 and crowd.is_clear(at, at + Vector3.RIGHT * 0.9) else Vector3.ZERO))
			n.look.carry(i == 0 and k == 0)
			crowd.refill.moved.emit(n, from, n.position)
		_send(cast[i])
		return


## In a wide street, or INF.
func _hidden_place(at_once: bool) -> Vector3:
	var g := crowd.graph
	var e := crowd.rng.randi_range(0, g.edge_count() - 1)
	for look in 40:
		e = (e + 7) % g.edge_count()
		if g.kind[e] != StreetGraph.Kind.STREET or g.width[e] < WIDE:
			continue
		var at := g.pos[g.edge_a[e]].lerp(g.pos[g.edge_b[e]], 0.5)
		var d := at.distance_to(crowd.player_pos)
		if d < NEAREST or d > FARTHEST:
			continue
		if (at_once or not (crowd.in_view(at) or crowd.in_view(at + Vector3.RIGHT * 0.9))) and crowd.refill.is_free(at):
			return at
		return Vector3.INF
	return Vector3.INF


## Along wide streets, rather to where the player can see.
func _send(n: Townsfolk) -> void:
	var g := crowd.graph
	var to := crowd.refill._corner_in_view(n)
	for attempt in 8:
		if to >= 0 and g.pos[to].distance_to(n.position) > 6.0 and Array(g.links[to]).any(func(e: int) -> bool: return g.width[e] >= WIDE):
			break
		to = g.random_street_node(n.rng, n.position, 30.0)
	if to >= 0:
		n.walk_to(g.pos[to])
		n.lane = 0.5


## --- the sheet -------------------------------------------------------------

## The one in front finds the way, the other keeps beside, or behind where it is
## narrow or somebody comes running.
func _carry(dt: float) -> void:
	var a := cast[0]
	var b := cast[1]
	var fwd := Vector3(-sin(a.yaw), 0, -cos(a.yaw))
	var right := fwd.cross(Vector3.UP)
	var ilo := crowd.player_pos - a.position
	_file = maxf(0.0, _file - dt)
	if crowd.player_running and ilo.length() < 7.0:
		_file = 1.5
	elif not crowd.is_clear(a.position, a.position + right * _side * (APART + 0.4)):
		_file = maxf(_file, 0.6)
		_side = -_side
	var to := a.position + (right * _side * APART if _file <= 0.0 else -fwd * APART)
	var way := to - b.position
	if way.length() > 6.0:
		var from_far := b.position
		b.place(to)
		crowd.refill.moved.emit(b, from_far, to)
		way = Vector3.ZERO
	var step := way.limit_length(2.4 * dt)
	b.yaw = lerp_angle(b.yaw, a.yaw, minf(1.0, dt * 6.0))
	b.transform = Transform3D(Basis(Vector3.UP, b.yaw), b.position + step)
	b.gesture = &"carry_walk" if a.walking() and a.halt <= 0.0 else &"carry_idle"
	b.look.clip_speed = a.look.clip_speed
	a.gesture = &"carry_idle"
	var from := a.position + fwd * 0.36
	var end := b.position + Vector3(-sin(b.yaw), 0, -cos(b.yaw)) * 0.36
	var across := end - from
	across.y = 0.0
	var wide := across.length()
	sheet.visible = wide > 0.4 and wide < 3.0
	if sheet.visible:
		var x := across / wide
		var hang := 1.35 - minf(wide / APART, 1.2) ## the closer they are the deeper it hangs
		sheet.global_transform = Transform3D(Basis(x * wide, Vector3.UP * (0.6 + hang), x.cross(Vector3.UP)), (from + end) * 0.5 + Vector3.UP * 1.0)


## A length of linen, a metre across the hands, one unit from end to end.
static func _sheet_mesh() -> ArrayMesh:
	var b := NpcProps.Build.new(5)
	var at := func(i: int, k: int) -> Vector3:
		var u := i / 12.0 * 2.0 - 1.0
		var v := k / 5.0 * 2.0 - 1.0
		return Vector3(u * 0.5, -0.34 * (1.0 - u * u) - 0.10 * v * v + 0.025 * sin(u * 9.0 + v * 4.0), v * 0.38)
	for i in 12:
		for k in 5:
			var q := [at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1), at.call(i, k + 1)]
			var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[3]).normalized()
			b.quad(q[0], q[1], q[2], q[3], b.vary(Color("ece6d6"), 0.02), n if n.y > 0.0 else -n, true)
	return b.done(NpcProps.material())


## --- the children ----------------------------------------------------------

func _chase() -> void:
	var run := cast[2]
	var after := cast[3]
	run.pace = RUN
	after.pace = RUN * 1.12
	if not run.walking() and run.halt <= 0.0:
		_send(run)
	var d := run.position.distance_to(after.position)
	if d < CATCH and crowd.now - _tag_at > 6.0:
		## caught: now it goes the other way round
		_tag_at = crowd.now
		cast[2] = after
		cast[3] = run
		run.stop()
		run.halt = 1.6
		run.gesture = &"look_about"
		after.gesture = &""
		_send(after)
	elif d > CATCH and after.halt <= 0.0:
		after.walk_to(run.position)


## --- the washing -----------------------------------------------------------

## Places for a rack: by a wall, beside a street wide enough to spare it.
func _find_racks() -> void:
	var g := crowd.graph
	_doors = _find_doors()
	var order := range(g.edge_count()) ## neighbours in the list are neighbours in town, so mix them
	order.sort_custom(func(x: int, y: int) -> bool: return fposmod(x * 0.618034, 1.0) < fposmod(y * 0.618034, 1.0))
	for e: int in order:
		if racks.size() >= RACKS:
			break
		if g.kind[e] != StreetGraph.Kind.STREET or g.width[e] < 4.0:
			continue
		var a := g.pos[g.edge_a[e]]
		var b := g.pos[g.edge_b[e]]
		if a.distance_to(b) < 4.0 or absf(a.y - b.y) > 0.1:
			continue
		var side := (b - a).normalized().cross(Vector3.UP)
		for s: float in [1.0, -1.0]:
			var mid := a.lerp(b, 0.5)
			var wall := crowd.ray(mid + Vector3.UP, mid + Vector3.UP + side * s * (g.width[e] * 0.5 + 1.5), Npc.MASK_SOLID)
			if wall.is_empty() or (wall.normal as Vector3).dot(-side * s) < 0.95:
				continue
			var at: Vector3 = (wall.position as Vector3) - side * s * 0.5 - Vector3.UP
			if at.distance_to(mid) < 1.6 or not _roomy(at, (b - a).normalized(), side * s):
				continue
			var r := Rack.new()
			r.pos = at
			r.out = -side * s
			r.node = MeshInstance3D.new()
			r.node.mesh = _rack_mesh(racks.size() % 3)
			r.node.visibility_range_end = 60.0
			r.node.transform = Transform3D(Basis(r.out.cross(Vector3.DOWN), Vector3.UP, r.out), at)
			crowd.add_child(r.node)
			racks.append(r)
			break


func _find_doors() -> PackedVector3Array:
	var out := PackedVector3Array()
	if not is_instance_valid(Game.city) or not Game.city.has_method(&"buildings"):
		return out
	for b: Dictionary in Game.city.call(&"buildings"):
		for d: Dictionary in b.get("doors", []):
			var side := int(d.side)
			var deep: float = (b.size.y if side % 2 == 0 else b.size.x) * 0.5
			var at: Vector3 = b.pos + Vector3(float(d.get("at", 0.0)), 0, deep).rotated(Vector3.UP, side * PI * 0.5)
			out.append(Vector3(at.x, 0, at.z))
	return out


## Free, with wall behind all of it: no door, no window seat, no stall in front.
func _roomy(at: Vector3, along: Vector3, to_wall: Vector3) -> bool:
	if float(crowd.graph.nearest_on(at).dist) < 1.3:
		return false ## another way leads past here
	for d in _doors:
		if Vector2(d.x - at.x, d.z - at.z).length() < 2.4:
			return false
	for r in racks:
		if r.pos.distance_to(at) < RACK_GAP:
			return false
	for s in crowd.spawner.spots:
		if s.pos.distance_to(at) < 3.0 or s.points.any(func(p: Vector3) -> bool: return p.distance_to(at) < 2.0):
			return false
	for k: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var p := at + along * k
		if not crowd.refill.is_free(p - to_wall * 0.1) or not crowd.refill.is_free(p - to_wall * 0.8):
			return false
		for up: float in [0.6, 1.2]:
			if crowd.ray(p + Vector3.UP * up, p + Vector3.UP * up + to_wall * 0.75, Npc.MASK_SOLID).is_empty():
				return false
		for near: float in [0.0, 0.32]: ## a doorstep means a door
			var q := p + to_wall * near
			var floor_there := crowd.ray(q + Vector3.UP, q + Vector3.DOWN * 0.3, Npc.MASK_SOLID)
			if floor_there.is_empty() or absf(floor_there.position.y - at.y) > 0.04:
				return false
	return true


func _to_rack(at_once: bool) -> void:
	var best := -1
	for i in racks.size():
		var d := racks[i].pos.distance_to(crowd.player_pos)
		if i != _rack and d > 8.0 and d < AWAY - 8.0 and (at_once or not (crowd.in_view(racks[i].pos) or crowd.in_view(racks[i].pos + racks[i].out * 0.62))) \
				and (best < 0 or d < racks[best].pos.distance_to(crowd.player_pos)):
			best = i
	if best < 0:
		return
	_rack = best
	var r := racks[best]
	var n := cast[4]
	var from := n.position
	n.become(crowd.spawner.quarter_of(r.pos))
	n.yaw = atan2(r.out.x, r.out.z)
	n.place(r.pos + r.out * 0.62)
	n.gaze = r.pos
	n.gesture = &"fold"
	crowd.refill.moved.emit(n, from, n.position)


## Two trestles, a pole between them, and small things hung to dry. White, brown
## and grey: only the big wet cloths of the city give off dye.
static func _rack_mesh(kind: int) -> ArrayMesh:
	var b := NpcProps.Build.new(31 + kind)
	var wood := Color("7d5f41")
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.2, 0.2]:
			b.tube([Vector3(x, 0, z), Vector3(x, 1.36, -z * 0.15)] as Array[Vector3], PackedFloat32Array([0.02, 0.016]), 6, b.vary(wood, 0.1), 0.0, true)
	b.tube([Vector3(-1.08, 1.33, 0), Vector3(1.08, 1.33, 0)] as Array[Vector3], PackedFloat32Array([0.017, 0.017]), 6, wood, 0.0, true)
	var linen: Array[Color] = [Color("ebe5d5"), Color("d9cfb9"), Color("8d7358"), Color("97989b"), Color("f1eee6")]
	var x := -0.88
	while x < 0.7:
		var wide := b.rng.randf_range(0.24, 0.5)
		if x + wide > 0.92:
			break
		var long := b.rng.randf_range(0.3, 0.72)
		var col := b.vary(linen[b.rng.randi() % linen.size()], 0.05)
		for front: float in [1.0, -1.0]:
			var deep := long * (1.0 if front > 0.0 else 0.6)
			for i in 4:
				var u0 := i / 4.0
				var u1 := (i + 1) / 4.0
				var z0 := front * (0.03 + 0.02 * sin(u0 * 9.0 + x * 7.0))
				var z1 := front * (0.03 + 0.02 * sin(u1 * 9.0 + x * 7.0))
				b.quad(Vector3(x + wide * u0, 1.35, front * 0.018), Vector3(x + wide * u1, 1.35, front * 0.018),
						Vector3(x + wide * u1, 1.35 - deep, z1), Vector3(x + wide * u0, 1.35 - deep, z0), b.vary(col, 0.03), Vector3(0, 0, front), true)
		x += wide + b.rng.randf_range(0.05, 0.16)
	return b.done(NpcProps.material())


## --- the apple -------------------------------------------------------------

## A warden on his round stops at a stall and eats what he bought. Any trouble and
## he is a warden again.
func _apple(dt: float) -> void:
	if buyer:
		var over := buyer.scripted == null or not buyer.scripted.busy()
		if over or Game.suspicion.level != Suspicion.Level.CALM or crowd.now < buyer.curious_until or buyer.state != Warden.State.PATROL or crowd.conspic > 0.3 and buyer.distance_to_player() < 12.0:
			buyer.clear_script()
			buyer.gaze = Vector3.INF
			buyer.look.eating = false
			buyer = null
			_apple_in = APPLE_EVERY
		else:
			buyer.look.eating = buyer.gesture == &"whisper"
		return
	_apple_in -= dt
	if _apple_in > 0.0 or Game.suspicion.level != Suspicion.Level.CALM:
		return
	_apple_in = 2.0
	for w in crowd.wardens:
		if w.state != Warden.State.PATROL or w.on_roof or (w.scripted and w.scripted.busy()) or w.distance_to_player() > 40.0 or w.distance_to_player() < 6.0:
			continue
		for s in crowd.spawner.spots:
			if s.kind == &"stall" and s.room() and s.pos.distance_to(w.position) < APPLE_REACH:
				var i := 0 if not s.who.has(0) else s.size - 1
				buyer = w
				w.goto(s.place(i)).face(s.looks_at(i)).perform(&"haggle", 3.0).perform(&"whisper", 7.0)
				return
