class_name HelmetRoll
extends RefCounted
## A brass helmet knocked off a head: it drops, clanks, rolls crookedly, rocks
## to rest until its owner picks it up. A small rigid body of its own, resting on
## the outline of the real mesh, so it costs no physics server body and two or
## three rays a tick.

const GRAVITY := 9.8
const BOUNCE := 0.38
const GRIP := 0.5 ## friction
const REACH := 3.5 ## metres it may ever get from where it fell
const SLOWING := 2.3 ## beyond this it loses way faster
const CLANK := 0.55 ## m/s into the ground that can be heard
const DROP := 0.9 ## it stops at an edge higher than this
const SUBSTEP := 1.0 / 180.0
const DIRECTIONS := 110
const GRAB := 0.85 ## seconds into the clip `don`
const ON := 1.75
const CLOSE := 0.2

static var _outlines: Dictionary = {} ## bounds -> points; every warden has a copy of the same mesh

var helmet: Node3D
var clanks := 0
var asleep := false ## at rest on the ground
var floor_y := 0.0 ## ground when there is nothing to ask
var pos := Vector3.ZERO ## middle of the brass, not the origin of the mesh
var vel := Vector3.ZERO
var turn := Quaternion.IDENTITY
var spin := Vector3.ZERO ## radians a second, world axes

var _rest := Transform3D.IDENTITY
var _size := Vector3.ONE
var _points := PackedVector3Array() ## from the middle
var _middle := Vector3.ZERO
var _inertia := Vector3.ONE ## per kilogram, body axes
var _from := Vector3.ZERO
var _ground := Vector3.ZERO
var _up := Vector3.UP
var _safe := Vector3.ZERO ## last place with ground under it
var _side := 0
var _still := 0.0
var _down := 0.0 ## seconds on the ground in all
var _quiet := 0.0
var _who: Skeleton3D ## picking it up
var _t := 0.0
var _held := Transform3D.IDENTITY ## as the hand has it
var _hold := false
var _done := false


static func start(helmet_node: Node3D, velocity: Vector3) -> HelmetRoll:
	var h := HelmetRoll.new()
	h.helmet = helmet_node
	h._rest = helmet_node.transform
	var g := helmet_node.global_transform
	h._size = g.basis.get_scale()
	h._points = _outline(helmet_node).duplicate()
	var box := AABB(h._points[0], Vector3.ZERO)
	for p in h._points:
		box = box.expand(p)
	h._middle = box.get_center()
	for i in h._points.size():
		h._points[i] = (h._points[i] - h._middle) * h._size
	var s := box.size * h._size * 0.5
	h._inertia = Vector3(s.y * s.y + s.z * s.z, s.x * s.x + s.z * s.z, s.x * s.x + s.y * s.y) * 0.36
	helmet_node.top_level = true
	helmet_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON ## it is moved in the physics step
	helmet_node.global_transform = g
	helmet_node.reset_physics_interpolation()
	h.pos = g * h._middle
	h.turn = g.basis.get_rotation_quaternion()
	h.vel = velocity
	h._from = g.origin
	h.floor_y = g.origin.y - 1.75
	h._safe = Vector3(h.pos.x, h.floor_y, h.pos.z)
	## knocked, not lifted: it tips the way it goes, a little askew
	var flat := Vector3(velocity.x, 0, velocity.z)
	h.spin = Vector3.UP.cross(flat) * 3.0 + Vector3(0, flat.x - flat.z, 0) * 0.8 + flat * 0.7
	return h


func step(dt: float, ray: Callable) -> void:
	if _done or dt <= 0.0:
		return
	if not is_instance_valid(helmet) or not helmet.is_inside_tree():
		_done = true
		return
	if _who:
		_carry(dt)
		return
	if asleep:
		return
	_look_down(ray)
	_look_ahead(dt, ray)
	_quiet += dt
	var n := ceili(dt / SUBSTEP - 0.01)
	var touching := false
	for i in n:
		touching = _move(dt / n) or touching
	_keep_near(dt)
	_settle(dt, touching)
	var b := Basis(turn).scaled_local(_size)
	helmet.global_transform = Transform3D(b, pos - b * _middle)


## Its owner starts the clip `don`: from GRAB the helmet is in that hand, from ON on the head.
func pick_up(who: Skeleton3D) -> void:
	if not _done:
		_who = who
		_t = 0.0


func in_hand() -> bool:
	return _who != null


func done() -> bool:
	return _done


