class_name BotDriver
extends RefCounted
## Plays a route through PlayerIntent alone, so a finished route proves that a
## person could do it.
##
## A step is a Dictionary:
##   to: Vector3        where the step ends (feet)
##   pace: String       walk | jog | sprint (default jog)
##   via: String        "" walk or run there       jump   leap at the edge (or at `at`)
##                      climb  wall, ledge, trellis swing  line; `at` = the line
##                      banner slide down a banner  vault  run held at an obstacle
##                      drop   off an edge; hang:true lowers by the hands first
##                      awning bounce on `at`       shimmy along a lip
##                      slide  under or along       cut, interact  at `at` or `to`
##                      wait   `seconds`, or until `until` (Callable) is true
##                      bow    let_go once          mark is the camera's job
##   at: Vector3        take-off point, line, banner top, awning or thing to use
##   radius: float      how near counts (0.7)       timeout: float  seconds

signal step_done(index: int)
signal finished()
signal failed(index: int, reason: String)

var steps: Array = []
var index := 0
var done := false
var error := ""
var time := 0.0
var falls := 0
var max_falls := 2
var log_lines: PackedStringArray = []

var _t := 0.0
var _phase := 0
var _best := INF
var _best_t := 0.0
var _tries := 0
var _dodge := 0.0
var _dodge_side := 1.0
var _was_fallen := false
var _pressed_at := -9.0
var _bounced := false
var _released := false
var _hooked := false


static func along(p_steps: Array) -> BotDriver:
	var b := BotDriver.new()
	b.steps = p_steps
	return b


func is_ok() -> bool:
	return done and error == ""


func report() -> String:
	if error != "":
		return "step %d (%s): %s" % [index, _step().get("via", "run"), error]
	return "done in %.1f s, %d falls" % [time, falls] if done else "on step %d of %d" % [index, steps.size()]


func _step() -> Dictionary:
	return steps[index] if index < steps.size() else {}


func fill(i: PlayerIntent, node: Node3D, dt: float) -> void:
	var p := node as Player
	i.dir = Vector3.ZERO
	i.run = false
	i.jump_held = false
	i.slide = false
	i.interact_held = false
	if not _hooked:
		_hooked = true
		p.jumped.connect(func(k: StringName) -> void: _bounced = _bounced or k == &"awning")
	if done:
		return
	if index >= steps.size():
		_finish("")
		return
	time += dt
	_t += dt
	if p.state == &"fallen":
		_was_fallen = true
		return
	if _was_fallen:
		_was_fallen = false
		_after_fall(p)
		return
	var s := _step()
	if _t > float(s.get("timeout", _default_timeout(p, s))):
		_finish("timed out at %s in %s" % [_v(p.global_position), p.state])
		return
	i.run = s.get("pace", "jog") == "sprint"
	_dodge = maxf(0.0, _dodge - dt)
	match str(s.get("via", "")):
		"", "vault", "slide": _go(i, p, s)
		"jump": _jump(i, p, s)
		"climb": _climb(i, p, s)
		"swing": _swing(i, p, s)
		"banner": _banner(i, p, s)
		"drop": _drop(i, p, s)
		"awning": _awning(i, p, s)
		"shimmy": _shimmy(i, p, s)
		"cut", "interact": _use(i, p, s)
		"wait": _wait(p, s)
		"bow":
			i.let_go = _phase == 0
			_phase = 1
			if _t > float(s.get("seconds", 0.5)):
				_next(p)
		_: _finish("unknown via %s" % s.via)
	if i.dir != Vector3.ZERO:
		i.look = i.dir.normalized()
	_watch(i, p, s, dt)


# --- Ways of moving ----------------------------------------------------------------

