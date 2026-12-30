extends TestCase
## The layout data on its own: no scene, no rendering.

var _all: Array[Dictionary] = []


func _load() -> void:
	for n: String in City.LAYOUTS:
		_all.append((load("res://world/layouts/%s.gd" % n) as GDScript).call(&"data"))


func _gather(key: String) -> Array:
	var out := []
	for l in _all:
		out.append_array(l[key])
	return out


func test_buildings_are_sound() -> void:
	_load()
	var ids := {}
	var all := _gather("buildings")
	check(all.size() > 90, "a dense city, got %d" % all.size())
	for b: Dictionary in all:
		check(not ids.has(b.id), "building id twice: %s" % b.id)
		ids[b.id] = true
		check(b.floors >= 1 and b.size.x >= 3.0 and b.size.y >= 3.0, "odd size: %s" % b.id)
	for i in all.size():
		for j in range(i + 1, all.size()):
			var r := CityGraph.rect_of(all[i]).intersection(CityGraph.rect_of(all[j]))
			check(r.size.x < 0.05 or r.size.y < 0.05, "%s overlaps %s by %s" % [all[i].id, all[j].id, r.size])
	for b: Dictionary in _gather("beams"):
		for id: String in b.get("links", []):
			check(ids.has(id), "beam to unknown building %s" % id)


func test_streets_join_and_stay_out_of_walls() -> void:
	_load()
	var g := CityGraph.streets(_all)
	eq(g.islands(), 1, "street islands")
	check(g.node_count() > 120, "nodes %d" % g.node_count())
	var rects := {}
	for b: Dictionary in _gather("buildings"):
		if not b.get("open", false) and int(b.get("hollow", 0)) == 0:
			rects[b.id] = CityGraph.rect_of(b).grow(-0.05)
	for l in _all:
		for s: Dictionary in l.streets:
			for i in (s.points as Array).size() - 1:
				var a: Vector2 = s.points[i]
				var b: Vector2 = s.points[i + 1]
				var n := ceili(a.distance_to(b) / 0.4)
				for k in n + 1:
					var p := a.lerp(b, float(k) / n)
					for id: String in rects:
						if (rects[id] as Rect2).has_point(p):
							check(false, "street %s-%s runs through %s" % [a, b, id])
							break
	for f: Dictionary in _gather("flows"):
		check(g.nearest_node(f.from) >= 0 and g.nearest_node(f.to) >= 0, "flow off the graph")


func test_every_quarter_can_be_climbed_and_crossed() -> void:
	_load()
	var links := CityGraph.roofs(CityGraph.streets(_all), _all)
	for n in range(1, _all.size()):
		var l := _all[n]
		var name: String = City.LAYOUTS[n]
		var up := (l.climbs as Array).filter(func(c: Dictionary) -> bool: return c.pos.y < 0.5 and c.has("building"))
		check(up.size() >= 3, "%s: %d ways up" % [name, up.size()])
		check(l.perches.size() >= 2, "%s: %d perches" % [name, l.perches.size()])
		check(l.lines.size() >= 5, "%s: %d lines" % [name, l.lines.size()])
		# roofs reachable from the climbs, by walking, jumping, beams and lines
		var near := {}
		for b: Dictionary in l.buildings:
			near[b.id] = []
		for k in links:
			if near.has(k.a) and near.has(k.b):
				near[k.a].append(k.b)
				near[k.b].append(k.a)
				if k.kind == "jump":
					check(k.gap <= 4.6, "%s-%s jump of %.1f" % [k.a, k.b, k.gap])
		var seen := {}
		var todo: Array = up.map(func(c: Dictionary) -> String: return c.building)
		while not todo.is_empty():
			var id: String = todo.pop_back()
			if seen.has(id) or not near.has(id):
				continue
			seen[id] = true
			todo.append_array(near[id])
		check(seen.size() >= near.size() * 0.75, "%s: only %d of %d roofs reached without a line; missing %s" % [name, seen.size(), near.size(),
			near.keys().filter(func(x: String) -> bool: return not seen.has(x))])


func test_lines_start_and_end_on_something() -> void:
	_load()
	var rects := []
	for b: Dictionary in _gather("buildings"):
		rects.append([CityGraph.rect_of(b).grow(0.7), CityBuilding.ridge_height(b) + 4.0])
	var poles := _gather("props").filter(func(p: Dictionary) -> bool: return p.kind in ["pole", "mast", "lamp_post", "crane", "ship"])
	for l: Dictionary in _gather("lines"):
		for p: Vector3 in [l.a, l.b]:
			var held := rects.any(func(r: Array) -> bool: return (r[0] as Rect2).has_point(Vector2(p.x, p.z)) and p.y <= r[1]) \
				or poles.any(func(q: Dictionary) -> bool: return Vector2(q.pos.x - p.x, q.pos.z - p.z).length() < 1.5)
			for t: Dictionary in _gather("beams") + _gather("spars"):
				held = held or Geometry3D.get_closest_point_to_segment(p, t.a, t.b).distance_to(p) < 0.2
			check(held, "line end hangs in the air at %s" % p)
		for c: Dictionary in l.cloths:
			check(c.w > 0.8 and c.dye in Dye.PRIMARIES + [Dye.GREEN, Dye.NONE, Dye.ORANGE, Dye.PURPLE], "sheet too narrow on %s" % l.a)
