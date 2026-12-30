class_name CameraRig
extends Node3D
## Third-person camera. `yaw` is where the stick's "forward" points; the view
## adds look-back, framing of the coming jump, and collision on top of it.
##
## Usage: rig = CameraRig.new(); add_child(rig); rig.follow(player)

const PITCH_MIN := -1.25
const PITCH_MAX := 0.95
const REST_PITCH := -0.2
const IDLE_BEFORE_ASSIST := 0.9 ## seconds without look input
const MOUSE := 0.0024
const STICK := Vector2(3.1, 2.1)
const LENS := 26.0 ## field of view when looking closer
const PROBE_R := 0.2
const GLIDE := 21.0 ## m/s
## state -> [distance, shoulder, height]
const FRAMES := {
	&"swing": [5.4, 0.0, 1.1], &"banner": [5.6, 0.5, 1.2], &"slide": [4.3, 0.25, 1.0],
	&"hang": [4.3, 0.3, 1.5], &"climb": [4.3, 0.3, 1.4], &"balance": [3.9, 0.3, 1.45],
	&"air": [4.3, 0.25, 1.35], &"wallrun": [4.4, 0.25, 1.5],
}

var yaw := 0.0
var pitch := REST_PITCH
var camera := Camera3D.new()
var player: Player
var coming_round := false ## turning to face a wall by itself; see HumanDriver
var assist := true ## gentle turning and framing; off for a fixed photo view

var _pivot := Vector3.ZERO
var _dist := 3.8
var _want_dist := 3.8
var _shoulder := 0.35
var _height := 1.5
var _head := 1.5
var _aside := Vector3.ZERO ## shoulder and lead, as allowed by the walls
var _quiet := 9.0
var _back := 0.0
var _lens := 0.0
var _edge := 0.0 ## 0..1, a drop is coming up at speed
var _lead := Vector3.ZERO
var _tilt := 0.0
var _kick := 0.0
var _kick_v := 0.0
var _shade := ColorRect.new()
var _ball := SphereShape3D.new()


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.near = 0.08
	camera.far = 900.0
	add_child(camera)
	_ball.radius = PROBE_R


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	_shade.color = Color(0.03, 0.05, 0.1, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_shade)
	add_child(layer)
	Events.player_landed.connect(_on_landed)


func follow(p: Player) -> void:
	player = p
	p.fade.connect(_on_fade)
	snap()


## Straight behind the player, no easing.
func snap() -> void:
	if player == null:
		return
	yaw = atan2(-player.facing.x, -player.facing.z)
	pitch = REST_PITCH
	_pivot = _target()
	_dist = _want_dist
	_lead = Vector3.ZERO


## Where the view points (without look-back), for aiming and intent.look.
func forward() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func _on_landed(speed: float, _s: StringName) -> void:
	_kick_v -= clampf((speed - 5.0) * 0.035, 0.0, 0.5) * float(Settings.get_v("shake"))


func _on_fade(alpha: float, seconds: float) -> void:
	create_tween().tween_property(_shade, ^"color:a", alpha, seconds)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((e as InputEventMouseMotion).relative * MOUSE)
	elif e.is_action_pressed(&"mark"):
		mark()


func _look(d: Vector2) -> void:
	if d.length_squared() < 1e-9:
		return
	var s := float(Settings.get_v("look_sens")) * lerpf(1.0, LENS / 70.0, _lens)
	yaw = wrapf(yaw - d.x * s, -PI, PI)
	pitch = clampf(pitch - d.y * s * (-1.0 if Settings.get_v("invert_y") else 1.0), PITCH_MIN, PITCH_MAX)
	_quiet = 0.0


func _target() -> Vector3:
	var at := player.get_global_transform_interpolated().origin if player.is_inside_tree() else player.position
	return at + player.visual_offset


