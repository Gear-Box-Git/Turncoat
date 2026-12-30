extends MoveState
## Trellises, nets and ladders.

var _c: ClimbSurface
var _x := 0.0
var _y := 0.0
var _v := Vector2.ZERO
var _t := 0.0


func enter(d: Dictionary) -> void:
	_c = d.surface
	var q := _c.local(p.global_position)
	_x = clampf(q.x, -_side_room(), _side_room())
	_y = clampf(q.y, 0.0, _c.size.y)
	_v = Vector2(0, maxf(0.0, minf(p.velocity.y, 3.0)))
	_t = 0.0
	p.set_low(false)
	var was := p.global_position
	p.global_position = _at()
	p.visual_offset += was - p.global_position
	p.velocity = Vector3.ZERO
	p.set_state(&"climb")


func _side_room() -> float:
	return maxf(0.0, _c.size.x * 0.5 - 0.25)


func _at() -> Vector3:
	return _c.global_transform * Vector3(_x, _y, T.WALL_GAP + 0.04)


func tick(dt: float) -> void:
	if not is_instance_valid(_c) or not _c.is_inside_tree():
		p.go(&"air")
		return
	_t += dt
	var n := _c.normal()
	var d := p.intent.dir
	var into := d.dot(-n)
	var lat := d.dot(_c.side())
	p.turn_to(-n, 20.0)
	p.fall_ref = p.global_position.y
	if p.intent.let_go:
		p.catch_after = p.clock + 0.45
		p.velocity = n * 0.6
		p.go(&"air")
		return
	if p.jump_buffered() and _t > 0.1:
		p.catch_after = p.clock + 0.3
		if absf(lat) > 0.45 and absf(lat) > absf(into):
			p.velocity = _c.side() * signf(lat) * 4.4 + n * 0.5 + UP * 4.3
			p.use_jump()
			p.jumped.emit(&"climb")
			p.go(&"air", {"jump": &"hang", "wall": -n})
			return
		if into <= 0.3:
			var out := (d if into < -0.3 else n).normalized()
			p.facing = out
			p.leap(out * 5.0 + UP * 4.9, &"climb")
			return
		p.use_jump()
		_v.y = 4.6 # a lunge upwards
	var speed := T.CLIMB_FAST if p.intent.run else T.CLIMB
	var want := Vector2(signf(lat) * 1.6 if absf(lat) > 0.45 else 0.0, 0.0)
	if absf(into) > 0.3:
		want.y = speed if into > 0.0 else -speed * 1.2
	_v = _v.move_toward(want, 22.0 * dt)
	if _v.y > 0.0 and _top(n):
		return
	var was := p.global_position
	_x = clampf(_x + _v.x * dt, -_side_room(), _side_room())
	_y = minf(_y + _v.y * dt, maxf(0.0, _c.size.y - 1.2))
	var to := _at()
	if not p.probe.fits(to, 1.6, 0.2) and p.probe.fits(was, 1.6, 0.2):
		_y = _c.local(was).y
		_x = _c.local(was).x
		to = was
		_v = Vector2.ZERO
	p.global_position = to
	p.velocity = (to - was) / dt
	var floor_y := p.probe.ground(p.global_position, 0.4, 0.05)
	if _v.y < 0.0 and (floor_y > -INF or _y < -0.05):
		p.velocity = Vector3.ZERO
		p.catch_after = p.clock + 0.2
		p.go(&"ground" if floor_y > -INF else &"air")


## The hands reach a lip above: go over it.
func _top(n: Vector3) -> bool:
	var l := p.probe.ledge(p.global_position, -n, 0.6, T.REACH_UP, 0.6, true)
	if l == null or l.edge.y - p.global_position.y > T.HANG:
		return false
	return pull_up(l)


func fill_pose(info: Dictionary) -> void:
	if not is_instance_valid(_c):
		return
	var up := fposmod(_y, 0.64) / 0.64
	var s := _c.side() * 0.2
	var wall := p.global_position - _c.normal() * (T.WALL_GAP + 0.02) + UP * 1.45
	info.hand_l = wall - s + UP * 0.35 * absf(up * 2.0 - 1.0)
	info.hand_r = wall + s + UP * 0.35 * (1.0 - absf(up * 2.0 - 1.0))
	info.wall_normal = _c.normal()
	info.climb_dir = _v
