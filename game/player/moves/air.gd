extends MoveState
## Jumping and falling: gentle steering, and hands that look for anything to hold.

var _t := 0.0
var _coyote := false
var _spent := false ## wall run-up used since the ground
var _kicks := 0
var _start_y := 0.0
var _reach := 0.0 ## planar speed the jump left with
var _bend := Vector3.ZERO
var _bend_dir := Vector3.ZERO
var _wall := Vector3.ZERO ## leaping along a wall: keep looking at it
var _good_end := false
var _jump: StringName = &""
var _still := 0.0
var _turned := false ## the stick came round just after the jump


## data: jump (kind), bend, coyote, wall, spent, chained
func enter(d: Dictionary) -> void:
	_t = 0.0
	_jump = d.get("jump", &"")
	_coyote = d.get("coyote", false)
	if not d.get("spent", false) and not _jump in [&"wall", &"hang"]:
		_kicks = 0
	_spent = d.get("spent", false)
	_wall = d.get("wall", Vector3.ZERO)
	_bend = d.get("bend", Vector3.ZERO)
	_bend_dir = p.planar().normalized()
	_start_y = p.fall_ref
	_reach = maxf(p.speed(), 3.0)
	_still = 0.0
	_turned = false
	_good_end = false
	if p.is_low() and p.probe.fits(p.global_position):
		p.set_low(false)
	if not p.is_on_floor() or _jump != &"":
		var r := p.probe.predict(p.global_position, p.velocity, [], p.near(&"beam"))
		_good_end = r.what == "beam" or (r.what in ["floor", "ledge"] and r.drop < 2.6)
	p.set_state(&"air")


func tick(dt: float) -> void:
	_t += dt
	if p.is_low() and p.probe.fits(p.global_position):
		p.set_low(false)
	if p.jump_buffered() and _try_air_jump():
		return
	if p.intent.let_go:
		p.catch_after = p.clock + 0.35
	_steer(dt)
	var vy := p.velocity.y
	p.velocity.y = maxf(vy - (T.GRAV_UP if vy > 0.0 else T.GRAV_DOWN) * dt, -T.FALL_MAX)
	p.fall_ref = maxf(p.fall_ref, p.global_position.y - 1.2)
	if p.clock >= p.catch_after and _catch():
		return
	_to_beam(dt)
	var before := p.velocity
	var was := p.global_position
	p.move_and_slide()
	if p.is_on_floor() and before.y <= 0.5:
		_land(before)
		return
	_unwedge(dt, was)


func _steer(dt: float) -> void:
	var d := p.intent.dir
	var flat := p.planar()
	# thumb and jump button are pressed as one, but the thumb arrives later
	if _jump in [&"run", &"stand"] and _t <= T.TURN_GRACE * p.assist() and d.length() > 0.5:
		if _turned or d.normalized().dot(_bend_dir) < 0.9:
			_turned = true
			_bend = Vector3.ZERO
			flat = flat.move_toward(d.normalized() * maxf(_reach, T.JUMP_STAND_PLANAR), T.TURN_RATE * dt)
			p.velocity.x = flat.x
			p.velocity.z = flat.z
			p.turn_to(d, 16.0)
			return
	elif _turned:
		_turned = false
		_bend = _assist_bend(p.velocity)
		_bend_dir = flat.normalized()
	if _bend != Vector3.ZERO and _t < 0.5:
		if d.length() > 0.2 and d.normalized().dot(_bend_dir) < 0.8:
			_bend = Vector3.ZERO
		else:
			flat = flat.move_toward(_bend, 12.0 * dt)
			p.velocity.x = flat.x
			p.velocity.z = flat.z
			p.turn_to(flat, 10.0)
			return
	if d.length() > 0.2:
		# straight off a bounce the way is still open to choose
		var fresh := _jump == &"awning" and _t < 0.3
		flat = flat.move_toward(d * maxf(_reach, 4.4 if fresh else 3.0), (40.0 if fresh else T.AIR_STEER) * dt)
		if _wall == Vector3.ZERO:
			p.turn_to(d, 7.0)
	p.velocity.x = flat.x
	p.velocity.z = flat.z


