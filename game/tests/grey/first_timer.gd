class_name FirstTimer
extends ClumsyPlayer
## Plays a job for the first time. It has the hands of a ClumsyPlayer but no
## route: it knows where the marker is (the HUD points at it), what the screen
## says, and the ground and roofs its camera has shown it so far. It heads for
## whatever it has seen that looks nearest to the marker, remembers what led
## nowhere, tries hatches and doors, waits for wardens to look away, learns what
## a guard wants by being told off, and runs or changes coat when hunted.
##
##   play.bot = FirstTimer.begin(play, &"careful", 1);  player.driver = play.bot
##
## What it is not: it does not think. It cannot plan two steps ahead, take a
## hint in a conversation, join a party of porters on purpose, cut a line to
## open a way or enjoy the view. When the screen names a place where something
## is to be fetched, it knows that place to within a dozen metres. It never opens the map or pauses. So its times
## are a rough length, and where it gets lost is where the city does not explain
## itself to somebody who only follows what they see.

const TEMPERS := {
	&"bold": {"dress": 0.1, "watch": 0.2, "roof": 1.0, "curious": 0.15, "scan": 0.5, "change": 0.3},
	&"careful": {"dress": 0.9, "watch": 1.0, "roof": 1.0, "curious": 0.45, "scan": 0.9, "change": 0.7},
	&"climber": {"dress": 0.2, "watch": 0.5, "roof": 2.6, "curious": 0.3, "scan": 0.6, "change": 0.3},
}
const SIGHT := 45.0
const LOOKS := 80 ## places looked at each time
const LOOK_EVERY := 0.15
const STREET := 2.6
const TRIED := 9.0 ## seconds a place that led nowhere seems further away
const REACH := 34.0 ## seconds of known way it will weigh up
const NEW_GROUND := 20.0 ## seconds without getting anywhere before it counts as lost


## The city as far as it has been seen.
class SeenNav extends CityNav:
	var seen := {}
	var cells := {}

	func links(id: int) -> Array:
		if not seen.has(id):
			return []
		var all := super(id)
		return all.filter(func(l: Array) -> bool:
			return seen.has(l[0]) or l[2] in ["climb", "vault", "banner", "path", "drop"])

	func note(id: int) -> void:
		seen[id] = true
		cells[cell_of(id)] = true


var temper := {}
var seen: SeenNav
var stages := {} ## id -> {seconds, lost, decisions, back, told, waited}
var lost: Array = [] ## {at, seconds, stage}
var told: Array = [] ## {zone, at, stage}
var tried_doors := {}

var _look_in := 0.0
var _tried := {}
var _cloths := {} ## wet cloths seen, uid -> Cloth
var _known := {} ## things seen, id -> true
var _learned := {} ## zones that said what they want
var _was_warned := {}
var _decide_in := 0.0
var _doing := ""
var _goal_at := Vector3.INF
var _goal_t := 0.0
var _scan := 0.0
var _scan_dir := 1.0
var _closest := INF
var _closest_t := 0.0
var _hid_t := 0.0
var _dressed := false
var _watched := 0.0
var _hot := false
var _stops: Array[Vector3] = [] ## where a goal that moves has been seen to rest
var _rest_at := Vector3.INF
var _rest_t := 0.0
var _seen_n := 0
var _stage_id := ""
var _off := Vector3.ZERO ## the way off a wall just let go of
var _off_t := 0.0
var _hops := 0 ## up from a wall without getting anywhere
var _loose := 0.0
var _tried_at := {} ## what it went to use -> when, last
var _aloft := 0.0 ## off its feet with no plan
var _boxed := 0 ## times in a row there was nowhere to go
var _deaf := 0 ## waits in earshot without a word heard
var _heard_n := 0
var _wanted := "" ## what it is about to use
var _gaze := "" ## the sight it has turned to
var _gaze_t := 0.0
var _presses := {} ## thing id -> how often the button was pressed in this stage


static func begin(p_play: Play, kind: StringName, seed_: int) -> FirstTimer:
	var c := FirstTimer.new(p_play, str(p_play.def.routes[0].id))
	c.temper = TEMPERS[kind]
	c.skill = SKILLS[&"new"]
	c.rng.seed = hash([seed_, kind, p_play.def.id])
	c._react = c.rng.randf_range(c.skill.react[0], c.skill.react[1])
	c.rig = p_play.rig
	if c.rig == null:
		c.rig = CameraRig.new()
		p_play.add_child(c.rig)
		c.rig.follow(p_play.player)
	c.seen = SeenNav.new(p_play.city)
	c.seen.ignore(p_play.moving_bodies())
	c.seen.refresh()
	CityLinks.add(c.seen, p_play.city)
	c.planner.nav = c.seen
	c.planner.cloth_changed()
	Events.player_fell.connect(c._on_fell)
	Events.player_caught.connect(c._on_held)
	c._scan = 2.5
	return c


# --- seeing ------------------------------------------------------------------

