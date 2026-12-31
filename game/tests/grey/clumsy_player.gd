class_name ClumsyPlayer
extends RouteBot
## Plays a job as somebody new to it might. It knows the way (RouteBot plans
## it) but not the timing: it sees things late, presses early or late, holds the
## stick crooked, stops to think at corners and looks round before it jumps.
## Everything goes through PlayerIntent, and the stick is held against the
## camera, so a view that turns by itself bends the run until the thumb corrects.
##
##   play.bot = ClumsyPlayer.make(play, "front", &"new", 1);  player.driver = play.bot
##
## What a person sees coming (the next corner) is followed with the lag of a
## thumb; what they do not (a missed ledge, a shout) with the whole reaction.

const SKILLS := {
	&"new": {"react": [0.26, 0.35], "press": 0.15, "stick": 20.0, "thumb": 0.14, "think": 0.55, "pause": [0.5, 1.6], "look": [0.8, 2.2]},
	&"used": {"react": [0.2, 0.27], "press": 0.08, "stick": 10.0, "thumb": 0.09, "think": 0.2, "pause": [0.2, 0.7], "look": [0.3, 0.9]},
}
const LEAPS := ["jump", "swing", "climb", "banner", "awning", "drop"]
const STUCK := 5.0


## The BotDriver with a person's timing on every press.
class Hands extends BotDriver:
	var rng: RandomNumberGenerator
	var spread := 0.0
	var off := 0.0 ## seconds this press comes late; negative is early
	var _due := -1.0
	var _until := -1.0

	func draw() -> void:
		off = clampf(rng.randfn(0.0, spread * 0.55), -spread, spread)

	func _reset() -> void:
		super()
		draw()
		_due = -1.0

	func fill(i: PlayerIntent, node: Node3D, dt: float) -> void:
		var s := _step()
		# somebody pressing early does so before the mark on the ground
		if off < 0.0 and s.get("via", "") == "jump" and s.has("at") and not s.has("early"):
			var way := _flat((s.at as Vector3) - node.global_position)
			s = s.duplicate()
			s.early = true
			s.at = (s.at as Vector3) + way.normalized() * maxf(off * 4.6, -0.8 * way.length())
			steps[index] = s
		super(i, node, dt)
		if _due >= 0.0:
			i.jump = false
			if time >= _due:
				_due = -1.0
				_until = time + 0.12
				i.jump = true
		if time < _until:
			i.jump_held = true

	func wait_for_thumb() -> void:
		_due = time + 0.05
		_pressed_at = _due

	func _press(i: PlayerIntent) -> void:
		if off <= 0.0:
			super(i)
		else:
			_due = time + off
			_pressed_at = _due

	func _edge_ahead(p: Player, dir: Vector3, reach := -1.0) -> bool:
		if reach < 0.0:
			reach = maxf(0.05, 0.12 + p.speed() * (0.034 - minf(off, 0.0)))
		return super(p, dir, reach)


var skill := {}
var rng := RandomNumberGenerator.new()
var rig: CameraRig
var leaps := {} ## key -> {via, from, to, tries, missed, how, stage}
var stuck: Array = [] ## {at, seconds, stage, doing}
var fell: Array = [] ## {at, from, stage}
var caught_at: Array = [] ## {at, stage}
var moving := 0.0 ## seconds with the runner on the move
var idle := 0.0 ## seconds spent thinking and looking

var _react := 0.3
var _shown := Vector2.ZERO ## the stick as the thumb holds it
var _bias := 0.0
var _bias_to := 0.0
var _bias_in := 0.0
var _pause := 0.0
var _numb := 0.0 ## still doing the last thing, not having seen what happened
var _last := Vector3.ZERO
var _last_state: StringName = &""
var _seen_i := -1
var _seen_bot: BotDriver
var _hunted := 0.0
var _look_yaw := 0.0 ## where the view was before looking round
var _look_t := 0.0
var _anchor := Vector3.ZERO
var _anchor_t := 0.0
var _noted := false
var _leap := {}
var _flown := false
var _ground := Vector3.ZERO
var _held := 0.0
var _short_t := 0.0


static func make(p_play: Play, route_id: String, level: StringName, seed_: int) -> ClumsyPlayer:
	var c := ClumsyPlayer.new(p_play, route_id)
	c.skill = SKILLS[level]
	c.rng.seed = hash([seed_, level, route_id, p_play.def.id])
	c._react = c.rng.randf_range(c.skill.react[0], c.skill.react[1])
	c.rig = p_play.rig
	if c.rig == null:
		c.rig = CameraRig.new()
		p_play.add_child(c.rig)
		c.rig.follow(p_play.player)
	Events.player_fell.connect(c._on_fell)
	Events.player_caught.connect(c._on_held)
	return c


func close() -> void:
	super()
	Events.player_fell.disconnect(_on_fell)
	Events.player_caught.disconnect(_on_held)


func _on_fell(at: Vector3) -> void:
	fell.append({"at": at, "from": _ground, "stage": r.stage().get("id", "")})
	_missed("fell")


