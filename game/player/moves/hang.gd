extends MoveState
## By the hands from any lip: shimmy, round corners, pull up, leap off.

var _l: MoveProbe.Ledge
var _t := 0.0
var _push := 0.0
var _slide := 0.0 ## sideways speed
const CLIMB_REACH := 1.1 ## from the body to the edge of a trellis beside it


func enter(d: Dictionary) -> void:
	_l = d.ledge
	_t = 0.0
	_push = 0.0
	_slide = 0.0
	p.set_low(false)
	p.velocity = Vector3.ZERO
	p.catch_below = INF
	_settle()
	p.set_state(&"hang")


func _settle() -> void:
	var to := _l.hang_pos()
	var off := p.global_position - to
	if off.length() < 1.2:
		p.visual_offset += off
	p.global_position = to
	p.fall_ref = to.y


func tick(dt: float) -> void:
	_t += dt
	var here := p.probe.ledge_near(_l.edge, _l.normal)
	if here == null:
		p.go(&"air")
		return
	_l = here
	p.turn_to(-_l.normal, 22.0)
	var d := p.intent.dir
	var into := d.dot(-_l.normal)
	var lat := d.dot(_l.side())
	if p.intent.let_go:
		_drop()
		return
	if p.jump_buffered() and _t > 0.05:
		_jump(d, into, lat)
		return
	if into > 0.45 and into > absf(lat):
		_push += dt
		if (p.intent.run and _t > 0.06) or _push > 0.2:
			if pull_up(_l) or (p.intent.run and _leap_up()) or (_push > 0.25 and _over_to_climb()):
				return
	else:
		_push = 0.0
	var want := 0.0
	if absf(lat) > 0.35 and absf(lat) >= absf(into) * 0.7:
		want = signf(lat) * (T.SHIMMY_FAST if p.intent.run else T.SHIMMY)
	_slide = move_toward(_slide, want, 12.0 * dt)
	if absf(_slide) > 0.01:
		_shimmy(dt)
	else:
		p.velocity = Vector3.ZERO
		_settle()


func _shimmy(dt: float) -> void:
	var s := signf(_slide)
	var way := _l.side() * s
	var move := way * absf(_slide) * dt
	var lead := p.probe.ledge_near(_l.edge + move + way * 0.2, _l.normal)
	var next := p.probe.ledge_near(_l.edge + move, _l.normal)
	if lead != null and next != null and p.probe.fits(next.hang_pos(), 1.6, 0.2) \
			and p.probe.clear(p.global_position + UP * 1.2, p.global_position + UP * 1.2 + way * 0.42):
		_l = next
		var was := p.global_position
		_settle()
		p.velocity = (p.global_position - was) / dt
		p.visual_offset -= was - p.global_position # moving, not a teleport
		return
	_slide = 0.0
	p.velocity = Vector3.ZERO
	var round_to := _corner(way)
	if round_to != null:
		_turn_corner(round_to, way)


## The lip round an outside or inside corner, if there is one.
func _corner(way: Vector3) -> MoveProbe.Ledge:
	var y := _l.edge.y - 0.06
	# inside: a wall crosses the way
	var from := Vector3(p.global_position.x, y, p.global_position.z)
	var h := p.probe.ray(from, from + way * 0.75)
	if h and h.normal != Vector3.ZERO and absf(h.normal.y) < 0.5:
		var n := Vector3(h.normal.x, 0, h.normal.z).normalized()
		var at: Vector3 = h.position + _l.normal * 0.12
		var l := p.probe.ledge_near(Vector3(at.x, _l.edge.y, at.z), n)
		if l != null and p.probe.fits(l.hang_pos(), 1.6, 0.2):
			return l
		return null
	# outside: look back at the side face from beyond the corner
	var past := _l.edge + way * 0.75 - _l.normal * 0.36
	past.y = y
	h = p.probe.ray(past, past - way * 0.8)
	if h.is_empty() or h.normal == Vector3.ZERO or absf(h.normal.y) > 0.5 or h.normal.dot(way) < 0.4:
		return null
	var out := Vector3(h.normal.x, 0, h.normal.z).normalized()
	var l := p.probe.ledge_near(Vector3(h.position.x, _l.edge.y, h.position.z), out)
	return l if l != null and p.probe.fits(l.hang_pos(), 1.6, 0.2) else null