func _see(p: Player) -> void:
	var cam := rig.camera.global_transform
	var eye := cam.origin
	var fwd := -cam.basis.z
	var tall := tan(deg_to_rad(rig.camera.fov * 0.5)) * 1.25 # the view is tipped up and down a little all the time
	var wide := tan(deg_to_rad(rig.camera.fov * 0.5)) * 16.0 / 9.0
	var flat := atan2(-fwd.x, -fwd.z)
	for i in LOOKS:
		var a := flat + atan(wide) * rng.randf_range(-1.0, 1.0)
		var r := SIGHT * sqrt(rng.randf())
		if i < 12:
			r = rng.randf_range(0.0, 3.0) # what lies about the feet
			a = rng.randf() * TAU
		var o := eye if i >= 12 else p.global_position
		_spot(Vector2i(roundi(o.x - sin(a) * r), roundi(o.z - cos(a) * r)), eye, cam, wide, tall, p, i < 12)
	for c in play.city.cloths():
		if c.wet and not _cloths.has(c.uid) and _in_view(c.centre(), eye, cam, wide, tall, 40.0) and seen.clear(eye, c.centre()):
			_cloths[c.uid] = c
	for id: String in r.things:
		var t: MissionThing = r.things[id]
		if t.enabled and not t.done and not _known.has(id) and (t.global_position.distance_to(p.global_position) < 2.0 or _in_view(t.global_position, eye, cam, wide, tall, 40.0 if t.data.get("fits", false) else 16.0) and seen.clear(eye, t.global_position + Vector3.UP * 0.3)):
			_known[id] = true


func _in_view(at: Vector3, eye: Vector3, cam: Transform3D, wide: float, tall: float, far: float) -> bool:
	if at.distance_to(eye) > far:
		return false
	var l := cam.affine_inverse() * at
	return l.z < -0.2 and absf(l.x) < -l.z * wide and absf(l.y) < -l.z * tall


func _spot(c: Vector2i, eye: Vector3, cam: Transform3D, wide: float, tall: float, p: Player, by_feet: bool) -> void:
	var ys := seen.column(c)
	for k in ys.size():
		var id := CityNav.make_id(c.x, c.y, k)
		if seen.seen.has(id):
			continue
		var at := Vector3(c.x, ys[k] + 0.3, c.y)
		if by_feet:
			if absf(ys[k] - p.global_position.y) > 1.3 or not seen.clear(p.global_position + Vector3.UP, at + Vector3.UP * 0.6):
				continue
		elif not _in_view(at, eye, cam, wide, tall, SIGHT + 5.0) or not seen.clear(eye, at):
			continue
		# the eye fills in the floor round about
		for x in range(-1, 2):
			for z in range(-1, 2):
				var n := c + Vector2i(x, z)
				var ny := seen.column(n)
				for j in ny.size():
					if absf(ny[j] - ys[k]) < 0.6:
						seen.note(CityNav.make_id(n.x, n.y, j))


# --- playing -----------------------------------------------------------------

func fill(i: PlayerIntent, node: Node3D, dt: float) -> void:
	var p := node as Player
	plans = 0
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		seen.refresh()
		_see(p)
	if not r.finished:
		_keep_score(p, dt)
	_watch_goal(dt)
	if _scan > 0.0 and _on_feet(p) and not _hunted_now(p):
		_scan -= dt
		idle += dt
		_blank(i)
		_shown = Vector2.ZERO
		rig._look(Vector2(-_scan_dir * 1.9 * dt, 0.0) / float(Settings.get_v("look_sens")))
		return
	_scan = 0.0
	if _gaze != "":
		_look_at_sight(i, p, dt)
		return
	_think_again(p, dt)
	super(i, p, dt)
	_let_loose(i, p, dt)
	_grab(i, p)


## Left hanging with no plan: up if there is an up, and otherwise down.
func _let_loose(i: PlayerIntent, p: Player, dt: float) -> void:
	if p.state == &"climb" and _bot == null: # took hold of a ladder on the way past: up, then
		i.dir = -(p.pose_info.get("wall_normal", Vector3.ZERO) as Vector3)
		i.run = true
	_loose = _loose + dt if _in_the_air(p) and (_bot == null or p.state == &"climb" and _bot._step().get("via", "") != "climb") and (p.velocity.length() < 0.5 or p.state == &"swing") else 0.0
	if _loose > 1.2 and _bot != null:
		_bot = null
		_goals = []
	if p.state == &"ground":
		_hops = 0
	if _loose > 1.2:
		i.dir = -(p.pose_info.get("wall_normal", Vector3.ZERO) as Vector3)
		i.run = true
		if _hops < 2:
			i.jump = _loose < 1.23 or p.state == &"swing"
			_hops += int(_loose < 1.23)
		if _hops >= 2 and _loose > 1.6 or _loose > 3.0: # no way up: down, and away from the wall, or it is caught again
			i.jump = false
			i.let_go = true
			_off = -i.dir
			_off_t = 0.7
			_loose = 0.0
		elif _hops >= 2 and p.state == &"hang": # pushing at the wall would take him up it again
			i.dir = Vector3.ZERO
			i.run = false
	_aloft = _aloft + dt if _bot == null and p.state == &"air" else 0.0
	if _aloft > 3.0: # up and down on an awning: over the edge of it
		i.dir = Vector3.FORWARD.rotated(Vector3.UP, floorf(_aloft / 1.5) * PI / 2.0)
	if _off_t > 0.0:
		_off_t -= dt
		i.dir = _off
		i.run = false


