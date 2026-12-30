extends MoveState
## On the feet: walk, jog, sprint, slide, balance, roll, and the short holds
## (bow, stumble, cut, caught). Decides when running turns into climbing.

const BEAM_SPEED := [1.4, 3.4, 5.2]

var _mode: StringName = &"ground"
var _beam: Beam
var _cut: Node
var _pivot := 0.0
var _stepped := 0.0
var _came := 0.0 ## speed before the drop that ended in this roll
var _rolled_at := 0.0
var _keep := 0.0 ## speed a well-timed landing rolls on with


## data: busy (roll, stumble, bow, cut, caught) with time; resume (a mode)
func enter(d: Dictionary) -> void:
	_mode = d.get("busy", d.get("resume", &"ground"))
	p.busy = d.get("time", 0.0)
	_cut = d.get("cut", null)
	_beam = null
	_came = d.get("came", 0.0)
	_rolled_at = p.clock
	_keep = 0.0
	p.fall_ref = p.global_position.y
	p.catch_below = INF
	p.set_low(_mode in [&"roll", &"slide"] or (p.is_low() and not p.probe.fits(p.global_position)))
	p.set_state(_mode)


func leave() -> void:
	p.busy = 0.0


func tick(dt: float) -> void:
	p.grounded_for += dt
	_pivot = maxf(0.0, _pivot - dt)
	_stepped = maxf(0.0, _stepped - dt)
	if _mode in [&"stumble", &"bow", &"cut", &"caught", &"roll"]:
		if _tick_busy(dt):
			return
	if _mode != &"slide":
		_find_beam()
	if _actions():
		return
	if p.busy > 0.0 and _tick_busy(dt):
		return
	if _mode == &"slide":
		_slide(dt)
	elif _beam != null:
		_balance(dt)
	else:
		_run(dt)
	_advance(dt)


func _set_mode(m: StringName) -> void:
	_mode = m
	p.set_low(m == &"slide" or m == &"roll")
	p.set_state(m)


# --- Short holds ----------------------------------------------------------------

func _tick_busy(dt: float) -> bool:
	var flat := p.planar()
	match _mode:
		&"roll":
			var d := p.intent.dir
			_time_landing()
			var s := maxf(clampf(flat.length(), 4.0, p.top_speed()), _keep)
			var way := flat.normalized() if flat.length() > 0.3 else p.facing
			if d.length() > 0.2:
				way = way.slerp(d.normalized(), 6.0 * dt).normalized() if way.dot(d) > -0.9 else d.normalized()
			flat = way * s
			p.turn_to(way)
			if p.busy < 0.2 and p.jump_buffered() and p.probe.fits(p.global_position):
				p.set_low(false)
				jump_off()
				return true
		&"stumble":
			flat = flat.move_toward(p.intent.dir * 1.0, 16.0 * dt)
		&"cut":
			flat = flat.move_toward(p.intent.dir * T.WALK, T.BRAKE * dt)
			if p.busy < 0.2 and _cut != null:
				if is_instance_valid(_cut):
					_cut.call(&"cut")
				_cut = null
		&"bow":
			flat = Vector3.ZERO
			if p.intent.dir.length() > 0.3 or p.jump_buffered():
				p.busy = 0.0
		_:
			flat = Vector3.ZERO
			p.use_jump()
	if p.busy <= 0.0:
		var low := _mode == &"roll" and not p.probe.fits(p.global_position)
		_set_mode(&"slide" if low or (_mode == &"roll" and p.intent.slide) else &"ground")
		return false
	p.velocity = Vector3(flat.x, 0, flat.z)
	_keep_off_edge(_mode != &"roll")
	_advance(dt)
	return true


