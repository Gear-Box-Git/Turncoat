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
##   {other: true}               any colour but this one, the nearest there is
##   {tail: party}               keep behind a party, not too near
##   {scan: seconds}              stand and look at each sight not noted yet
##   {steps: [...]}               BotDriver steps as they are
##   {drop_item: true}            put down what is carried
## Any goal may have `days`. `until`, and `skip` on any goal, name a static func of the def's script that
## takes the runner and answers yes or no; "party:<id>" asks if that party
## stands at its start.

const PATIENCE := 90 ## plans before giving up

var play: Play
var r: MissionRunner
var planner: RoutePlanner
var route := {}
var plans := 0
var _refetched := 0
var _late := 0
var _too_hot := 0 ## times it went back for that, this stage
var _held_i := -1 ## the goal that put something in its hands
var _step_off := 0.0 ## seconds left of walking off something with no way down
var _again := 0 ## times this stage has been begun again because nothing came of it
var _nowhere := 0 ## plans in a row without a way
var gave_up := ""
var peer := Vector3.INF ## what the bot is looking at from up high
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
var _hop := false
var _patience := 0 ## times it has waited for a coat to be forgotten, this stage
var _in_their_coat := 0.0 ## seconds spent waiting in the coat they are after


func _init(p_play: Play, route_id: String) -> void:
	play = p_play
	r = play.runner
	route = MissionDef.route(r.def, route_id)
	planner = RoutePlanner.new(play.city)
	planner.nav.ignore(play.moving_bodies())
	Events.line_cut.connect(_on_cut)
	Events.player_thrown_out.connect(_on_thrown_out)


func close() -> void:
	Events.line_cut.disconnect(_on_cut)
	Events.player_thrown_out.disconnect(_on_thrown_out)


func _on_cut(_c: Node3D) -> void:
	planner.cloth_changed()


## Thrown out and bare: whoever has an errand in the street dresses for it.
func _on_thrown_out(_pos: Vector3) -> void:
	_restart()
	var here := Quarter.dye(Quarter.at(r.goal()))
	if not r.stage().get("main", false) and not (not _goals.is_empty() and _goals[0].has("dye")):
		_goals.push_front({"dye": here, "left": 60.0})


func _note(s: String) -> void:
	trace.append("%6.1f %s" % [r.time, s])


func _restart(_pos := Vector3.ZERO) -> void:
	_in_their_coat = 0.0
	_patience = 0
	_hop = false
	peer = Vector3.INF
	_bot = null
	_going = false
	_gi = 0
	_need = Dye.NONE
	_need_i = -1
	_held_i = -1
	_after = 0.0


func _load_stage() -> void:
	_restart()
	_refetched = 0
	_late = 0
	_too_hot = 0
	_again = 0
	_stage = r.index
	var s := r.stage()
	_note("stage %s" % s.get("id", "end"))
	_goals = (route.get("bot", {}) as Dictionary).get(s.get("id", ""), []).duplicate()
	_goals = MissionRunner.todays_of(_goals)
	_goals.append_array(_obvious(s))
	var p := r.player
	if p.coat.dye == Dye.NONE and not s.get("main", false) and s.get("type", "") in ["take", "swap", "deliver", "gather", "reach"] \
			and not _goals.any(func(g: Dictionary) -> bool: return g.has("dye")): # nobody crosses the town in a plain coat twice
		_goals.push_front({"dye": Quarter.dye(Quarter.at(p.global_position)), "left": 30.0, "near": 25.0})