## From high up the screen marks what is worth a look: turn to it, and hold still.
func _look_at_sight(i: PlayerIntent, p: Player, dt: float) -> void:
	_blank(i)
	idle += dt
	_shown = Vector2.ZERO
	_gaze_t += dt
	var e := r.scout.sight(_gaze)
	if r.index != _stage or r.noted.has(_gaze) or _gaze_t > 6.0 or _hunted_now(p) or e.is_empty():
		if _gaze_t > 6.0:
			tried_doors["sight " + _gaze] = int(tried_doors.get("sight " + _gaze, 0)) + 1
		_gaze = ""
		peer = Vector3.INF
		return
	var at := r.place(e.at) + Vector3.UP * 0.8
	var to := at - rig.camera.global_position
	var turn := wrapf(atan2(-to.x, -to.z) - rig.yaw, -PI, PI)
	if _gaze_t > _react:
		rig.yaw += clampf(turn, -2.2 * dt, 2.2 * dt)
	peer = at if absf(turn) < 0.1 else Vector3.INF


## Standing up high with something in sight that is not noted yet.
func _scout(p: Player) -> bool:
	if p.global_position.y < MissionScout.HIGH:
		return false
	var head := p.global_position + Vector3.UP * 1.6
	for e: Dictionary in r.scout.wanted():
		if not r.noted.has(e.id) and int(tried_doors.get("sight " + str(e.id), 0)) < 2 and r.scout.can_see(head, e):
			_gaze = e.id
			_gaze_t = 0.0
			_note("looks at %s" % e.id)
			return true
	return false


## Behind somebody, neither lost nor on their heels.
func _follow_on(p: Player) -> bool:
	var s := r.stage()
	var party: MissionCast.Party = r.cast.parties[s.party]
	var d := party.folk[-1].position.distance_to(p.global_position)
	if d < float(s.get("near", 6.0)) + 9.0:
		if d < float(s.get("near", 6.0)) + 1.0 and p.global_position.y < 3.0:
			_back_off(p, party.folk[-1].position)
			_goals = _goals.slice(0, 1)
			_doing = "go"
			return not _goals.is_empty()
		_do("wait", [{"wait": 0.5}])
		return true
	_go_closer(p, party.folk[-1].position)
	return true


## What the stage wants used: for a gather stage the nearest that is still open.
func _goal_id() -> String:
	var s := r.stage()
	if s.has("among"): # whichever it stands before: one look tells
		var at := r.goal()
		for id: String in s.among:
			if r.thing(id).global_position.distance_to(at) < 0.1:
				return id
	if not s.has("of"):
		return r.goal_thing()
	var best := ""
	for id: String in s.of: # one that this very coat will do for comes first
		if not _any_coat() and r.thing(id) != null and not r.got.has(id) and r.thing(id).data.get("needs", {}).get("dye", -1) == r.player.coat.dye:
			return id
	for id: String in s.of:
		var t := r.thing(id)
		if t != null and _any_coat() and int(t.data.get("needs", {}).get("dye", r.player.coat.dye)) != r.player.coat.dye:
			continue
		if t != null and not r.got.has(id) and (best == "" or t.global_position.distance_to(r.player.global_position) < r.thing(best).global_position.distance_to(r.player.global_position)):
			best = id
	return best


## Whoever is to be given something has to have it first.
func _missing(p: Player) -> String:
	var t := r.thing(_goal_id())
	if t == null or not t.data.has("needs") or not t.data.needs.has("carry") or p.carrying == StringName(t.data.needs.carry):
		return ""
	for id: String in r.things:
		var o: MissionThing = r.things[id]
		if o.enabled and not o.done and str(o.data.get("carry", "")) == str(t.data.needs.carry):
			return id
	return ""


func _hunted_now(p: Player) -> bool:
	return Game.suspicion.matches(p.coat.dye)


func _load_stage() -> void:
	_restart()
	_stage = r.index
	_goals = []
	_closest = INF
	_closest_t = 0.0
	_tried.clear()
	_stops.clear()
	_rest_at = Vector3.INF # where the last goal stood says nothing about this one
	_rest_t = 0.0
	_doing = ""
	_dressed = false
	_watched = 0.0
	_gaze = ""
	_presses.clear()
	tried_doors.clear()
	_stage_id = str(r.stage().get("id", "end"))
	_note("stage " + _stage_id)
	stages[_stage_id] = {"seconds": 0.0, "lost": 0.0, "decisions": 0, "back": 0, "told": 0, "waited": 0.0}
	if r.stage().get("main", false):
		_scan = rng.randf_range(2.0, 7.0) * float(temper.watch) # looks the place over first


