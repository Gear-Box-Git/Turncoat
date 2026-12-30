class_name NewcomerBot
extends RouteBot
## Plays a job as somebody might who has never seen it: hears people out, stands
## about thinking, looks at every sight, stops for the small things near by, and
## watches the guards before going in. `first_run()` turns that into an estimate
## of a person's first time: the bot never gets lost, never misses a jump and
## never turns round to look, so its moving counts three times. That factor is a
## guess until people have played: the number is for comparing jobs.

const LOST := 3.0
const STAGE := 5.0 ## reading the objective and looking about
const PLAN := 20.0 ## choosing a way in
const WATCH := 12.0 ## watching guards from near by
const BY_THE_WAY := 40.0 ## metres worth going for a small thing

var stood := 0.0 ## seconds spent on hearing, reading and thinking
var _think := 0.0


func first_run() -> float:
	return stood + (r.time - stood) * LOST


func _load_stage() -> void:
	super()
	var s := r.stage()
	_think = STAGE + (PLAN if s.get("main", false) else 0.0)
	var more := []
	for id: String in r.things:
		var t := r.thing(id)
		if t.data.get("moment", false) and t.enabled and not r.moments.has(id) and t.global_position.distance_to(r.player.global_position) < BY_THE_WAY:
			if not planner.to_point(r.player.global_position, r.place(t.data.get("stand", t.global_position)), {"most": 30.0, "dy": 2.0}).ok:
				continue
			more.append({"use": id})
	if s.get("main", false):
		more.append({"wait": WATCH})
	if s.has("clock"):
		more.clear()
	_goals = more + _goals


func fill(i: PlayerIntent, node: Node3D, dt: float) -> void:
	if r.index == _stage and not r.finished and (_think > 0.0 or r.talking()) and Game.suspicion.level < Suspicion.Level.WANTED and node.state == &"ground" and not _going:
		_think -= dt
		stood += dt
		i.dir = Vector3.ZERO
		i.run = false
		i.jump_held = false
		i.slide = false
		i.interact_held = false
		i.let_go = false
		return
	if r.stage().get("type", "") == "listen" and _gi >= _goals.size(): # hearing people out
		stood += dt
	elif _going and _gi < _goals.size() and (_goals[_gi].has("wait") or _goals[_gi].has("until") or _goals[_gi].has("scan")):
		stood += dt
	super(i, node, dt)
