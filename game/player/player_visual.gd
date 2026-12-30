class_name PlayerVisual
extends Node3D
## Turns pose_info into a body: the character model when it exists, the dummy
## when it does not.

const SCRIPT := "res://player/character_visual.gd"
const MODEL := "res://assets/characters/ilo.glb"
const RAIN_WET := 0.3 ## darkens a coat in rain, well short of the shine of fresh dye
const SOAK_TIME := 1.8 ## the front races up the tails, then creeps to the collar
const SAG := 0.09
const SOAR := 0.55 ## seconds of the open flight after a well-timed swing
const BLEND := {&"jump_start": 0.06, &"vault": 0.06, &"roll": 0.05, &"roll_quick": 0.05, &"soar": 0.07, &"land": 0.05, &"wallrun_up": 0.06,
	&"mantle": 0.08, &"slide": 0.1, &"swing": 0.12, &"awning_bounce": 0.05, &"cut": 0.08}

var body: Node3D ## CharacterVisual or StandIn
static var on := DisplayServer.get_name() != "headless" ## those judge movement, not looks; tools/perf turns it on

var _p: Player
var _real := false
var _anim: StringName = &""
var _from := Dye.NONE
var _to := Dye.NONE
var _soak := 1.0
var _rain := 0.0
var _at := Vector3.ZERO
var _sag := 0.0
var _holds: Holds
var _timed: StringName = &"" ## the well-timed move just made, see Player.timed
var _timed_left := 0.0


func _ready() -> void:
	_p = get_parent() as Player
	if on and ResourceLoader.exists(SCRIPT) and ResourceLoader.exists(MODEL):
		var s := load(SCRIPT) as GDScript
		if s != null and s.can_instantiate():
			body = s.call(&"create", "ilo") as Node3D
			if body != null and not body.has_method(&"play"):
				body.free()
				body = null
	_real = body != null
	if not _real:
		body = StandIn.new()
	add_child(body)
	_p.coat.changed.connect(_on_dye.unbind(1))
	_p.coat.expired.connect(func(d: int) -> void: _on_dye(d, Dye.NONE))
	if _p.has_signal(&"timed"):
		_p.connect(&"timed", on_timed)
	_from = _p.coat.dye
	_to = _from
	_paint()


func _on_dye(from: int, to: int) -> void:
	_from = from
	_to = to
	_soak = 0.0


## Kind `swing`: let go of a line at the best moment. `landing`: rolled out of a drop just in time.
func on_timed(kind: StringName) -> void:
	_timed = kind
	_timed_left = SOAR if kind == &"swing" else 1.0


## The clip that shows it, for as long as it lasts.
func _marked(i: Dictionary, dt: float) -> StringName:
	_timed_left -= dt
	if _timed_left > 0.0:
		if _timed == &"swing" and i.state == &"air" and i.anim in [&"jump_start", &"fall"]:
			return &"soar"
		if _timed == &"landing" and i.state == &"roll":
			return &"roll_quick"
	return i.anim


