class_name CityLinks
extends RefCounted
## Adds what a grid cannot see to a CityNav: ladders, trellises, beams, lines to
## swing on, banners, and the ways through rooms that a layout lists by hand.


static func add(nav: CityNav, city: City) -> void:
	for l in city.layouts:
		for e: Dictionary in l.climbs:
			_climb(nav, city, e)
		for e: Dictionary in l.beams:
			_beam(nav, e.a, e.b)
		for e: Dictionary in l.lines:
			if e.has("swing"):
				_swing(nav, city, e)
		for p: Array in l.get("paths", []):
			path(nav, p)
	for c in city.cloths():
		if c is Banner:
			_banner(nav, c)
	path(nav, dome_stair())


## Up the stair inside the Red Dome.
static func dome_stair() -> Array:
	var at := Vector3(-8, 0, 8)
	var out: Array = [at + CityDome.at_facet(0, 11.5, 0), at + Vector3(0, 0.05, 6.4)]
	for k in range(1, 16):
		var y := CityDome.H1 * clampf((k - CityDome.STAIR0) / (CityDome.STAIR1 - CityDome.STAIR0), 0.0, 1.0)
		out.append(at + CityDome.at_facet(k, 7.35, y))
	out.append(at + CityDome.at_facet(17, 6.0, CityDome.H1))
	return out


static func path(nav: CityNav, pts: Array) -> void:
	var a := nav.nearest(pts[0], 1.0, 2)
	var b := nav.nearest(pts[-1], 1.0, 2)
	var len := 0.0
	for i in range(1, pts.size()):
		len += (pts[i] as Vector3).distance_to(pts[i - 1])
	nav.add_link(a, b, len / 4.2, "path", {"points": pts})
	var back := pts.duplicate()
	back.reverse()
	nav.add_link(b, a, len / 4.2, "path", {"points": back})


static func _climb(nav: CityNav, city: City, e: Dictionary) -> void:
	var b := city._building(e.building) if e.has("building") else {}
	var out := LayoutKit.normal(e.side)
	var top_y: float = e.pos.y + e.size.y
	if not b.is_empty():
		top_y = CityBuilding.height(b) + (0.0 if b.roof == "flat" else 0.9)
	var foot := nav.nearest(e.pos + out * 0.9, 1.0, 1)
	var top := nav.nearest(Vector3(e.pos.x, top_y, e.pos.z) - out * 1.7, 1.3, 2)
	var data := {"at": e.pos + out * 0.75, "radius": 1.4, "surface": true}
	if foot >= 0 or e.pos.y < 2.0:
		nav.add_link(foot, top, e.size.y / 2.6 + 1.2, "climb", data)
		return
	for l in city.layouts: # it starts from a beam in the air
		for t: Dictionary in l.beams:
			var on := Geometry3D.get_closest_point_to_segment(data.at, t.a, t.b)
			if absf(on.y - e.pos.y) > 1.6 or Vector2(on.x - data.at.x, on.z - data.at.z).length() > 1.2:
				continue
			for ends: Array in [[t.a, t.b], [t.b, t.a]]:
				var way := (ends[1] - ends[0] as Vector3).normalized()
				var from := _by(nav, ends[0] - way * 1.3)
				nav.add_link(from, top, e.size.y / 2.6 + 3.0 + on.distance_to(ends[0]) / 2.4, "climb", data.merged({"over": [ends[0] + way * 0.7, on]}))


static func _beam(nav: CityNav, a: Vector3, b: Vector3) -> void:
	var way := (b - a).normalized()
	if not on_to(nav, a, way) or not on_to(nav, b, -way):
		return
	var p := _by(nav, a - way * 1.3)
	var q := _by(nav, b + way * 1.3)
	nav.add_link(p, q, a.distance_to(b) / 2.4 + 0.8, "beam", {"a": a + way * 0.7, "b": b - way * 0.7})
	nav.add_link(q, p, a.distance_to(b) / 2.4 + 0.8, "beam", {"a": b - way * 0.7, "b": a + way * 0.7})


## Can one step on at this end? Some beams run into a blank wall.
static func on_to(nav: CityNav, end: Vector3, way: Vector3) -> bool:
	return nav.clear(end + way * 0.7 + Vector3.UP * 1.2, end - way * 1.3 + Vector3.UP * 1.2)


static func _by(nav: CityNav, p: Vector3) -> int:
	return nav.nearest(p - Vector3.UP * 0.4, 1.4, 1)


static func _swing(nav: CityNav, city: City, e: Dictionary) -> void:
	var a := city._building(e.swing[0])
	var b := city._building(e.swing[1])
	var mid: Vector3 = (e.a + e.b) * 0.5
	var way := (e.b - e.a as Vector3).cross(Vector3.UP).normalized()
	if way.dot(b.pos - a.pos) < 0.0:
		way = -way
	var from := mid - way * 7.6
	var to := mid + way * 6.2
	from.y = CityBuilding.height(a) + (0.1 if a.roof == "flat" else 2.6)
	to.y = CityBuilding.height(b) + (0.0 if b.roof == "flat" else 1.0)
	to.y = maxf(nav.floor_at(to + Vector3.UP * 2.0, 1.0, 4.0), to.y - 1.0)
	nav.add_link(nav.nearest(from, 1.6, 2), nav.nearest(to, 1.6, 2), 2.9, "swing",
			{"at": mid, "from": from, "to": to, "line": mid})


static func _banner(nav: CityNav, b: Banner) -> void:
	var hold := b.normal * 0.5
	if not nav.clear(b.top + hold - Vector3.UP, b.bottom + hold + Vector3.UP * 1.0):
		return # something in the way down
	var from := nav.nearest(b.top - b.normal * 1.5 - Vector3.UP * 0.5, 1.4, 1)
	var flat := b.normal
	flat.y = 0.0
	var foot := b.bottom + flat.normalized() * 1.6
	var to := nav.nearest(Vector3(foot.x, 0.0, foot.z), 1.4, 2)
	if b.bottom.y > 2.0: # ends on something above the street
		to = nav.nearest(Vector3(foot.x, 0.0, foot.z), 2.0, 2)
	nav.add_link(from, to, b.size.y / 6.0 + 1.0, "banner", {"at": b.top, "cloth": b})