func _on_held() -> void:
	caught_at.append({"at": play.player.global_position, "stage": r.stage().get("id", "")})
	_leap = {}


func _begin(g: Dictionary, p: Player) -> void:
	# caught twice on the way: try the roofs instead
	var here: Variant = r.stage().get("id", "")
	if g.has("to") and not g.has("by") and caught_at.filter(func(c: Dictionary) -> bool: return c.stage == here).size() >= 2:
		g = g.merged({"by": "roof"})
	super(g, p)
	if _bot != null and not _bot is Hands:
		var h := Hands.new()
		h.steps = _bot.steps
		h.max_falls = 0
		h.rng = rng
		h.spread = skill.press
		h.draw()
		_bot = h


func _failed(p: Player) -> void:
	_missed("gave up")
	super(p)


## The shout has to be heard first.
func _hurry(i: PlayerIntent, p: Player) -> void:
	if _hunted > _react:
		super(i, p)


func fill(i: PlayerIntent, node: Node3D, dt: float) -> void:
	var p := node as Player
	plans = mini(plans, 40) # a person does not run out of plans
	if p.is_on_floor():
		_ground = p.global_position
	_hunted = _hunted + dt if Game.suspicion.matches(p.coat.dye) else 0.0
	if _pause > 0.0 and _on_feet(p):
		_pause -= dt
		idle += dt
		_blank(i)
		_glance(dt)
		_shown = Vector2.ZERO
		return
	_pause = 0.0
	super(i, p, dt)
	var want := i.dir
	_follow_leap(p)
	_new_step(p, want)
	_startle(p, dt)
	if _numb > 0.0:
		_numb -= dt
		want = _last
		i.jump = false
		i.let_go = false
	_free_hands(i, p, dt)
	_last = want
	i.dir = _thumb(want, dt)
	# nobody presses before the thumb is more or less round
	if i.jump and _on_feet(p) and _bot is Hands and want.length() > 0.3 and (i.dir.length() < 0.3 or i.dir.angle_to(want) > 0.7):
		(_bot as Hands).wait_for_thumb()
		i.jump = false
	_turn_view(want, dt)
	i.look = rig.forward()
	_watch_stuck(p, want, dt)
	_see_it_missed(p, dt)
	if p.speed() > 0.5 or not _on_feet(p):
		moving += dt


func _blank(i: PlayerIntent) -> void:
	i.dir = Vector3.ZERO
	i.run = false
	i.jump = false
	i.jump_held = false
	i.slide = false
	i.interact = false
	i.let_go = false


func _on_feet(p: Player) -> bool:
	return p.state in [&"ground", &"balance", &"bow"]


## Corners make them think; the first sight of a leap makes them look round.
func _new_step(p: Player, want: Vector3) -> void:
	if _bot == null or (_bot == _seen_bot and _bot.index == _seen_i) or _bot.done:
		return
	var fresh := _bot != _seen_bot
	_seen_bot = _bot
	_seen_i = _bot.index
	var s := _bot._step()
	var via := str(s.get("via", ""))
	if _hunted > _react or not _on_feet(p) or p.state == &"balance":
		return
	if via in LEAPS and s.has("to"):
		var key := _key(s)
		var known: bool = leaps.has(key) and leaps[key].tries > 0
		# only where there is room left for the run-up
		if not known and _run_up(p, s) > 1.8:
			_think(skill.look)
			return
	var off := (s.get("to", p.global_position) as Vector3) - p.global_position
	off.y = 0.0
	var turn := p.planar().angle_to(off) if p.speed() > 1.0 and off.length() > 0.5 else 0.0
	if (fresh or turn > 0.8) and rng.randf() < float(skill.think) and _run_up(p, s) > 1.8:
		_think(skill.pause)


func _think(span: Array) -> void:
	_pause = rng.randf_range(span[0], span[1])
	_look_t = 0.0
	_look_yaw = rng.randf_range(0.4, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)


func _run_up(p: Player, s: Dictionary) -> float:
	var way := (s.get("at", s.get("to", p.global_position)) as Vector3) - p.global_position
	way.y = 0.0
	var d := 0.2
	while d < 3.0:
		if p.probe.ground(p.global_position + way.normalized() * d, 0.6, 0.9) == -INF:
			return d
		d += 0.4
	return d


## Out to one side and back, with the look stick.
func _glance(dt: float) -> void:
	_look_t += dt
	rig._look(Vector2(cos(_look_t * 3.2) * _look_yaw * 1.6 * dt, 0.0) / float(Settings.get_v("look_sens")))


## Caught hold, fell short, stumbled: it takes a moment to see it.
func _startle(p: Player, _dt: float) -> void:
	if p.state != _last_state:
		var expected := _bot != null and str(_bot._step().get("via", "")) in ["climb", "swing", "banner"]
		if p.state in [&"hang", &"stumble", &"roll", &"climb", &"banner"] and not expected:
			_numb = _react
		_last_state = p.state