func _physics_process(dt: float) -> void:
	var i := _p.pose_info
	# The clips hang by straight arms, a little lower than the controller does.
	var low := SAG if i.get("state", &"") == &"hang" else 0.0
	if _real and i.get("state", &"") in [&"mantle", &"vault"]:
		low = _behind_clip(i)
	_sag = move_toward(_sag, low, dt * (0.9 if low <= SAG and _sag <= SAG else 9.0))
	position = _p.global_basis.inverse() * _p.visual_offset + Vector3.DOWN * _sag
	if i.is_empty():
		return
	var rain := move_toward(_rain, RAIN_WET if Game.raining else 0.0, dt * 0.06)
	var damp := rain != _rain
	_rain = rain
	if damp or _soak < 1.0 or _p.coat.is_wet() or _to != _p.coat.dye:
		if _soak >= 1.0 and _to != _p.coat.dye:
			_from = _p.coat.dye # set directly: the hub vats, a checkpoint
			_to = _from
		_soak = minf(1.0, _soak + dt / SOAK_TIME)
		_paint()
	# hanging from a line the whole body follows the swing, feet at the origin
	var tilt := Vector3(float(i.swing_angle), 0, -float(i.lean))
	body.rotation = tilt if i.state == &"swing" else body.rotation.lerp(tilt, 1.0 - exp(-16.0 * dt))
	if not _real:
		(body as StandIn).pose(i, dt)
		return
	if body.has_method(&"settle"):
		if _p.global_position.distance_to(_at) > 2.0:
			body.call_deferred(&"settle")
		_at = _p.global_position
	_anim = _marked(i, dt)
	body.call(&"play", _anim, BLEND.get(_anim, 0.15), _rate(i))
	if body is CharacterVisual:
		if _holds == null:
			_holds = Holds.new(_p, body as CharacterVisual)
		_holds.update(i, dt)
	elif i.hand_l != null or i.hand_r != null:
		body.call(&"hand_ik", i.hand_l, i.hand_r)
	else:
		body.call(&"clear_ik")


## The controller rises early, to be safe; arms can only push a body that rises as
## the clip does. How far the clip is below the controller now.
func _behind_clip(i: Dictionary) -> float:
	var path := _p.moves(&"path").get(&"_path") as Callable
	if not path.is_valid():
		return 0.0
	var u: float = i.progress
	var from: Vector3 = path.call(0.0)
	var to: Vector3 = path.call(1.0)
	var clip: StringName = i.state
	var up: float = (body as CharacterVisual).clip_path(clip, u * (body as CharacterVisual).clip_length(clip)).y
	var y := 0.0
	if clip == &"mantle":
		y = from.y + up / 2.0 * (to.y - from.y) # the clip climbs 2 m
		y -= 0.12 * smoothstep(0.25, 0.4, u) * smoothstep(0.62, 0.48, u) # and leans on its arms
	else: # and vaults 1 m, passing low enough for one straight arm
		y = lerpf(from.y, to.y, u) + (up - 0.32 * smoothstep(0.1, 0.3, u) * smoothstep(0.68, 0.48, u)) * float(i.vault_height)
	return clampf(_p.global_position.y - y, 0.0, 0.93)


## Feet keep pace with the ground, and timed moves end when the clip does.
func _rate(i: Dictionary) -> float:
	var rate: float = i.anim_speed
	if _anim in [&"walk", &"jog", &"sprint", &"carry_walk", &"balance_walk"] and body.has_method(&"clip_speed"):
		var made_for: float = body.call(&"clip_speed", _anim)
		if made_for > 0.1:
			return clampf(float(i.speed) / made_for, 0.4, 2.0)
	if float(i.duration) > 0.0 and body.has_method(&"clip_length"):
		return clampf(float(body.call(&"clip_length", _anim)) / float(i.duration), 0.5, 3.5)
	return rate


func _paint() -> void:
	if _real:
		body.call(&"set_dye", _from, _to, 1.0 - pow(1.0 - _soak, 1.7))
		body.call(&"set_wet", maxf(_p.coat.wet_fraction(), _rain))
	else:
		(body as StandIn).set_color(Dye.color(_from).lerp(Dye.color(_to), _soak), _p.coat.wet_fraction())


