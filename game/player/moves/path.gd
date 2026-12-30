extends MoveState
## A short authored motion along a curve that was checked for room beforehand:
## steps, vaults, pulling up, corners, dropping to a hang.

var _path: Callable
var _exit: Callable
var _time := 0.0
var _t := 0.0
var _face := Vector3.ZERO
var _hands := []
var _height := 0.0
var _anim: StringName = &""


func enter(d: Dictionary) -> void:
	_path = d.path
	_exit = d.exit
	_time = maxf(0.016, d.time)
	_t = 0.0
	_face = d.get("face", Vector3.ZERO)
	_hands = d.get("hands", [])
	_height = d.get("height", 0.0)
	_anim = d.get("anim", &"")
	if not d.get("low", false):
		p.set_low(false)
	if d.has("state"):
		p.set_state(d.state)


func tick(dt: float) -> void:
	_t += dt
	var u := minf(1.0, _t / _time)
	var at: Vector3 = _path.call(u)
	p.velocity = (at - p.global_position) / dt
	p.global_position = at
	p.turn_to(_face, 18.0)
	p.hold_buffer()
	if u >= 1.0:
		p.fall_ref = at.y
		_exit.call()
		# spend what is left of this tick at the new speed
		var left := _t - _time
		if left > 0.001 and p.velocity.length_squared() > 0.01:
			p.move_and_collide(p.velocity * left)


func fill_pose(info: Dictionary) -> void:
	info.progress = clampf(_t / _time, 0.0, 1.0)
	info.vault_height = _height
	info.duration = _time
	info.path_anim = _anim
	info.wall_normal = -_face if p.state in [&"hang", &"banner"] else Vector3.ZERO
	if _hands.size() == 2:
		info.hand_l = _hands[0]
		info.hand_r = _hands[1]
