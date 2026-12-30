class_name CityNav
extends RefCounted
## Where a runner can stand and how to get from one place to the next, read
## from the colliders of the finished city. Cells of a one metre grid are looked
## at when a search first reaches them, so nothing is built up front.
##
## A node is an int: grid x, grid z and which surface of that column.
## Links are Arrays: [node, seconds, kind, data], kind as in BotDriver's `via`
## ("" walk, vault, jump, climb, drop, beam, swing, banner, path).

const FLAT := 0.55 ## a step
const TALL := 1.25 ## a vault
const LIP := 1.9 ## a standing pull-up
const WALL := 3.7 ## with a run-up
const MAX_DROP := 12.5
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const UP := Vector3.UP
const OFF := 512

var city: Node3D
var walls: PackedVector3Array = [] ## unused columns outside this box are not looked at
var _space: PhysicsDirectSpaceState3D
var _cols := {} ## Vector2i -> PackedFloat32Array
var _links := {} ## node -> Array of links
var _special := {} ## node -> Array of links made by hand
var _ray := PhysicsRayQueryParameters3D.new()
var _cap := CapsuleShape3D.new()
var _room := PhysicsShapeQueryParameters3D.new()
var _sweep_cap := CapsuleShape3D.new()
var _sweep := PhysicsShapeQueryParameters3D.new()


func _init(p_city: Node3D) -> void:
	city = p_city
	_ray.collision_mask = 1
	_cap.radius = 0.27
	_cap.height = 1.55
	_room.shape = _cap
	_room.collision_mask = 1
	_sweep_cap.radius = 0.3
	_sweep_cap.height = 1.05
	_sweep.shape = _sweep_cap
	_sweep.collision_mask = 1


## Bodies that move, and so are no part of the map.
func ignore(ids: Array[RID]) -> void:
	_ray.exclude = ids
	_room.exclude = ids
	_sweep.exclude = ids


func refresh() -> void:
	_space = city.get_world_3d().direct_space_state


# --- nodes -------------------------------------------------------------------

static func make_id(x: int, z: int, level: int) -> int:
	return ((x + OFF) << 14) | ((z + OFF) << 4) | level


static func cell_of(id: int) -> Vector2i:
	return Vector2i((id >> 14) - OFF, ((id >> 4) & 1023) - OFF)


func pos(id: int) -> Vector3:
	var c := cell_of(id)
	return Vector3(c.x, column(c)[id & 15], c.y)


## Heights a person can stand at in this column, from the top down.
func column(c: Vector2i) -> PackedFloat32Array:
	if _cols.has(c):
		return _cols[c]
	var out := PackedFloat32Array()
	if absi(c.x) <= 96 and absi(c.y) <= 96:
		var y := 42.0
		for i in 14:
			var h := _cast(Vector3(c.x, y, c.y), Vector3(c.x, -0.8, c.y))
			if h.is_empty():
				break
			var at: Vector3 = h.position
			var o: Object = h.collider
			if h.normal.y > 0.7 and not o.has_meta(&"beam") and not o.has_meta(&"awning") and _good_floor(at):
				out.append(at.y)
				if out.size() >= 15:
					break
			y = at.y - 0.14
	_cols[c] = out
	return out


func _good_floor(at: Vector3) -> bool:
	if not fits(at):
		return false
	if at.y < 0.12:
		return true
	## not a pole, a lamp or the top of a parapet
	for d: Vector2 in [Vector2(0.2, 0.2), Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(-0.2, 0.2)]:
		var h := _cast(at + Vector3(d.x, 0.35, d.y), at + Vector3(d.x, -0.35, d.y))
		if h.is_empty():
			return false
	return true