func _process(dt: float) -> void:
	if player == null or not is_instance_valid(player) or dt <= 0.0:
		return
	_quiet += dt
	if InputMap.has_action(&"look_left"):
		var st := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down", 0.12)
		_look(st * st.length() * STICK * dt)
	_frame(dt)
	_place(dt)


func _pressed(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_pressed(action)


func _frame(dt: float) -> void:
	var st := player.state
	var v := player.planar()
	var s := v.length()
	var f: Array = FRAMES.get(st, [3.7 + 0.55 * clampf((s - 4.6) / 2.8, 0.0, 1.0), 0.35, 1.5])
	var still := s < 1.0 and st in [&"ground", &"balance", &"hang", &"bow"]
	var closer := still and _pressed(&"look_closer")
	player.looking_closer = closer
	_lens = move_toward(_lens, 1.0 if closer else 0.0, dt * 6.0)
	_back = move_toward(_back, 1.0 if _pressed(&"look_back") else 0.0, dt * 7.0)
	if not closer: # only the lens changes while aiming
		_want_dist = lerpf(_want_dist, f[0], 1.0 - exp(-3.0 * dt))
		_shoulder = lerpf(_shoulder, f[1], 1.0 - exp(-4.0 * dt))
		_height = lerpf(_height, f[2], 1.0 - exp(-5.0 * dt))
	var ahead := 0.0
	if st == &"ground" and s > 3.5 and _drop_ahead(v):
		ahead = 1.0
	elif st == &"air" and player.velocity.y < 0.0:
		ahead = 0.8
	_edge = lerpf(_edge, ahead, 1.0 - exp(-(5.0 if ahead > _edge else 2.2) * dt))
	_lead = _lead.lerp(v * (0.1 + 0.1 * _edge), 1.0 - exp(-3.5 * dt))
	var n := ceili(dt * 120.0) # small steps keep the spring calm at any frame rate
	for i in mini(n, 60):
		_kick_v += (-_kick * 180.0 - _kick_v * 16.0) * dt / n
		_kick += _kick_v * dt / n
	var fov := float(Settings.get_v("fov")) + 9.0 * clampf((player.velocity.length() - 4.6) / 4.0, 0.0, 1.0)
	camera.fov = lerpf(lerpf(camera.fov, fov, 1.0 - exp(-4.0 * dt)), LENS, _lens) if _lens < 1.0 else LENS
	coming_round = false
	if assist and _quiet > IDLE_BEFORE_ASSIST and not closer:
		_ease_round(st, v, dt)


## Slowly comes round behind the run, or to the wall being climbed.
func _ease_round(st: StringName, v: Vector3, dt: float) -> void:
	var on_wall := st in [&"hang", &"climb", &"banner", &"wallrun"]
	coming_round = on_wall
	var to := player.facing if on_wall else v
	if to.length() < (0.1 if on_wall else 2.0):
		return
	var a := wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI)
	if on_wall:
		# out over the street and a little to one side, soon enough to matter
		var off := 0.75 if st == &"banner" else 0.35
		a -= clampf(a, -off, off)
		yaw = wrapf(yaw + clampf(a * 5.0, -5.5, 5.5) * dt, -PI, PI)
		pitch = lerpf(pitch, REST_PITCH, 1.0 - exp(-1.5 * dt))
		return
	# running at the camera must not spin the world
	var pull := sin(minf(absf(a), PI)) * clampf(player.speed() / MoveTune.JOG, 0.0, 1.4)
	yaw = wrapf(yaw + clampf(a, -1.0, 1.0) * pull * minf(1.0, 1.5 * dt), -PI, PI)
	pitch = lerpf(pitch, REST_PITCH, 1.0 - exp(-0.9 * dt))


