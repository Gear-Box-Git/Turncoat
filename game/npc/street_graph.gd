class_name StreetGraph
extends RefCounted
## Where people can walk. Streets and roofs are separate graphs over one list of
## nodes; climb links join them and only wardens use those.
##
## Data form (see from_data):
##   nodes  [{id, pos, roof?}]   edges [{a, b, width?}]   climbs [{a, b}]

enum Kind { STREET, ROOF, CLIMB }

const CELL := 8.0
const DEFAULT_WIDTH := 4.0
const CLIMB_WIDTH := 0.8
const ROOF_COST := 2.5 ## wardens would rather stay on the street

var pos := PackedVector3Array()
var roof := PackedByteArray()
var ids: Dictionary = {} ## id -> node index
var links: Array[PackedInt32Array] = [] ## node -> edge indices
var edge_a := PackedInt32Array()
var edge_b := PackedInt32Array()
var width := PackedFloat32Array()
var kind := PackedByteArray()

var _streets := AStar3D.new()
var _all := AStar3D.new()
var _cells: Dictionary = {} ## Vector2i -> PackedInt32Array of street and roof edges


static func from_data(d: Dictionary) -> StreetGraph:
	var g := StreetGraph.new()
	for n: Dictionary in d.get("nodes", []):
		g.add_node(_vec(n.pos), bool(n.get("roof", false)), StringName(str(n.get("id", ""))))
	for e: Dictionary in d.get("edges", []):
		g.add_edge(g._index(e.a), g._index(e.b), float(e.get("width", DEFAULT_WIDTH)))
	for e: Dictionary in d.get("climbs", []):
		g.add_climb(g._index(e.a), g._index(e.b))
	return g


func add_node(p: Vector3, on_roof := false, id: StringName = &"") -> int:
	var i := pos.size()
	pos.append(p)
	roof.append(1 if on_roof else 0)
	links.append(PackedInt32Array())
	if id != &"":
		ids[id] = i
	if not on_roof:
		_streets.add_point(i, p)
	_all.add_point(i, p, ROOF_COST if on_roof else 1.0)
	return i


## Returns the edge index, or -1 when the ends are not valid.
func add_edge(a: int, b: int, w := DEFAULT_WIDTH) -> int:
	if not _valid(a, b):
		return -1
	if roof[a] != roof[b]:
		return add_climb(a, b)
	return _link(a, b, w, Kind.ROOF if roof[a] else Kind.STREET)


func add_climb(a: int, b: int) -> int:
	return _link(a, b, CLIMB_WIDTH, Kind.CLIMB) if _valid(a, b) else -1


func node_count() -> int:
	return pos.size()


func edge_count() -> int:
	return edge_a.size()


func edge_between(a: int, b: int) -> int:
	for e in links[a]:
		if edge_a[e] == b or edge_b[e] == b:
			return e
	return -1


func other_end(e: int, n: int) -> int:
	return edge_b[e] if edge_a[e] == n else edge_a[e]


func nearest_node(p: Vector3, on_roof := false) -> int:
	if not on_roof:
		return _streets.get_closest_point(p) if _streets.get_point_count() > 0 else -1
	var best := -1
	var best_d := INF
	for i in pos.size():
		if roof[i]:
			var d := pos[i].distance_squared_to(p)
			if d < best_d:
				best_d = d
				best = i
	return best


## Closest point on any street (or roof) edge: {edge, pos, dist}. edge is -1 on an empty graph.
func nearest_on(p: Vector3, on_roof := false) -> Dictionary:
	var want := Kind.ROOF if on_roof else Kind.STREET
	var c := _cell(p)
	var best := {"edge": -1, "pos": p, "dist": INF}
	for r in range(1, 4):
		for x in range(c.x - r, c.x + r + 1):
			for z in range(c.y - r, c.y + r + 1):
				if r > 1 and maxi(absi(x - c.x), absi(z - c.y)) < r:
					continue
				for e: int in _cells.get(Vector2i(x, z), PackedInt32Array()):
					if kind[e] == want:
						_closer(e, p, best)
		if best.dist < (r - 0.5) * CELL:
			return best
	for e in edge_a.size():
		if kind[e] == want:
			_closer(e, p, best)
	return best