func _restart(at := Vector3.ZERO) -> void:
	super(at)
	_goals = []


func _keep_score(p: Player, dt: float) -> void:
	if not stages.has(_stage_id):
		return
	var s: Dictionary = stages[_stage_id]
	s.seconds += dt
	var d := _far(p.global_position, _target())
	if d < _closest - 1.5:
		_closest = d
		_closest_t = 0.0
	else:
		_closest_t += dt
	if _closest_t > NEW_GROUND and not _hunted_now(p) and _doing != "wait":
		s.lost += dt
		for l: Dictionary in lost:
			if l.stage == _stage_id and l.at.distance_to(p.global_position) < 8.0:
				l.seconds += dt
				return
		lost.append({"at": p.global_position, "seconds": dt, "stage": _stage_id})


func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() + absf(a.y - b.y) * 1.5


## The marker; for something that travels, where it has been seen to stop.
func _target() -> Vector3:
	var first := _missing(r.player)
	if first != "":
		return r.thing(first).global_position
	var at := r.target()
	if r.on_the_way(): # the sign shows where the way up begins
		return at
	var best := at
	for q in _stops:
		if best == at or q.distance_to(r.player.global_position) < best.distance_to(r.player.global_position):
			best = q
	return best


func _watch_goal(dt: float) -> void:
	if r.stage().has("among"): # one of several, and the sign has gone on to the next
		return
	if not r.stage().has("thing") or _missing(r.player) != "":
		return
	var at := r.goal()
	if at.distance_to(_rest_at) > 0.4:
		if _rest_at.is_finite() and _stops.is_empty() and _rest_t > 0.0:
			_stops.append(_rest_at) # so it moves: remember where it stood
		_rest_at = at
		_rest_t = 0.0
		return
	_rest_t += dt
	if _rest_t > 1.0 and not _stops.is_empty() and not _stops.any(func(q: Vector3) -> bool: return q.distance_to(at) < 1.0):
		_stops.append(at)


## Things that make a person drop what they were doing.
func _think_again(p: Player, dt: float) -> void:
	_goal_t += dt
	_decide_in -= dt
	for z in r.zones:
		if z.warned and not _was_warned.get(z.d.id, false):
			told.append({"zone": z.d.id, "at": p.global_position, "stage": _stage_id})
			if stages.has(_stage_id):
				stages[_stage_id].told += 1
			_learned[z.d.id] = z
			_note("told off: %s" % z.d.get("warn", ""))
			_drop_it()
		_was_warned[z.d.id] = z.warned
	var hot := _hunted_now(p)
	if hot and not _hot:
		_note("hunted, %s" % ["calm", "noticed", "wanted", "washed out"][Game.suspicion.level])
		_drop_it()
	_hot = hot
	if not _on_feet(p) or _stage != r.index or r.finished:
		return
	if _gi >= _goals.size():
		_decide(p)
		return
	if _doing == "go" and _decide_in <= 0.0 and seen.seen.size() > _seen_n + 80:
		_drop_it() # there is more to go by now
	elif _goal_t > 40.0 and _doing != "wait":
		_try_less(p.global_position)
		_drop_it()


func _drop_it() -> void:
	if _in_the_air(r.player):
		return
	_goals = []
	_gi = 0
	_bot = null
	_going = false
	_need = Dye.NONE
	_need_i = -1


## This way led nowhere: everything round about looks less inviting now.
func _try_less(at: Vector3) -> void:
	for x in range(-3, 4):
		for z in range(-3, 4):
			var f := 1.0 - Vector2(x, z).length() * 2.0 / 7.0
			for y in range(-1, 2):
				if f > 0.0:
					var k := _patch(at) + Vector3i(x, y, z)
					_tried[k] = float(_tried.get(k, 0.0)) + f * (1.0 if y == 0 else 0.5)


func _staleness(at: Vector3) -> float:
	return _tried.get(_patch(at), 0.0)


static func _patch(at: Vector3) -> Vector3i:
	return Vector3i(floori(at.x / 2.0), floori((at.y + 0.5) / 2.0), floori(at.z / 2.0))


## Pressing the button when the screen says so.
func _grab(i: PlayerIntent, p: Player) -> void:
	if not _on_feet(p) or p.speed() > 5.0 or r._holding != null or Engine.get_physics_frames() % 15 != 0:
		return
	var t := p.interact_target().get("node") as MissionThing
	if t != null and t.id == _goal_id() and _missing(p) != "":
		return
	if t == null or t.id != _wanted and t.id != _goal_id() and t.id != str(r.stage().get("or", "")):
		return
	if _doing == "wait" and not r.stage().has("thing") and not r.stage().has("of"):
		return
	i.dir = Vector3.ZERO
	i.run = false
	i.jump = false
	i.interact = true
	_shown = Vector2.ZERO
	_wanted = ""
	_presses[t.id] = int(_presses.get(t.id, 0)) + 1
	_note("presses for %s" % t.id)
	if _presses[t.id] % 6 == 0: # it will not have it: step away and come back
		_note("nothing happens: %s, %.1f m off, %.1f m/s, %s" % [p.state, p.global_position.distance_to(t.global_position), p.speed(), p.global_position.snappedf(0.1)])
		_try_less(p.global_position)
		_back_off(p, t.global_position)
		return
	var rest := _goals.slice(_gi + 1) if _doing == "dress" else []
	_goals = [{"wait": float(t.data.get("seconds", 1.2)) + 0.6}]
	_goals.append_array(rest)
	_gi = 0
	_bot = null
	_going = false
	_doing = "wait" if rest.is_empty() else "dress"


