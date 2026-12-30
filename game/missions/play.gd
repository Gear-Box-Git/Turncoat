class_name Play
extends Node3D
## A day in the city: builds it, fills it, puts Ilo in it and starts the job.
##   godot --path game res://missions/play.tscn -- --job=<id> --day=<0..2>
##       --route=<id> --bot --shot=<path>@<seconds> --view=x,y,z,x,y,z --free
## --shot may be repeated; the game ends after the last one. Tests make a Play
## in code and set `cfg` first.
##
## cfg: {job, day, route, bot, crowd, wardens, light (no HUD, no figures),
##       newcomer (the bot takes its time, see NewcomerBot), resume (a checkpoint), quiet (no results screen), seed}

const PEOPLE := 80
const HOME := "res://hub/laundry.tscn"

var cfg := {}
var loading_progress := 0.0
var city: City
var player: Player
var crowd: Crowd
var rig: CameraRig
var hud: Hud
var runner: MissionRunner
var coach: Coach
var tools: MissionTools
var ghost: Ghost
var bot: RouteBot
var yard: PracticeYard
var ear: Node3D ## where an overheard line comes from
var ready_to_play := false
var day := {}
var def := {}

var _shots: Array = [] ## [path, seconds]
var _age := 0.0
var _movers: Array[RID] = []


func _ready() -> void:
	_read_options()
	if not _shots.is_empty(): # software rendering is slow: nothing is drawn until just before a shot
		RenderingServer.render_loop_enabled = false
	Game.mission = null
	Game.suspicion.reset()
	_build()


func _read_options() -> void:
	if not cfg.is_empty():
		return
	for a in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").get_slice("=", 0)
		var v := a.get_slice("=", 1)
		match k:
			"job", "route": cfg[k] = v
			"day", "crowd", "wardens": cfg[k] = int(v)
			"bot", "quiet", "free", "light", "newcomer": cfg[k] = true
			"shot": _shots.append([v.get_slice("@", 0), float(v.get_slice("@", 1))])
			"view":
				var n := v.split_floats(",")
				cfg.view = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])]
			"mode": Game.mode = int(v)
			"stage": cfg.stage = int(v)
			"dye": Game.start_dye = Dye.from_name(v)
	if cfg.has("job"):
		Game.job_id = cfg.job
		Game.day_index = cfg.get("day", 0)
		cfg.fresh = true


func _build() -> void:
	_silence(cfg.get("light", false))
	var practice := Game.mode == Game.Mode.PRACTICE
	def = {} if practice else MissionDef.find(str(cfg.get("job", Game.job_id)))
	if def.is_empty() and not practice:
		def = MissionDef.all()[0]
	Game.job_id = def.get("id", Game.job_id)
	var i := clampi(int(cfg.get("day", Game.day_index)), 0, 2)
	Game.day_index = i
	day = PracticeYard.DAY if practice else def.days[i]
	Game.wind = day.wind
	await _step(0.2)
	var plan := {"index": i, "wash": day.wet, "weather": str(day.weather).to_lower(), "wind": day.wind,
		"job": def.get("id", ""), "backdrop": not cfg.get("light", false)}
	if cfg.get("light", false):
		city = City.build(plan)
	else: # beside the loading cloth; dropped if this scene goes first
		city = await Loading.city(plan, self)
	add_child(city)
	await _step(0.55)
	player = Player.new()
	add_child(player)
	var from: Transform3D = city.marker(def.get("start", PracticeYard.START))
	if def.has("start_at"): # [feet, where to look]
		from = Transform3D(Basis(), def.start_at[0]).looking_at(def.start_at[1])
	player.warp(from)
	player.set_control(false)
	if not cfg.get("light", false):
		rig = CameraRig.new()
		add_child(rig)
		rig.follow(player)
		rig.camera.make_current()
	await _step(0.65)
	crowd = Crowd.new()
	add_child(crowd)
	crowd.setup(city.streets, city.spots(), city.flows(), int(cfg.get("seed", 1 + i)))
	for q: int in 4:
		crowd.exits[q] = city.marker(["yellow", "red", "blue", "green"][q] + "_edge").origin
	crowd.add_sealed_room(&"purple", Transform3D(Basis(), Vector3(-8, 12.4, 8)), Vector3(16.6, 5.6, 16.6))
	crowd.hunt.slips = int(Game.tune("slips"))
	if not practice and int(Settings.get_v("difficulty")) < 2: # who knows the job wants no presents
		crowd.hunt.slips += int(def.get("slips", 0))
	var wardens: int = cfg.get("wardens", 0 if practice else int(day.get("wardens", 10)))
	crowd.spawner.populate(int(cfg.get("crowd", 30 if practice else int(def.get("crowd", PEOPLE)))), wardens)
	await _step(0.85)
	tools = MissionTools.new()
	tools.setup(player, city)
	add_child(tools)
	ghost = Ghost.new()
	ghost.setup(player, Game.job_id, i)
	add_child(ghost)
	if not cfg.get("light", false):
		hud = load("res://ui/hud.tscn").instantiate()
		add_child(hud)
	if practice:
		yard = PracticeYard.new()
		add_child(yard)
		yard.setup(self)
	else:
		runner = MissionRunner.new()
		runner.auto_results = not cfg.get("quiet", false)
		add_child(runner)
		runner.begin(self, def, day)
		var lines := RouteLines.new()
		add_child(lines)
		lines.setup(runner, player)
	coach = Coach.new()
	add_child(coach)
	coach.yard = yard
	coach.setup(runner, player, city)
	if cfg.get("light", false):
		_lighten()
	else:
		await city.warm_up()
	await _step(0.95)
	_begin()