func _try_air_jump() -> bool:
	if _coyote and _t <= T.COYOTE * p.assist():
		p.global_position.y = maxf(p.global_position.y, _start_y - 0.25)
		jump_off()
		return true
	if _kicks >= 2:
		return false
	for d: Vector3 in [aim(), p.facing, -aim()]:
		var h := p.probe.ray(p.global_position + UP, p.global_position + UP + d * (T.RADIUS + 0.35))
		if h.is_empty() or h.normal == Vector3.ZERO or absf(h.normal.y) > 0.4:
			continue
		var n := Vector3(h.normal.x, 0, h.normal.z).normalized()
		var out := p.intent.dir.normalized() if p.intent.dir.length() > 0.2 else n
		if out.dot(n) < 0.4:
			out = (out + n * (0.7 - out.dot(n))).normalized()
		_kicks += 1
		p.facing = out
		p.fall_ref = minf(p.fall_ref, p.global_position.y + 1.0)
		p.leap(out * maxf(4.8, minf(p.speed(), 6.0)) + UP * 4.9, &"wall")
		return true
	return false


func _catch() -> bool:
	return _catch_line() or _catch_banner() or _catch_climb() or _catch_ledge()


func _catch_ledge() -> bool:
	var vy := p.velocity.y
	if vy < -19.0:
		return false
	var dirs: Array[Vector3] = []
	if _wall != Vector3.ZERO:
		dirs.append(_wall)
	dirs.append(aim())
	if dirs[-1].dot(p.facing) < 0.7 and p.intent.dir.length() <= 0.2:
		dirs.append(p.facing)
	var feet := p.global_position
	for d in dirs:
		var l := p.probe.ledge(feet, d, 0.03, T.REACH_UP, T.REACH_OUT * (0.8 + 0.2 * p.assist()), true)
		if l == null:
			_try_runup(d)
			if p.state == &"wallrun":
				return true
			continue
		if l.edge.y > p.catch_below:
			continue
		var h := l.edge.y - feet.y
		var apex := vy * vy / (2.0 * T.GRAV_UP) if vy > 0.0 else 0.0
		if apex > h - 0.1:
			continue
		if h <= 1.05:
			if vy <= 1.5 and mount(l, d, maxf(p.speed(), minf(_reach, 5.0))):
				p.fall_ref = l.edge.y
				return true
			continue
		if vy > 0.0 and apex > h - 1.0:
			continue
		if not p.probe.fits(l.hang_pos(), 1.6, 0.22):
			continue
		if p.probe.ground(l.hang_pos(), 0.5, 0.35) > -INF:
			if p.intent.dir.length() > 0.2:
				p.carry_speed = maxf(p.carry_speed, p.speed())
				return pull_up(l)
			continue
		grab(l)
		return true
	return false


func _try_runup(d: Vector3) -> void:
	if _spent or not p.intent.run or p.velocity.y < -3.0 or p.intent.dir.length() < 0.3:
		return
	var feet := p.global_position
	var h := p.probe.ray(feet + UP * 0.9, feet + UP * 0.9 + d * (T.RADIUS + 0.2))
	if h.is_empty() or h.normal == Vector3.ZERO or absf(h.normal.y) > 0.25 or h.normal.dot(d) > -T.WALL_FACE:
		return
	var limit := minf(_start_y + T.RUNUP_RISE, feet.y + 1.5)
	if limit < feet.y + 0.1 or p.probe.ledge(feet, d, T.REACH_UP, limit + T.REACH_UP - feet.y, 0.35) == null:
		return
	p.go(&"wallrun", {"normal": Vector3(h.normal.x, 0, h.normal.z).normalized(), "limit": limit})


func _catch_line() -> bool:
	var more := p.line_reach
	# a tap that lands well needs no line; holding on asks for one
	var asked := p.intent.jump_held and (not _good_end or _t > T.LINE_TAP)
	if more <= 0.0 and not asked and not (p.intent.run and not _good_end):
		return false
	var hands := p.global_position + UP * T.HANG
	for l: SwingLine in p.near(&"swing_line"):
		if p.clock < float(p.line_lock.get(l.get_instance_id(), -1.0)):
			continue
		var t := l.nearest(hands)
		var at := l.point(t)
		var off := at - hands
		if t < 0.03 or t > 0.97 or Vector2(off.x, off.z).length() > 0.85 + more or off.y > 0.75 + more or off.y < -0.95:
			continue
		var across := l.dir().cross(UP).normalized()
		if absf(p.velocity.dot(across)) < 1.2 and absf(p.velocity.y) < 2.0:
			continue
		# running along under a line is not swinging on it
		if more <= 0.0 and p.speed() > 1.0 and absf(p.velocity.dot(across)) < 0.45 * p.speed():
			continue
		if (p.moves(&"swing") as MoveState).call(&"room", l, t):
			p.go(&"swing", {"line": l, "t": t})
			return true
	return false


