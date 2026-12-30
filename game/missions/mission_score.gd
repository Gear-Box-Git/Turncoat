class_name MissionScore
extends RefCounted
## What a finished job leaves behind in the save, and what the results show.


static func note(r: MissionRunner) -> Dictionary:
	var route := MissionDef.route(r.def, r.way)
	var key := str(r.day.name)
	var before := float(Save.data.jobs.get(r.def.id, {}).get("best", {}).get(key, 0.0))
	var first: bool = not JobBook.is_done(r.def.id)
	var better := Save.record_job(r.def.id, key, r.time, r.unseen, r.way)
	var news: Array[String] = []
	var i := MissionDef.IDS.find(r.def.id)
	Save.data.unlocked = maxi(Save.data.unlocked, mini(i + 2, Save.JOBS))
	if r.def.get("tool", "") != "" and not Save.data.tools.has(r.def.tool):
		Save.data.tools.append(r.def.tool)
		news.append(r.def.reward)
	if first and i + 1 < MissionDef.IDS.size():
		var next := MissionDef.find(MissionDef.IDS[i + 1])
		if not next.is_empty():
			news.append("New job: %s" % next.title)
	if r.moment_count() > 0:
		news.append("Small things found: %d of %d" % [r.moments.size(), r.moment_count()])
	if int(r.def.get("letter", -1)) >= 0 and not Save.data.delivered.has(r.def.id):
		Save.data.delivered.append(r.def.id)
	Save.data.checkpoint = {}
	Save.save_game()
	Events.mission_event.emit(&"job_complete", {"job": r.def.id})
	return {"job_id": r.def.id, "day": key, "time": r.time, "best_before": before, "improved": better, "unseen": r.unseen,
		"route": route.get("name", "Your own"), "delivered": int(r.def.get("letter", -1)) >= 0, "unlocked": news}