## Slide pressed as the feet touch: out of the roll as fast as the run before the
## drop, and a little more.
func _time_landing() -> void:
	if _came <= 0.0 or _keep > 0.0 or p.clock - _rolled_at > T.TIMED_LATE * p.timing():
		return
	if p.slide_age() <= T.TIMED_LANDING * p.timing():
		_keep = clampf(_came + T.TIMED_GAIN, 5.5, T.TIMED_MAX)
		p.well_timed(&"landing")


# --- Choices ----------------------------------------------------------------

func _actions() -> bool:
	var i := p.intent
	if p.jump_buffered() and _jump():
		return true
	if i.let_go and _let_go():
		return true
	if i.interact and _interact():
		return true
	if i.slide and _mode != &"slide":
		if _to_banner():
			return true
		if p.speed() > 3.0 and p.carrying == &"" and _beam == null:
			var s := p.planar().normalized() * clampf(p.speed() * 1.12, 5.6, 8.0)
			p.velocity = Vector3(s.x, 0, s.z)
			_set_mode(&"slide")
	if _mode != &"slide" and i.dir.length() > 0.2 and p.carrying == &"":
		if i.run and _obstacle(false):
			return true
		if _climb_surface():
			return true
	return false


func _jump() -> bool:
	if p.is_low():
		if not p.probe.fits(p.global_position):
			return false
		p.set_low(false)
	p.carrying = &""
	if p.intent.dir.length() > 0.2 and _obstacle(true):
		return true
	jump_off()
	return true


## Whatever stands in the way: vault it, climb it, or run up it.
func _obstacle(pressed: bool) -> bool:
	var dir := p.intent.dir.normalized()
	var at := p.global_position
	var s := p.speed()
	var ahead := clampf(0.18 + s * 0.12, 0.2, 1.1)
	var l := p.probe.ledge(at, dir, T.STEP, T.REACH_UP, ahead, true)
	if l != null and l.normal.dot(dir) < -0.5:
		if l.edge.y - at.y <= T.VAULT:
			return _vault(l, dir, pressed)
		if (at - l.edge).dot(l.normal) < 0.75 and p.probe.clear(at + UP * 1.5, l.edge + l.normal * 0.15 + UP * 0.12):
			p.carry_speed = s
			if pull_up(l):
				p.use_jump()
				return true
	var h := p.probe.ray(at + UP * 0.9, at + UP * 0.9 + dir * (T.RADIUS + 0.12 + s * 0.05))
	if h.is_empty() or h.normal == Vector3.ZERO or absf(h.normal.y) > 0.25 or h.normal.dot(dir) > -T.WALL_FACE:
		return false
	# Too high to step on: only run up when there is something to catch, or on a press.
	var lip := p.probe.ledge(at, dir, T.REACH_UP, T.RUNUP_RISE + T.REACH_UP, 0.4)
	if not p.intent.run or (lip == null and not pressed):
		return false
	p.use_jump()
	p.go(&"wallrun", {"normal": Vector3(h.normal.x, 0, h.normal.z).normalized(), "limit": at.y + T.RUNUP_RISE})
	return true