## The node nearest to a point, on a surface within `dy` of its height.
func nearest(p: Vector3, dy := 1.4, reach := 4) -> int:
	var best := -1
	var best_d := INF
	var c := Vector2i(roundi(p.x), roundi(p.z))
	for r in reach + 1:
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				var k := c + Vector2i(x, z)
				var ys := column(k)
				for i in ys.size():
					if absf(ys[i] - p.y) > dy:
						continue
					var q := Vector3(k.x, ys[i], k.y)
					var d := q.distance_to(p) + absf(ys[i] - p.y) * 2.0
					if d < best_d and (r == 0 or clear(p + UP * 0.9, q + UP * 0.9)):
						best_d = d
						best = make_id(k.x, k.y, i)
		if best >= 0:
			return best
	return best


# --- questions to the world -----------------------------------------------------

func _cast(a: Vector3, b: Vector3) -> Dictionary:
	_ray.from = a
	_ray.to = b
	return _space.intersect_ray(_ray)


func clear(a: Vector3, b: Vector3) -> bool:
	return _cast(a, b).is_empty()


func fits(at: Vector3) -> bool:
	_room.transform.origin = at + UP * (0.1 + _cap.height * 0.5)
	return _space.intersect_shape(_room, 1).is_empty()


## A body can go straight from a to b, stepping over what is lower than a step.
func swept(a: Vector3, b: Vector3) -> bool:
	_sweep.transform.origin = a + UP * (0.6 + _sweep_cap.height * 0.5)
	_sweep.motion = b - a
	var r := _space.cast_motion(_sweep)
	return r.size() > 0 and r[0] >= 0.999


func floor_at(p: Vector3, up := 0.7, down := 0.7) -> float:
	var h := _cast(p + UP * up, p - UP * down)
	return h.position.y if h and h.normal.y > 0.6 else -INF


## Straight walking line over continuous ground: used to straighten paths.
func walkable(a: Vector3, b: Vector3) -> bool:
	if not swept(a, b):
		return false
	var n := ceili(a.distance_to(b) / 0.5)
	var y := a.y
	var side := (b - a).cross(UP).normalized() * 0.3
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		q.y = y
		var g := floor_at(q)
		if g == -INF or absf(g - y) > 0.5:
			return false
		if y > 0.3 and (floor_at(q + side) == -INF or floor_at(q - side) == -INF):
			return false
		y = g
	return absf(y - b.y) < 0.4


# --- links ----------------------------------------------------------------------

func add_link(a: int, b: int, seconds: float, kind: String, data := {}) -> void:
	if a < 0 or b < 0 or a == b:
		return
	if not _special.has(a):
		_special[a] = []
	_special[a].append([b, seconds, kind, data])


func links(id: int) -> Array:
	if _links.has(id):
		return _links[id]
	var out: Array = _special.get(id, []).duplicate()
	var c := cell_of(id)
	var p := pos(id)
	for i in 8:
		var d := DIRS[i]
		var n := c + d
		var ys := column(n)
		var level := false
		for k in ys.size():
			var dy := ys[k] - p.y
			var q := Vector3(n.x, ys[k], n.y)
			if absf(dy) <= FLAT:
				level = true
				if clear(p + UP * 0.95, q + UP * 0.95) and fits((p + q) * 0.5 + UP * absf(dy) * 0.5):
					out.append([make_id(n.x, n.y, k), (1.0 if i < 4 else 1.414) / 5.0, "", {}])
			elif dy > 0.0 and i < 4:
				_up(out, p, q, dy, make_id(n.x, n.y, k))
			elif dy < 0.0 and dy >= -TALL:
				level = true
				if clear(p + UP * 1.0, Vector3(q.x, p.y + 1.0, q.z)):
					out.append([make_id(n.x, n.y, k), 0.5, "", {}])
		if not level:
			_over_the_edge(out, p, c, d, i < 4)
	_links[id] = out
	return out


