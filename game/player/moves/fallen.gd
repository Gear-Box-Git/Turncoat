extends MoveState
## Out cold for a moment, then back on the last safe ledge.

const OUT := 0.28
const DARK := 0.12

var _t := 0.0
var _moved := false


func enter(_d: Dictionary) -> void:
	_t = 0.0
	_moved = false
	p.set_state(&"fallen")
	Events.player_fell.emit(p.global_position)
	p.fade.emit(1.0, OUT)


func tick(dt: float) -> void:
	_t += dt
	p.velocity = p.velocity * exp(-10.0 * dt)
	if _t >= OUT + DARK and not _moved:
		_moved = true
		p.warp(p.last_safe)
		p.mercy(0.45)
		p.fade.emit(0.0, 0.35)