func _vault(l: MoveProbe.Ledge, dir: Vector3, pressed: bool) -> bool:
	var from := p.global_position
	var top := l.edge.y
	var pace := maxf(p.speed(), 4.0)
	if not p.probe.clear(from + UP * (top - from.y + 0.25), l.edge + dir * 0.1 + UP * 0.25):
		return false
	# How thick is it, and what is behind it?
	var far := -1.0
	var d := 0.1
	while d <= 1.3:
		if p.probe.ground(l.edge + dir * d, 0.5, 0.35) == -INF:
			far = d
			break
		d += 0.12
	var over := Vector3.ZERO
	var land := -INF
	if far > 0.0:
		# come down in a natural arc when there is room for one
		for out: float in [pace * 0.26, 0.9, 0.42]:
			over = l.edge + dir * (far + out)
			land = p.probe.ground(over, 0.3, 8.0)
			if land >= from.y - 1.2 and p.probe.fits(Vector3(over.x, land + 0.02, over.z)) \
					and p.probe.clear(l.edge + dir * far + UP * 0.6, over + UP * 0.6):
				break
			land = -INF
	if land == -INF:
		# Deep, or a drop behind it: get on top, ready to jump from there.
		if not mount(l, dir, pace):
			return false
		if not pressed:
			p.use_jump()
		return true
	p.use_jump()
	var to := Vector3(over.x, land + 0.01, over.z)
	var total := Vector2(to.x - from.x, to.z - from.z).length()
	var near_u := clampf((Vector2(l.edge.x - from.x, l.edge.z - from.z).length() - 0.12) / total, 0.12, 0.8)
	var far_u := clampf(near_u + (far + 0.1) / total, near_u + 0.05, 0.9)
	p.go(&"path", {"state": &"vault", "time": total / pace, "face": dir, "height": top - from.y,
		"path": func(u: float) -> Vector3:
			var y := top + 0.14
			if u < near_u:
				y = lerpf(from.y, top + 0.14, sin(u / near_u * PI * 0.5))
			elif u > far_u:
				y = lerpf(top + 0.14, to.y, pow((u - far_u) / (1.0 - far_u), 1.8))
			return Vector3(lerpf(from.x, to.x, u), y, lerpf(from.z, to.z, u)),
		"exit": func() -> void:
			p.velocity = dir * pace
			p.go(&"ground"),
		"hands": [l.edge + l.side() * 0.15 + dir * 0.1, l.edge - l.side() * 0.15 + dir * 0.1]})
	return true


func _climb_surface() -> bool:
	var dir := p.intent.dir.normalized()
	for c: ClimbSurface in p.near(&"climb"):
		var q := c.local(p.global_position)
		if absf(q.x) < c.size.x * 0.5 + T.CLIMB_ASIDE and q.y > -0.6 and q.y < c.size.y - 1.0 and q.z > -0.05 and q.z < 0.55 and dir.dot(-c.normal()) > 0.6:
			p.go(&"climb", {"surface": c})
			return true
	return false


func _let_go() -> bool:
	if p.carrying != &"":
		p.carrying = &""
		return false
	var dirs: Array[Vector3] = [aim(), p.facing, -p.facing, p.facing.cross(UP), UP.cross(p.facing)]
	for d in dirs:
		var l := p.probe.edge_below(p.global_position, d, 0.8, 2.1)
		if l != null and p.probe.fits(l.hang_pos(), 1.6, 0.22):
			_drop_to_hang(l)
			return true
	if p.speed() < 1.8 and _beam == null:
		p.busy = 1.6
		_set_mode(&"bow")
	return false


func _drop_to_hang(l: MoveProbe.Ledge) -> void:
	var from := p.global_position
	var to := l.hang_pos()
	p.go(&"path", {"state": &"hang", "anim": &"mantle", "time": 0.32, "face": -l.normal, "path": func(u: float) -> Vector3:
			var h := sin(minf(1.0, u * 1.8) * PI * 0.5)
			var v := smoothstep(0.25, 1.0, u)
			return Vector3(lerpf(from.x, to.x, h), lerpf(from.y, to.y, v), lerpf(from.z, to.z, h)),
		"exit": func() -> void: p.go(&"hang", {"ledge": l}),
		"hands": [l.edge + l.side() * 0.22, l.edge - l.side() * 0.22]})


func _interact() -> bool:
	var t := p.interact_target()
	if t.kind == "interact":
		(t.node as Node).call(&"interact", p)
	elif t.kind == "cut":
		p.busy = 0.36
		_cut = t.node
		_set_mode(&"cut")
	return false