## Goes up to a thing until the screen offers the button.
func _use_goal(id: String, pace := "jog") -> Dictionary:
	var t := r.thing(id)
	var p := r.player
	var stand: Vector3 = r.place(t.data.stand) if t.data.has("stand") else t.global_position
	_wanted = id
	for x in range(-2, 3): # who sees a thing sees the ground it stands on
		for z in range(-2, 3):
			var n := seen.nearest(stand + Vector3(x, 0, z), 1.6, 0)
			if n >= 0:
				seen.note(n)
	var plan := planner.to_point(p.global_position, stand, {"dy": 1.6, "reach": 2, "keep": p.coat.dye, "pace": pace})
	if not plan.ok:
		return {}
	var steps: Array = (plan.steps as Array).filter(func(s: Dictionary) -> bool: return s.to != plan.end or t.data.has("stand"))
	steps.append({"to": Vector3(t.global_position.x, p.global_position.y if steps.is_empty() else (steps[-1].to as Vector3).y, t.global_position.z), "radius": 0.5, "pace": "walk"})
	return {"steps": steps}


func _next() -> void:
	if _doing == "go" and _gi == _goals.size() - 1:
		_try_less(_goal_at)
	super()


func _failed(p: Player) -> void:
	super(p)
	_try_less(_goal_at if _goal_at.is_finite() else p.global_position)
	_goals = []


func _plan(plan: Dictionary, what: String) -> void:
	if not plan.ok or (plan.steps as Array).is_empty() and what.begins_with("dye"):
		_note("cannot see how: %s" % what)
		_going = false
		_goals = []
		_dressed = true # enough of that
		return
	super(plan, what)


# --- deciding ----------------------------------------------------------------

func _begin(g: Dictionary, p: Player) -> void:
	if g.has("think"):
		_goals = []
		_going = false
		return
	if g.has("pick"):
		g = _use_goal(g.pick)
		if g.is_empty():
			_goals = []
			_going = false
			return
	super(g, p)


func _do(what: String, goals: Array) -> void:
	_doing = what
	_need = Dye.NONE # what the last goals counted on
	_need_i = -1
	_goals = goals
	_gi = 0
	_going = false
	_bot = null
	_goal_t = 0.0
	_after = 0.0


func _decide(p: Player) -> void:
	if not stages.has(_stage_id) or r.finished:
		return
	stages[_stage_id].decisions += 1
	_decide_in = 3.0
	_seen_n = seen.seen.size()
	_banned.clear()
	if _hunted_now(p):
		if _run_for_it(p):
			return
	else:
		_hid_t = 0.0
	var s := r.stage()
	var target := _target()
	var here := p.global_position
	var kind := str(s.get("type", ""))
	var flat := Vector2(target.x - here.x, target.z - here.z).length()
	# it is here, or it comes here
	if kind in ["listen", "escort"] and flat < float(s.get("r", 3.0)) * 0.7 and absf(target.y - here.y) < float(s.get("dy", 2.5)):
		if r.heard != _heard_n or kind == "escort":
			_heard_n = r.heard
			_deaf = 0
		_deaf += 1
		if _deaf < 7:
			_do("wait", [{"wait": 2.0}])
		else: # nothing is said while people stare: not from here
			_deaf = 0
			_note("no good from here")
			for n in 3:
				_try_less(here)
			_back_off(p, target)
		return
	if kind == "tail" and _follow_on(p):
		return
	if kind == "scout" and _scout(p):
		return
	if not _stops.is_empty() and _missing(p) == "" and flat < 3.2 and absf(target.y - here.y) < 2.0:
		var there := r.goal().distance_to(here) < 3.6 and _known.has(_goal_id()) # it moves, and now it is here
		var up_to := _use_goal(_goal_id()) if there else {}
		_do("use" if not up_to.is_empty() else "wait", [up_to if not up_to.is_empty() else {"wait": 1.0}])
		return
	if _fetch_colour(p) or _dress(p, target):
		return
	if _look_out(p):
		return
	if _doors(p, target):
		return
	var fetch := _missing(p)
	var id := fetch if fetch != "" else _goal_id()
	if id != "" and _known.has(id) and (fetch != "" or _stops.is_empty()):
		if int(tried_doors.get(id, 0)) >= 3 and r.time - float(_tried_at.get(id, 0.0)) > 30.0: # it is there, after all: again
			tried_doors[id] = 1
		var go := _use_goal(id, _pace(target)) if int(tried_doors.get(id, 0)) < 3 else {}
		if not go.is_empty():
			tried_doors[id] = int(tried_doors.get(id, 0)) + 1
			_tried_at[id] = r.time
			_do("use", [go])
			return
	if fetch != "" and not _known.has(fetch): # told the place, not the spot
		target += Vector3(sin(_react * 40.0), 0.0, cos(_react * 40.0)) * 10.0
	_go_closer(p, target)