## Lets the loading cloth show how far things are.
func _step(f: float) -> void:
	loading_progress = f
	await get_tree().process_frame
	await get_tree().physics_frame


func _begin() -> void:
	var saved: Dictionary = cfg.get("resume", {} if cfg.has("fresh") or cfg.has("quiet") else Save.data.checkpoint)
	var here: bool = saved.get("job", "") == def.get("id", "-") and int(saved.get("day", -1)) == Game.day_index and saved.get("at") is Transform3D
	if Game.mode != Game.Mode.PRACTICE:
		if here:
			runner.resume(saved)
			ghost.whole = false
		else:
			player.coat.set_dry(Game.start_dye if not cfg.get("bot", false) or cfg.has("dye") else Dye.NONE)
			runner.start()
			if not def.has("start_at"): # the first look is towards the first goal
				var to := runner.target() - player.global_position
				if Vector2(to.x, to.z).length() > 2.0:
					player.warp(Transform3D(Basis.looking_at(Vector3(to.x, 0, to.z)), player.global_position))
			if rig != null:
				rig.snap()
			if cfg.has("stage"):
				runner.enter(cfg.stage)
	crowd.immune_until = maxf(crowd.immune_until, crowd.now + 3.0) # setting out is no change of coat
	Events.coat_changed.emit(player.coat.dye, player.coat.dye, false, player.global_position)
	player.set_control(true)
	_drive()
	Game.quarter = Quarter.at(player.global_position)
	Audio.set_place("city")
	Events.quarter_entered.emit(Game.quarter)
	Events.weather_changed.emit(city.weather.is_raining(), day.wind)
	loading_progress = 1.0
	ready_to_play = true


func _drive() -> void:
	if cfg.get("bot", false):
		var way := str(cfg.get("route", def.routes[0].id))
		bot = NewcomerBot.new(self, way) if cfg.get("newcomer", false) else RouteBot.new(self, way)
		player.driver = bot
	elif rig != null:
		var h := HumanDriver.new(rig)
		add_child(h)
		player.driver = h
		if DisplayServer.get_name() != "headless" and _shots.is_empty():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Things that travel tell the planner not to take them for ground.
func add_mover(b: CollisionObject3D) -> void:
	_movers.append(b.get_rid())


func moving_bodies() -> Array[RID]:
	return _movers


func leave() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not cfg.get("quiet", false):
		Loading.go(HOME, "The laundry", "Home, between jobs")


func _physics_process(dt: float) -> void:
	if not ready_to_play:
		return
	Game.raining = city.weather.is_raining()
	_age += dt
	if cfg.has("view") and rig != null:
		rig.set_physics_process(false)
		rig.set_process(false)
		rig.camera.top_level = true
		rig.camera.look_at_from_position(cfg.view[0], cfg.view[1])
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = _age >= float(_shots[0][1]) - 0.1
	if not _shots.is_empty() and _age >= float(_shots[0][1]):
		var s: Array = _shots.pop_front()
		_shoot(s[0], _shots.is_empty())


func _shoot(path: String, last: bool) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("shot %s at %.1f s, stage %s, coat %s, %s" % [path, _age, runner.stage().get("id", "end") if runner != null else "-", Dye.label(player.coat.dye), player.global_position.snappedf(0.1)])
	if last:
		if bot != null:
			print("\n".join(bot.trace))
		get_tree().quit()


func _silence(on: bool) -> void:
	SoundPool.muted = on
	Audio.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	_silence(false)
	if bot != null:
		bot.close()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## For tests: the same rules and bodies, without the parts that only look good.
func _lighten() -> void:
	crowd.mass.figures = false
	for n in crowd.people:
		if n.look != null:
			n.look.process_mode = Node.PROCESS_MODE_DISABLED
			n.look.visible = false
	for n in player.find_children("*", "AnimationMixer", true, false):
		(n as AnimationMixer).active = false
	crowd.child_entered_tree.connect(func(n: Node) -> void:
		n.ready.connect(func() -> void:
			if n is Npc and n.look != null:
				n.look.process_mode = Node.PROCESS_MODE_DISABLED))
