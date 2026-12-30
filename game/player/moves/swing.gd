extends MoveState
## A pendulum under a washing line. The line gives as weight comes on it, so the
## hands themselves circle its chord; wet cloth on the line makes that circle
## bigger: a slower swing that throws further.

const G := 14.0
const GIVE := 0.35
const GIVE_LOAD := 0.7
const MIN_ARC := 1.05 ## radians the first swing always reaches
const MAX_ARC := 1.35
const RIPE := 0.7 ## radians past the bottom where an early press lets go

var _line: SwingLine
var _t := 0.0 ## along the line
var _theta := 0.0
var _omega := 0.0
var _out := Vector3.ZERO ## positive theta swings this way
var _let_go_at := 0.0
var _wants := Vector3.ZERO
var _leaving := false
var _late := false
var _timed := false ## let go at the best moment
var _came := 0.0 ## planar speed at the catch
var _age := 0.0
var _r0 := 0.0 ## chord to hands at the catch (negative: arms bent); the line then takes the weight
const TAKE_UP := 0.3


## Radius from chord to hands.
func hands_radius(l: SwingLine, t: float) -> float:
	return l.sag(t) + (GIVE + GIVE_LOAD * l.load) * clampf(4.0 * t * (1.0 - t), 0.3, 1.0)


func room(l: SwingLine, t: float) -> bool:
	var feet := l.chord(t) - UP * (hands_radius(l, t) + T.HANG)
	return p.probe.ground(feet, 0.8, 0.0) == -INF and p.probe.fits(feet, 1.7, 0.2)


func enter(d: Dictionary) -> void:
	_line = d.line
	_t = clampf(d.t, 0.06, 0.94)
	_out = _line.dir().cross(UP).normalized()
	if p.velocity.dot(_out) < 0.0:
		_out = -_out
	var r := _mass_radius()
	var from := p.global_position - _line.chord(_t)
	_r0 = clampf(from.length() - T.HANG, -0.95, hands_radius(_line, _t) + 0.4)
	_theta = clampf(atan2(from.dot(_out), -from.y), -1.1, 1.1)
	var v := p.velocity.dot(_out) * cos(_theta) + p.velocity.y * sin(_theta)
	_omega = v / r
	# A catch is never a dud: enough energy for a real first swing.
	var least := _omega_for(MIN_ARC, _theta, r)
	var most := _omega_for(MAX_ARC, _theta, r)
	_omega = clampf(maxf(_omega, least), least, maxf(most, least))
	if p.line_reach > 0.0: # on the hook
		_omega *= 1.12
		p.line_reach = 0.0
	_leaving = false
	_timed = false
	_came = p.speed()
	_age = 0.0
	p.set_low(false)
	p.carry_speed = 0.0
	var was := p.global_position
	p.global_position = _feet()
	p.visual_offset += was - p.global_position
	p.set_state(&"swing")


func leave() -> void:
	if is_instance_valid(_line):
		_line.release()


func _hands() -> Vector3:
	return _line.chord(_t) + (_out * sin(_theta) - UP * cos(_theta)) * maxf(0.05, _hands_now())


func _omega_for(arc: float, at: float, r: float) -> float:
	return sqrt(maxf(0.0, 2.0 * G / r * (cos(at) - cos(arc))))


func _mass_radius() -> float:
	return hands_radius(_line, _t) + 1.0


func _hands_now() -> float:
	return lerpf(_r0, hands_radius(_line, _t), smoothstep(0.0, TAKE_UP, _age))


func _feet() -> Vector3:
	return _line.chord(_t) + (_out * sin(_theta) - UP * cos(_theta)) * (_hands_now() + T.HANG)


