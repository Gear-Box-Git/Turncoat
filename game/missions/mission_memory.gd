class_name MissionMemory
extends RefCounted
## Safe points: what a job writes down as each stage begins, and how it is taken
## up again from there.


static func save_point(r: MissionRunner) -> void:
	write(r)
	Events.checkpoint.emit(Save.data.checkpoint)


## The same without a word about it, for an errand done within a stage.
static func write(r: MissionRunner) -> void:
	var at := r.player.last_safe if r.player.is_inside_tree() else Transform3D()
	Save.data.checkpoint = {"job": r.def.id, "day": Game.day_index, "mode": Game.mode, "stage": r.index, "at": at,
		"coat": r.player.coat.to_dict(), "suspicion": Game.suspicion.to_dict(), "time": r.time, "unseen": r.unseen, "caught": r.caught,
		"gates": r.gates.duplicate(), "way": r.way, "moments": r.moments.keys(), "noted": r.noted.keys(), "got": r.got.keys(), "carrying": String(r.player.carrying), "flags": r.flags.duplicate(),
		"tools": r.play.tools.to_dict() if r.play.tools != null else {}, "weather": r.city.weather.look}
	if Game.mode != Game.Mode.PRACTICE:
		Save.save_game()


static func resume(r: MissionRunner, c: Dictionary) -> void:
	r.time = c.get("time", 0.0)
	r.unseen = c.get("unseen", true)
	r.caught = c.get("caught", 0)
	r.gates = (c.get("gates", {}) as Dictionary).duplicate()
	r.way = c.get("way", "")
	r.flags = (c.get("flags", {}) as Dictionary).duplicate()
	r.moments.clear()
	for id: String in c.get("moments", []):
		r.moments[id] = true
	for k: Array in [["noted", r.noted], ["got", r.got]]:
		(k[1] as Dictionary).clear()
		for id: String in c.get(k[0], []):
			k[1][id] = true
	r.index = clampi(int(c.get("stage", 0)), 0, r.def.stages.size() - 1)
	for id: String in r.things:
		var t: MissionThing = r.things[id]
		t.renew()
		var was_goal: bool = r.def.stages.slice(0, r.index).any(func(s: Dictionary) -> bool: return s.get("thing", "") == id)
		if r.moments.has(id) or r.got.has(id) or was_goal:
			t.finish(not t.data.get("stays", false))
			t.done = not was_goal or not t.data.get("again", false) # what can be dropped can be fetched again
	for s: Dictionary in r.def.stages.slice(0, r.index):
		if s.type == "tail":
			r.cast.arrive(s.party)
	r.player.warp(c.at)
	r.player.coat.from_dict(c.get("coat", {}))
	r.player.carrying = StringName(str(c.get("carrying", "")))
	for id: String in r.things:
		if r.player.carrying != &"" and str(r.things[id].data.get("carry", "")) == String(r.player.carrying):
			r.hold_up(r.things[id])
			break
	Events.coat_changed.emit(r.player.coat.dye, r.player.coat.dye, false, r.player.global_position)
	Game.suspicion.reset()
	Game.suspicion.seen_changes = int(c.get("suspicion", {}).get("seen", 0))
	r.crowd.net.forget_all()
	r.crowd.immune_until = r.crowd.now + 3.0
	if r.play.tools != null:
		r.play.tools.from_dict(c.get("tools", {}))
	if c.get("weather", "") != "" and c.weather != r.city.weather.look:
		r.city.weather.change(c.weather, 0.5)
	if r.play.rig != null:
		r.play.rig.snap()
	r.enter(r.index, false)
