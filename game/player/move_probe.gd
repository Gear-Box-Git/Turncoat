class_name MoveProbe
extends RefCounted
## The body's questions to the world: where is a ledge, is there room, what is
## under the feet. Works on any solid geometry, so levels need no ledge markers.

const T := preload("res://player/move_tune.gd")
const UP := Vector3.UP

class Ledge:
	var edge := Vector3.ZERO ## point on the lip
	var normal := Vector3.BACK ## out of the wall, horizontal
	var top := UP ## normal of the surface above
	var collider: Object

	func hang_pos() -> Vector3:
		return edge + normal * T.WALL_GAP - UP * T.HANG

	func side() -> Vector3:
		return UP.cross(normal)

var body: CharacterBody3D
var _shape := CapsuleShape3D.new()


func _init(p_body: CharacterBody3D) -> void:
	body = p_body


func ray(from: Vector3, to: Vector3, mask := 1) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, [body.get_rid()])
	q.hit_from_inside = true
	return body.get_world_3d().direct_space_state.intersect_ray(q)


func clear(from: Vector3, to: Vector3) -> bool:
	return ray(from, to).is_empty()


## Room for the body with its feet at pos?
func fits(pos: Vector3, height := T.HEIGHT, radius := T.RADIUS - 0.04) -> bool:
	_shape.radius = radius
	_shape.height = maxf(height - 0.08, radius * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform.origin = pos + UP * (0.06 + _shape.height * 0.5)
	q.collision_mask = 1
	q.exclude = [body.get_rid()]
	return body.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Ground height under a point, or -INF.
func ground(p: Vector3, up := 0.6, down := 20.0) -> float:
	var h := ray(p + UP * up, p + UP * -down)
	return h.position.y if h and h.normal.y > 0.5 else -INF


## The nearest lip in direction `dir`, its top between lo and hi above the feet.
func ledge(pos: Vector3, dir: Vector3, lo: float, hi: float, reach: float, spread := false) -> Ledge:
	var side := UP.cross(dir)
	for s: float in ([0.0, 0.22, -0.22] if spread else [0.0]):
		var l := _ledge_line(pos + side * s, dir, lo, hi, reach)
		if l != null:
			return l
	return null


func _ledge_line(pos: Vector3, dir: Vector3, lo: float, hi: float, reach: float) -> Ledge:
	var d := 0.12
	while d <= T.RADIUS + reach + 0.001:
		var at := pos + dir * d
		var y := hi
		for tries in 3:
			var h := ray(at + UP * y, at + UP * lo)
			if h.is_empty():
				break
			if h.normal.y > 0.64:
				var l := lip(pos, h.position, dir)
				if l != null:
					return l
			y = h.position.y - pos.y - 0.12
			if y <= lo:
				break
		d += 0.12
	return null


## Turns a point on a top surface into a Ledge by finding the face under it.
func lip(pos: Vector3, top_point: Vector3, dir: Vector3) -> Ledge:
	var from := Vector3(pos.x, 0, pos.z)
	from -= dir * 0.15
	var to := Vector3(top_point.x, 0, top_point.z) + dir * 0.08
	for under: float in [0.03, 0.09]:
		var y := top_point.y - under
		var h := ray(Vector3(from.x, y, from.z), Vector3(to.x, y, to.z))
		if h.is_empty() or h.normal == Vector3.ZERO or absf(h.normal.y) > 0.6:
			continue
		var n := Vector3(h.normal.x, 0, h.normal.z).normalized()
		if n.dot(dir) > -0.3:
			continue
		var inside: Vector3 = h.position - n * 0.05
		var t := ray(Vector3(inside.x, top_point.y + 0.3, inside.z), Vector3(inside.x, top_point.y - 0.3, inside.z))
		if t.is_empty() or t.normal.y < 0.64:
			continue
		var l := Ledge.new()
		l.edge = Vector3(h.position.x, t.position.y, h.position.z)
		l.normal = n
		l.top = t.normal
		l.collider = h.collider
		# hands need a little air over the lip
		if not clear(l.edge + n * 0.12 + UP * 0.12, l.edge - n * 0.06 + UP * 0.12):
			continue
		return l
	return null


## The same lip further along (or a neighbour's level with it).
func ledge_near(edge: Vector3, normal: Vector3, dy := 0.3) -> Ledge:
	var inside := edge - normal * 0.07
	var h := ray(inside + UP * dy, inside - UP * dy)
	if h.is_empty() or h.normal.y < 0.64:
		return null
	return lip(edge + normal * 0.45, h.position, -normal)


## Where the feet go after pulling up. Returns INF when there is no room.
func stand_pos(l: Ledge, height := T.HEIGHT) -> Vector3:
	for inward: float in [T.RADIUS + 0.06, 0.18, 0.08]:
		var p := l.edge - l.normal * inward
		var h := ray(p + UP * 0.6, p - UP * 0.35)
		if h.is_empty() or h.normal.y < 0.64:
			continue
		var lift: float = T.RADIUS * (1.0 / h.normal.y - 1.0) + 0.02
		var at := Vector3(p.x, h.position.y + lift, p.z)
		if fits(at, height):
			return at
	return Vector3.INF


## Lip of the floor the body stands on, seen from above, within `reach` of the
## feet in direction dir, with at least `depth` of air beyond it.
func edge_below(pos: Vector3, dir: Vector3, reach: float, depth: float) -> Ledge:
	var d := 0.1
	while d <= reach:
		var at := pos + dir * d
		if ray(at + UP * 0.4, at - UP * depth).is_empty():
			if not clear(pos + UP * 0.4, at + UP * 0.4):
				return null
			for under: float in [0.06, 0.14, 0.3]:
				var h := ray(at - UP * under, pos - UP * under - dir * 0.3)
				if h.is_empty() or h.normal == Vector3.ZERO or absf(h.normal.y) > 0.6:
					continue
				var n := Vector3(h.normal.x, 0, h.normal.z).normalized()
				var l := lip(h.position + n * 0.4, Vector3(h.position.x, h.position.y + under, h.position.z) - n * 0.06, -n)
				if l != null:
					return l
			return null
		d += 0.12
	return null


## Follows a jump until it meets something. Returns {what, pos, drop, time}
## where what is "floor", "ledge", "wall", "beam", "line", "none".
func predict(pos: Vector3, vel: Vector3, lines: Array, beams: Array, max_t := 1.6) -> Dictionary:
	var p := pos
	var v := vel
	var t := 0.0
	const DT := 0.08
	var dir := Vector3(v.x, 0, v.z).normalized()
	while t < max_t:
		var g := T.GRAV_UP if v.y > 0.0 else T.GRAV_DOWN
		var q := p + v * DT + UP * (-0.5 * g * DT * DT)
		v.y -= g * DT
		t += DT
		for b: Beam in beams:
			if v.y < 0.0:
				var n := b.nearest(q)
				if Vector2(q.x - n.x, q.z - n.z).length() < 0.45 and p.y >= n.y - 0.05 and q.y <= n.y + 0.1:
					return {"what": "beam", "pos": n, "drop": pos.y - n.y, "time": t}
		for l: SwingLine in lines:
			var n := l.point(l.nearest(q))
			var hands := q + UP * T.HANG
			if Vector2(q.x - n.x, q.z - n.z).length() < 0.35 and absf(hands.y - n.y) < 0.5:
				return {"what": "line", "pos": n, "drop": pos.y - q.y, "time": t}
		var h := ray(p + UP * 0.1, q + UP * 0.1)
		if h and h.normal != Vector3.ZERO:
			if h.normal.y > 0.64:
				return {"what": "floor", "pos": h.position, "drop": pos.y - h.position.y, "time": t}
			var near_wall: Vector3 = h.position + h.normal * 0.3
			near_wall.y = q.y
			var l := ledge(near_wall, dir, 0.0, T.REACH_UP, 0.4)
			if l != null:
				return {"what": "ledge", "pos": l.edge, "drop": pos.y - l.edge.y, "time": t}
			return {"what": "wall", "pos": h.position, "drop": 99.0, "time": t}
		p = q
	return {"what": "none", "pos": p, "drop": pos.y - p.y, "time": t}