func _obvious(s: Dictionary) -> Array:
	match str(s.get("type", "")):
		"take", "swap", "deliver":
			if not _goals.any(func(g: Dictionary) -> bool: return g.has("use") and g.use == s.thing):
				return [{"use": "*"}]
			return []
		"scout":
			var out := []
			for a: Variant in (s.at if s.at is Array else [s.at]):
				out.append_array([{"to": a, "r": 0.8}, {"scan": 1.5}])
			return out
		"shake":
			return [{"other": true}, {"to": s.at, "by": "roof"}, {"wait": 40.0}] if s.has("at") else [{"other": true}, {"wait": 40.0}]
		"tail":
			return [{"tail": s.party}]
		"gather":
			var out := []
			for id: String in s.of:
				if r.things.has(id) and out.size() + _goals.filter(func(g: Dictionary) -> bool: return g.get("use", "") in s.of).size() < r.need() and not _goals.any(func(g: Dictionary) -> bool: return g.get("use", "") == id):
					out.append({"use": id})
			return out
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
		_note("lost %s, now %s" % [Dye.label(_need), Dye.label(p.coat.dye)])
		_gi = _need_i
		_bot = null
		_going = false
	if p.carrying == &"" and _held_i >= 0 and _gi > _held_i and _refetched < 2 and not _in_the_air(p): # left it behind on the way
		_note("dropped it")
		_refetched += 1
		_gi = _held_i
		_held_i = -1
		_bot = null
		_going = false
	if _step_off > 0.0:
		_step_off -= dt
		i.dir = ((r.goal() - p.global_position) * Vector3(1, 0, 1)).normalized()
		return
	if _gi >= _goals.size():
		_after += dt
		if _after > (45.0 if r.stage().get("type", "") in ["listen", "escort"] else 9.0):
			_note("stage still open, once more")
			_again += 1
			if _again > 1: # reaching from on top of a wall, say, where nothing is in reach
				_step_off = 0.7
			_restart()
		return
	var g: Dictionary = _goals[_gi]
	if not _going:
		if _in_the_air(p):
			_dangle += dt
			if _dangle > 4.0: # bouncing on an awning: off it
				i.dir = ((r.goal() - p.global_position) * Vector3(1, 0, 1)).normalized()
			if fmod(_dangle, 1.5) < dt: # caught hold of something on the way: let go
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
	elif g.has("tail"):
		_tail(g, i, p)
	elif g.has("scan"):
		_look_about(float(g.scan), dt)
	elif g.has("wait"):
		_wait += dt
		if _wait >= float(g.wait):
			_next()
	elif g.has("until") and not g.has("steps"):
		_limit -= dt
		_in_their_coat = _in_their_coat + dt if Game.suspicion.matches(p.coat.dye) else 0.0
		if _ask(g.until) and (_too_hot >= 3 or not Game.suspicion.matches(p.coat.dye)): # hot whatever he wears: off, then
			_next()
		elif _in_their_coat > 10.0 and _too_hot < 3: # nobody waits with a warden underneath
			_too_hot += 1
			_note("too hot here")
			_restart()
			if not _goals[0].has("hot"):
				_goals.push_front({"other": true, "hot": true})
		elif _limit <= 0.0:
			_note("waited in vain")
			_restart()
	elif _bot != null:
		_bot.fill(i, p, dt)
		_hurry(i, p)
		if _bot.done:
			if _hop: # down from the perch: now plan
				_hop = false
				_bot = null
				_going = false
			elif _bot.error == "":
				_next()
			else:
				_failed(p)


func _ask(what: String) -> bool:
	if what.begins_with("party:"):
		return r.cast.resting(what.trim_prefix("party:")) == -1
	return r.script_of.call(StringName(what), r)


## Along the way the party goes, a street's width behind it.
func _tail(g: Dictionary, i: PlayerIntent, p: Player) -> void:
	var party: MissionCast.Party = r.cast.parties[g.tail]
	var last := party.along(party.folk[-1].position)
	var me := party.along(p.global_position)
	if party.at(me).distance_to(p.global_position) > 5.0 or me > last + 1.0: # or standing where they have yet to come
		if _bot == null or _bot.done:
			_plan(planner.to_point(p.global_position, party.at(maxf(0.0, last - 11.0)), {"dy": 2.0}), "tail " + g.tail)
			_going = true
		if _bot != null:
			_bot.fill(i, p, 1.0 / 60.0)
		return
	_bot = null
	if last - me < 11.0:
		return
	var to := party.at(minf(me + 1.2, last)) - p.global_position
	to.y = 0.0
	i.dir = to.normalized() * (0.45 if last - me < 14.0 else 1.0)
	i.look = i.dir.normalized()


func _look_about(each: float, dt: float) -> void:
	var left := r.scout.wanted().filter(func(e: Dictionary) -> bool: return not r.noted.has(e.id))
	var k := floori(_wait / each)
	_wait += dt
	if k >= left.size():
		peer = Vector3.INF
		_next()
		return
	peer = r.place(left[k].at) + Vector3.UP * 0.8


func _in_the_air(p: Player) -> bool:
	return not p.state in [&"ground", &"balance", &"bow"]