func _catch_banner() -> bool:
	for b: Banner in p.near(&"banner"):
		var at := p.global_position + UP * 0.9
		var out := (at - b.top).dot(b.normal)
		if out < -0.3 or out > 0.95 or absf(b.across(at)) > b.size.x * 0.5 + 0.15:
			continue
		var s := b.along(at)
		if s < -1.2 or s > b.size.y - 0.7:
			continue
		var into := p.intent.dir.dot(-b.normal) > 0.25 or p.velocity.dot(b.normal) < -1.0
		if p.intent.slide or (into and (p.intent.run or p.intent.jump_held)):
			p.go(&"banner", {"banner": b})
			return true
	return false


func _catch_climb() -> bool:
	if p.intent.dir.length() < 0.3:
		return false
	for c: ClimbSurface in p.near(&"climb"):
		var q := c.local(p.global_position)
		if absf(q.x) < c.size.x * 0.5 + T.CLIMB_ASIDE and q.y > -0.4 and q.y < c.size.y - 0.9 and q.z > -0.1 and q.z < 0.75 \
				and p.intent.dir.dot(-c.normal()) > 0.3 and p.velocity.dot(c.normal()) < 1.0:
			p.go(&"climb", {"surface": c})
			return true
	return false


## Near a beam, the feet find it.
func _to_beam(dt: float) -> void:
	if p.velocity.y > 1.0:
		return
	for b: Beam in p.near(&"beam"):
		var n := b.nearest(p.global_position)
		var h := p.global_position.y - n.y
		if h < -0.05 or h > 3.0:
			continue
		var vy := -p.velocity.y
		var t := maxf((-vy + sqrt(vy * vy + 2.0 * T.GRAV_DOWN * maxf(h, 0.0))) / T.GRAV_DOWN, dt)
		var side := b.dir().cross(UP).normalized()
		var off := (n - p.global_position).dot(side)
		var v := p.velocity.dot(side)
		if absf(off - v * t) > 0.75 or absf((n - p.global_position).dot(b.dir())) > 0.3:
			continue
		p.velocity += side * clampf(off / t - v, -26.0 * dt, 26.0 * dt)
		return


func _land(before: Vector3) -> void:
	p.read_surface()
	var hit := -before.y
	var drop := p.fall_ref - p.global_position.y
	p.catch_below = INF
	p.catch_after = 0.0
	p.line_lock.clear()
	var a := p.floor_meta(&"awning") as Awning
	if a != null:
		if a.wet:
			p.touch_cloth(a)
		if hit > 3.0:
			var up := a.bounce(p.intent.jump_held or p.jump_buffered())
			if up > 0.0:
				_bounce(before, up)
				return
		drop = 0.0
	p.landed(hit)
	p.velocity = Vector3(before.x, 0, before.z)
	if drop > T.DROP_DEADLY:
		p.fall_out()
	elif drop > T.DROP_ROLL:
		p.go(&"ground", {"busy": &"stumble", "time": 0.85})
	elif drop > T.DROP_SOFT:
		if p.intent.dir.length() > 0.2 or p.intent.slide:
			p.go(&"ground", {"busy": &"roll", "time": 0.42, "came": maxf(p.speed(), _reach)})
		else:
			p.go(&"ground", {"busy": &"stumble", "time": 0.45})
	else:
		p.go(&"ground")


func _bounce(before: Vector3, up: float) -> void:
	p.landed(-before.y)
	p.fall_ref = p.global_position.y
	var flat := Vector3(before.x, 0, before.z)
	if p.intent.dir.length() > 0.2:
		flat = p.intent.dir.normalized() * maxf(4.4, minf(flat.length(), 6.0))
	p.leap(flat + UP * up, &"awning")


## Wedged between two steep faces, not falling and not on a floor.
func _unwedge(dt: float, was: Vector3) -> void:
	if p.global_position.distance_squared_to(was) > 0.00002:
		_still = 0.0
		return
	_still += dt
	if _still < 0.2:
		return
	_still = 0.0
	p.velocity = Vector3.ZERO
	p.fall_ref = p.global_position.y
	for i in 8:
		var d := Vector3(cos(i * PI / 4), 0, sin(i * PI / 4))
		if not p.test_move(p.global_transform, d * 0.35 + UP * 0.05):
			p.velocity = d * 2.5 + UP * 1.5
			return
	p.velocity = UP * 3.5


func fill_pose(info: Dictionary) -> void:
	info.jump = _jump
	info.air_time = _t
	info.vy = p.velocity.y