## Node indices from one place to another, without doubling back at either end.
## Empty when both ends lie on the same edge: just walk straight there.
## `avoid` is an edge to stay off if there is any other way.
func route(from: Vector3, to: Vector3, roofs := false, avoid := -1) -> PackedInt32Array:
	var star := _all if roofs else _streets
	if star.get_point_count() == 0:
		return PackedInt32Array()
	var start := _entry(from, roofs)
	var goal := _entry(to, roofs)
	var a := int(start.node)
	var b := int(goal.node)
	if a < 0 or b < 0:
		return PackedInt32Array()
	if start.edge == goal.edge and int(start.edge) >= 0 and int(start.edge) != avoid:
		return PackedInt32Array()
	var cut := avoid >= 0 and avoid < edge_a.size() and star.are_points_connected(edge_a[avoid], edge_b[avoid])
	if cut:
		star.disconnect_points(edge_a[avoid], edge_b[avoid])
	var path := star.get_id_path(a, b)
	if cut:
		star.connect_points(edge_a[avoid], edge_b[avoid])
		if path.is_empty():
			path = star.get_id_path(a, b)
	var out := PackedInt32Array()
	for i in path:
		out.append(i)
	if out.size() >= 2 and int(start.edge) >= 0 and out[1] == other_end(start.edge, a):
		out.remove_at(0)
	if out.size() >= 2 and int(goal.edge) >= 0 and out[out.size() - 2] == other_end(goal.edge, b):
		out.remove_at(out.size() - 1)
	return out


## Walkable points for a route, `lane` -1..1 across the width (1 is the right-hand side).
func points(nodes: PackedInt32Array, lane := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := nodes.size()
	for i in n:
		var p := pos[nodes[i]]
		if lane != 0.0 and n > 1:
			var before := pos[nodes[maxi(0, i - 1)]]
			var after := pos[nodes[mini(n - 1, i + 1)]]
			var dir := after - before
			dir.y = 0.0
			var w := INF
			if i > 0:
				w = minf(w, _width_of(nodes[i - 1], nodes[i]))
			if i < n - 1:
				w = minf(w, _width_of(nodes[i], nodes[i + 1]))
			if dir.length_squared() > 0.01 and w > CLIMB_WIDTH:
				p += dir.normalized().cross(Vector3.UP) * lane * maxf(0.0, w * 0.5 - 0.5)
		out.append(p)
	return out


func random_street_node(rng: RandomNumberGenerator, near := Vector3.INF, radius := INF) -> int:
	for attempt in 12:
		var i := rng.randi_range(0, pos.size() - 1)
		if not roof[i] and (near == Vector3.INF or pos[i].distance_to(near) <= radius):
			return i
	return nearest_node(near if near != Vector3.INF else Vector3.ZERO)


## How many separate pieces the street graph falls into; a good city has 1.
func islands() -> int:
	var seen := {}
	var n := 0
	for i in pos.size():
		if roof[i] or seen.has(i):
			continue
		n += 1
		var todo: Array[int] = [i]
		seen[i] = true
		while not todo.is_empty():
			var at: int = todo.pop_back()
			for e in links[at]:
				var o := other_end(e, at)
				if kind[e] == Kind.STREET and not seen.has(o):
					seen[o] = true
					todo.append(o)
	return n


func _entry(p: Vector3, roofs: bool) -> Dictionary:
	var near := nearest_on(p)
	if roofs:
		var up := nearest_on(p, true)
		if up.dist < near.dist:
			near = up
	var e: int = near.edge
	if e < 0:
		return {"node": nearest_node(p), "edge": -1}
	var a := edge_a[e]
	var b := edge_b[e]
	return {"node": a if pos[a].distance_squared_to(p) <= pos[b].distance_squared_to(p) else b, "edge": e}


func _closer(e: int, p: Vector3, best: Dictionary) -> void:
	var q := Geometry3D.get_closest_point_to_segment(p, pos[edge_a[e]], pos[edge_b[e]])
	var d := q.distance_to(p)
	if d < best.dist:
		best.edge = e
		best.pos = q
		best.dist = d


func _link(a: int, b: int, w: float, k: int) -> int:
	var old := edge_between(a, b)
	if old >= 0:
		return old
	var e := edge_a.size()
	edge_a.append(a)
	edge_b.append(b)
	width.append(w)
	kind.append(k)
	links[a].append(e)
	links[b].append(e)
	_all.connect_points(a, b)
	if k == Kind.STREET:
		_streets.connect_points(a, b)
	if k != Kind.CLIMB:
		var steps := maxi(1, ceili(pos[a].distance_to(pos[b]) / (CELL * 0.5)))
		var seen := {}
		for i in steps + 1:
			var c := _cell(pos[a].lerp(pos[b], float(i) / steps))
			if not seen.has(c):
				seen[c] = true
				var list: PackedInt32Array = _cells.get(c, PackedInt32Array())
				list.append(e)
				_cells[c] = list
	return e


func _width_of(a: int, b: int) -> float:
	var e := edge_between(a, b)
	return width[e] if e >= 0 else 1.0


func _valid(a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and a != b and a < pos.size() and b < pos.size()


func _index(key: Variant) -> int:
	return key if key is int else int(ids.get(StringName(str(key)), -1))


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


static func _vec(v: Variant) -> Vector3:
	return v if v is Vector3 else Vector3(v[0], v[1], v[2])
