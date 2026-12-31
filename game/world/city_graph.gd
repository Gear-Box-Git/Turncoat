class_name CityGraph
extends RefCounted
## Builds the street graph from centre lines, and the roof graph from the roofs.

const STEP := 8.0
const JUMP := 4.6 ## widest gap offered as a jump link, metres between walls
const CLIMB_UP := 3.4


## With `solids` the walkers' lines bend round wells, stalls and carts.
static func streets(layouts: Array, solids: CitySolids = null) -> StreetGraph:
	var segs: Array[Dictionary] = []
	for l: Dictionary in layouts:
		for s: Dictionary in l.streets:
			var pts: Array = s.points
			for i in pts.size() - 1:
				segs.append({"a": pts[i], "b": pts[i + 1], "w": s.width, "cuts": [0.0, 1.0]})
	for i in segs.size():
		for j in range(i + 1, segs.size()):
			_cross(segs[i], segs[j])
	var g := StreetGraph.new()
	var seen := {}
	for s in segs:
		var cuts: Array = s.cuts
		cuts.sort()
		var last := -1
		var last_t := 0.0
		var len: float = (s.a as Vector2).distance_to(s.b)
		for t: float in cuts:
			var n := maxi(1, ceili((t - last_t) * len / STEP)) if last >= 0 else 1
			for k in range(1, n + 1):
				var u := lerpf(last_t, t, float(k) / n)
				var p := (s.a as Vector2).lerp(s.b, u)
				var side := ((s.b as Vector2) - (s.a as Vector2)).normalized().orthogonal()
				var id := _node(g, seen, p, side, solids)
				if last >= 0 and id != last:
					_join(g, last, id, s.w, side, solids, 4)
				last = id
			last_t = t
	return g


static func _node(g: StreetGraph, seen: Dictionary, p: Vector2, side: Vector2, solids: CitySolids) -> int:
	var cell := Vector2i((p * 1.25).round())
	for x in range(-1, 2):
		for z in range(-1, 2):
			var old: Array = seen.get(cell + Vector2i(x, z), [])
			if not old.is_empty() and (old[1] as Vector2).distance_to(p) < 0.8:
				return old[0]
	var q := _aside(p, side, solids)
	var id := g.add_node(Vector3(q.x, 0, q.y))
	seen[cell] = [id, p]
	return id


## Nearest free place to p, looking along `side` first and then all round.
static func _aside(p: Vector2, side: Vector2, solids: CitySolids) -> Vector2:
	if solids == null or solids.clear(p):
		return p
	for i in range(1, 16):
		for turn: float in [0.0, PI, PI * 0.5, -PI * 0.5, PI * 0.25, -PI * 0.25, PI * 0.75, -PI * 0.75]:
			var q := p + side.rotated(turn) * i * 0.25
			if solids.clear(q):
				return q
	return p


static func _join(g: StreetGraph, a: int, b: int, w: float, side: Vector2, solids: CitySolids, depth: int) -> void:
	var p := Vector2(g.pos[a].x, g.pos[a].z)
	var q := Vector2(g.pos[b].x, g.pos[b].z)
	var n := ceili(p.distance_to(q) / 0.35)
	if solids != null and depth > 0:
		var first := -1
		var last := -1
		for i in range(1, n):
			if not solids.clear(p.lerp(q, float(i) / n), 0.32):
				first = i if first < 0 else first
				last = i
		if first >= 0:
			var m := _aside(p.lerp(q, (first + last) * 0.5 / n), side, solids)
			if m.distance_to(p) > 0.5 and m.distance_to(q) > 0.5:
				var mid := g.add_node(Vector3(m.x, 0, m.y))
				_join(g, a, mid, w, side, solids, depth - 1)
				_join(g, mid, b, w, side, solids, depth - 1)
				return
	g.add_edge(a, b, w)


static func _cross(s: Dictionary, o: Dictionary) -> void:
	var a: Vector2 = s.a
	var b: Vector2 = s.b
	var c: Vector2 = o.a
	var d: Vector2 = o.b
	var r := b - a
	var q := d - c
	var den := r.cross(q)
	if absf(den) < 0.001:
		return
	var t := (c - a).cross(q) / den
	var u := (c - a).cross(r) / den
	var et := 0.6 / r.length()
	var eu := 0.6 / q.length()
	if t > -et and t < 1 + et and u > -eu and u < 1 + eu:
		s.cuts.append(clampf(t, 0, 1))
		o.cuts.append(clampf(u, 0, 1))