func _to_banner() -> bool:
	for b: Banner in p.near(&"banner"):
		var rel := p.global_position - b.top
		var out := rel.dot(b.normal)
		if out < -1.7 or out > 0.6 or absf(rel.y) > 1.5 or absf(b.across(p.global_position)) > b.size.x * 0.5 + 0.3:
			continue
		if p.intent.dir.length() > 0.3 and p.intent.dir.dot(b.normal) < -0.2:
			continue
		var from := p.global_position
		var across := clampf(b.across(from), -b.size.x * 0.5 + 0.35, b.size.x * 0.5 - 0.35)
		var to := b.top + b.global_basis.x * across + b.normal * 0.36 + b.axis() * T.HANG
		var lift := maxf(0.0, b.top.y - from.y) + 0.15
		p.carry_speed = p.speed()
		p.go(&"path", {"state": &"banner", "anim": &"vault", "time": 0.5, "face": -b.normal, "path": func(u: float) -> Vector3:
				var h := sin(minf(1.0, u * 1.8) * PI * 0.5)
				var y := from.y + lift * sin(u / 0.36 * PI * 0.5) if u < 0.36 else lerpf(from.y + lift, to.y, pow((u - 0.36) / 0.64, 1.25))
				return Vector3(lerpf(from.x, to.x, h), y, lerpf(from.z, to.z, h)),
			"exit": func() -> void:
				if is_instance_valid(b) and not b.gone:
					p.go(&"banner", {"banner": b, "speed": 7.0})
				else:
					p.go(&"air")})
		return true
	return false


# --- Moving ----------------------------------------------------------------

func _wish_speed() -> float:
	var k := p.intent.dir.length()
	if k < 0.12:
		return 0.0
	if p.carrying != &"":
		return minf(T.CARRY_MAX, T.WALK if k < T.WALK_STICK else T.CARRY_MAX)
	if p.intent.run:
		return p.top_speed()
	if k < T.WALK_STICK:
		return lerpf(0.9, T.WALK, clampf((k - 0.12) / 0.3, 0.0, 1.0))
	return lerpf(3.0, T.JOG, clampf((k - T.WALK_STICK) / 0.35, 0.0, 1.0))


func _run(dt: float) -> void:
	if _mode != &"ground":
		_set_mode(&"ground")
	var flat := p.planar()
	var want := _wish_speed()
	var s := flat.length()
	if want <= 0.0:
		flat = flat.move_toward(Vector3.ZERO, T.BRAKE * dt)
	else:
		var dir := p.intent.dir.normalized()
		var rate := T.ACCEL if s < T.JOG else T.SPRINT_ACCEL
		if s > want:
			rate = T.TIMED_FADE if p.intent.run else T.BRAKE * 0.5
		if s < 0.6 or flat.normalized().dot(dir) < -0.4:
			if s > 4.0:
				_pivot = 0.18
			flat = flat.move_toward(dir * want, 52.0 * dt if s > 1.0 else T.ACCEL * dt)
		else:
			var a := flat.signed_angle_to(dir, UP)
			var turn := lerpf(16.0, 8.5, clampf((s - T.WALK) / (T.SPRINT - T.WALK), 0.0, 1.0)) * dt
			flat = flat.normalized().rotated(UP, clampf(a, -turn, turn)) * move_toward(s, want, rate * dt)
		p.turn_to(dir, 16.0)
	p.velocity = Vector3(flat.x, 0, flat.z)
	_part_the_crowd()
	if want > 0.0:
		_round_the_post(want)
	_keep_off_edge(want <= T.WALK + 0.05)


func _slide(dt: float) -> void:
	var flat := p.planar()
	var s := flat.length()
	var way := flat.normalized() if s > 0.1 else p.facing
	var n := p.get_floor_normal() if p.is_on_floor() else UP
	s += Vector3(n.x, 0, n.z).dot(way) * 22.0 * dt - T.SLIDE_DRAG * dt
	if p.intent.dir.length() > 0.2:
		var a := way.signed_angle_to(p.intent.dir, UP)
		way = way.rotated(UP, clampf(a, -2.0 * dt, 2.0 * dt))
	var room := p.probe.fits(p.global_position)
	if room and (s < T.SLIDE_MIN or not p.intent.slide):
		_set_mode(&"ground")
	elif not room:
		s = maxf(s, 1.9) # never left lying under something
		if p.intent.dir.length() > 0.2 and s < 2.2:
			way = p.intent.dir.normalized()
	s = minf(s, 11.0)
	p.turn_to(way)
	p.velocity = Vector3(way.x * s, 0, way.z * s)


