class_name RouteBot
extends RefCounted
## Plays a whole job by one route, as a person would: reads what the stage
## wants, plans the way with RoutePlanner, and runs it through PlayerIntent.
## When something goes wrong it plans again from where it stands.
##
## Goals, in order, per stage:
##   {dye}                        wear this colour
##   {to, by, pace, keep, r}      go to a marker or point; by "roof" | "street"
##   {use, stand?}                go to a thing and use it (default for its stage)
##   {follow, until}              walk with a party until until(runner) or it rests
##                                at the far end

##   {wait} {until: Callable(runner) -> bool, limit}   {bow}   {tool}
##   {cut: marker}                cut the line nearest to it
##   {steps: [...]}               BotDriver steps as they are
##   {drop_item: true}            put down what is carried
## `until`, and `skip` on any goal, name a static func of the def's script that
## takes the runner and answers yes or no; "party:<id>" asks if that party
## stands at its start.

const PATIENCE := 60 ## plans before giving up

var play: Play
var r: MissionRunner
var planner: RoutePlanner
var route := {}
var plans := 0
var gave_up := ""
var trace: PackedStringArray = []
var done := false

var _stage := -1
var _goals: Array = []
var _gi := 0
var _bot: BotDriver
var _going := false
var _wait := 0.0
var _limit := 0.0
var _need := Dye.NONE ## colour of the last dye goal
var _need_i := -1
var _banned := {}
var _was_held := false
var _after := 0.0 ## the goals are done, the stage is not
var _stuck := 0.0
var _dangle := 0.0


func _init(p_play: Play, route_id: String) -> void:
	play = p_play
	r = play.runner
	route = MissionDef.route(r.def, route_id)
	planner = RoutePlanner.new(play.city)
	planner.nav.ignore(play.moving_bodies())
	Events.line_cut.connect(_on_cut)
	Events.player_thrown_out.connect(_restart)


func close() -> void:
	Events.line_cut.disconnect(_on_cut)
	Events.player_thrown_out.disconnect(_restart)


func _on_cut(_c: Node3D) -> void:
	planner.cloth_changed()


func _note(s: String) -> void:
	trace.append("%6.1f %s" % [r.time, s])


func _restart(_pos := Vector3.ZERO) -> void:
	_bot = null
	_going = false
	_gi = 0
	_need = Dye.NONE
	_need_i = -1
	_after = 0.0


func _load_stage() -> void:
	_restart()
	_stage = r.index
	var s := r.stage()
	_note("stage %s" % s.get("id", "end"))
	_goals = (route.get("bot", {}) as Dictionary).get(s.get("id", ""), []).duplicate()
	_goals.append_array(_obvious(s))


func _obvious(s: Dictionary) -> Array:
	match str(s.get("type", "")):
		"take", "swap", "deliver":
			if not _goals.any(func(g: Dictionary) -> bool: return g.has("use") and g.use == s.thing):
				return [{"use": "*"}]
			return []
		"reach", "escape", "escort":
			var at: Variant = s.at[0] if s.at is Array else s.at
			if _goals.any(func(g: Dictionary) -> bool: return g.has("end")):
				return []
			return [{"to": at, "r": minf(1.2, s.get("r", 2.0) * 0.6)}]
		"listen":
			if _goals.is_empty():
				return [{"to": s.at}]
		"wear":
			return [{"dye": s.dye}]
	return []


func fill(i: PlayerIntent, node: Node3D, dt: float) -> void:
	i.dir = Vector3.ZERO
	i.run = false
	i.jump_held = false
	i.slide = false
	i.interact_held = false
	i.let_go = false
	var p := node as Player
	if r.finished or gave_up != "":
		done = true
		return
	if p.state == &"fallen" or p.state == &"caught":
		_bot = null
		_going = false
		_was_held = true
		return
	if _was_held:
		_was_held = false
		_restart()
	if r.index != _stage:
		_load_stage()
	## the colour a later goal counts on has gone: get it again
	if _need != Dye.NONE and _gi > _need_i and p.coat.dye != _need and not _in_the_air(p) and not r.crowd.hunt.catching():
		_note("lost %s" % Dye.label(_need))
		_gi = _need_i
		_bot = null
		_going = false
	if _gi >= _goals.size():
		_after += dt
		if _after > (45.0 if r.stage().get("type", "") in ["listen", "escort"] else 9.0):
			_note("stage still open, once more")
			_restart()
		return
	var g: Dictionary = _goals[_gi]
	if not _going:
		if _in_the_air(p):
			_dangle += dt
			if _dangle > 1.5: # caught hold of something on the way: let go
				_dangle = 0.0
				i.let_go = true
			return
		_dangle = 0.0
		_going = true
		_limit = float(g.get("limit", 90.0))
		_wait = 0.0
		if g.has("skip") and _ask(g.skip):
			_next()
			return
		_begin(g, p)
		return
	if g.has("follow"):
		_follow(g, i, p, dt)
	elif g.has("wait"):
		_wait += dt
		if _wait >= float(g.wait):
			_next()
	elif g.has("until") and not g.has("steps"):
		_limit -= dt
		if _ask(g.until) and not Game.suspicion.matches(p.coat.dye):
			_next()
		elif _limit <= 0.0:
			_note("waited in vain")
			_restart()
	elif _bot != null:
		_bot.fill(i, p, dt)
		_hurry(i, p)
		if _bot.done:
			if _bot.error == "":
				_next()
			else:
				_failed(p)


func _ask(what: String) -> bool:
	if what.begins_with("party:"):
		return r.cast.resting(what.trim_prefix("party:")) == -1
	return r.script_of.call(StringName(what), r)