func cancel() -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(helmet):
		helmet.top_level = false
		helmet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		helmet.transform = _rest
		if helmet.is_inside_tree():
			helmet.reset_physics_interpolation()


## --- moving -----------------------------------------------------------------

func _look_down(ray: Callable) -> void:
	_ground = Vector3(pos.x, floor_y, pos.z)
	_up = Vector3.UP
	if not ray.is_valid():
		return
	var hit: Dictionary = ray.call(pos + Vector3.UP * 0.05, pos + Vector3.DOWN * 8.0)
	if hit.is_empty() or (hit.position as Vector3).y < _safe.y - DROP:
		# over the water or off a roof, where nobody could fetch it: back from the edge
		var back := Vector3(_safe.x - pos.x, 0, _safe.z - pos.z)
		pos += back
		vel = Vector3(0, vel.y, 0) + back.limit_length(0.3)
		_ground.x = pos.x
		_ground.z = pos.z
		_ground.y = _safe.y
		return
	_ground = hit.position
	_safe = _ground
	_up = hit.normal if (hit.normal as Vector3).y > 0.3 else Vector3.UP
	# a step or a wall it leans into, one side a tick
	_side = (_side + 1) % 8
	var way := Vector3.RIGHT.rotated(Vector3.UP, _side * TAU / 8.0)
	var a := pos + Vector3.DOWN * maxf(0.0, (pos - _ground).dot(_up) - 0.035)
	var reach := _extent(way)
	hit = ray.call(a, a + way * reach)
	if not hit.is_empty() and (hit.normal as Vector3).y < 0.3:
		pos -= way * maxf(0.0, reach - a.distance_to(hit.position))


## Walls, kerbs and edges, seen a little before it gets there.
func _look_ahead(dt: float, ray: Callable) -> void:
	var flat := Vector3(vel.x, 0, vel.z)
	if not ray.is_valid() or flat.length() < 0.05:
		return
	var way := flat.normalized()
	var reach := _extent(way) + flat.length() * dt
	var low := maxf(0.0, (pos - _ground).dot(_up) - 0.035)
	for down: float in [0.0, low]:
		var a := pos + Vector3.DOWN * down
		var hit: Dictionary = ray.call(a, a + way * (reach if down == 0.0 else reach * 0.8))
		if hit.is_empty():
			continue
		var n: Vector3 = hit.normal
		var into := vel.dot(n)
		if n.y > 0.6 or into >= 0.0:
			continue
		n = Vector3(n.x, 0, n.z).normalized()
		into = minf(vel.dot(n), 0.0)
		vel -= n * into * (1.0 + BOUNCE)
		vel -= vel.slide(n) * 0.25
		spin = spin * 0.5 + n.cross(Vector3.UP) * into * 2.0
		_hit(-into)
		return
	if (pos - _ground).dot(_up) > 0.35:
		return
	var over := pos + way * (reach + 0.05)
	if (ray.call(over, over + Vector3.DOWN * (DROP + 0.3)) as Dictionary).is_empty():
		vel -= way * vel.dot(way) * 0.9 ## teeters at the edge, stays up
		spin *= 0.6


func _move(dt: float) -> bool:
	vel.y -= GRAVITY * dt
	pos += vel * dt
	var w := spin.length()
	if w > 0.0001:
		turn = (Quaternion(spin / w, w * dt) * turn).normalized()
	var b := Basis(turn)
	var deepest := 0.0
	var hard := 0.0
	var touching := false
	for p in _points:
		var r := b * p
		var depth := (_ground - pos - r).dot(_up)
		if depth < -0.0015:
			continue
		touching = true
		deepest = maxf(deepest, depth)
		var v := vel + spin.cross(r)
		var into := v.dot(_up)
		if into >= 0.0:
			continue
		hard = maxf(hard, -into)
		## one contact at a time: an impulse along the normal, then friction
		var bounce := BOUNCE if into < -0.35 else 0.0
		var j := -(1.0 + bounce) * into / (1.0 + _about(b, r.cross(_up)).cross(r).dot(_up))
		_push(b, r, _up * j)
		v = vel + spin.cross(r)
		var slip := v - _up * v.dot(_up)
		var s := slip.length()
		if s > 0.001:
			var t := slip / s
			var k := s / (1.0 + _about(b, r.cross(t)).cross(r).dot(t))
			_push(b, r, -t * minf(k, GRIP * j))
	if deepest > 0.0:
		pos += _up * deepest
	if hard > CLANK:
		_hit(hard)
	return touching