## With a warden after this very coat, nobody jogs.
func _hurry(i: PlayerIntent, p: Player) -> void:
	if p.global_position.y < 2.0 and Game.suspicion.matches(p.coat.dye) and r.crowd.hunt.age() < 6.0 and i.dir.length() > 0.7:
		i.run = true


func _next() -> void:
	if _goals[_gi].has("use") and r.player.carrying != &"" and r.things.has(_goals[_gi].use) and r.thing(_goals[_gi].use).data.get("again", false):
		_held_i = _gi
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
		_nowhere += 1
		_step_off = 0.7 # on top of a lamp post, say
		if _nowhere > 6:
			gave_up = "%s: %s" % [what, plan.why]
		_goals.insert(_gi, {"wait": 2.0})
		_need = Dye.NONE
		_going = false
		return
	_nowhere = 0
	_note("%s, %.0f s, from %s" % [what, plan.seconds, r.player.global_position.snappedf(0.1)])
	if plan.steps.is_empty():
		_next()
		return
	_bot = BotDriver.along(plan.steps)
	_bot.max_falls = 0


## Off a mast or a pole's end, where no plan can begin.
func _get_down(at: Vector3) -> bool:
	if at.y < 3.0 or planner._start(at) >= 0:
		return false
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var n := planner.nav.nearest(Vector3(at.x, 0.0, at.z) + way * 2.4, 0.6, 1)
		if n >= 0:
			_hop = true
			_bot = BotDriver.along([{"to": planner.nav.pos(n), "via": "drop", "radius": 1.6}])
			_bot.max_falls = 0
			return true
	return false


func _begin(g: Dictionary, p: Player) -> void:
	var at := p.global_position
	planner.nav.refresh()
	if _get_down(at):
		return
	## the coat they are after keeps to the roofs
	var shy := p.coat.dye == Dye.NONE or Game.suspicion.matches(p.coat.dye)
	var opt := {"by": g.get("by", "roof" if shy else ""), "pace": g.get("pace", "jog"), "keep": g.get("keep", p.coat.dye), "banned": _banned, "radius": g.get("r", 0.6), "hands_full": p.carrying != &""}
	if g.has("dye"):
		_need = g.dye
		_need_i = _gi
		if p.coat.dye == int(g.dye) and p.coat.dye_left > float(g.get("left", 45.0)):
			_next()
			return
		if Dye.is_primary(g.dye) and p.coat.is_wet() and p.coat.dye not in [Dye.NONE, int(g.dye)]: # it would only mix
			_goals.insert(_gi, {"wait": p.coat.wet_left + 0.2})
			_need = Dye.NONE
			_going = false
			return
		if Game.suspicion.level == Suspicion.Level.WANTED and Game.suspicion.wanted_dye == int(g.dye) and _patience < 12: # that very coat: let them forget it
			_patience += 1
			_goals.insert(_gi, {"wait": 4.0})
			_need = Dye.NONE
			_going = false
			return
		var way := planner.to_dye(at, g.dye, p.coat, opt)
		if g.has("near") and not (way.ok and way.seconds < float(g.near)): # not worth it
			_need = Dye.NONE
			_next()
			return
		_plan(way, "dye " + Dye.label(g.dye))
	elif g.has("hot") and not Game.suspicion.matches(p.coat.dye):
		_next()
	elif g.has("other"):
		var best := {}
		for d: int in Dye.PRIMARIES:
			if d != p.coat.dye:
				var q := planner.to_dye(at, d, null, opt.merged({"keep": -1, "pace": "sprint", "most": 25.0}, true))
				if q.ok and (best.is_empty() or q.seconds < best.seconds):
					best = q
		if best.is_empty():
			_next()
		else:
			_plan(best, "another colour")
	elif g.has("to"):
		var plan := planner.to_point(at, r.place(g.to), opt)
		_plan(plan, "to %s" % str(g.to))
	elif g.has("use"):
		var id: String = r.goal_thing() if g.use == "*" else g.use
		var t := r.thing(id)
		if r.got.has(id) or r.moments.has(id):
			_next()
			return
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
		if r.gates.get("walked/" + str(g.follow), 0.0) < MissionWays.IN_STEP and _late < 2: # only caught up with them at the door: next time round, then
			_late += 1
			_note("too late to walk with them")
			_restart()
			return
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