## Puts hands and feet on what the body is using: lips, rungs, lines, cloth. A
## hold stays where it is in the world until the body has moved on; then that
## hand or foot steps to the next one.
class Holds:
	const UP := Vector3.UP
	const LIP := Vector3(62, 6, 4) ## finger joints: over an edge
	const FLAT := Vector3(-12, -9, -7) ## on a flat top
	const FIST := Vector3(52, 72, 38) ## round a line or a rung
	const ARM := 0.55 ## shoulder to wrist; further than this a hand lets go

	class Limb:
		var at := Vector3.INF ## point held now
		var n := Vector3.ZERO ## wall normal there
		var _from := Vector3.ZERO
		var _to := Vector3.INF
		var _t := 1.0
		var _time := 0.1

		func moving() -> bool:
			return _t < 1.0

		func go(to: Vector3, normal: Vector3, time: float) -> void:
			n = normal
			_time = time
			_to = to
			if at == Vector3.INF or at.distance_to(to) > 0.9:
				at = to
				_t = 1.0
				return
			_from = at
			_t = 0.0

		func target() -> Vector3:
			return _to

		func move(lift: Vector3, dt: float) -> Vector3:
			if _t < 1.0:
				_t = minf(1.0, _t + dt / _time)
				at = _from.lerp(_to, smoothstep(0.0, 1.0, _t)) + lift * sin(PI * _t)
			return at

		func drop() -> void:
			at = Vector3.INF
			_to = Vector3.INF
			_t = 1.0

	var _p: Player
	var _v: CharacterVisual
	var _hands: Array[Limb] = [Limb.new(), Limb.new()]
	var _feet: Array[Limb] = [Limb.new(), Limb.new()]

	func _init(p: Player, v: CharacterVisual) -> void:
		_p = p
		_v = v

	func update(i: Dictionary, dt: float) -> void:
		var hand: Array = [i.hand_l, i.hand_r]
		var right := _v.global_basis.x
		# Whoever fills the pose need not know which side of a ledge is left.
		if hand[0] != null and hand[1] != null and ((hand[1] - hand[0]) as Vector3).dot(right) < 0.0:
			hand.reverse()
		_v.hand_rate = (30.0 if i.state == &"vault" else 14.0) if float(i.duration) > 0.0 else 9.0
		var state: StringName = i.state
		var low := state == &"vault" and float(i.vault_height) > 0.6
		_v.brace(0.42 if low and float(i.progress) < 0.38 else 0.0, 0.24 if low and float(i.progress) < 0.5 else 0.0)
		var used := false
		if hand[0] != null and hand[1] != null:
			used = true
			match state:
				&"hang": _hang(i, hand, dt)
				&"climb": used = _climb(i, dt)
				&"mantle", &"vault": _over(i, hand, state == &"vault")
				&"swing": _line(hand)
				&"banner": _cloth(i, hand)
				_: used = false
		if not used:
			if hand[0] != null or hand[1] != null:
				_v.hand_ik(hand[0], hand[1])
			else:
				_v.clear_ik()
			_v.foot_pin(null, null)
		if state != &"hang" and state != &"climb":
			for l: Limb in _hands + _feet:
				l.drop()

	## A wrist the arm can get to, or null.
	func _within(side: int, w: Transform3D, arm := ARM) -> Variant:
		return w if _v.joint_at(["LeftArm", "RightArm"][side]).distance_to(w.origin) < arm else null

	## Fingers over the lip, palms and soles against the wall.
	func _hang(i: Dictionary, hand: Array, dt: float) -> void:
		var n: Vector3 = i.wall_normal
		if n == Vector3.ZERO:
			n = -_p.facing
		var along := n.cross(UP) * -1.0 # to the right of someone facing the wall
		var v := along * float((i.climb_dir as Vector2).x)
		var wrists := [null, null]
		var ankles := [null, null]
		for k in 2:
			var at := _step(_hands, k, hand[k], n, v, 0.10, UP * 0.04 + n * 0.03, dt)
			var m := _hands[k].n
			wrists[k] = _within(k, _v.hand_pose(k, at + m * 0.002 + UP * 0.010, UP + m * 0.10, -m, 0.112, 0.014))
			var sg := -1.0 if k == 0 else 1.0
			var mid := ((hand[0] + hand[1]) as Vector3) * 0.5
			var low := mid + along * sg * 0.12 - UP * (1.62 if k == 0 else 1.50)
			var hit := _wall(low, n)
			if hit.is_empty():
				_feet[k].drop()
				continue
			at = _step(_feet, k, hit.position, n, v, 0.14, UP * 0.03 + n * 0.06, dt)
			m = _feet[k].n
			ankles[k] = _v.foot_pose(k, at, UP * 0.80 - m * 0.60, -m * 0.80 - UP * 0.60)
			ankles[k].origin += m * 0.045 # the toe cap is ahead of the ball
		_v.hand_ik(wrists[0], wrists[1], LIP)
		_v.foot_pin(ankles[0], ankles[1])

	func _wall(at: Vector3, n: Vector3) -> Dictionary:
		var q := PhysicsRayQueryParameters3D.create(at + n * 0.34, at - n * 0.16, 1)
		return _p.get_world_3d().direct_space_state.intersect_ray(q)

	## Hold on until `home` is `slack` away, then reach past it. One of a pair at
	## a time, unless the body is leaving both behind.
	func _step(pair: Array[Limb], k: int, home: Vector3, n: Vector3, v: Vector3, slack: float, lift: Vector3, dt: float) -> Vector3:
		var l := pair[k]
		var time := clampf(0.2 / maxf(v.length(), 0.01), 0.09, 0.16)
		if l.at == Vector3.INF:
			l.go(home, n, time)
		var off := l.at.distance_to(home)
		if not l.moving() and (off > slack or (v == Vector3.ZERO and off > 0.05)) and (not pair[1 - k].moving() or off > slack * 2.2):
			l.go(home + v * time + v.normalized() * slack * 0.8, n, time)
		return l.move(lift, dt)

	## Left hand and right foot on even rungs, the others on odd ones.
	func _climb(i: Dictionary, dt: float) -> bool:
		var c: ClimbSurface = null
		for s: ClimbSurface in _p.near(&"climb"):
			if s.normal().dot(i.wall_normal) > 0.95 and (c == null or absf(s.local(_p.global_position).x) < absf(c.local(_p.global_position).x)):
				c = s
		if c == null:
			return false
		var n := c.normal()
		var me := c.local(_p.global_position)
		var v: Vector2 = i.climb_dir
		var gap := 0.24 if c.kind == "net" else 0.32
		var time := clampf(gap * 0.75 / maxf(v.length(), 0.01), 0.08, 0.2)
		var wrists := [null, null]
		var ankles := [null, null]
		var last := int(c.size.y / gap)
		for k in 2:
			var sg := -1.0 if k == 0 else 1.0
			var at := _rung(_hands[k], c, gap, last, k, Vector2(me.x + sg * 0.19, me.y + 1.52), v, time)
			_hands[k].n = n
			at = _hands[k].move(n * 0.07, dt)
			wrists[k] = _within(k, _v.hand_pose(k, at, UP - n * 0.15, -n, 0.072, 0.036))
			at = _rung(_feet[k], c, gap, last, 1 - k, Vector2(me.x + sg * 0.11, me.y + 0.24), v, time)
			at = _feet[k].move(n * 0.07 + UP * 0.03, dt)
			ankles[k] = _v.foot_pose(k, at + UP * 0.02 + n * 0.015, -n + UP * 0.25, -UP - n * 0.25)
		_v.hand_ik(wrists[0], wrists[1], FIST)
		_v.foot_pin(ankles[0], ankles[1])
		return true

	func _rung(l: Limb, c: ClimbSurface, gap: float, last: int, odd: int, home: Vector2, v: Vector2, time: float) -> Vector3:
		var y := home.y + v.y * time
		var r := clampi(roundi((y / gap - odd) * 0.5) * 2 + odd, 0, last)
		var to := c.global_transform * Vector3(clampf(home.x + v.x * time, -c.size.x * 0.5 + 0.06, c.size.x * 0.5 - 0.06), r * gap, 0.04)
		if l.at == Vector3.INF:
			l.go(to, c.normal(), time)
		var now := l.target()
		if not l.moving() and (absf(to.y - now.y) > gap * 0.5 or Vector2(to.x - now.x, to.z - now.z).length() > 0.14):
			l.go(to, c.normal(), time)
		return l.at

	## Pulling up or vaulting: fingers over the lip first, then the flat of the hand.
	func _over(i: Dictionary, hand: Array, one: bool) -> void:
		var into := _p.facing
		var u: float = i.progress
		var wrists := [null, null]
		var ankles := [null, null]
		var bend := FLAT
		for k in 2:
			var edge: Vector3 = hand[k]
			var chest := _v.joint_at("Spine1").y
			var press := 1.0 if one else smoothstep(edge.y - 0.30, edge.y - 0.05, chest)
			var flat := _v.hand_pose(k, edge + into * (_depth(edge, into) if one else 0.075), into, -UP, 0.06, 0.024)
			var lip := _v.hand_pose(k, edge - into * 0.002 + UP * 0.010, UP - into * 0.10, into, 0.112, 0.014)
			if (one and k == 1) or u > 0.72:
				continue
			wrists[k] = _within(k, lip.interpolate_with(flat, press), 0.80 if one else 0.66) # stretching towards it counts
			bend = LIP.lerp(FLAT, press)
		for k in 2:
			if one: # legs tuck to clear the top
				var a := _v.joint_at(["LeftFoot", "RightFoot"][k])
				var top := (hand[k] as Vector3).y + 0.12
				if u < 0.6 and a.y < top and a.y > top - 0.45 and (a - (hand[k] as Vector3)).dot(into) > -0.2:
					ankles[k] = _v.foot_pose(k, a, into + UP * 0.2, -UP)
					ankles[k].origin = Vector3(a.x, top, a.z)
			else: # a foot below the lip stays on this side of the wall
				var a := _v.joint_at(["LeftFoot", "RightFoot"][k])
				var lip_y: float = (hand[0] as Vector3).y
				var deep := (a - (hand[k] as Vector3)).dot(into) + 0.13
				if a.y < lip_y + 0.02 and deep > 0.0:
					ankles[k] = _v.foot_pose(k, a, UP * 0.7 + into * 0.7, into * 0.7 - UP * 0.7)
					ankles[k].origin = a - into * deep
		_v.hand_ik(wrists[0], wrists[1], bend, UP if one else Vector3.ZERO)
		_v.foot_pin(ankles[0], ankles[1])

	## How far past the lip a vaulting hand lands: the further, the longer it can push.
	func _depth(edge: Vector3, into: Vector3) -> float:
		var at := edge + into * 0.27 # the finger tips
		var q := PhysicsRayQueryParameters3D.create(at + UP * 0.1, at - UP * 0.05, 1)
		return 0.17 if _p.get_world_3d().direct_space_state.intersect_ray(q) else 0.13

	## Fists round a washing line, turning with the swing of the body.
	func _line(hand: Array) -> void:
		var up := _v.global_basis.y
		var ahead := -_v.global_basis.z
		var wrists := [null, null]
		for k in 2:
			wrists[k] = _within(k, _v.hand_pose(k, hand[k], up + ahead * 0.25, ahead - up * 0.25, 0.092, 0.024))
		_v.hand_ik(wrists[0], wrists[1], FIST)
		_v.foot_pin(null, null)

	## Fists full of cloth.
	func _cloth(i: Dictionary, hand: Array) -> void:
		var n: Vector3 = i.wall_normal
		var right := _v.global_basis.x
		var wrists := [null, null]
		for k in 2:
			var inward := right if k == 0 else -right
			wrists[k] = _within(k, _v.hand_pose(k, (hand[k] as Vector3) - n * 0.04, UP * 0.8 + inward * 0.6, -n, 0.085, 0.034))
		_v.hand_ik(wrists[0], wrists[1], FIST)
		_v.foot_pin(null, null)
