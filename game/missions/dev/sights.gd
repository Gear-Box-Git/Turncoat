extends SceneTree
## From which roofs can a job's sights be seen?
##   godot --headless --path game -s res://missions/dev/sights.gd -- <job:day> ...
## Prints the places the scout stage names, then the best roof spots there are
## (planned seconds from the start of the job).


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		var t: Node = load("res://tests/sim/test_mission_base.gd").new()
		root.add_child(t)
		var p: Node3D = await t.begin(a.get_slice(":", 0), int(a.get_slice(":", 1)), "")
		var r: Node = p.runner
		var sights: Array = r.todays("sights")
		print("%s: %s" % [a, sights.map(func(e: Dictionary) -> String: return e.id)])
		for s: Dictionary in r.def.stages:
			if s.type == "scout":
				for v: Variant in (s.at if s.at is Array else [s.at]):
					var at: Vector3 = r.place(v)
					print("  stage %s from %s: %s" % [s.id, at, _seen(r, at, sights)])
		var plan: RefCounted = load("res://missions/nav/route_planner.gd").new(p.city)
		plan.nav.refresh()
		var mid := Vector3.ZERO
		for e: Dictionary in sights:
			mid += r.place(e.at) / sights.size()
		var spots := []
		for x in range(int(mid.x) - 45, int(mid.x) + 46, 3):
			for z in range(int(mid.z) - 45, int(mid.z) + 46, 3):
				var ys: PackedFloat32Array = plan.nav.column(Vector2i(x, z))
				if ys.size() > 0 and ys[0] > 5.0:
					var seen := _seen(r, Vector3(x, ys[0], z), sights)
					if seen.size() > 0:
						spots.append([seen.size(), Vector3(x, ys[0], z), seen])
		spots.sort_custom(func(b: Array, c: Array) -> bool: return b[0] > c[0] if b[0] != c[0] else b[1].distance_to(mid) < c[1].distance_to(mid))
		var said := 0
		for s: Array in spots:
			var way: Dictionary = plan.to_point(p.player.global_position, s[1], {"dy": 1.7, "reach": 1})
			if way.ok:
				print("  %d from %s, %.0f s: %s" % [s[0], s[1].snappedf(0.1), way.seconds, s[2]])
				said += 1
			if said >= 14:
				break
		await t.end(p)
		t.queue_free()
		await process_frame
	quit()


func _seen(r: Node, at: Vector3, sights: Array) -> Array:
	return sights.filter(func(e: Dictionary) -> bool: return r.scout.can_see(at + Vector3.UP * 1.6, e)).map(func(e: Dictionary) -> String: return e.id)