func _up(out: Array, p: Vector3, q: Vector3, dy: float, id: int) -> void:
	if dy > WALL or p.y + dy > 40.0:
		return
	## nothing between, and air over the lip
	if not clear(p + UP * 0.3, p + UP * (dy + 1.2)) or not clear(p + UP * (dy + 1.0), q + UP * 1.0):
		return
	if dy <= TALL:
		out.append([id, 1.1, "vault", {}])
	elif dy <= LIP:
		out.append([id, 2.2, "climb", {}])
	elif not clear(p + UP * 0.9, Vector3(q.x, p.y + 0.9, q.z)) and not clear(p + UP * (dy - 0.3), Vector3(q.x, p.y + dy - 0.3, q.z)):
		var top := _cast(q + UP * 0.5, q - UP * 0.5)
		if top and top.normal.y > 0.95: # eaves are in the way of the hands
			out.append([id, 5.0, "climb", {}])


## Jumps and drops, looked for only where the ground ends.
func _over_the_edge(out: Array, p: Vector3, c: Vector2i, d: Vector2i, square: bool) -> void:
	if p.y < 0.4 and _cols.get(c + d, PackedFloat32Array()).is_empty():
		## on the ground the neighbour is a wall, unless it is water
		if not clear(p + UP * 0.9, p + Vector3(d.x, 0.9, d.y)):
			return
	var step := Vector2(d).length()
	var lip := p + UP * 1.35
	var dropped := 0
	for k in range(2, 7):
		var len := k * step
		if len > 7.1:
			break
		var n := c + d * k
		var over := Vector3(n.x, p.y + 1.35, n.y)
		if not clear(lip, over):
			break
		var ys := column(n)
		for i in ys.size():
			var dy := ys[i] - p.y
			if dy > 1.3:
				continue
			var q := Vector3(n.x, ys[i], n.y)
			if dy < -2.2 and len <= 4.3 and dropped < 2:
				if square and -dy <= MAX_DROP and clear(over, q + UP * 0.6) and _roomy(q):
					## too close to the wall and the leap ends on the ledge again
					var room := len - _edge(p, Vector3(d.x, 0, d.y))
					if room < 0.75 or (room < 1.8 and p.y > 3.0):
						continue
					dropped += 1
					var hard := 2.5 if dy < -8.4 else 0.0
					out.append([make_id(n.x, n.y, i), 0.9 + len / 5.0 - dy * 0.09 + hard, "drop", {}])
				break
			if dy >= -2.6 or len > 4.3:
				_try_jump(out, p, q, make_id(n.x, n.y, i), len)
			break ## the next surface down is under this one


## How far the ground goes on, looking from p.
func _edge(p: Vector3, way: Vector3) -> float:
	var s := 0.0
	while s < 4.0:
		if floor_at(p + way * (s + 0.25), 1.3, 0.8) == -INF:
			return s
		s += 0.25
	return s


## Wide enough to land on without aiming.
func _roomy(q: Vector3) -> bool:
	for d: Vector3 in [Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
		if absf(floor_at(q + d) - q.y) > 0.6:
			return false
	return true


func _try_jump(out: Array, p: Vector3, q: Vector3, id: int, len: float) -> void:
	var dy := q.y - p.y
	if dy < -6.0:
		return
	var way := Vector3(q.x - p.x, 0, q.z - p.z) / len
	var from := -1.0
	var to := 0.0
	var s := 0.0
	while s <= len:
		var h := _cast(p + way * s + UP * 1.4, p + way * s - UP * 0.8 + UP * minf(0.0, dy))
		if h.is_empty() or h.normal.y < 0.6:
			if from < 0.0:
				from = s
			to = s
		s += 0.25
	if from < 0.0:
		return
	var gap := to - from + 0.25
	var most := 4.3 if dy <= 0.35 else (3.7 if dy <= 0.8 else 3.0)
	if dy < -1.5:
		most = 5.0
	if gap > most or gap < 0.7:
		return
	## the arc
	var top := p + way * (from + gap * 0.5) + UP * (1.9 + maxf(0.0, dy))
	if not clear(p + UP * 1.3, top) or not clear(top, q + UP * 1.0):
		return
	out.append([id, 0.9 + len / 6.0 + maxf(0.0, dy) * 0.5 + (0.5 if gap > 3.4 else 0.0), "jump", {"gap": gap}])
