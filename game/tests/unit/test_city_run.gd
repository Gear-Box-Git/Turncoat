extends TestCase
## The real runner on the real roofs. Slow, so only a few routes.

var _at := Vector3.ZERO ## where the last run ended


func _run(c: City, from: Vector3, steps: Array, seconds: float) -> BotDriver:
	var p := Player.new() if not ResourceLoader.exists("res://player/player.tscn") else (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	c.add_child(p)
	p.warp(Transform3D(Basis(), from))
	var bot := BotDriver.along(steps)
	bot.max_falls = 0
	p.driver = bot
	for i in int(seconds * 60):
		if bot.done:
			break
		await get_tree().physics_frame
	_at = p.global_position
	p.queue_free()
	await get_tree().physics_frame
	return bot


func test_swing_lines_carry_a_runner_over_the_street() -> void:
	var c := City.build({"backdrop": false})
	add_child(c)
	await get_tree().physics_frame
	for l in c.layouts:
		for e: Dictionary in l.lines:
			if not e.has("swing"):
				continue
			var a := c._building(e.swing[0])
			var b := c._building(e.swing[1])
			var mid: Vector3 = (e.a + e.b) * 0.5
			var way := (e.b - e.a as Vector3).cross(Vector3.UP).normalized()
			if way.dot(b.pos - a.pos) < 0.0:
				way = -way
			var y := CityBuilding.height(a)
			var start := mid - way * 7.6
			var end := mid + way * 6.2
			start.y = y + (0.1 if a.roof == "flat" else 2.6)
			end.y = CityBuilding.height(b) + (0.0 if b.roof == "flat" else 1.0)
			var bot := await _run(c, start, [{"to": end, "via": "swing", "at": mid, "pace": "sprint", "radius": 5.2}], 12.0)
			var there := _at.y > CityBuilding.height(b) - 0.2 and CityGraph.rect_of(b).grow(0.5).has_point(Vector2(_at.x, _at.z))
			check(bot.is_ok() or there, "%s to %s: %s" % [e.swing[0], e.swing[1], bot.report()])
	c.queue_free()


func test_every_climb_leads_to_its_roof() -> void:
	var c := City.build({"backdrop": false})
	add_child(c)
	await get_tree().physics_frame
	var bad: Array[String] = []
	var n := 0
	for l in c.layouts:
		for e: Dictionary in l.climbs:
			if not e.has("building"):
				continue
			var b := c._building(e.building)
			var out := LayoutKit.normal(e.side)
			var top := Vector3(e.pos.x, CityBuilding.height(b) + (0.0 if b.roof == "flat" else 0.9), e.pos.z) - out * 1.7
			var foot: Vector3 = e.pos + out * 1.0 + Vector3.UP * 0.1
			if e.pos.y > 0.5: # these start from a beam or another roof
				foot += out * 0.6 + Vector3.UP * 0.75
			var bot := await _run(c, foot, [{"to": top, "via": "climb", "radius": 1.4}], 14.0)
			n += 1
			var there := _at.y > CityBuilding.height(b) - 0.2 and CityGraph.rect_of(b).has_point(Vector2(_at.x, _at.z))
			if not bot.is_ok() and not there:
				bad.append("%s side %d at %s: %s" % [e.building, e.side, e.pos, bot.report()])
	check(n > 30, "climbs tried %d" % n)
	check(bad.is_empty(), "%d of %d failed\n     %s" % [bad.size(), n, "\n     ".join(bad)])
	c.queue_free()


## From a flat roof a house one floor up looks within reach, so a jump must get there, or a
## beam must lead to it.
func test_one_floor_up_has_a_way() -> void:
	var c := City.build({"backdrop": false})
	add_child(c)
	await get_tree().physics_frame
	var beams := {}
	for l in c.layouts:
		for e: Dictionary in l.beams:
			if e.has("links"):
				beams["%s>%s" % [e.links[0], e.links[1]]] = true
				beams["%s>%s" % [e.links[1], e.links[0]]] = true
	var bad: Array[String] = []
	var n := 0
	for k in c.roof_links:
		var up: bool = k.rise > 0.0
		var a := c._building(k.a if up else k.b)
		var b := c._building(k.b if up else k.a)
		if k.kind != "jump" or absf(k.rise) <= 1.2 or a.roof != "flat" or a.quarter not in [Quarter.YELLOW, Quarter.RED]:
			continue
		n += 1
		if beams.has("%s>%s" % [a.id, b.id]):
			continue
		var ok := false
		for f: float in [0.5, 0.25, 0.75, 0.12, 0.88]:
			ok = ok or await _jumps(c, a, b, k.gap, f)
		if not ok:
			bad.append("%s to %s" % [a.id, b.id])
	check(n >= 10, "pairs found %d" % n)
	check(bad.is_empty(), "neither a jump nor a beam: " + ", ".join(bad))
	c.queue_free()


## One jump from roof a to roof b, `f` of the way along the side they share.
func _jumps(c: City, a: Dictionary, b: Dictionary, gap: float, f: float) -> bool:
	var ra := CityGraph.rect_of(a)
	var rb := CityGraph.rect_of(b)
	var ew := ra.end.x <= rb.position.x + 0.01 or rb.end.x <= ra.position.x + 0.01
	var lo := maxf(ra.position.y, rb.position.y) if ew else maxf(ra.position.x, rb.position.x)
	var hi := minf(ra.end.y, rb.end.y) if ew else minf(ra.end.x, rb.end.x)
	var way := (Vector3.RIGHT if ew else Vector3.BACK) * signf(b.pos.x - a.pos.x if ew else b.pos.z - a.pos.z)
	var v := lerpf(lo, hi, f)
	var edge := Vector3((ra.end.x if way.x > 0 else ra.position.x) if ew else v, CityBuilding.height(a) + 0.1, v if ew else (ra.end.y if way.z > 0 else ra.position.y))
	var top := CityBuilding.height(b)
	await _run(c, edge - way * 4.5, [{"to": edge + way * (gap + 1.6) + Vector3.UP * (top - CityBuilding.height(a)), "via": "jump", "pace": "sprint", "radius": 2.0}], 5.0)
	return _at.y > top - 0.3 and rb.grow(0.5).has_point(Vector2(_at.x, _at.z))


func test_alleys_can_be_jumped() -> void:
	var c := City.build({"backdrop": false})
	add_child(c)
	await get_tree().physics_frame
	var bad: Array[String] = []
	var n := 0
	for k in c.roof_links:
		var a := c._building(k.a)
		var b := c._building(k.b)
		if k.kind != "jump" or absf(k.rise) > 1.2 or a.roof != "flat":
			continue
		var ra := CityGraph.rect_of(a)
		var rb := CityGraph.rect_of(b)
		var ew := ra.end.x <= rb.position.x + 0.01 or rb.end.x <= ra.position.x + 0.01
		var lo := maxf(ra.position.y, rb.position.y) if ew else maxf(ra.position.x, rb.position.x)
		var hi := minf(ra.end.y, rb.end.y) if ew else minf(ra.end.x, rb.end.x)
		var way := (Vector3.RIGHT if ew else Vector3.BACK) * signf(b.pos.x - a.pos.x if ew else b.pos.z - a.pos.z)
		n += 1
		var ok := false
		var why := ""
		for f: float in [0.5, 0.25, 0.75]: # somebody may have put a chimney in the first lane
			var v := lerpf(lo, hi, f)
			var edge := Vector3((ra.end.x if way.x > 0 else ra.position.x) if ew else v, CityBuilding.height(a) + 0.1, v if ew else (ra.end.y if way.z > 0 else ra.position.y))
			var bot := await _run(c, edge - way * 5.0, [{"to": edge + way * (k.gap + 1.6), "via": "jump", "pace": "sprint", "radius": 2.0}], 7.0)
			ok = bot.is_ok() or (_at.y > CityBuilding.height(b) - 0.3 and rb.has_point(Vector2(_at.x, _at.z)))
			if ok:
				break
			why = bot.report()
		if not ok:
			bad.append("%s to %s, %.1f m, rise %.1f: %s" % [k.a, k.b, k.gap, k.rise, why])
	check(n >= 10, "jumps tried %d" % n)
	check(bad.is_empty(), "%d of %d failed\n     %s" % [bad.size(), n, "\n     ".join(bad)])
	c.queue_free()


func test_interiors_can_be_walked() -> void:
	var c := City.build({"backdrop": false})
	add_child(c)
	await get_tree().physics_frame
	var dome := Vector3(-8, 0, 8)
	var up: Array = [{"to": c.marker("dome_hall").origin}]
	for k in range(1, 16):
		var y := CityDome.H1 * clampf((k - CityDome.STAIR0) / (CityDome.STAIR1 - CityDome.STAIR0), 0.0, 1.0)
		up.append({"to": dome + CityDome.at_facet(k, 7.35, y)})
	up.append({"to": dome + CityDome.at_facet(17, 6.0, CityDome.H1)})
	up.append({"to": dome + CityDome.at_facet(21, 5.0, CityDome.H1)})
	up.append({"to": c.marker("purple_room").origin})
	var bot := await _run(c, c.marker("dome_door").origin, up, 40.0)
	check(bot.is_ok(), "Red Dome stair: " + bot.report())
	bot = await _run(c, Vector3(-71, 0.1, 68.4), [{"to": Vector3(-71, 0, 65.0)}, {"to": c.marker("jail").origin}], 10.0)
	check(bot.is_ok(), "jail: " + bot.report())
	bot = await _run(c, Vector3(59.5, 0.1, 42.0), [{"to": Vector3(63.6, 0, 41.7)}, {"to": c.marker("market_house").origin, "radius": 1.0}], 12.0)
	check(bot.is_ok(), "market house: " + bot.report())
	bot = await _run(c, c.marker("glasshouse_door").origin, [{"to": c.marker("glasshouse").origin}, {"to": c.marker("glasshouse_back").origin}], 15.0)
	check(bot.is_ok(), "glasshouse: " + bot.report())
	c.queue_free()
