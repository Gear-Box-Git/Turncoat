extends MoveState
## Down a long cloth from roof to street. Holding slide lets it run; easing off
## grips and creeps.

const OUT := 0.36

var _b: Banner
var _v := 0.0
var _x := 0.0
var _s := 0.0


func enter(d: Dictionary) -> void:
	_b = d.banner
	_v = d.get("speed", clampf(-p.velocity.y, 1.0, T.BANNER_FAST))
	_x = clampf(_b.across(p.global_position), -_room(), _room())
	_s = clampf(_b.along(p.global_position), 0.6, _b.size.y)
	p.set_low(false)
	var was := p.global_position
	p.global_position = _at()
	p.visual_offset += (was - p.global_position).limit_length(1.2)
	p.touch_cloth(_b)
	p.set_state(&"banner")


func _room() -> float:
	return maxf(0.0, _b.size.x * 0.5 - 0.35)


func _at() -> Vector3:
	return _b.top + _b.axis() * _s + _b.global_basis.x * _x + _b.normal * OUT


func tick(dt: float) -> void:
	if not is_instance_valid(_b) or _b.gone:
		p.go(&"air")
		return
	var d := p.intent.dir
	var n := _b.normal
	p.turn_to(-n, 16.0)
	if p.jump_buffered():
		var out := d.normalized() if d.length() > 0.2 and d.dot(n) > -0.1 else n
		if out.dot(n) < 0.3:
			out = (out + n * 0.6).normalized()
		p.facing = out
		p.catch_after = p.clock + 0.35
		p.leap(out * maxf(5.2, minf(_v, 6.4)) + UP * 4.7, &"banner")
		return
	if p.intent.let_go:
		p.catch_after = p.clock + 0.4
		p.velocity = n * 0.8 - UP * minf(_v, 3.0)
		p.go(&"air")
		return
	var want := T.BANNER_FAST if p.intent.slide or p.intent.run else T.BANNER_SLOW
	_v = move_toward(_v, want, (15.0 if want > _v else 22.0) * dt)
	_x = clampf(_x + d.dot(_b.global_basis.x) * 2.0 * dt, -_room(), _room())
	_s += _v * dt
	p.fall_ref = p.global_position.y
	var was := p.global_position
	var hit := p.move_and_collide(_at() - was)
	p.velocity = (p.global_position - was) / dt
	if hit != null and hit.get_normal().y > 0.5:
		_off(true)
	elif hit != null and _at().distance_to(p.global_position) > 0.5:
		p.go(&"air")
	elif _s >= _b.size.y - 0.1:
		_off(false)


## Off the end at a run, or with a light step when creeping.
func _off(on_floor: bool) -> void:
	var fast := _v > 4.0
	var way := p.intent.dir.normalized() if p.intent.dir.length() > 0.2 and p.intent.dir.dot(_b.normal) > 0.0 else _b.normal
	p.facing = way
	p.catch_after = p.clock + 0.4
	p.velocity = way * (T.JOG if fast else 1.2)
	p.fall_ref = p.global_position.y
	if on_floor:
		p.landed(minf(_v, 4.0))
		p.go(&"ground")
	else:
		p.velocity.y = -minf(_v, 3.0)
		p.go(&"air")


func fill_pose(info: Dictionary) -> void:
	if not is_instance_valid(_b):
		return
	var grip := p.global_position - _b.normal * (OUT - 0.04) + UP * 1.75
	info.hand_l = grip - _b.global_basis.x * 0.2
	info.hand_r = grip + _b.global_basis.x * 0.26 + UP * 0.12
	info.wall_normal = _b.normal
