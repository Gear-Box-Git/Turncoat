class_name MissionWays
extends RefCounted
## Works out by which way somebody got in: every way has signs (its `gate`),
## each noted in runner.gates with the time it came true.

## Seconds of walking beside a party before it counts as going in with them:
## passing them, or reading where they have stopped, is not.
const IN_STEP := 4.0

var r: MissionRunner


func _init(runner: MissionRunner) -> void:
	r = runner


func watch() -> void:
	if r.way != "":
		return
	var walked := "walked/" + r.cast.beside
	if r.cast.beside != "" and (r.player.velocity * Vector3(1, 0, 1)).length() > 0.3:
		r.gates[walked] = r.gates.get(walked, 0.0) + r.get_physics_process_delta_time()
	for e: Dictionary in r.def.routes:
		for i in e.gate.size():
			var g: Dictionary = e.gate[i]
			if g.has("party") and r.cast.beside == g.party and r.gates.get(walked, 0.0) >= IN_STEP:
				r.gates["%s/%d" % [e.id, i]] = r.time
			if g.has("at") and r.player.state in [&"ground", &"balance"] and r._near(r.place(g.at), g.get("r", 2.5), g.get("dy", 1.8)):
				r.gates["%s/%d" % [e.id, i]] = r.time


func mark(key: String, ok: Callable) -> void:
	for e: Dictionary in r.def.routes:
		for i in e.gate.size():
			if e.gate[i].has(key) and ok.call(e.gate[i]):
				r.gates["%s/%d" % [e.id, i]] = r.time


func cut(cloth: Node3D) -> void:
	mark("cut", func(g: Dictionary) -> bool: return r.place(g.cut).distance_to(cloth.global_position) < float(g.get("r", 5.0)))


## The way whose last sign was the most recent.
func best() -> String:
	var name := ""
	var best_t := -1.0
	for e: Dictionary in r.def.routes:
		var ok := true
		var t := 0.0
		for i in e.gate.size():
			var g: Dictionary = e.gate[i]
			if g.has("dye"):
				ok = ok and r.player.coat.dye == int(g.dye)
			elif g.has("carry"):
				ok = ok and r.player.carrying == StringName(g.carry)
				t = r.time + 0.02
			elif g.has("blend"):
				ok = ok and r.player.is_blending()
			else:
				var k := "%s/%d" % [e.id, i]
				ok = ok and r.gates.has(k)
				t = maxf(t, float(g.get("weight", 0.0)) + r.gates.get(k, 0.0) + (0.0 if g.has("at") or g.has("party") else 20.0)) # what was done says more than where one stood
		if ok and t > best_t:
			best_t = t
			name = e.id
	return name
