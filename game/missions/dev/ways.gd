extends SceneTree
## Finds the way up to every goal above the street, for ways_up.gd: where the
## climbs and jumps begin on the quickest way from the ground.
##   godot --headless --path game --fixed-fps 60 -s res://missions/dev/ways.gd -- <job:day> ...


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		var t: Node = load("res://tests/sim/test_mission_base.gd").new()
		root.add_child(t)
		var p: Node3D = await t.begin(a.get_slice(":", 0), int(a.get_slice(":", 1)), "")
		var planner: RefCounted = load("res://missions/nav/route_planner.gd").new(p.city)
		planner.nav.ignore(p.moving_bodies())
		var goals := _goals(p.runner)
		for g: String in goals:
			var at: Vector3 = goals[g]
			if at.y > 4.0:
				print("%s %s %s: %s" % [a, g, at.snappedf(0.1), _way(planner, at)])
		await t.end(p)
		t.queue_free()
	quit()


func _goals(r: Node) -> Dictionary:
	var out := {}
	for s: Dictionary in r.def.stages:
		if s.type == "scout":
			for i: int in s.at.size():
				out["%s/%d" % [s.id, i]] = r.place(s.at[i])
		elif s.type == "reach":
			out[s.id] = r.place(s.at[0] if s.at is Array else s.at)
		for id: String in s.get("of", [s.get("thing", "")]):
			if r.things.has(id):
				out[id] = r.place(r.thing(id).data.get("stand", r.thing(id).global_position))
	return out


## The best of eight starts round about.
func _way(planner: RefCounted, to: Vector3) -> Array:
	var least := INF
	var out := []
	for k in 8:
		var n: int = planner.nav.nearest(Vector3(to.x, 0, to.z) + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8) * 24.0, 0.8, 6)
		if n < 0:
			continue
		var last: Vector3 = planner.nav.pos(n)
		var plan: Dictionary = planner.to_point(last, to, {"dy": 1.6, "reach": 2})
		if not plan.ok or plan.seconds >= least:
			continue
		least = plan.seconds
		out = []
		for s: Dictionary in plan.steps:
			if s.get("via", "") in ["climb", "jump", "swing"]:
				out.append([s.via, last.snappedf(0.1)])
			last = s.to
	return out