## Hanging from something they never meant to catch, people jump off or let go.
func _free_hands(i: PlayerIntent, p: Player, dt: float) -> void:
	var via := str(_bot._step().get("via", "")) if _bot != null and not _bot.done else ""
	if (p.state == &"swing" and via != "swing") or (p.state == &"hang" and p.speed() < 0.1 and via != "shimmy"):
		_held += dt
	else:
		_held = 0.0
	if _held > (0.8 if p.state == &"swing" else (3.0 if via == "climb" else 2.0)) + _react: # pushed up long enough: not here
		_held = 0.0
		if via == "climb" or (via == "jump" and _far_below(p)):
			_failed(p)
		i.jump = p.state == &"swing"
		i.let_go = p.state == &"hang"


func _thumb(want: Vector3, dt: float) -> Vector3:
	_bias_in -= dt
	if _bias_in <= 0.0:
		_bias_in = rng.randf_range(0.25, 0.9)
		_bias_to = clampf(rng.randfn(0.0, float(skill.stick) * 0.5), -float(skill.stick), float(skill.stick))
	_bias = move_toward(_bias, _bias_to, 90.0 * dt)
	var on_screen := want.rotated(Vector3.UP, -rig.yaw)
	var to := Vector2(on_screen.x, on_screen.z)
	_shown = _shown.lerp(to, 1.0 - exp(-dt / float(skill.thumb)))
	if to == Vector2.ZERO and _shown.length() < 0.15:
		_shown = Vector2.ZERO
	return Vector3(_shown.x, 0.0, _shown.y).rotated(Vector3.UP, rig.yaw + deg_to_rad(_bias)).limit_length(1.0)


## Turns the view towards the run when it has got well off it.
func _turn_view(want: Vector3, dt: float) -> void:
	if want.length() < 0.2:
		return
	var off := angle_difference(rig.yaw, atan2(-want.x, -want.z))
	if absf(off) > 0.8:
		rig._look(Vector2(-signf(off) * minf(2.4, absf(off) * 2.0) * dt, 0.0) / float(Settings.get_v("look_sens")))


## Down in the street with the roof far overhead: nobody keeps on at that jump.
func _see_it_missed(p: Player, dt: float) -> void:
	var s: Dictionary = _bot._step() if _bot != null and not _bot.done else {}
	var short: bool = p.is_on_floor() and s.get("via", "") == "jump" and _far_below(p)
	_short_t = _short_t + dt if short else 0.0
	if _short_t > 2.0:
		_short_t = 0.0
		_failed(p)


func _far_below(p: Player) -> bool:
	return (_bot._step().to as Vector3).y - p.global_position.y > 3.0


func _watch_stuck(p: Player, want: Vector3, dt: float) -> void:
	if want.length() < 0.2 and not (_bot != null and str(_bot._step().get("via", "")) in LEAPS):
		_anchor_t = 0.0
		_anchor = p.global_position
		_noted = false
		return
	if p.global_position.distance_to(_anchor) > 1.5:
		_anchor = p.global_position
		_anchor_t = 0.0
		_noted = false
		return
	_anchor_t += dt
	if _anchor_t > STUCK:
		if not _noted:
			_noted = true
			stuck.append({"at": p.global_position, "seconds": 0.0, "stage": r.stage().get("id", ""), "state": p.state,
				"doing": _step_name()})
		stuck[-1].seconds = _anchor_t


func _step_name() -> String:
	if _bot == null or _bot.done:
		return "goal %d" % _gi
	var s := _bot._step()
	return "%s to %s" % [s.get("via", "run"), str((s.get("to", Vector3.ZERO) as Vector3).snappedf(0.1))]


# --- Leaps -------------------------------------------------------------------

func _key(s: Dictionary) -> String:
	return "%s %s" % [s.via, str((s.to as Vector3).snappedf(0.5))]


func _follow_leap(p: Player) -> void:
	var s := _bot._step() if _bot != null and not _bot.done else {}
	var via := str(s.get("via", ""))
	if not _leap.is_empty():
		var over: bool = s.is_empty() or _bot != _leap.bot or _bot.index != _leap.index
		if over:
			_leap = {} # it got there
		elif not _on_feet(p):
			_flown = true
		elif _flown and p.grounded_for > 0.1 and p.global_position.y < (_leap.to as Vector3).y - 1.3 and p.global_position.y < _leap.y - 1.3:
			_missed("short")
		return
	if via in LEAPS and s.has("to") and not _on_feet(p):
		var key := _key(s)
		if not leaps.has(key):
			leaps[key] = {"via": via, "from": _ground, "to": s.to, "tries": 0, "missed": 0, "how": [], "stage": r.stage().get("id", "")}
		leaps[key].tries += 1
		_leap = {"key": key, "bot": _bot, "index": _bot.index, "to": s.to, "y": _ground.y}
		_flown = true


func _missed(how: String) -> void:
	if _leap.is_empty():
		return
	leaps[_leap.key].missed += 1
	leaps[_leap.key].how.append(how)
	# the rest of this step is getting back up, not another try
	_leap = {}
	_flown = false