func _drop_ahead(v: Vector3) -> bool:
	var at := player.global_position + v * 0.42 + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 2.0, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _place(dt: float) -> void:
	var t := _target()
	if t.distance_to(_pivot) > 7.0:
		snap()
		t = _target()
	# close on the flat, softer upwards so jumps and kerbs don't jolt the view
	var h := 1.0 - exp(-18.0 * dt)
	var on_foot := player.state in [&"ground", &"slide", &"balance", &"roll"]
	var up := 1.0 - exp(-(7.0 if on_foot else 11.0) * dt)
	_pivot = Vector3(lerpf(_pivot.x, t.x, h), lerpf(_pivot.y, t.y, up), lerpf(_pivot.z, t.z, h))
	_pivot.y = clampf(_pivot.y, t.y - 1.2, t.y + 1.2)
	var view_yaw := yaw + PI * smoothstep(0.0, 1.0, _back)
	var view_pitch := clampf(pitch - 0.2 * _edge * (1.0 - _lens) - _tilt + _kick, -1.4, 1.2)
	var b := Basis(Vector3.UP, view_yaw) * Basis(Vector3.RIGHT, view_pitch)
	# up from the belly, so a low ceiling pushes the view down, never through
	var belly := _pivot + Vector3.UP * 0.45
	var roof := _sweep(belly, belly + Vector3.UP * _height).y - _pivot.y - 0.04
	_head = minf(lerpf(_head, minf(_height, roof), 1.0 - exp(-8.0 * dt)), maxf(maxf(roof, 0.45), _head - 6.0 * dt))
	var head := _pivot + Vector3.UP * _head
	var aside := _sweep(head, head + b.x * _shoulder + _lead * (1.0 - _back)) - head
	_aside = _aside.move_toward(aside, (8.0 if aside.length() < _aside.length() else 6.0) * dt)
	var focus := head + _aside
	var back := b.z
	var free := focus.distance_to(_sweep(focus, focus + back * _want_dist))
	# feelers either side: start closing in before the view is actually blocked
	var soft := free
	for a: float in [0.32, -0.32]:
		var dirv := back.rotated(Vector3.UP, a)
		soft = minf(soft, maxf(focus.distance_to(_sweep(focus, focus + dirv * _want_dist)), free * 0.72))
	var rate := 9.0 if soft < _dist else 2.6
	# something sliding between view and runner: a quick glide in, not a cut
	_dist = maxf(minf(lerpf(_dist, soft, 1.0 - exp(-rate * dt)), free), _dist - GLIDE * dt)
	# dropping past an edge puts the building between: look from above instead
	var hidden := free < _want_dist * 0.6 and player.state in [&"air", &"banner", &"hang", &"mantle"]
	_tilt = move_toward(_tilt, 0.75 if hidden or (_tilt > 0.0 and not player.is_on_floor() and free < _want_dist * 0.9) else 0.0, (4.0 if hidden else 1.4) * dt)
	camera.global_transform = Transform3D(b, focus + back * maxf(_dist, 0.25))
	player.set_meta(&"camera_near", _dist < 0.9) # visuals may fade out


## Ball cast; returns where the ball stops.
func _sweep(from: Vector3, to: Vector3) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _ball
	q.transform.origin = from
	q.motion = to - from
	q.collision_mask = 1
	var r := get_world_3d().direct_space_state.cast_motion(q)
	return from + (to - from) * (r[0] if r.size() > 0 else 1.0)


## Marks (or unmarks) the cloth nearest the middle of the view.
func mark() -> Cloth:
	var best: Cloth = null
	var best_a := 0.16
	var from := camera.global_position
	var fwd := -camera.global_basis.z
	for c: Cloth in get_tree().get_nodes_in_group(&"cloth"):
		var to := c.centre() - from
		var dist := to.length()
		if dist < 1.0 or dist > 160.0:
			continue
		var a := maxf(0.0, fwd.angle_to(to) - c.size.length() * 0.35 / dist)
		if a < best_a:
			var q := PhysicsRayQueryParameters3D.create(from, c.centre() - to.normalized() * 0.6, 1)
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				best_a = a
				best = c
	if best != null:
		best.marked = not best.marked
		Events.cloth_marked.emit(best, best.marked)
	return best
