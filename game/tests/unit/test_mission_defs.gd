extends TestCase
## The ten jobs as data: places exist, there are three ways in and one of them
## needs no colour, and what has to be worn hangs wet somewhere every day.


func test_ten_jobs_in_order() -> void:
	eq(MissionDef.all().map(func(d: Dictionary) -> String: return d.id), MissionDef.IDS, "ids")
	for d: Dictionary in MissionDef.all():
		for k: String in ["title", "blurb", "start", "brief", "closing", "days", "stages", "routes", "letter", "tool"]:
			check(d.has(k), "%s has %s" % [d.id, k])
	var letters := MissionDef.all().map(func(d: Dictionary) -> int: return d.letter).filter(func(q: int) -> bool: return q >= 0)
	letters.sort()
	eq(letters, [0, 1, 2, 3], "each quarter gets its letter once")
	eq(MissionDef.all().filter(func(d: Dictionary) -> bool: return d.tool != "").map(func(d: Dictionary) -> String: return d.tool), ["flask", "hook", "wax"], "tools in order")


func test_three_days_that_differ() -> void:
	for d: Dictionary in MissionDef.all():
		eq(d.days.size(), 3, d.id)
		for i in 3:
			var day: Dictionary = d.days[i]
			check(not (day.wet as Array).is_empty(), "%s day %d hangs something wet" % [d.id, i])
			check(int(day.wardens) >= (6 if d.id in ["first_wash", "before_noon"] else 8) and int(day.wardens) <= 12, "%s day %d wardens" % [d.id, i])
			check(Weather.LOOKS.has(str(day.weather).to_lower()), "%s weather %s" % [d.id, day.weather])
			for j in i:
				var other: Dictionary = d.days[j]
				var same := 0
				for k: String in ["wet", "weather", "wind", "wardens", "patrols"]:
					same += int(day[k] == other[k])
				check(same <= 2, "%s days %d and %d are nearly the same" % [d.id, j, i])
				check(day.name != other.name, "%s day names" % d.id)


func test_three_ways_in_one_without_colour() -> void:
	for d: Dictionary in MissionDef.all():
		check(d.routes.size() >= 3, "%s ways" % d.id)
		check(d.routes.any(func(r: Dictionary) -> bool: return r.plain), "%s has a way without colour" % d.id)
		eq(d.stages.filter(func(s: Dictionary) -> bool: return s.get("main", false)).size(), 1, "%s main stage" % d.id)
		for r: Dictionary in d.routes:
			check(not r.gate.is_empty() and r.hint != "" and r.name != "", "%s %s" % [d.id, r.id])
			var dyed := (r.gate as Array).any(func(g: Dictionary) -> bool: return g.has("dye"))
			for id: String in r.bot:
				check(_stage(d, id), "%s %s: stage %s" % [d.id, r.id, id])
				for g: Dictionary in r.bot[id]:
					dyed = dyed or (g.has("dye") and _main(d, id)) # errands in the street are another matter
					if g.has("use") and g.use != "*":
						check(_thing(d, g.use), "%s %s uses %s" % [d.id, r.id, g.use])
					for k: String in ["until", "skip"]:
						if g.has(k) and not str(g[k]).begins_with("party:"):
							check(MissionDef.script_of(d.id).has_method(g[k]), "%s asks %s" % [d.id, g[k]])
			check(not (r.plain and dyed), "%s %s is called plain and needs a colour" % [d.id, r.id])


func test_stages_and_things_fit() -> void:
	for d: Dictionary in MissionDef.all():
		for s: Dictionary in d.stages:
			check(s.type in MissionDef.TYPES, "%s %s type" % [d.id, s.id])
			check(s.title != "" and s.text != "" and s.get("hint", "") != "", "%s %s words" % [d.id, s.id])
			for k: String in ["thing", "or"]:
				if s.has(k):
					check(_thing(d, s[k]), "%s %s wants %s" % [d.id, s.id, s[k]])
			for id: String in s.get("of", []):
				check(_thing(d, id), "%s %s wants %s" % [d.id, s.id, id])
			if s.type == "gather":
				for i in 3:
					var there := (s.of as Array).filter(func(id: String) -> bool: return d.things.any(func(t: Dictionary) -> bool: return t.id == id and i in t.get("days", [0, 1, 2]))).size()
					check(there >= int(s.get("need", 1)) and there > 0, "%s %s day %d has only %d" % [d.id, s.id, i, there])
			check((s.get("nudges", []) as Array).size() <= 3, "%s %s nudges" % [d.id, s.id])
		for t: Dictionary in d.things:
			check(t.text != "", "%s %s text" % [d.id, t.id])
			check(t.get("look", "") in ["", "brick"] or StringName(t.look) in CityKit.names(), "%s %s looks like nothing: %s" % [d.id, t.id, t.get("look", "")])
			if t.has("on"):
				for i in 3:
					if i in t.get("days", [0, 1, 2]):
						check(_there(d.people, t.on, i), "%s day %d: nobody called %s" % [d.id, i, t.on])
			if t.get("moment", false):
				check(t.get("found", "") != "" and not t.get("lines", []).is_empty(), "%s %s is worth finding" % [d.id, t.id])
		check(d.things.filter(func(t: Dictionary) -> bool: return t.get("moment", false)).size() >= 3, "%s small moments" % d.id)
		for z: Dictionary in d.zones:
			for i: int in z.get("days", [0, 1, 2]):
				check(_there(d.people, z.guard, i), "%s day %d: %s has no guard" % [d.id, i, z.id])


