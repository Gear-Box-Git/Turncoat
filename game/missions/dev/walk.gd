extends SceneTree
## Walks jobs by bot without pictures and tells what happened, step by step.
##   godot --headless --path game --fixed-fps 60 -s res://missions/dev/walk.gd -- <job:day:route[:key=value...]> ...
## keys: newcomer=1  limit=<s, 400>  stage=<n>  difficulty=<0..2>  brief=1 (summary only)
##       live=1 (tells it as it happens)


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		var f := a.split(":")
		var o := {"limit": "400"}
		for kv in f.slice(3):
			o[kv.get_slice("=", 0)] = kv.get_slice("=", 1)
		root.get_node("Settings").values["difficulty"] = int(o.get("difficulty", "1"))
		root.get_node("Game").suspicion.reset()
		var t: Node = load("res://tests/sim/test_mission_base.gd").new()
		root.add_child(t)
		var log := PackedStringArray()
		var p: Node3D = await t.begin(f[0], int(f[1]), f[2], {"newcomer": o.has("newcomer")})
		var ev := root.get_node("Events")
		var note := func(s: String) -> void: log.append("%6.1f    * %s at %s, coat %s" % [p.runner.time, s, p.player.global_position.snappedf(0.1), load("res://core/dye.gd").label(p.player.coat.dye)])
		var links := [
			[ev.suspicion_changed, func(a0: int, b0: int) -> void: note.call("%s to %s" % [["calm", "noticed", "wanted", "washed"][a0], ["calm", "noticed", "wanted", "washed"][b0]])],
			[ev.player_caught, func() -> void: note.call("CAUGHT")],
			[ev.change_witnessed, func(n: Node3D, _d: int) -> void: note.call("seen changing by %s" % n.person_name)],
			[ev.coat_expired, func(_d: int) -> void: note.call("the dye ran out")],
			[ev.player_fell, func(_v: Vector3) -> void: note.call("fell")],
			[ev.bark, func(n: Node3D, s: String, k: String) -> void:
				if k == "shout" or n in p.runner.cast.people.values(): note.call("%s (%s): %s" % [n.person_name, k, s])],
		]
		for l: Array in links:
			l[0].connect(l[1])
		if o.has("stage"):
			p.runner.enter(int(o.stage))
		var told := 0
		while not p.runner.finished and p.bot.gave_up == "" and p.runner.time < float(o.limit) and p.runner.caught < 12:
			await physics_frame
			while o.has("live") and told < p.bot.trace.size():
				printerr(p.bot.trace[told])
				told += 1
		for l: Array in links:
			l[0].disconnect(l[1])
		log.append_array(p.bot.trace)
		var lines := Array(log)
		lines.sort_custom(func(x: String, y: String) -> bool: return float(x.left(6)) < float(y.left(6)))
		if not o.has("brief"):
			print("\n".join(lines))
		print("%s %s: %s, %.0f s, way %s, caught %d, moments %d, stage %s%s" % ["OK" if p.runner.finished and p.runner.way == f[2] else "BAD", a, "finished" if p.runner.finished else "not finished " + p.bot.gave_up,
				p.runner.time, p.runner.way, p.runner.caught, p.runner.moments.size(), p.runner.stage().get("id", "end"),
				", first run about %.1f min, standing %.0f s" % [p.bot.first_run() / 60.0, p.bot.stood] if o.has("newcomer") else ""])
		await t.end(p)
		t.queue_free()
		await process_frame
	quit()
