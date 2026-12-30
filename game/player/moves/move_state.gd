class_name MoveState
extends RefCounted
## One family of movement. The player owns one instance of each and swaps them.

const T := preload("res://player/move_tune.gd")
const UP := Vector3.UP

var p: Player


func enter(_data: Dictionary) -> void:
	pass


func leave() -> void:
	pass


func tick(_dt: float) -> void:
	pass


## Adds this move's own entries to pose_info.
func fill_pose(_info: Dictionary) -> void:
	pass


## The way the player means to go: stick, else travel, else facing.
func aim() -> Vector3:
	if p.intent.dir.length() > 0.2:
		return p.intent.dir.normalized()
	if p.speed() > 1.0:
		return p.planar().normalized()
	return p.facing


## Hands meet this lip: climb straight over it when the player is pushing on
## with run held, otherwise hang.
func grab(l: MoveProbe.Ledge) -> void:
	p.carry_speed = maxf(p.carry_speed, p.speed())
	p.fall_ref = l.edge.y - T.HANG
	if p.intent.run and p.velocity.y > 2.0 and p.intent.dir.dot(-l.normal) > 0.5 and pull_up(l):
		return # one motion from the run-up over the lip
	p.go(&"hang", {"ledge": l})


func pull_up(l: MoveProbe.Ledge) -> bool:
	var to := p.probe.stand_pos(l)
	if to == Vector3.INF:
		return false
	var from := p.global_position
	var rise := to.y - from.y
	var quick := p.intent.run
	var time := lerpf(0.26, 0.66, clampf(rise / T.HANG, 0.0, 1.0)) * (0.76 if quick else 1.0)
	var hot := clampf(p.velocity.y / 4.0, 0.0, 1.0) # already on the way up
	var move := func(u: float) -> Vector3:
		var x := minf(1.0, u / 0.76)
		var v := lerpf(lerpf(x, smoothstep(0.0, 1.0, x), 0.7), sin(x * PI * 0.5), hot)
		var h := smoothstep(0.42, 1.0, u)
		return Vector3(lerpf(from.x, to.x, h), lerpf(from.y, to.y, v), lerpf(from.z, to.z, h))
	var into := -l.normal
	p.go(&"path", {"state": &"mantle", "path": move, "time": time, "face": into, "exit": func() -> void:
		var d := p.intent.dir
		if d.length() > 0.2 and d.normalized().dot(into) > -0.2:
			var s := clampf(maxf(p.carry_speed, 3.4), 3.4, 6.0) if p.intent.run else (T.WALK if d.length() < T.WALK_STICK else 3.4)
			p.velocity = d.normalized() * s
		else:
			p.velocity = Vector3.ZERO
		p.carry_speed = 0.0
		p.go(&"ground"),
		"hands": [l.edge + l.side() * 0.22, l.edge - l.side() * 0.22]})
	return true


## Straight over a low lip without losing pace.
func mount(l: MoveProbe.Ledge, dir: Vector3, onward: float) -> bool:
	var to := p.probe.stand_pos(l, T.LOW_HEIGHT if p.is_low() else T.HEIGHT)
	if to == Vector3.INF:
		return false
	var from := p.global_position
	var rise := maxf(0.0, to.y - from.y)
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	var time := maxf(flat / maxf(onward, 3.0), 0.05 + rise * 0.17)
	p.go(&"path", {"state": &"vault", "time": time, "face": dir, "height": rise,
		"path": func(u: float) -> Vector3:
			var v := sin(minf(1.0, u * 1.35) * PI * 0.5)
			return Vector3(lerpf(from.x, to.x, u), lerpf(from.y, to.y, v), lerpf(from.z, to.z, u)),
		"exit": func() -> void:
			var d := p.intent.dir if p.intent.dir.length() > 0.2 else dir
			p.velocity = (d.normalized() if d.dot(dir) > 0.0 else dir) * onward
			p.go(&"ground"),
		"hands": [l.edge + l.side() * 0.2, l.edge - l.side() * 0.2]})
	return true


## The ordinary jump, in whichever direction the stick asks for.
func jump_off() -> void:
	var d := p.intent.dir
	var s := p.speed()
	var flat := p.planar()
	if d.length() > 0.2:
		d = d.normalized()
		var keep := 1.0
		if s > 0.5:
			keep = clampf(0.55 + 0.45 * flat.normalized().dot(d), 0.0, 1.0)
		flat = d * maxf(T.JUMP_STAND_PLANAR, s * keep)
		if flat.normalized().dot(p.facing) < 0.6:
			p.facing = d
	elif s < 1.0:
		flat = Vector3.ZERO
	var up := lerpf(T.JUMP_STAND, T.JUMP_RUN, smoothstep(2.4, 4.3, s))
	var vel := flat + UP * up
	var bent := _assist_bend(vel)
	p.carry_speed = 0.0
	p.fall_ref = p.global_position.y
	p.velocity = vel
	p.use_jump()
	p.footfall(0.8)
	p.jumped.emit(&"run" if s > 2.4 else &"stand")
	p.go(&"air", {"jump": &"run" if s > 2.4 else &"stand", "bend": bent})


## If this jump would come to nothing, look a few degrees either side (and a
## touch faster) for something it could reach. Returns the wanted planar velocity.
func _assist_bend(vel: Vector3) -> Vector3:
	var flat := Vector3(vel.x, 0, vel.z)
	if flat.length() < 2.5:
		return flat
	var lines := p.near(&"swing_line") if p.intent.jump_held or p.intent.run else []
	var beams := p.near(&"beam")
	var plain := p.probe.predict(p.global_position, vel, lines, beams)
	if _good(plain):
		return flat
	var wide := 1.0 + 0.35 * (p.assist() - 1.0)
	for quick: float in [1.0, 1.08]:
		for deg: float in [4.0, -4.0, 8.0, -8.0, 13.0, -13.0]:
			var v := flat.rotated(UP, deg_to_rad(deg * wide)) * quick
			if _good(p.probe.predict(p.global_position, v + UP * vel.y, lines, beams)):
				return v
		if quick == 1.0 and _good(p.probe.predict(p.global_position, flat * 1.08 + UP * vel.y, lines, beams)):
			return flat * 1.08
	return flat


func _good(r: Dictionary) -> bool:
	return r.what in ["ledge", "beam", "line"] or (r.what == "floor" and r.drop < 2.6)