func _turn_corner(l: MoveProbe.Ledge, way: Vector3) -> void:
	var a := p.global_position
	var c := l.hang_pos()
	var outside := l.normal.dot(way) > 0.0
	var b := (a + c) * 0.5
	if outside:
		b = a + way * maxf(0.0, (c - a).dot(way))
	p.go(&"path", {"state": &"hang", "time": 0.36 if p.intent.run else 0.5, "face": -l.normal,
		"path": func(u: float) -> Vector3: return a.lerp(b, u).lerp(b.lerp(c, u), u),
		"exit": func() -> void: p.go(&"hang", {"ledge": l}),
		"hands": [l.edge + l.side() * 0.2, l.edge - l.side() * 0.2]})


func _jump(d: Vector3, into: float, lat: float) -> void:
	p.use_jump()
	if into < -0.3:
		p.facing = d.normalized()
		p.catch_after = p.clock + 0.12
		p.leap(d.normalized() * 5.2 + UP * 4.9, &"hang")
	elif absf(lat) > 0.45 and absf(lat) > into:
		p.catch_after = p.clock + 0.22
		p.velocity = _l.side() * signf(lat) * 4.4 + _l.normal * 0.35 + UP * 4.3
		p.jumped.emit(&"hang")
		p.go(&"air", {"jump": &"hang", "wall": -_l.normal})
	elif pull_up(_l) or _leap_up() or _over_to_climb():
		return
	elif into > 0.3:
		return # no way up here: pushing at the wall never throws him off it
	else:
		p.catch_after = p.clock + 0.12
		p.facing = _l.normal
		p.leap(_l.normal * 4.6 + UP * 4.9, &"hang")


func _leap_up() -> bool:
	var up := p.probe.ledge(p.global_position, -_l.normal, T.HANG + 0.2, T.HANG + 1.8, 0.6)
	if up == null:
		return false
	p.go(&"wallrun", {"normal": _l.normal, "limit": up.edge.y - T.HANG + 0.1, "above": _l.edge.y + 0.1})
	return true


## Nothing to pull up on to, but a trellis or ladder within reach on this wall.
func _over_to_climb() -> bool:
	var best: ClimbSurface = null
	var best_x := 0.0
	var gap := CLIMB_REACH
	for c: ClimbSurface in p.near(&"climb"):
		var q := c.local(p.global_position)
		var off := maxf(0.0, absf(q.x) - c.size.x * 0.5)
		if c.normal().dot(_l.normal) < 0.9 or off > gap or q.y < -0.4 or q.y > c.size.y - 1.0 or q.z < -0.1 or q.z > 0.75:
			continue
		var x := clampf(q.x, -maxf(0.0, c.size.x * 0.5 - 0.25), maxf(0.0, c.size.x * 0.5 - 0.25))
		var to := c.global_transform * Vector3(x, maxf(q.y, 0.0), T.WALL_GAP + 0.04)
		if p.probe.clear(p.global_position + UP * 1.2, to + UP * 1.2) and p.probe.fits(to, 1.6, 0.2):
			best = c
			best_x = x
			gap = off
	if best == null:
		return false
	var from := p.global_position
	var at := best.global_transform * Vector3(best_x, maxf(best.local(from).y, 0.0), T.WALL_GAP + 0.04)
	p.use_jump()
	p.go(&"path", {"state": &"hang", "time": 0.2 + from.distance_to(at) * 0.3, "face": -_l.normal,
		"path": func(u: float) -> Vector3: return from.lerp(at, smoothstep(0.0, 1.0, u)),
		"exit": func() -> void: p.go(&"climb", {"surface": best}),
		"hands": [at + UP * T.HANG - _l.normal * T.WALL_GAP + best.side() * 0.15, at + UP * T.HANG - _l.normal * T.WALL_GAP - best.side() * 0.15]})
	return true


func _drop() -> void:
	p.catch_below = _l.edge.y - 0.5
	p.velocity = _l.normal * 0.4 - UP * 0.5
	p.go(&"air")
	p.catch_after = p.clock + 0.1


func fill_pose(info: Dictionary) -> void:
	info.hand_l = _l.edge - _l.side() * 0.22
	info.hand_r = _l.edge + _l.side() * 0.22
	info.wall_normal = _l.normal
	info.climb_dir = Vector2(_slide, 0)
