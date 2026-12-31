extends TestCase
## The three washing days of the Yellow and Red quarters and the square: what
## `variants` adds must be as sound as the quarter itself, and no two days alike.

const NAMES: Array[String] = ["square", "yellow", "red"]


func _day(n: String, i: int) -> Dictionary:
	var l: Dictionary = (load("res://world/layouts/%s.gd" % n) as GDScript).call(&"data")
	var v: Dictionary = l.variants.get(i, {})
	for key: String in v:
		check(l.has(key), "%s day %d adds unknown list %s" % [n, i, key])
		(l[key] as Array).append_array(v[key])
	return l


func test_every_day_is_its_own() -> void:
	for n in NAMES:
		var seen := {}
		for i in 3:
			var l: Dictionary = (load("res://world/layouts/%s.gd" % n) as GDScript).call(&"data")
			var v: Dictionary = l.variants.get(i, {})
			check(not v.is_empty(), "%s has nothing of its own on day %d" % [n, i])
			var h := hash(v)
			check(not seen.has(h), "%s: day %d repeats another" % [n, i])
			seen[h] = true
			if n != "square":
				for key: String in ["lines", "stalls", "spots"]:
					check(v.has(key), "%s day %d changes no %s" % [n, i, key])


func test_lines_of_the_day_hang_on_something() -> void:
	for i in 3:
		var all: Array[Dictionary] = []
		for n in NAMES:
			all.append(_day(n, i))
		var rects := []
		var poles := []
		var bars := []
		for l in all:
			for b: Dictionary in l.buildings:
				rects.append([CityGraph.rect_of(b).grow(0.7), CityBuilding.ridge_height(b) + 4.0])
			poles.append_array(l.props.filter(func(p: Dictionary) -> bool: return p.kind in ["pole", "lamp_post"]))
			bars.append_array(l.beams + l.spars)
		for l in all:
			for e: Dictionary in l.lines:
				for p: Vector3 in [e.a, e.b]:
					var held := rects.any(func(r: Array) -> bool: return (r[0] as Rect2).has_point(Vector2(p.x, p.z)) and p.y <= r[1]) \
						or poles.any(func(q: Dictionary) -> bool: return Vector2(q.pos.x - p.x, q.pos.z - p.z).length() < 1.5) \
						or bars.any(func(t: Dictionary) -> bool: return Geometry3D.get_closest_point_to_segment(p, t.a, t.b).distance_to(p) < 0.2)
					check(held, "day %d: line end hangs in the air at %s" % [i, p])
				for c: Dictionary in e.cloths:
					check(c.w > 0.8, "day %d: sheet too narrow at %s" % [i, e.a])


func test_streets_and_spots_stay_clear_every_day() -> void:
	for i in 3:
		var c := City.build({"index": i, "wash": [Dye.YELLOW, Dye.RED], "backdrop": false})
		add_child(c)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var space := c.get_world_3d().direct_space_state
		var ball := SphereShape3D.new()
		ball.radius = 0.28
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = ball
		q.collision_mask = 1
		eq(c.streets.islands() >= 1, true)
		for k in c.streets.node_count():
			var p := c.streets.pos[k]
			if c.streets.roof[k] or p.z < -26.0:
				continue
			q.transform = Transform3D(Basis(), p + Vector3.UP * 0.9)
			check(space.intersect_shape(q, 1).is_empty(), "day %d: street blocked at %s" % [i, p])
		var chest := PhysicsPointQueryParameters3D.new()
		chest.collision_mask = 1
		for e in c.streets.edge_count(): # people walk along these, and through whatever stands there
			if c.streets.kind[e] != StreetGraph.Kind.STREET:
				continue
			var a := c.streets.pos[c.streets.edge_a[e]]
			var b := c.streets.pos[c.streets.edge_b[e]]
			for k in 21:
				chest.position = a.lerp(b, k / 20.0) + Vector3.UP
				check(space.intersect_point(chest, 1).is_empty(), "day %d: something stands in the way at %s" % [i, chest.position])
		for s: Dictionary in c.spots():
			if s.quarter in [Quarter.YELLOW, Quarter.RED] and s.kind in ["stall", "sweep"]:
				q.transform = Transform3D(Basis(), s.pos + Vector3.UP * 0.9)
				check(space.intersect_shape(q, 1).is_empty(), "day %d: no room to stand for %s at %s" % [i, s.kind, s.pos])
		c.queue_free()
		await get_tree().physics_frame


## Each primary a day has hanging wet can be reached in both quarters or next door.
func test_red_and_yellow_hang_wet_at_home() -> void:
	for i in 3:
		for e: Array in [["yellow", Dye.YELLOW], ["red", Dye.RED]]:
			var n := 0
			for l: Dictionary in _day(e[0], i).lines:
				for c: Dictionary in l.cloths:
					n += int(c.dye == e[1] and i in c.get("days", []))
			check(n >= 4, "%s day %d: only %d sheets wet whatever the wash" % [e[0], i, n])


## Every ladder, trellis and net on a building starts where somebody can stand, be it a street, a
## roof or a beam, and ends where they can step off. A white strip on it promises as much.
func test_every_climb_can_be_climbed() -> void:
	for day in 3:
		var city := City.build({"index": day, "wash": [Dye.RED, Dye.YELLOW, Dye.BLUE], "weather": "clear", "backdrop": false})
		add_child(city)
		for i in 3:
			await get_tree().physics_frame
		var nav := CityNav.new(city)
		nav.refresh()
		var beams := []
		for l in city.layouts:
			beams.append_array(l.beams)
		for l in city.layouts:
			for e: Dictionary in l.climbs:
				if not e.has("building"):
					continue
				var b: Dictionary = city._building(e.building)
				var out := LayoutKit.normal(e.side)
				var foot: Vector3 = e.pos + out * 0.9
				var top_y := CityBuilding.height(b) + (0.0 if b.roof == "flat" else 0.9)
				var what := "%s of %s at %s, day %d" % [e.kind, e.building, e.pos, day]
				check(nav.nearest(foot, 1.0, 1) >= 0 or beams.any(func(t: Dictionary) -> bool:
					return Geometry3D.get_closest_point_to_segment(foot, t.a, t.b).distance_to(foot) < 1.6), "nowhere to stand under the " + what)
				check(nav.nearest(Vector3(e.pos.x, top_y, e.pos.z) - out * 1.7, 1.3, 2) >= 0, "nowhere to step off the " + what)
		city.queue_free()
		await get_tree().process_frame


## Each wall detail finds a stretch of wall clear of windows, doors, ladders and banners.
func test_every_wall_tale_has_room() -> void:
	for day in 3:
		WallTales.lost.clear()
		WallTales.drawn.clear()
		var city := City.build({"index": day, "wash": [Dye.RED], "weather": "clear", "backdrop": false})
		eq(WallTales.lost, [] as Array[String], "day %d: no room" % day)
		var seen := {}
		for wall: String in WallTales.drawn:
			var set_of: String = WallTales.drawn[wall]
			check(not seen.has(set_of), "day %d: %s and %s share their drawings: %s" % [day, wall, seen.get(set_of, ""), set_of])
			seen[set_of] = wall
		city.free()