## Subtitles hold about two short lines.
## Whoever has a name looks the same in every job.
func test_one_name_one_figure() -> void:
	var seen := {}
	for d: Dictionary in MissionDef.all():
		for e: Dictionary in d.people + d.get("parties", []):
			if str(e.get("name", "")) in ["", "Warden", "Docker"] or not e.has("model"):
				continue
			var key := "%s as %s" % [e.name, e.model]
			check(seen.get(e.name, key) == key, "%s, but %s in %s" % [seen.get(e.name, ""), key, d.id])
			seen[e.name] = key


func test_lines_are_short() -> void:
	for d: Dictionary in MissionDef.all():
		var all: Array = d.brief + d.closing
		for e: Dictionary in d.stages:
			all = all + e.get("say", []) + e.get("lines", [])
		for e: Dictionary in d.things:
			all = all + e.get("lines", [])
		for l: Array in all:
			check(l.size() == 2 and str(l[1]).length() <= 110, "%s: too long: %s" % [d.id, l])


func test_places_exist_and_can_be_reached() -> void:
	for d: Dictionary in MissionDef.all():
		var c := City.build({"backdrop": false, "wash": d.days[0].wet, "wind": 0.0, "job": d.id, "index": 0})
		add_child(c)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var plan := RoutePlanner.new(c)
		check(c.has_marker(d.start), "%s start" % d.id)
		var from := c.marker(d.start).origin
		var spots := []
		for key: String in ["people", "things"]:
			for e: Dictionary in d.get(key, []):
				if e.has("at"):
					spots.append([e.id, e.get("stand", e.at), key == "things" and not e.has("stand")])
				if e.has("passage"):
					check(c.has_marker(e.passage), "%s comes out at %s" % [d.id, e.passage])
		for e: Dictionary in d.stages:
			for a: Variant in (e.at if e.get("at") is Array else [e.get("at")]):
				if a != null and str(e.type) != "listen":
					spots.append([e.id, a, false])
		for s: Array in spots:
			if s[1] is String and not c.has_marker(s[1]):
				check(false, "%s: no marker %s" % [d.id, s[1]])
				continue
			var at: Vector3 = s[1] if s[1] is Vector3 else c.marker(s[1]).origin
			if d.id == "swinging_crane" and s[0] == "manifest":
				continue # hangs on the crane
			var r := plan.to_point(from, at, {"dy": 2.0 if s[2] else 1.7, "reach": 2 if s[2] else 1})
			check(r.ok, "%s: %s at %s cannot be reached: %s" % [d.id, s[0], at, r.get("why", "")])
		for e: Dictionary in d.get("parties", []):
			for v: Variant in e.path:
				var at: Vector3 = v if v is Vector3 else c.marker(v).origin
				if at.y < 0.5:
					for b: Dictionary in c.buildings():
						if not b.has("hollow"):
							check(not Rect2(b.pos.x - b.size.x * 0.5, b.pos.z - b.size.y * 0.5, b.size.x, b.size.y).has_point(Vector2(at.x, at.z)), "%s: %s walk through %s" % [d.id, e.id, b.id])
		c.queue_free()
		await get_tree().process_frame


## What is to be found lies on things, not in them: a pen case inside a crate is
## within reach, and nobody would ever know.
func _in_the_open(c: City, d: Dictionary, day: int) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1
	for e: Dictionary in d.things:
		if not e.has("at") or str(e.get("look", "")) == "" or not day in e.get("days", [0, 1, 2]):
			continue
		var at: Vector3 = e.at if e.at is Vector3 else c.marker(e.at).origin
		q.position = at + Vector3.UP * 0.25
		check(c.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty(), "%s day %d: %s at %s is inside something" % [d.id, day, e.id, at])


## Every colour a way in asks for can be put on, on every day, from the start.
func test_needed_colours_hang_wet_every_day() -> void:
	for d: Dictionary in MissionDef.all():
		for i in 3:
			var c := City.build({"backdrop": false, "wash": d.days[i].wet, "wind": 0.0, "job": d.id, "index": i})
			add_child(c)
			await _in_the_open(c, d, i)
			await get_tree().physics_frame
			await get_tree().physics_frame
			var plan := RoutePlanner.new(c)
			for r: Dictionary in d.routes:
				for id: String in r.bot:
					for g: Dictionary in r.bot[id]:
						if g.has("dye"):
							var p := plan.to_dye(c.marker(d.start).origin, g.dye)
							check(p.ok and p.seconds < 90.0, "%s day %d: %s %s" % [d.id, i, Dye.label(g.dye), p.get("why", "is %.0f s away" % p.get("seconds", 0.0))])
			c.queue_free()
			await get_tree().process_frame