func _pace(at: Vector3) -> String:
	for z: MissionZone in _learned.values():
		if at.distance_to(z.d.boxes[0][0]) < 14.0 and z.d.pass.any(func(e: Dictionary) -> bool: return e.get("walk", false)):
			return "walk"
	return "jog"


## Somebody has said what is wanted here. Is Ilo it, now?
func _suits(z: MissionZone, p: Player) -> bool:
	return z.d.pass.any(func(e: Dictionary) -> bool:
		return not e.has("party") and not e.has("blend") and (not e.has("dye") or p.coat.dye == int(e.dye)) and (not e.has("carry") or p.carrying == StringName(e.carry)))


func _can_get(dye: int) -> bool:
	var have := {}
	for c: Variant in _cloths.values():
		if is_instance_valid(c) and c.wet and not c.gone:
			have[c.dye] = true
	if have.has(dye):
		return true
	return Dye.PRIMARIES.any(func(a: int) -> bool: return have.has(a) and Dye.PRIMARIES.any(func(b: int) -> bool: return a != b and have.has(b) and Dye.mix(a, b) == dye))


## Something on the list that asks for no colour at all.
func _any_coat() -> bool:
	return (r.stage().get("of", []) as Array).any(func(id: String) -> bool: return r.thing(id) != null and not r.got.has(id) and not r.thing(id).data.get("needs", {}).has("dye"))


## The goal is a list of colours, and the screen says which are left: one that
## this wet coat is half way to, or else any it knows cloth for.
func _fetch_colour(p: Player) -> bool:
	var left := (r.stage().get("of", []) as Array).filter(func(id: String) -> bool: return r.thing(id) != null and not r.got.has(id) and r.thing(id).data.get("needs", {}).has("dye")) \
			.map(func(id: String) -> int: return r.thing(id).data.needs.dye)
	if left.is_empty() or p.coat.dye in left or _any_coat():
		return false
	var best := -1
	var best_w := INF
	for d: int in left:
		if not _can_get(d):
			continue
		var w := rng.randf() + (0.0 if Dye.is_primary(d) else 0.6)
		if p.coat.is_wet() and Dye.PRIMARIES.any(func(c: int) -> bool: return c != p.coat.dye and Dye.mix(p.coat.dye, c) == d):
			w -= 2.0
		if w < best_w:
			best_w = w
			best = d
	if best < 0:
		_go_closer(p, p.global_position + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * 35.0)
		return true
	if int(tried_doors.get("colour %d" % best, 0)) > 8:
		return false
	if not planner.to_dye(p.global_position, best, p.coat).ok: # knows the cloth, not the way: look about for more
		_go_closer(p, p.global_position + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * 35.0)
		return true
	tried_doors["colour %d" % best] = int(tried_doors.get("colour %d" % best, 0)) + 1
	planner._pairs.clear()
	_do("dress", [{"dye": best}])
	return true


## Puts on what a guard asked for, or the colour of the quarter.
func _dress(p: Player, target: Vector3) -> bool:
	var near: Array = _learned.values().filter(func(z: MissionZone) -> bool: return (z.d.boxes[0][0] as Vector3).distance_to(target) < 16.0 and (r.stage().get("main", false) or z.inside or z.holds(target + Vector3.UP)))
	for z: MissionZone in near:
		if z.inside and not z.bowed and z.d.pass.any(func(e: Dictionary) -> bool: return e.get("bow", false)):
			_do("wait", [{"bow": true}])
			return true
		if _suits(z, p) or int(tried_doors.get("dress " + str(z.d.id), 0)) > 3:
			continue
		for e: Dictionary in z.d.pass:
			if e.has("party") or e.has("blend"):
				continue
			var goals := []
			if e.has("dye") and p.coat.dye != int(e.dye):
				if not _can_get(int(e.dye)):
					continue
				goals.append({"dye": int(e.dye)})
			if e.has("carry") and p.carrying != StringName(e.carry):
				var found := _known.keys().filter(func(id: String) -> bool: return str(r.thing(id).data.get("carry", "")) == str(e.carry))
				if found.is_empty():
					continue
				goals.append({"pick": found[0]})
			if goals.is_empty():
				continue
			tried_doors["dress " + str(z.d.id)] = int(tried_doors.get("dress " + str(z.d.id), 0)) + 1
			planner._pairs.clear()
			_do("dress", goals)
			return true
	if _dressed or p.coat.dye != Dye.NONE and p.coat.dye_left > 30.0:
		return false
	var want := Quarter.dye(Quarter.at(target))
	if not _can_get(want):
		return false
	_dressed = true
	if rng.randf() > float(temper.dress):
		return false
	planner._pairs.clear()
	_do("dress", [{"dye": want}])
	return true