func _in_the_air(p: Player) -> bool:
	return not p.state in [&"ground", &"balance", &"bow"]


## With a warden after this very coat, nobody jogs.
func _hurry(i: PlayerIntent, p: Player) -> void:
	if p.global_position.y < 2.0 and Game.suspicion.matches(p.coat.dye) and r.crowd.hunt.age() < 6.0 and i.dir.length() > 0.7:
		i.run = true


func _next() -> void:
	_gi += 1
	_bot = null
	_going = false
	_after = 0.0


func _failed(p: Player) -> void:
	var s: Dictionary = _bot.steps[mini(_bot.index, _bot.steps.size() - 1)]
	_note("failed: %s at %s" % [_bot.report(), p.global_position.snappedf(0.1)])
	if s.has("key"):
		_banned[s.key] = _banned.get(s.key, 0.0) + 60.0
	_bot = null
	_going = false


func _plan(plan: Dictionary, what: String) -> void:
	plans += 1
	if plans > PATIENCE:
		gave_up = "planned %d times, last for %s" % [plans, what]
		return
	if not plan.ok:
		_note("no way: %s: %s" % [what, plan.why])
		_banned.clear()
		if plans > 12:
			gave_up = "%s: %s" % [what, plan.why]
		_going = false
		return
	_note("%s, %.0f s, from %s" % [what, plan.seconds, r.player.global_position.snappedf(0.1)])
	if plan.steps.is_empty():
		_next()
		return
	_bot = BotDriver.along(plan.steps)
	_bot.max_falls = 0


func _begin(g: Dictionary, p: Player) -> void:
	var at := p.global_position
	## the coat they are after keeps to the roofs
	var shy := p.coat.dye == Dye.NONE or Game.suspicion.matches(p.coat.dye)
	var opt := {"by": g.get("by", "roof" if shy else ""), "pace": g.get("pace", "jog"), "keep": g.get("keep", p.coat.dye), "banned": _banned, "radius": g.get("r", 0.6)}
	if g.has("dye"):
		_need = g.dye
		_need_i = _gi
		if p.coat.dye == int(g.dye) and p.coat.dye_left > float(g.get("left", 45.0)):
			_next()
			return
		_plan(planner.to_dye(at, g.dye, p.coat, opt), "dye " + Dye.label(g.dye))
	elif g.has("to"):
		var plan := planner.to_point(at, r.place(g.to), opt)
		_plan(plan, "to %s" % str(g.to))
	elif g.has("use"):
		var id: String = r.goal_thing() if g.use == "*" else g.use
		var t := r.thing(id)
		var spot: Variant = g.get("stand", t.data.get("stand"))
		var stand := r.place(spot) if spot != null else t.global_position
		opt.radius = 0.5
		var plan := planner.to_point(at, stand, opt.merged({"dy": 1.6, "reach": 2}, true))
		if plan.ok:
			if spot == null: # the nearest floor to it is near enough
				plan.steps = (plan.steps as Array).filter(func(s: Dictionary) -> bool: return s.to != plan.end)
				var end: Vector3 = plan.steps[-1].to if not plan.steps.is_empty() else at
				plan.steps.append({"to": end, "at": t.global_position, "via": "interact", "radius": 0.9, "seconds": 0.4 + float(t.data.get("seconds", 1.3))})
			else:
				plan.steps.append({"to": stand, "at": t.global_position, "via": "interact", "radius": 0.7, "seconds": 0.4 + float(t.data.get("seconds", 1.3))})
		_plan(plan, "use " + id)
	elif g.has("cut"):
		var want := r.place(g.cut)
		var plan := planner.to_point(at, want, opt)
		if plan.ok:
			plan.steps.append({"to": want, "via": "cut", "radius": 0.6, "seconds": 1.4})
		_plan(plan, "cut")
	elif g.has("steps"):
		_bot = BotDriver.along((g.steps as Array).duplicate(true))
		_bot.max_falls = 0
	elif g.has("bow"):
		_bot = BotDriver.along([{"via": "bow", "seconds": 1.2}])
	elif g.has("tool"):
		play.tools.use(g.tool)
		_next()
	elif g.has("drop_item"):
		p.carrying = &""
		_next()


## In step behind the leader, never running.
func _follow(g: Dictionary, i: PlayerIntent, p: Player, dt: float) -> void:
	var party: MissionCast.Party = r.cast.parties[g.follow]
	if g.has("until") and _ask(g.until):
		_next()
		return
	if not g.has("until") and r.cast.resting(g.follow) == 1 and party.folk[-1].position.distance_to(p.global_position) < 4.0:
		_next()
		return
	_limit -= dt
	if _limit <= 0.0:
		_note("lost the party")
		_restart()
		return
	## along their own line, so that doors come out right
	var last := party.along(party.folk[-1].position)
	var me := party.along(p.global_position)
	if last - me < 0.9:
		return
	var to := party.at(minf(me + 1.1, last - 0.6)) - p.global_position
	to.y = 0.0
	if to.length() > 0.15:
		i.dir = to.normalized() * (0.45 if last - me < 2.4 else 1.0)
		## somebody in the way: step round
		_stuck = _stuck + dt if Vector2(p.velocity.x, p.velocity.z).length() < 0.25 else maxf(0.0, _stuck - dt * 0.5)
		if _stuck > 0.8:
			i.dir = to.normalized().rotated(Vector3.UP, 1.3 if fmod(_stuck, 4.0) < 2.4 else -1.3)
		i.look = i.dir.normalized()
