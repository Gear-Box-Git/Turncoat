extends Node
## Plays jobs with the ClumsyPlayer and writes one line of JSON per run.
##   godot --headless --fixed-fps 60 --path game res://tests/grey/clumsy_run.tscn --
##       --out=/tmp/a.jsonl [--jobs=first_wash,high_wind] [--days=0] [--skills=new,used]
##       [--seeds=1,2] [--routes=front] [--shard=0/4] [--limit=600] [--trace] [--difficulty=0..2]
## With --first=bold,careful,climber it is a FirstTimer who plays instead, once
## per job, day, temper and seed; routes do not matter then.
## Sum up with tools/feel/clumsy.py. Seeds repeat exactly.

var _opt := {"out": "user://clumsy.jsonl", "jobs": "", "days": "0", "skills": "new,used", "seeds": "1,2", "routes": "", "shard": "0/1", "limit": "600"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Save.dir = "user://clumsy_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Save.dir)
	Save.data = Save.FRESH.duplicate(true)
	Game.mode = Game.Mode.STORY
	Settings.values = Settings.DEFAULTS.duplicate(true)
	Settings.values["difficulty"] = int(_opt.get("difficulty", 1))
	if _opt.has("first"):
		_opt.skills = _opt.first
	var f := FileAccess.open(_opt.out, FileAccess.WRITE)
	var i := -1
	for def: Dictionary in MissionDef.all():
		if _opt.jobs != "" and not def.id in str(_opt.jobs).split(","):
			continue
		for day: String in str(_opt.days).split(","):
			for way: Dictionary in def.routes:
				if _opt.routes != "" and not way.id in str(_opt.routes).split(","):
					continue
				if _opt.has("first") and way != def.routes[0]:
					continue
				for skill: String in str(_opt.skills).split(","):
					for s: String in str(_opt.seeds).split(","):
						i += 1
						if i % int(str(_opt.shard).get_slice("/", 1)) != int(str(_opt.shard).get_slice("/", 0)):
							continue
						f.store_line(JSON.stringify(await _play(def.id, int(day), way.id, skill, int(s))))
						f.flush()
	for n in DirAccess.get_files_at(Save.dir):
		DirAccess.remove_absolute(Save.dir.path_join(n))
	DirAccess.remove_absolute(Save.dir)
	get_tree().quit()


func _play(job: String, day: int, route: String, skill: String, seed_: int) -> Dictionary:
	seed(seed_)
	var p := Play.new()
	p.cfg = {"job": job, "day": day, "light": true, "quiet": true, "seed": seed_}
	add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	var c: ClumsyPlayer = FirstTimer.begin(p, StringName(skill), seed_) if _opt.has("first") else ClumsyPlayer.make(p, route, StringName(skill), seed_)
	p.bot = c
	p.player.driver = c
	while not p.runner.finished and c.gave_up == "" and p.runner.time < float(_opt.limit):
		await get_tree().physics_frame
	var out := {"job": job, "day": day, "route": route, "skill": skill, "seed": seed_, "done": p.runner.finished, "why": c.gave_up,
		"stage": p.runner.stage().get("id", "end"), "time": snappedf(p.runner.time, 0.1), "moving": snappedf(c.moving, 0.1), "idle": snappedf(c.idle, 0.1),
		"falls": c.fell.map(_plain), "catches": c.caught_at.map(_plain), "stuck": c.stuck.map(_plain),
		"leaps": c.leaps.values().map(_plain)}
	if c is FirstTimer:
		out.merge({"route": "first time", "way": p.runner.way, "stages": c.stages, "lost": c.lost.map(_plain), "told": c.told.map(_plain)}, true)
	print("%s day %d %s %s %d: %s %.0f s, moving %.0f, falls %d, caught %d, stuck %d" % [job, day, route, skill, seed_,
		"done" if out.done else "NOT DONE (%s %s)" % [out.stage, c.gave_up], out.time, out.moving, out.falls.size(), out.catches.size(), out.stuck.size()])
	if _opt.has("trace"):
		print("\n".join(c.trace))
	p.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return out


func _plain(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		var v: Variant = d[k]
		out[k] = [snappedf(v.x, 0.1), snappedf(v.y, 0.1), snappedf(v.z, 0.1)] if v is Vector3 else (snappedf(v, 0.1) if v is float else v)
	return out