func _find_beam() -> void:
	_beam = null
	for b: Beam in p.near(&"beam"):
		var n := b.nearest(p.global_position)
		if Vector2(n.x - p.global_position.x, n.z - p.global_position.z).length() > 0.42 or absf(n.y - p.global_position.y) > 0.3:
			continue
		var side := b.dir().cross(UP).normalized() * 0.5
		if p.probe.ground(n + side, 0.3, 0.6) == -INF or p.probe.ground(n - side, 0.3, 0.6) == -INF:
			_beam = b
			return


func _balance(dt: float) -> void:
	if _mode != &"balance":
		_set_mode(&"balance")
	var axis := _beam.dir()
	axis = Vector3(axis.x, 0, axis.z).normalized()
	var side := axis.cross(UP)
	var d := p.intent.dir
	var along := d.dot(axis)
	if d.length() > 0.5 and absf(along) < 0.45 * d.length() and p.intent.run:
		_run(dt) # meant sideways: off it goes
		_set_mode(&"balance")
		return
	var top: float = BEAM_SPEED[2] if p.intent.run else (BEAM_SPEED[0] if d.length() < T.WALK_STICK else BEAM_SPEED[1])
	var want := signf(along) * top if absf(along) > 0.3 * maxf(d.length(), 0.3) else 0.0
	var now := move_toward(p.velocity.dot(axis), want, 22.0 * dt)
	var off := (_beam.nearest(p.global_position) - p.global_position).dot(side)
	var flat := axis * now + side * clampf(off * 9.0, -2.5, 2.5)
	p.velocity = Vector3(flat.x, 0, flat.z)
	if want != 0.0:
		p.turn_to(axis * signf(want), 12.0)
	_keep_off_edge(not p.intent.run) # off the end takes a run or a jump


## Walking or stopping never carries the feet over a drop.
func _keep_off_edge(careful: bool) -> void:
	if not careful:
		return
	var flat := p.planar()
	var s := flat.length()
	if s < 0.05:
		return
	var way := flat / s
	var at := p.global_position
	if not p.probe.ray(at + way * (0.14 + s * 0.09) + UP * 0.4, at + way * (0.14 + s * 0.09) - UP * 0.65).is_empty():
		return
	var l := p.probe.edge_below(at, way, 0.9, 0.65)
	if l == null:
		p.velocity = Vector3.ZERO
		return
	flat -= l.normal * maxf(0.0, flat.dot(l.normal))
	# in a corner the way along may be open air too
	if flat.length() > 0.05:
		var on := at + flat.normalized() * (0.14 + flat.length() * 0.09)
		if p.probe.ray(on + UP * 0.4, on - UP * 0.65).is_empty():
			flat = Vector3.ZERO
	p.velocity = Vector3(flat.x, 0, flat.z)


## A pole or a post straight ahead is not a wall: slip past on the nearer side.
func _round_the_post(want: float) -> void:
	var dir := p.intent.dir.normalized()
	var at := p.global_position + UP * 0.9
	var reach := T.RADIUS + 0.12 + p.speed() * 0.06
	var h := p.probe.ray(at, at + dir * reach)
	if h.is_empty() or h.normal == Vector3.ZERO or h.normal.dot(dir) > -0.6:
		return
	var side := dir.cross(UP)
	var off := (p.global_position - (h.collider as Node3D).global_position).dot(side)
	for s: float in ([1.0, -1.0] if off >= 0.0 else [-1.0, 1.0]):
		var from := at + side * s * 0.55
		if p.probe.clear(at, from) and p.probe.clear(from, from + dir * (reach + 0.5)) \
				and p.probe.ground(from + dir * 0.4, 0.4, 1.4) > -INF:
			var way := (dir * 0.35 + side * s).normalized()
			p.velocity = way * minf(want, 3.4)
			return


