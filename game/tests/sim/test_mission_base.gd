class_name MissionTest
extends TestCase
## What the job tests share: a day in the city without pictures, and a bot.

const LIMIT := 700.0 ## seconds of the game; a run is 40 to 150

var _dir := ""
var _data := {}
var _points: Array = []


func _ready() -> void:
	_dir = Save.dir
	_data = Save.data
	Save.dir = "user://test_missions_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Save.dir)
	Save.data = Save.FRESH.duplicate(true)
	Game.mode = Game.Mode.STORY


func _exit_tree() -> void:
	for f in DirAccess.get_files_at(Save.dir):
		DirAccess.remove_absolute(Save.dir.path_join(f))
	DirAccess.remove_absolute(Save.dir)
	Save.dir = _dir
	Save.data = _data


## `route` "" leaves Ilo standing where the job begins.
func begin(job: String, day: int, route: String, more := {}) -> Play:
	var p := Play.new()
	p.cfg = {"job": job, "day": day, "light": true, "quiet": true}.merged(more)
	if route != "":
		p.cfg.merge({"bot": true, "route": route})
	add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	eq(p.def.id, job, "the job loaded")
	return p


func until(p: Play, ok: Callable, limit: float) -> void:
	var t := p.runner.time
	while not ok.call() and p.runner.time - t < limit and not p.runner.finished:
		await get_tree().physics_frame


func seconds(s: float) -> void:
	for i in roundi(s * 60.0):
		await get_tree().physics_frame


func finish(p: Play, limit := LIMIT) -> void:
	while not p.runner.finished and p.bot.gave_up == "" and p.runner.time < limit and p.runner.caught < 12:
		await get_tree().physics_frame
	check(p.runner.finished, "not finished after %.0f s, caught %d: %s\n%s" % [p.runner.time, p.runner.caught, p.bot.gave_up, "\n".join(p.bot.trace.slice(-12))])


func end(p: Play) -> void:
	p.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func complete(job: String, day: int, route: String) -> void:
	var p := await begin(job, day, route)
	await finish(p)
	eq(p.runner.way, route, "the way the results name")
	check(JobBook.is_done(job), "noted as done")
	print("     %s day %d %s: %.0f s, caught %d" % [job, day, route, p.runner.time, p.runner.caught])
	await end(p)


## The first sheet the bot would have used is on the ground before it gets there.
func without_the_sheet(job: String) -> void:
	var def := MissionDef.find(job)
	var route := ""
	var dye := Dye.NONE
	var at := ""
	for r: Dictionary in def.routes:
		for id: String in r.bot:
			for g: Dictionary in r.bot[id]:
				if g.has("dye") and route == "":
					route = r.id
					dye = g.dye
					at = id
	if route == "":
		check(def.routes.all(func(r: Dictionary) -> bool: return r.plain), "no way in needs a colour")
		return
	var p := await begin(job, 0, route)
	await until(p, func() -> bool: return p.runner.stage().get("id", "") == at, LIMIT)
	var plan := RoutePlanner.new(p.city).to_dye(p.player.global_position, dye, null)
	check(plan.ok, "a sheet to cut")
	for c: Cloth in plan.get("cloths", []):
		if c.line != null and is_instance_valid(c.line):
			(c.line as SwingLine).cut()
		else:
			c.cut()
	await finish(p)
	await end(p)


func caught_midway(job: String, day: int, route: String) -> void:
	var p := await begin(job, day, route)
	await until(p, func() -> bool: return p.runner.stage().get("main", false) and p.runner._stage_t > 3.0, LIMIT)
	var w := p.crowd.nearest_warden(p.player.global_position)
	var before := p.runner.caught
	for i in 300: # till the bot stands somewhere it can be caught
		w.place(p.player.global_position + Vector3(0.5, 0, 0))
		Game.suspicion.raise(p.player.coat.dye)
		p.crowd.net.tell(w.id, p.player.coat.dye)
		p.crowd._read_player(1.0 / 60.0)
		p.crowd.hunt.slips = 0 # the first job lets the first grabs miss
		p.crowd.hunt.try_catch(w)
		if p.runner.caught > before:
			break
		await get_tree().physics_frame
	check(p.runner.caught > before, "caught once")
	await finish(p)
	await end(p)


## Leaves at the start of every stage and goes on from what was saved.
func resumed(job: String, day: int, route: String) -> void:
	_points = []
	var note := func(c: Dictionary) -> void: _points.append(c.duplicate(true))
	Events.checkpoint.connect(note)
	var p := await begin(job, day, route)
	await finish(p)
	await end(p)
	Events.checkpoint.disconnect(note)
	eq(_points.size(), MissionRunner.todays_of(MissionDef.find(job).stages).size(), "a safe point per stage")
	for c: Dictionary in _points:
		Save.data.checkpoint = c
		Save.save_game()
		Save.data = Save.FRESH.duplicate(true)
		Save.load_game()
		var back: Dictionary = Save.data.checkpoint
		eq(back.stage, c.stage, "stage survives the file")
		var q := await begin(job, day, route, {"resume": back})
		eq(q.runner.index, int(c.stage), "taken up at stage %d" % c.stage)
		check(q.player.global_position.distance_to((c.at as Transform3D).origin) < 1.5, "where it was left")
		await finish(q)
		await end(q)


## Played as if for the first time: how long would a person be busy?
func newcomer(job: String, day: int, route: String) -> float:
	var p := await begin(job, day, route, {"newcomer": true})
	await finish(p, 1500.0)
	var bot := p.bot as NewcomerBot
	var t := bot.first_run()
	print("     %s day %d %s: first run about %.1f min (%.0f s of play, %.0f s standing, %d small things, caught %d)" % [job, day, route, t / 60.0, p.runner.time, bot.stood, p.runner.moments.size(), p.runner.caught])
	await end(p)
	return t
