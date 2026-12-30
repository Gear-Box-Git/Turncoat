class_name RoofTour
extends RefCounted
## Somebody running over the roofs for the joy of it: sprints to a roof a fair
## way off, then to the next, and never goes down to the street if there is
## another way. Shows how long a run lasts before something stops it.

const STARTS := ["home_yellow", "home_red", "home_blue", "home_green"]
const NEAR := 14.0
const FAR := 45.0

var play: Play
var planner: RoutePlanner
var left: Array[Vector3] = []
var been: Array[Vector3] = []
var bot: BotDriver
var _banned := {}
var _back := 0.0
var _push := Vector3.ZERO
var _lost := 0


static func make(p: Play, quarter: int) -> RoofTour:
	var t := RoofTour.new()
	t.play = p
	t.planner = RoutePlanner.new(p.city)
	t.planner.nav.ignore(p.moving_bodies())
	if p.city.has_marker(STARTS[quarter]):
		p.player.warp(p.city.marker(STARTS[quarter]))
	for b: Dictionary in p.city.buildings():
		var top := Vector3(b.pos.x, CityBuilding.height(b), b.pos.z)
		if Quarter.at(top) == quarter:
			t.left.append(top)
	return t


func _next(from: Vector3) -> void:
	bot = null
	var able := left.filter(func(q: Vector3) -> bool: return q.distance_to(from) > NEAR and q.distance_to(from) < FAR)
	able.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _worth(a, from) < _worth(b, from))
	able = able.slice(mini(_lost, maxi(0, able.size() - 1)))
	_lost = 0
	for k in mini(6, able.size()):
		var to: Vector3 = able[k]
		var plan := planner.to_point(from, to, {"by": "roof", "pace": "sprint", "dy": 2.5, "reach": 4, "banned": _banned})
		if not plan.ok:
			left.erase(to)
			continue
		if (plan.steps as Array).any(func(s: Dictionary) -> bool: return s.has("to") and s.to.y < 2.0):
			if k < 5:
				continue
		been.append(to)
		if been.size() > 8:
			left.append(been.pop_front())
		left.erase(to)
		bot = BotDriver.along(plan.steps.slice(0, -1) if plan.steps.size() > 1 else plan.steps) # the last one is the middle of the roof
		bot.max_falls = 0
		return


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