func _go(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var to: Vector3 = s.to
	_steer(i, p, to, s)
	if s.get("via", "") == "vault":
		i.run = true
	elif s.get("via", "") == "slide":
		i.slide = p.speed() > 3.0 or p.state == &"slide"
	if _on_foot(p) and _near(p, to, s):
		_next(p)


func _jump(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var to: Vector3 = s.to
	if _phase == 0:
		if s.has("at"):
			var at: Vector3 = s.at
			_steer(i, p, at, s)
			var off := _flat(at - p.global_position)
			if off.length() < 0.3 + p.speed() * 0.03 or (off.length() < 1.2 and off.dot(_flat(to - at)) < 0.0):
				_phase = 1
		else:
			_steer(i, p, to, s)
			if _on_foot(p) and (_edge_ahead(p, i.dir) or _wall_ahead(p, i.dir)):
				_phase = 1
		if _phase == 1:
			i.dir = _flat(to - p.global_position).normalized()
			_press(i)
			return
		if _on_foot(p) and _near(p, to, s):
			_next(p)
		return
	_fly(i, p, to)
	if p.state == &"hang":
		i.run = true
		i.dir = -(p.pose_info.wall_normal as Vector3)
	if _on_foot(p) and _t > 0.1 and p.grounded_for > 0.03 and time - _pressed_at > 0.15:
		if _near(p, to, s, 0.9):
			_next(p)
		else:
			_phase = 0


func _climb(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var to: Vector3 = s.to
	i.run = true
	if _phase == 0 and s.has("at"):
		_steer(i, p, s.at, s)
		i.run = false
		if _flat((s.at as Vector3) - p.global_position).length() < 0.45:
			_phase = 1
		return
	var n: Vector3 = p.pose_info.get("wall_normal", Vector3.ZERO)
	if p.state in [&"hang", &"climb", &"wallrun"] and n != Vector3.ZERO:
		i.dir = -n
		if p.state == &"climb": # keep under the goal
			var side := n.cross(Vector3.UP)
			var off := (to - p.global_position).dot(side)
			if absf(off) > 0.3 and to.y - p.global_position.y < 3.0:
				i.dir = (-n + side * signf(off) * 0.9).normalized()
		elif p.state == &"hang" and _t - _best_t > 0.7 and time - _pressed_at > 0.7:
			_press(i)
		return
	_steer(i, p, to, s)
	i.run = true
	if _on_foot(p) and to.y - p.global_position.y > 0.6 and p.speed() < 0.5 and time - _pressed_at > 0.6 and _wall_ahead(p, i.dir):
		_press(i)
	if _on_foot(p) and absf(p.global_position.y - to.y) < 0.7 and _near(p, to, s):
		_next(p)


func _swing(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var to: Vector3 = s.to
	if p.state == &"swing":
		if _phase == 3 and s.get("chain", false) and _near(p, to, s, 2.5):
			_next(p)
			return
		if _phase < 2:
			_phase = 2
			_pressed_at = time
		i.dir = _flat(to - p.global_position).normalized()
		if time - _pressed_at > float(s.get("hold", 0.12)) and not _released:
			_released = true
			_press(i)
		return
	if _phase == 2:
		_phase = 3
	if _phase == 3:
		_fly(i, p, to)
		i.jump_held = s.get("chain", false)
		i.run = true
		if p.state == &"hang":
			i.dir = -(p.pose_info.wall_normal as Vector3)
		if _on_foot(p):
			_steer(i, p, to, s)
			if _near(p, to, s, 0.5):
				_next(p)
		return
	var at: Vector3 = s.get("at", to)
	_steer(i, p, at, s)
	i.jump_held = true
	if p.state == &"air":
		return
	if _on_foot(p) and time - _pressed_at > 0.5:
		var off := _flat(at - p.global_position).length()
		if _edge_ahead(p, i.dir) or off < 1.2 + p.speed() * 0.22:
			_press(i)


func _banner(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var b := _nearest_banner(p, s.get("at", p.global_position))
	if p.state == &"banner":
		_phase = 1
		i.slide = true
		if s.has("off") and p.global_position.y - s.to.y < float(s.off):
			i.dir = _flat((s.to as Vector3) - p.global_position).normalized()
			_press(i)
		return
	if _phase == 1:
		_fly(i, p, s.to)
		if _on_foot(p):
			_steer(i, p, s.to, s)
			if _near(p, s.to, s):
				_next(p)
		return
	if b == null:
		_finish("no banner near %s" % _v(p.global_position))
		return
	var rel := p.global_position - b.top
	if _on_foot(p):
		if (rel.dot(b.normal) > -1.6 and absf(b.across(p.global_position)) < b.size.x * 0.5) or _edge_ahead(p, i.dir):
			i.slide = true
			i.dir = b.normal
		else:
			_steer(i, p, b.top - b.normal * 0.8, s)
	else:
		_steer(i, p, b.centre(), s)
		i.slide = true


func _drop(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var to: Vector3 = s.to
	if s.get("hang", false):
		if p.state == &"hang" and p.move_name() == &"hang":
			i.let_go = _phase == 1
			_phase = 2
			return
		if _phase == 0 and _on_foot(p):
			_steer(i, p, s.get("at", to), s)
			if _flat((s.get("at", to) as Vector3) - p.global_position).length() < 1.8:
				i.dir = i.dir.limit_length(0.45)
			if _edge_ahead(p, i.dir, 0.45) or p.speed() < 0.1 and _t > 0.4:
				i.let_go = true
				_phase = 1
			return
	if _on_foot(p):
		_steer(i, p, to, s)
		if _near(p, to, s):
			_next(p)
	else:
		_fly(i, p, to)


func _awning(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var at: Vector3 = s.at
	var to: Vector3 = s.to
	if _phase == 0:
		_bounced = false
		_phase = 1
	i.jump_held = to.y > at.y + 1.0
	if _bounced:
		_fly(i, p, to)
		i.run = true
		if p.state == &"hang":
			i.dir = -(p.pose_info.wall_normal as Vector3)
		if _on_foot(p) and p.grounded_for > 0.03:
			_steer(i, p, to, s)
			if _near(p, to, s, 0.5):
				_next(p)
		return
	if _on_foot(p):
		_steer(i, p, at, s)
		var gap := _flat(at - p.global_position).length()
		if _edge_ahead(p, i.dir) and gap > 1.6:
			_press(i)
	else:
		_fly(i, p, at if p.global_position.y > at.y + 0.6 else to)
		i.let_go = true # keep the hands off the wall it is passing


func _shimmy(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var off := _flat((s.to as Vector3) - p.global_position)
	var n: Vector3 = p.pose_info.get("wall_normal", Vector3.ZERO)
	var side := n.cross(Vector3.UP)
	i.dir = side * signf(off.dot(side)) if side != Vector3.ZERO else off.normalized()
	i.run = s.get("pace", "jog") == "sprint"
	if off.length() < float(s.get("radius", 0.6)):
		_next(p)
	elif p.state != &"hang":
		_finish("lost the lip at %s" % _v(p.global_position))


func _use(i: PlayerIntent, p: Player, s: Dictionary) -> void:
	var at: Vector3 = s.get("at", s.get("to", p.global_position))
	if _phase == 0:
		var stand: Vector3 = s.get("to", at)
		_steer(i, p, stand, s)
		if _on_foot(p) and _near(p, stand, s):
			_phase = 1
			_pressed_at = time
		return
	i.dir = Vector3.ZERO
	if p.speed() > 0.3:
		return
	if _phase == 1:
		i.interact = true
		i.interact_held = true
		_phase = 2
		_pressed_at = time
	elif time - _pressed_at > float(s.get("seconds", 0.45)):
		_next(p)


func _wait(p: Player, s: Dictionary) -> void:
	if s.has("until"):
		if (s.until as Callable).call():
			_next(p)
	elif _t >= float(s.get("seconds", 1.0)):
		_next(p)


# --- Helpers ----------------------------------------------------------------

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func _v(v: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [v.x, v.y, v.z]


func _on_foot(p: Player) -> bool:
	return p.state in [&"ground", &"balance", &"slide", &"bow"]


func _near(p: Player, to: Vector3, s: Dictionary, extra := 0.0) -> bool:
	return _flat(to - p.global_position).length() < float(s.get("radius", 0.7)) + extra and absf(to.y - p.global_position.y) < 1.1


func _press(i: PlayerIntent) -> void:
	i.jump = true
	i.jump_held = true
	_pressed_at = time


func _steer(i: PlayerIntent, p: Player, to: Vector3, s: Dictionary) -> void:
	var off := _flat(to - p.global_position)
	var d := off.normalized() if off.length() > 0.05 else Vector3.ZERO
	if _dodge > 0.0:
		d = d.rotated(Vector3.UP, 1.2 * _dodge_side)
	i.dir = d * (0.45 if s.get("pace", "jog") == "walk" else 1.0)
	if to.y - p.global_position.y > 1.3 and _on_foot(p) and _wall_ahead(p, d):
		i.run = true # below where it should be: climb back


## In the air: aim to be over the target when the feet get there.
func _fly(i: PlayerIntent, p: Player, to: Vector3) -> void:
	var off := _flat(to - p.global_position)
	var h := maxf(0.0, p.global_position.y - to.y)
	var vy := p.velocity.y
	var g := MoveTune.GRAV_DOWN
	var t := maxf(0.12, (vy + sqrt(maxf(0.0, vy * vy + 2.0 * g * h))) / g)
	var want := off / t
	var dv := want - p.planar()
	if dv.length() < 0.4 and want.length() > 0.5:
		dv = want
	i.dir = dv.limit_length(1.0) if dv.dot(off) > 0.0 or off.length() < 2.0 else off.normalized()


func _edge_ahead(p: Player, dir: Vector3, reach := -1.0) -> bool:
	if dir.length() < 0.1:
		return false
	var d := reach if reach > 0.0 else 0.12 + p.speed() * 0.034
	return p.probe.ground(p.global_position + dir.normalized() * d, 0.4, 0.9) == -INF


func _wall_ahead(p: Player, dir: Vector3) -> bool:
	if dir.length() < 0.1:
		return false
	return not p.probe.clear(p.global_position + Vector3.UP * 0.8, p.global_position + Vector3.UP * 0.8 + dir.normalized() * 0.7)


func _nearest_banner(p: Player, at: Vector3) -> Banner:
	var best: Banner = null
	for b: Banner in p.get_tree().get_nodes_in_group(&"banner"):
		if best == null or b.top.distance_to(at) < best.top.distance_to(at):
			best = b
	return best if best != null and best.top.distance_to(at) < 14.0 else null


func _default_timeout(p: Player, s: Dictionary) -> float:
	if s.get("via", "") == "wait":
		return float(s.get("seconds", 1.0)) + 60.0
	if not _step().has("_limit"):
		var far := _flat(s.get("to", s.get("at", p.global_position)) - p.global_position).length()
		var speed: float = {"walk": 1.2, "jog": 3.2, "sprint": 4.5}.get(s.get("pace", "jog"), 3.2)
		s["_limit"] = 7.0 + far / speed * 1.6 + _t
	return s["_limit"]


## Notices no progress and tries what a person would: jump, step round, step
## round the other way, then give up and say where.
func _watch(i: PlayerIntent, p: Player, s: Dictionary, _dt: float) -> void:
	if done or _t == 0.0 or not s.has("to") or s.get("via", "") in ["wait", "cut", "interact", "bow"]:
		return
	var d := (s.to as Vector3).distance_to(p.global_position)
	if d < _best - 0.12 or p.state == &"swing":
		_best = d
		_best_t = _t
		return
	if _t - _best_t < 1.4:
		return
	_best_t = _t
	_best = d + 0.3
	_tries += 1
	match _tries:
		1 when p.carrying != &"": ## a jump would drop it
			_dodge = 0.7
			_dodge_side = 1.0
		1: _press(i)
		2, 3:
			_dodge = 0.7
			_dodge_side = 1.0 if _tries == 2 else -1.0
		4: _press(i)
		_: _finish("stuck at %s in %s, %.1f m short" % [_v(p.global_position), p.state, d])


func _after_fall(p: Player) -> void:
	falls += 1
	log_lines.append("fell on step %d" % index)
	if falls > max_falls:
		_finish("fell %d times, last at step %d" % [falls, index])
		return
	var back := index
	while back > 0:
		if steps[back - 1].has("to") and (steps[back - 1].to as Vector3).distance_to(p.global_position) < 5.0:
			break
		back -= 1
	if back == 0:
		back = index
	index = back
	_reset()


func _reset() -> void:
	_t = 0.0
	_phase = 0
	_best = INF
	_best_t = 0.0
	_tries = 0
	_dodge = 0.0
	_pressed_at = -9.0
	_released = false
	if index < steps.size():
		steps[index].erase("_limit")


func _next(p: Player) -> void:
	log_lines.append("%5.1fs step %d %s at %s" % [time, index, _step().get("via", "run"), _v(p.global_position)])
	step_done.emit(index)
	index += 1
	_reset()
	if index >= steps.size():
		_finish("")


func _finish(why: String) -> void:
	done = true
	error = why
	if why == "":
		finished.emit()
	else:
		failed.emit(index, why)