func tick(dt: float) -> void:
	if not is_instance_valid(_line) or _line.is_cut:
		p.go(&"air")
		return
	_age += dt
	var r := _mass_radius()
	var d := p.intent.dir
	var push := d.dot(_out)
	_omega += -G / r * sin(_theta) * dt
	# pumping: only ever with the swing
	if absf(push) > 0.3 and push * _omega > 0.0:
		var arc := acos(clampf(cos(_theta) - _omega * _omega * r / (2.0 * G), -1.0, 1.0))
		if arc < MAX_ARC - 0.1:
			_omega += signf(push) * 1.1 * dt
	else:
		_omega *= exp(-0.22 * dt)
	_theta = clampf(_theta + _omega * dt, -1.45, 1.45)
	var lat := d.dot(_line.dir())
	if absf(lat) > 0.6 and absf(lat) > absf(push):
		_t = clampf(_t + signf(lat) * 1.2 * dt / _line.length(), 0.06, 0.94)
	_line.pull(_t, _hands())
	var was := p.global_position
	var to := _feet()
	var hit := p.move_and_collide(to - was)
	p.velocity = (_out * cos(_theta) + UP * sin(_theta)) * _omega * r
	if hit != null:
		if (p.global_position - to).length() > 0.45:
			_drop()
			return
		_theta -= _omega * dt
		_omega *= -0.35
	if signf(_omega) != 0.0 and absf(_theta) < 0.9:
		p.turn_to(_out * (1.0 if absf(push) < 0.3 else signf(push)), 8.0)
	p.fall_ref = p.global_position.y
	if p.intent.let_go:
		_drop()
		return
	if p.jump_buffered() and _age > 0.08:
		p.use_jump()
		_leaving = true
		_late = _theta * signf(_omega) > 0.2
		_let_go_at = _age
		_wants = _out * signf(push) if absf(push) > 0.25 else _out * (signf(_omega) if _omega != 0.0 else 1.0)
		_timed = _well_timed()
	if _leaving and (_timed or _ripe()):
		_release(r)


## The best moment is where an early press would have let go by itself.
func _well_timed() -> bool:
	var s := signf(_wants.dot(_out))
	var w := _omega * s
	return w > 0.5 and absf(RIPE - _theta * s) / w <= T.TIMED_THROW * p.timing()


## Waits for the forward part of the swing, so an early press still flies well.
func _ripe() -> bool:
	var a := _theta * signf(_wants.dot(_out))
	var w := _omega * signf(_wants.dot(_out))
	if w <= 0.0:
		return a > 0.45 or _age - _let_go_at > 1.4
	# pressed late, on the way up: at once
	var need := 0.35 if _late else RIPE
	return a > need or _age - _let_go_at > 1.4


func _release(r: float) -> void:
	var s := signf(_wants.dot(_out))
	var v := absf(_omega) * r
	var flat := maxf(v * cos(_theta) * 1.12 + 1.6, 5.0) + T.CHAIN_SPEED * p.chain.level
	var way := _wants
	if p.intent.dir.length() > 0.3 and p.intent.dir.normalized().dot(_wants) > 0.6:
		way = p.intent.dir.normalized()
	var up := clampf(maxf(0.0, _omega * s) * r * sin(absf(_theta)) * 0.7 + 3.0, 4.2, 6.2) + 1.5 * _line.load
	if _timed:
		flat = maxf(flat, minf(_came + T.TIMED_GAIN, T.TIMED_MAX))
		up = maxf(up, 5.0)
	_lock()
	p.facing = way
	if _timed:
		p.well_timed(&"swing")
	p.leap(way * flat + UP * up, &"swing")


func _drop() -> void:
	_lock()
	p.catch_after = p.clock + 0.15
	p.go(&"air")


func _lock() -> void:
	p.line_lock[_line.get_instance_id()] = p.clock + 0.9


func fill_pose(info: Dictionary) -> void:
	info.swing_angle = _theta * (1.0 if p.facing.dot(_out) > 0.0 else -1.0)
	if is_instance_valid(_line):
		var hands := _hands()
		info.line_point = hands
		info.hand_l = hands - _line.dir() * 0.16
		info.hand_r = hands + _line.dir() * 0.16
