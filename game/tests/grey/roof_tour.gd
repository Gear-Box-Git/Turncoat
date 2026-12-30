class_name RoofTour
extends RefCounted
## Somebody running over the roofs for the joy of it: sprints to a roof a fair
## way off, then to the next, and never goes down to the street if there is
## another way. Shows how long a run lasts before something stops it.

const STARTS := ["home_yellow", "home_red", "home_blue", "home_green"]
const NEAR := 10.0
const FAR := 45.0

var play: Play
var sharp := false ## lets go of lines and lands with good timing
var paid := {} ## what for -> how often
var chances := {}
var planner: RoutePlanner
var left: Array[Vector3] = []
var been: Array[Vector3] = []
var bot: BotDriver
var _banned := {}
var _back := 0.0
var _push := Vector3.ZERO
var _lost := 0
var _rest := 0.0


static func make(p: Play, quarter: int) -> RoofTour:
	var t := RoofTour.new()
	t.play = p
	t.planner = RoutePlanner.new(p.city)
	t.planner.nav.ignore(p.moving_bodies())
	p.player.timed.connect(func(k: StringName) -> void: t.paid[k] = int(t.paid.get(k, 0)) + 1)
	Events.player_state.connect(func(s: StringName) -> void:
		if s in [&"swing", &"roll"]:
			t.chances[s] = int(t.chances.get(s, 0)) + 1)
	if p.city.has_marker(STARTS[quarter]):
		p.player.warp(p.city.marker(STARTS[quarter]))
	for b: Dictionary in p.city.buildings():
		var top := Vector3(b.pos.x, CityBuilding.height(b), b.pos.z)
		if Quarter.at(top) == quarter:
			t.left.append(top)
	return t


func _next(from: Vector3) -> void:
	bot = null
	_rest = 0.5
	var able := left.filter(func(q: Vector3) -> bool: return q.distance_to(from) > NEAR and q.distance_to(from) < FAR)
	able.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _worth(a, from) < _worth(b, from))
	for k in mini(3, able.size()):
		var to: Vector3 = able[(_lost + k) % able.size()]
		var plan := planner.to_point(from, to, {"by": "roof", "pace": "sprint", "dy": 4.0, "reach": 4, "banned": _banned, "most": 30.0})
		if not plan.ok:
			left.erase(to)
			been.append(to)
			continue
		been.append(to)
		left.erase(to)
		_lost = 0
		bot = BotDriver.along(plan.steps.slice(0, -1) if plan.steps.size() > 1 else plan.steps) # the last one is the middle of the roof
		bot.max_falls = 0
		break
	if bot == null: # hemmed in: shuffle along and look again
		_back = 0.4
		_push = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 0.5
	while been.size() > 10:
		left.append(been.pop_front())


## Onwards rather than back.
func _worth(q: Vector3, from: Vector3) -> float:
	var on := play.player.facing.dot((q - from).normalized())
	return absf(q.distance_to(from) - 26.0) - on * 14.0


func fill(i: PlayerIntent, node: Node3D, dt: float) -> void:
	var p := node as Player
	i.dir = Vector3.ZERO
	i.run = true
	if bot == null or bot.done:
		if bot != null and bot.error != "":
			var s: Dictionary = bot.steps[mini(bot.index, bot.steps.size() - 1)]
			print("tour: %s" % bot.report())
			if s.has("key"):
				_banned[s.key] = 60.0
			_back = 0.6
			_push = -p.intent.look if p.intent.look.length() > 0.1 else -p.facing
			_lost = 1 + randi() % 5
			bot = null
		if _back > 0.0: # that did not go: step away from it
			_back -= dt
			i.dir = _push
			i.let_go = p.state in [&"hang", &"swing"] and _back < 0.1
		elif _rest > 0.0 and bot == null:
			_rest -= dt
		elif p.state in [&"ground", &"balance", &"slide"]:
			_next(p.global_position)
		elif p.state in [&"hang", &"swing"]:
			i.let_go = true
	if bot != null:
		bot.fill(i, p, dt)
		# people hold the stick forward through a jump, they do not aim with it
		var s: Dictionary = bot._step()
		if not bot.done and p.state == &"air" and s.get("via", "") == "jump":
			var off := ((s.to as Vector3) - p.global_position) * Vector3(1, 0, 1)
			if off.length() > 0.8:
				i.dir = off.normalized()
		elif i.dir.length() < 0.2 and p.state == &"ground" and p.speed() > 2.0:
			i.dir = p.planar().normalized()
	if sharp:
		_well_timed(i, p)


func _well_timed(i: PlayerIntent, p: Player) -> void:
	if p.state == &"swing":
		i.jump = float(p.pose_info.swing_angle) > 0.6 and p.velocity.dot(p.facing) > 0.5
	elif p.state == &"air" and p.velocity.y < -8.0:
		var drop := p.global_position.y - p.probe.ground(p.global_position, 0.0, 3.0)
		i.slide = i.slide or drop < -p.velocity.y * 0.1