## Adds roof nodes, beams and climbs to the street graph, and returns every
## roof-to-roof move a runner has: [{a, b, kind, gap, rise}] with building ids.
static func roofs(g: StreetGraph, layouts: Array, solids: CitySolids = null) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for l: Dictionary in layouts:
		for b: Dictionary in l.buildings:
			if b.get("backdrop", false):
				continue
			all.append(b)
			g.add_node(top_of(b), true, StringName("roof_" + b.id))
	var links: Array[Dictionary] = []
	for i in all.size():
		for j in range(i + 1, all.size()):
			var m := _between(all[i], all[j])
			if not m.is_empty():
				links.append(m)
				if m.kind == "walk":
					g.add_edge(g.ids[StringName("roof_" + m.a)], g.ids[StringName("roof_" + m.b)], 2.0)
	for l: Dictionary in layouts:
		for b: Dictionary in l.beams:
			if b.has("links"):
				var a := g.add_node(b.a, true)
				var c := g.add_node(b.b, true)
				g.add_edge(a, c, 0.6)
				g.add_edge(g.ids[StringName("roof_" + b.links[0])], a if _nearer(b, 0, l) else c, 1.5)
				g.add_edge(g.ids[StringName("roof_" + b.links[1])], c if _nearer(b, 0, l) else a, 1.5)
				links.append({"a": b.links[0], "b": b.links[1], "kind": "beam", "gap": (b.a as Vector3).distance_to(b.b), "rise": 0.0})
		for c: Dictionary in l.climbs:
			var n := LayoutKit.normal(c.side)
			var foot: Vector3 = c.pos + n * 0.5
			var near := g.nearest_node(foot)
			if c.pos.y < 0.5 and near >= 0 and c.has("building"):
				var a := g.add_node(foot)
				var way := Vector2(foot.x - g.pos[near].x, foot.z - g.pos[near].z)
				_join(g, near, a, 1.5, way.normalized().orthogonal(), solids, 4) # round the corner of the house, not through it
				var t := g.add_node(Vector3(c.pos.x, CityBuilding.height(_find(all, c.building)), c.pos.z) - n * 1.1, true)
				g.add_climb(a, t)
				g.add_edge(t, g.ids[StringName("roof_" + c.building)], 1.5)
	return links


static func _nearer(b: Dictionary, k: int, l: Dictionary) -> bool:
	for h: Dictionary in l.buildings:
		if h.id == b.links[k]:
			return (h.pos as Vector3).distance_squared_to(b.a) < (h.pos as Vector3).distance_squared_to(b.b)
	return true


static func _find(all: Array[Dictionary], id: String) -> Dictionary:
	for b in all:
		if b.id == id:
			return b
	return all[0]


static func top_of(b: Dictionary) -> Vector3:
	return Vector3(b.pos.x, CityBuilding.ridge_height(b), b.pos.z)


static func rect_of(b: Dictionary) -> Rect2:
	return Rect2(b.pos.x - b.size.x * 0.5, b.pos.z - b.size.y * 0.5, b.size.x, b.size.y)


static func _between(a: Dictionary, b: Dictionary) -> Dictionary:
	var ra := rect_of(a)
	var rb := rect_of(b)
	var dx := maxf(ra.position.x, rb.position.x) - minf(ra.end.x, rb.end.x)
	var dz := maxf(ra.position.y, rb.position.y) - minf(ra.end.y, rb.end.y)
	var gap := maxf(dx, dz)
	if gap > JUMP or minf(dx, dz) > -1.5:
		return {}
	var rise := CityBuilding.rim(b) - CityBuilding.rim(a)
	if absf(rise) > CLIMB_UP + 0.6:
		return {}
	var kind := "jump"
	if gap < 0.8:
		kind = "walk" if absf(rise) < 0.7 else "climb"
	return {"a": a.id, "b": b.id, "kind": kind, "gap": gap, "rise": rise}