## People are soft: slip round them instead of stopping dead.
func _part_the_crowd() -> void:
	if p.speed() < 0.5:
		return
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	q.shape = ball
	q.transform.origin = p.global_position + UP * 0.9
	q.collision_mask = 1 << 2
	for h in p.get_world_3d().direct_space_state.intersect_shape(q, 4):
		var n := h.collider as Node3D
		if n == null:
			continue
		var to := n.global_position - p.global_position
		to = Vector3(to.x, 0, to.z).normalized()
		var into := p.velocity.dot(to)
		if into <= 0.0:
			continue
		var side := to.cross(UP)
		side *= signf(p.velocity.dot(side) + 0.01)
		p.velocity += -to * into * 0.65 + side * into * 0.45
		if n.has_method(&"shove"):
			n.call(&"shove", to * into)


func _advance(dt: float) -> void:
	if p.speed() > 0.3 and _step_up(dt):
		return
	p.velocity.y = -0.05
	var was := p.global_position.y
	p.move_and_slide()
	if not p.is_on_floor():
		p.apply_floor_snap() # just arrived from another move
	if p.is_on_floor():
		p.velocity.y = 0.0
		p.fall_ref = p.global_position.y
		p.read_surface()
		var dy := p.global_position.y - was
		if absf(dy) > 0.12:
			p.visual_offset.y -= dy
		return
	p.velocity.y = 0.0
	p.fall_ref = was
	p.go(&"air", {"coyote": true})


## Kerbs and stairs up to 0.5 m, taken at the pace of the run.
func _step_up(dt: float) -> bool:
	var s := p.speed()
	var way := p.planar() / s
	var at := p.global_position
	var l := p.probe.ledge(at, way, 0.09, T.STEP, 0.05 + s * dt)
	if l == null or l.normal.dot(way) > -0.3 or l.edge.y - at.y < 0.09:
		return false
	var travel := ((at - l.edge).dot(l.normal) + 0.12) / maxf(-l.normal.dot(way), 0.45)
	var to := at + way * travel
	var y := p.probe.ground(to, T.STEP + 0.1, 0.1)
	if y == -INF:
		return false
	to.y = y + 0.01
	# look from knee height: the next stair may already touch the shins
	var tall := T.LOW_HEIGHT if p.is_low() else T.HEIGHT
	if not p.probe.fits(to + UP * 0.32, tall - 0.32):
		return false
	if y - at.y > 0.34:
		_stepped = 0.3
	var mode := _mode
	var flat := p.planar()
	var left := p.busy
	p.go(&"path", {"time": travel / s, "face": p.facing, "low": p.is_low(), "path": func(u: float) -> Vector3:
			return Vector3(lerpf(at.x, to.x, u), lerpf(at.y, to.y, pow(u, 0.6)), lerpf(at.z, to.z, u)),
		"exit": func() -> void:
			p.velocity = flat
			if mode == &"slide" or mode == &"ground" or mode == &"balance":
				p.go(&"ground", {"resume": &"slide" if mode == &"slide" else &"ground"})
			else:
				p.go(&"ground", {"busy": mode, "time": left})})
	p._move.tick(dt)
	return true


func fill_pose(info: Dictionary) -> void:
	info.pivot = _pivot > 0.0
	info.stepping = _stepped > 0.0
	if _mode == &"cut" and is_instance_valid(_cut) and _cut is Node3D:
		info.hand_r = (_cut as SwingLine).point((_cut as SwingLine).nearest(p.global_position)) if _cut is SwingLine else (_cut as Node3D).global_position