## The mixes are for the player to work out: no goal, brief or sign gives one away.
func test_no_mix_is_spelled_out() -> void:
	for d: Dictionary in MissionDef.all():
		var said := (d.brief as Array).map(func(l: Array) -> String: return l[1])
		for s: Dictionary in d.stages:
			said.append_array([s.title, s.text, s.get("hint", "")])
			said.append_array(s.get("say", []).map(func(l: Array) -> String: return l[1]))
			for n: Variant in (s.get("nudges", []) as Array).slice(0, 1):
				said.append(n[1] if n is Array else "")
		for t: String in said:
			var n := 0
			for c: String in ["red", "blue", "yellow"]:
				n += int(RegEx.create_from_string("(?i)\\b%s\\b" % c).search(t) != null)
			check(n < 2, "%s gives a mix away: %s" % [d.id, t])


## What a scout stage asks for can be seen from the roofs it names.
func test_the_way_up_is_known() -> void:
	for d: Dictionary in MissionDef.all():
		for s: Dictionary in d.stages:
			if s.get("main", false):
				continue # finding that way is the job
			var high := []
			if s.type == "scout":
				high.append_array(s.at)
			for t: Dictionary in d.things:
				if t.id == "chalk":
					continue # goes round on the crane
				if t.id == s.get("thing", "") or t.id in s.get("of", []):
					high.append(t.get("stand", t.get("at", "")))
			for at: Variant in high:
				if at is Vector3 and at.y > 6.0:
					check(not WaysUp.feet(at).is_empty(), "%s, %s: no way up to %s in ways_up.gd" % [d.id, s.id, at])
	var goal := Vector3(-74.0, 22.9, 26.4)
	eq(WaysUp.next(goal, Vector3(-60, 0, 30), false), Vector3(-77, 0, 12), "from the street: the trellis")
	eq(WaysUp.next(goal, Vector3(-77, 4, 12), true), Vector3(-73, 9.6, 12.6), "on it: the next ladder")
	eq(WaysUp.next(goal, Vector3(-60, 21, 30), false), goal, "up high: the goal")


func test_sights_can_be_seen() -> void:
	for d: Dictionary in MissionDef.all():
		for i in 3:
			for s: Dictionary in d.stages.filter(func(e: Dictionary) -> bool: return e.type == "scout" and i in e.get("days", [0, 1, 2])):
				var c := City.build({"backdrop": false, "wash": d.days[i].wet, "wind": 0.0, "job": d.id, "index": i})
				add_child(c)
				await get_tree().physics_frame
				await get_tree().physics_frame
				var r := MissionRunner.new()
				r.city = c
				r.player = Player.new()
				c.add_child(r.player)
				var seen := {}
				for a: Variant in (s.at if s.at is Array else [s.at]):
					var at := r.place(a)
					check(at.y > MissionScout.HIGH, "%s: %s is not high" % [d.id, at])
					var here := 0
					for e: Dictionary in d.sights:
						if e.id in s.sights and i in e.get("days", [0, 1, 2]) and r.scout.can_see(at + Vector3.UP * 1.6, e):
							seen[e.id] = true
							here += 1
					check(here > 0, "%s day %d: nothing to see from %s" % [d.id, i, at])
				check(seen.size() >= int(s.get("need", 2)), "%s day %d: only %s can be seen" % [d.id, i, seen.keys()])
				r.free()
				c.queue_free()
				await get_tree().process_frame


## Each combination of test_missions.gd is there, so a new way cannot be forgotten.
func test_every_combination_is_played() -> void:
	var names := (load("res://tests/sim/test_missions.gd") as GDScript).get_script_method_list().map(func(m: Dictionary) -> String: return m.name)
	for d: Dictionary in MissionDef.all():
		for r: Dictionary in d.routes:
			for i in 3:
				check("test_%s_%s_%d" % [d.id, r.id, i] in names, "%s %s %d is not tested" % [d.id, r.id, i])


func _stage(d: Dictionary, id: String) -> bool:
	return d.stages.any(func(s: Dictionary) -> bool: return s.id == id)


func _main(d: Dictionary, id: String) -> bool:
	return d.stages.any(func(s: Dictionary) -> bool: return s.id == id and s.get("main", false))


func _thing(d: Dictionary, id: String) -> bool:
	return d.things.any(func(t: Dictionary) -> bool: return t.id == id)


func _there(people: Array, id: String, day: int) -> bool:
	return people.any(func(p: Dictionary) -> bool: return p.id == id and day in p.get("days", [0, 1, 2]))
