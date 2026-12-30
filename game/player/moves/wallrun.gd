extends MoveState
## Two or three steps straight up a wall, to reach a lip or to kick off.

var _n := Vector3.BACK
var _limit := 0.0
var _late := 0.0
var _above := -INF ## only lips higher than this count (leaping up from one)
var _push := 0.5


## data: normal, limit (height the feet may reach), above
func enter(d: Dictionary) -> void:
	_n = d.normal
	_limit = d.limit
	_late = 0.0
	_above = d.get("above", -INF)
	_push = 0.5 if _above == -INF else 0.0
	p.set_low(false)
	p.set_state(&"wallrun")
	p.carry_speed = maxf(p.carry_speed, p.speed())
	p.velocity = UP * T.RUNUP_SPEED - _n * _push


func tick(dt: float) -> void:
	p.turn_to(-_n, 20.0)
	var feet := p.global_position
	if p.jump_buffered():
		var d := p.intent.dir
		if d.dot(_n) > 0.2 or p.probe.ledge(feet, -_n, 0.5, T.REACH_UP + 1.6, T.REACH_OUT) == null:
			var away := (d if d.length() > 0.2 else _n)
			if away.dot(_n) < 0.35:
				away += _n * (0.5 - away.dot(_n))
			p.facing = away.normalized()
			p.leap(away.normalized() * 5.0 + UP * 4.9, &"wall")
			return
	# the lip he left may stick out further than the one above, and would be found first
	var lo := maxf(0.4, _above - feet.y)
	var l := p.probe.ledge(feet, -_n, lo, T.REACH_UP, T.REACH_OUT, true) if lo < T.REACH_UP else null
	if l != null and l.edge.y > _above:
		grab(l)
		return
	if p.intent.let_go:
		p.go(&"air")
		return
	p.velocity = UP * T.RUNUP_SPEED - _n * _push
	var was := feet.y
	p.move_and_slide()
	if p.global_position.y - was < 0.01:
		_late += dt
	if p.global_position.y >= _limit or _late > 0.05:
		p.velocity = UP * minf(1.0, p.velocity.y)
		p.fall_ref = minf(p.fall_ref, p.global_position.y)
		p.go(&"air", {"spent": true})


func fill_pose(info: Dictionary) -> void:
	info.wall_normal = _n