## Inverse inertia applied to a torque.
func _about(b: Basis, torque: Vector3) -> Vector3:
	return b * ((torque * b) / _inertia)


func _push(b: Basis, r: Vector3, j: Vector3) -> void:
	vel += j
	spin = (spin + _about(b, r.cross(j))).limit_length(28.0)


func _hit(speed: float) -> void:
	if speed > CLANK and _quiet > 0.09:
		clanks += 1
		_quiet = 0.0


func _keep_near(dt: float) -> void:
	var out := Vector3(pos.x - _from.x, 0, pos.z - _from.z)
	var far := out.length()
	if far < SLOWING:
		return
	vel -= Vector3(vel.x, 0, vel.z) * minf(1.0, dt * 5.0)
	spin -= spin * minf(1.0, dt * 3.0)
	if far > REACH:
		out /= far
		pos -= out * (far - REACH)
		vel -= out * maxf(0.0, vel.dot(out))


## Thin brass on stone soon loses its swing.
func _settle(dt: float, touching: bool) -> void:
	if not touching:
		_still = 0.0
		return
	spin *= exp(-dt * 1.5)
	vel -= vel.slide(_up) * minf(1.0, dt * 0.9)
	if vel.length() < 0.07 and spin.length() < 0.5:
		_still += dt
		spin *= exp(-dt * 8.0)
		vel *= exp(-dt * 8.0)
	else:
		_still = 0.0
	_down += dt
	if _down > 2.5: # on a steep place it would creep for ever: the strap catches
		vel *= exp(-dt * 8.0)
		spin *= exp(-dt * 8.0)
	asleep = _still > 0.35 or _down > 3.2


func _extent(way: Vector3) -> float:
	var local := way * Basis(turn)
	var most := 0.0
	for p in _points:
		most = maxf(most, p.dot(local))
	return most


func _carry(dt: float) -> void:
	_t += dt
	var head := helmet.get_parent() as Node3D
	if _t >= ON or head == null or not is_instance_valid(_who):
		cancel()
		return
	if _t < GRAB - CLOSE:
		return
	var hand := _who.global_transform * _who.get_bone_global_pose(_who.find_bone("RightHand"))
	if not _hold:
		_hold = true
		_held = helmet.global_transform
	if _t < GRAB: # the last bit to the fingers, for nobody stoops to the centimetre
		var way := hand.basis.y.normalized() * 0.09 + Vector3.DOWN * 0.1
		var there := Transform3D(_held.basis, hand.origin + way)
		there.origin.y = maxf(there.origin.y, _held.origin.y)
		helmet.global_transform = _held.interpolate_with(there, smoothstep(GRAB - CLOSE, GRAB, _t))
		return
	if _t - dt < GRAB:
		_held = hand.affine_inverse() * helmet.global_transform
	var k := smoothstep(lerpf(GRAB, ON, 0.15), ON - 0.05, _t)
	helmet.global_transform = hand * _held.interpolate_with(hand.affine_inverse() * head.global_transform * _rest, k)


## The points of the mesh that stick out furthest, all it can ever stand on. The
## chin strap hanging below the brim is soft leather and holds nothing up.
static func _outline(node: Node3D) -> PackedVector3Array:
	var m := node as MeshInstance3D
	var mesh: Mesh = m.mesh if m else null
	var key := mesh.get_aabb() if mesh else AABB()
	if _outlines.has(key):
		return _outlines[key]
	var all := mesh.get_faces() if mesh else PackedVector3Array()
	if all.is_empty():
		var box := BoxMesh.new()
		box.size = Vector3(0.23, 0.28, 0.31)
		all = box.get_faces()
	var long := 0.0
	for p in all:
		long = maxf(long, absf(p.z))
	var brim := INF
	for p in all:
		if absf(p.z) > long * 0.8:
			brim = minf(brim, p.y)
	var brass := PackedVector3Array()
	for p in all:
		if p.y > brim - 0.004:
			brass.append(p)
	all = brass
	var out := PackedVector3Array()
	for i in DIRECTIONS:
		## evenly over a sphere
		var y := 1.0 - 2.0 * (i + 0.5) / DIRECTIONS
		var d := Vector3(cos(i * 2.39996) * sqrt(1.0 - y * y), y, sin(i * 2.39996) * sqrt(1.0 - y * y))
		var best := all[0]
		for p in all:
			if p.dot(d) > best.dot(d):
				best = p
		if not out.has(best):
			out.append(best)
	_outlines[key] = out
	return out