## A warden is looking this way, down on the street: let him turn round.
func _look_out(p: Player) -> bool:
	if p.global_position.y > 12.0 or p.coat.dye == Quarter.dye(Quarter.at(p.global_position)) or _watched > 8.0:
		_watched = maxf(0.0, _watched - 1.0)
		return false
	for w in play.crowd.wardens:
		if w.position.distance_to(p.global_position) < 20.0 and w.sees:
			if rng.randf() < float(temper.watch):
				_watched += 1.2
				stages[_stage_id].waited += 1.2
				_do("wait", [{"wait": 1.2}])
				return true
	return false


## Hatches, open panes, somebody to talk to: whatever has a button on it.
func _doors(p: Player, target: Vector3) -> bool:
	for id: String in _known:
		var t := r.thing(id)
		if not t.enabled or t.done or tried_doors.has(id) or id == _goal_id():
			continue
		var d := t.global_position.distance_to(p.global_position)
		var way_in: bool = t.data.has("passage") and r.stage().get("main", false) and _far(t.global_position, target) < 34.0
		var extra: bool = t.data.get("moment", false) and d < 14.0
		if not way_in and not extra:
			continue
		tried_doors[id] = 1
		if extra and rng.randf() > float(temper.curious):
			continue
		var go := _use_goal(id)
		if go.is_empty():
			tried_doors.erase(id)
			continue
		_note("tries %s" % id)
		_do("use", [go])
		return true
	return false


## Carrying what is wanted: no climbing, or it is dropped. Anything else may go.
func _hands_full(p: Player) -> bool:
	if p.carrying == &"":
		return false
	var t := r.thing(_goal_id())
	if t != null and str(t.data.get("needs", {}).get("carry", "")) == str(p.carrying):
		return true
	return r.stage().get("main", false) and _learned.values().any(func(z: MissionZone) -> bool:
		return z.d.pass.any(func(e: Dictionary) -> bool: return str(e.get("carry", "")) == str(p.carrying)))


## Every place seen that can be reached soon, and what it would be worth.
func _weigh(p: Player, worth: Callable, most: float) -> Dictionary:
	var a := planner._start(p.global_position)
	if a < 0:
		return {"ok": false}
	seen.note(a)
	var mind: Array = _learned.values().filter(func(z: MissionZone) -> bool: return not _suits(z, p))
	var full := _hands_full(p)
	var cost := {a: 0.0}
	var from := {}
	var done := {}
	var heap: Array[Vector2] = [Vector2.ZERO]
	var ids: Array[int] = [a]
	var best := a
	var best_w := INF
	# on a steep or narrow spot the grid may know no way off: shuffle to one side
	if seen.links(a).size() < 2:
		for k: int in seen.seen:
			var q := seen.pos(k)
			var off := q - p.global_position
			if absf(off.y) < 1.6 and Vector2(off.x, off.z).length() < 4.0 and k != a:
				cost[k] = 1.0 + off.length() * 0.4
				from[k] = [a, [k, cost[k], "", {}]]
				ids.append(k)
				RoutePlanner._push(heap, Vector2(cost[k], ids.size() - 1))
	while not heap.is_empty() and done.size() < 7000:
		var id := ids[int(RoutePlanner._pop(heap).y)]
		if done.has(id):
			continue
		done[id] = true
		var here: float = cost[id]
		var at := seen.pos(id)
		var w: float = worth.call(at, here)
		if w < best_w:
			best_w = w
			best = id
		for l: Array in seen.links(id):
			if done.has(l[0]):
				continue
			if full and l[2] != "":
				continue
			var q := seen.pos(l[0])
			var c: float = l[1]
			if q.y < STREET:
				c *= float(temper.roof)
			for z: MissionZone in mind:
				if z.holds(q + Vector3.UP) and not z.holds(at + Vector3.UP):
					c += 12.0
			if planner._veils.has(CityNav.cell_of(l[0])):
				c += planner._veil(at, q, p.coat.dye, l) * 0.5
			var total := here + c
			if total > most or total >= float(cost.get(l[0], INF)):
				continue
			cost[l[0]] = total
			from[l[0]] = [id, l]
			ids.append(l[0])
			RoutePlanner._push(heap, Vector2(total, ids.size() - 1))
	var chain := []
	var k := best
	while from.has(k):
		chain.push_front([from[k][0], from[k][1]])
		k = from[k][0]
	return {"ok": true, "start": a, "chain": chain, "end": best, "worth": best_w}


func _go_closer(p: Player, target: Vector3) -> void:
	if _closest_t > 25.0 and p.global_position.y - maxf(target.y, r.goal().y) > 8.0 and _leap_of_faith(p, target, 14.5): # up a tower, and round and round
		return
	var marked := r.on_the_way() # the sign stands on the very spot: no doubt about that one
	var way := _weigh(p, func(at: Vector3, sofar: float) -> float:
		if marked and at.distance_to(target) < 1.2:
			return sofar - 20.0
		var up := target.y - at.y
		var flat := Vector2(at.x - target.x, at.z - target.z).length()
		return sofar + flat / 3.0 + (up * 1.0 if up > 0.0 else -up * 0.35) + TRIED * _staleness(at), REACH)
	if not way.ok or (way.chain as Array).is_empty():
		_try_less(seen.pos(way.end) if way.ok else p.global_position)
		stages[_stage_id].back += 1
		_boxed += 1
		if _boxed > 3 and _leap_of_faith(p, target):
			return
		_scan = rng.randf_range(1.2, 3.0)
		_scan_dir = 1.0 if rng.randf() < 0.5 else -1.0
		_do("think", [{"think": true}])
		return
	_boxed = 0
	if _staleness(seen.pos(way.end)) > 0.5:
		stages[_stage_id].back += 1
	_goal_at = seen.pos(way.end)
	var steps := planner.to_steps(way, {"pace": _pace(target), "keep": p.coat.dye})
	if _closest_t > 6.0 and rng.randf() < float(temper.scan) * 0.5:
		_scan = rng.randf_range(0.8, 2.0)
		_scan_dir = 1.0 if rng.randf() < 0.5 else -1.0
	_note("heads for %s, marker at %s" % [_goal_at.snappedf(0.1), target.snappedf(0.1)])
	_do("go", [{"steps": steps}])


## Up a mast with no way on that it knows: jump for something in sight.
func _leap_of_faith(p: Player, target: Vector3, deepest := 9.0) -> bool:
	var best := Vector3.INF
	var best_w := INF
	for k: int in seen.seen:
		var q := seen.pos(k)
		var off := q - p.global_position
		var flat := Vector2(off.x, off.z).length()
		if flat < 2.0 or flat > 9.0 or off.y > 0.8 or off.y < -deepest:
			continue
		var w := q.distance_to(target) / 3.0 + TRIED * _staleness(q) + flat
		if w < best_w:
			best_w = w
			best = q
	if not best.is_finite():
		return false
	_boxed = 0
	_goal_at = best
	_try_less(best) # not the same leap for ever, if it falls short
	_note("jumps for %s" % best.snappedf(0.1))
	_do("go", [{"steps": [{"to": best, "via": "jump", "pace": "sprint", "radius": 1.5}]}])
	return true


## Off to one side, up if there is an up, until nobody minds any more.
func _back_off(p: Player, target: Vector3) -> void:
	stages[_stage_id].back += 1
	var way := _weigh(p, func(at: Vector3, sofar: float) -> float:
		return sofar * 0.4 + absf(Vector2(at.x - target.x, at.z - target.z).length() - 16.0) * 0.5 - (5.0 if at.y > 3.0 else 0.0), REACH)
	if way.ok:
		_goal_at = seen.pos(way.end)
		_do("wait", [{"steps": planner.to_steps(way, {"pace": "jog"})}, {"wait": 6.0}])


## Out of sight, upwards if there is a way up; or into another coat.
func _run_for_it(p: Player) -> bool:
	var by_us: Array = play.crowd.wardens.filter(func(w: Warden) -> bool: return w.position.distance_to(p.global_position) < 40.0)
	var spotted: bool = by_us.any(func(w: Warden) -> bool: return w.sees)
	if not spotted and by_us.all(func(w: Warden) -> bool: return w.position.distance_to(p.global_position) > 7.0):
		if _hid_t >= (12.0 if not by_us.is_empty() else 3.0):
			return false # nobody comes: on with it
		_hid_t += 1.0
		_do("wait", [{"wait": 1.0}])
		return true
	if rng.randf() < float(temper.change):
		for d: int in Dye.PRIMARIES:
			if d != p.coat.dye and _can_get(d):
				var plan := planner.to_dye(p.global_position, d, null, {"most": 12.0, "pace": "sprint"})
				if plan.ok and not (plan.steps as Array).is_empty():
					_note("runs for %s" % Dye.label(d))
					_do("flee", [{"steps": plan.steps}])
					return true
	var way := _weigh(p, func(at: Vector3, sofar: float) -> float:
		var w := sofar * 0.7 - (5.0 if at.y > 3.0 else 0.0)
		for n: Warden in by_us:
			w += maxf(0.0, 24.0 - n.position.distance_to(at)) * 0.5
		return w + 3.0 * _staleness(at), 12.0)
	if not way.ok or (way.chain as Array).is_empty():
		_hid_t += 0.8 # cornered: wait a little, then get on with it
		if _hid_t > 14.0:
			return false
		_do("wait", [{"wait": 0.8}])
		return true
	_goal_at = seen.pos(way.end)
	_do("flee", [{"steps": planner.to_steps(way, {"pace": "sprint"})}])
	return true
