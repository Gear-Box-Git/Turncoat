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
const LOW_EDGE := 0.7 ## how far down the picture a landing may lie, of half its height
const THIN := 0.72 ## how far cloth in front of the runner fades
const NOD := 0.6 ## most the view tips by itself to show a landing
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
var _tilt_v := 0.0
var _turn := 0.0 ## rad/s the view is coming round at by itself
var _nod := 0.0 ## tipping down to show where the next jump lands
var _nod_v := 0.0
var _landing := Vector3.INF
var _look_in := 0 ## frames until the landing is worked out again
var _squeeze := 0.0 ## -1..1, the freer side when a wall crowds the view
var _kick := 0.0
var _kick_v := 0.0
var _rush := 0.0 ## the view opens for a moment after a well-timed move
var _thinned := {} ## Cloth -> how far it has faded
var _sheer := 0.0 ## the same for the runner himself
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
	p.timed.connect(func(_k: StringName) -> void: _rush = float(Settings.get_v("shake")))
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
	_turn = 0.0
	_tilt = 0.0
	_tilt_v = 0.0
	_nod = 0.0
	_nod_v = 0.0
	_landing = Vector3.INF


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
	_turn = 0.0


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
		_want_dist = lerpf(_want_dist, f[0] + 0.35 * player.chain.level, 1.0 - exp(-3.0 * dt))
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
	_rush = move_toward(_rush, 0.0, dt * 1.6)
	fov += 7.0 * _rush
	camera.fov = lerpf(lerpf(camera.fov, fov, 1.0 - exp(-4.0 * dt)), LENS, _lens) if _lens < 1.0 else LENS
	_find_landing(st, v, s)
	coming_round = false
	var turn := 0.0
	if assist and _quiet > IDLE_BEFORE_ASSIST and not closer:
		turn = _ease_round(st, v, dt)
	_turn = lerpf(_turn, turn, 1.0 - exp(-(12.0 if coming_round else 9.0) * dt))
	yaw = wrapf(yaw + _turn * dt, -PI, PI)


## Slowly comes round behind the run, or to the wall being climbed. Returns the
## speed to turn at, which is itself eased so that no turn starts with a jerk.
func _ease_round(st: StringName, v: Vector3, dt: float) -> float:
	var on_wall := st in [&"hang", &"climb", &"banner", &"wallrun"]
	coming_round = on_wall
	var to := player.facing if on_wall else v
	if to.length() < (0.1 if on_wall else 2.0):
		return _squeeze * 1.8
	var a := wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI)
	if on_wall:
		# out over the street and a little to one side, soon enough to matter
		var off := 0.75 if st == &"banner" else 0.35
		a -= clampf(a, -off, off)
		pitch = lerpf(pitch, REST_PITCH, 1.0 - exp(-1.5 * dt))
		return clampf(a * 4.5, -4.6, 4.6)
	# running at the camera must not spin the world
	var pull := sin(minf(absf(a), PI)) * clampf(player.speed() / MoveTune.JOG, 0.0, 1.4)
	pitch = lerpf(pitch, REST_PITCH, 1.0 - exp(-0.9 * dt))
	return clampf(a, -1.0, 1.0) * pull * 1.5 + _squeeze * 3.0


## Where the jump in the air, or the one at the coming edge, will land.
func _find_landing(st: StringName, v: Vector3, s: float) -> void:
	_look_in -= 1
	if _look_in > 0:
		return
	_look_in = 4
	_landing = Vector3.INF
	var from := player.global_position
	var vel := player.velocity
	if st == &"ground" and s > 3.5 and _drop_ahead(v):
		from += v * 0.3
		vel = v + Vector3.UP * MoveTune.JUMP_RUN
	elif st != &"air":
		return
	var r := player.probe.predict(from, vel, player.near(&"swing_line") if player.intent.jump_held else [], player.near(&"beam"), 2.0)
	if r.what != "wall":
		_landing = r.pos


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
	_nod_to_landing(dt)
	var view_pitch := clampf(pitch - maxf(0.2 * _edge, _nod) * (1.0 - _lens) - _tilt + _kick, -1.4, 1.2)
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
	_find_room(focus, back, free, dt)
	var rate := 9.0 if soft < _dist else 2.6
	# something sliding between view and runner: a quick glide in, not a cut
	_dist = maxf(minf(lerpf(_dist, soft, 1.0 - exp(-rate * dt)), free), _dist - GLIDE * dt)
	# dropping past an edge puts the building between: look from above instead
	var hidden := free < _want_dist * 0.6 and player.state in [&"air", &"banner", &"hang", &"mantle"]
	var up_there := 0.0
	if hidden or (_tilt > 0.05 and not player.is_on_floor() and free < _want_dist * 0.9):
		up_there = 0.75
	elif _quiet > 0.4: # back against a wall: a little from above, not into the hair
		up_there = 0.4 * absf(_squeeze)
	_tilt_v += ((up_there - _tilt) * 90.0 - _tilt_v * 19.0) * minf(dt, 0.033)
	_tilt = clampf(_tilt + _tilt_v * minf(dt, 0.033), 0.0, 0.9)
	camera.global_transform = Transform3D(b, focus + back * maxf(_dist, 0.25))
	_thin_cloth(dt)
	_thin_runner()


## With the view pressed against a wall and into the runner, he turns sheer and is
## then left out, or the back of his head is all there is to see. His shadow stays.
func _thin_runner() -> void:
	var sheer := CharacterVisual.sheer(camera.global_position, player.global_position)
	if sheer != _sheer:
		_sheer = sheer
		CharacterVisual.thin(player, sheer) # with all he carries


## A wall crowds the view from behind: which way round is there more room?
## Sets _squeeze, which turns the view that way while nobody is steering it.
func _find_room(focus: Vector3, back: Vector3, free: float, dt: float) -> void:
	# also where the runner is about to be, so the turn starts before the wall is there
	var soon := _sweep(focus, focus + player.planar().limit_length(5.0) * 0.45)
	free = minf(free, soon.distance_to(_sweep(soon, soon + back * _want_dist)) + 0.3)
	var tight := clampf((0.85 - free / _want_dist) * 1.7, 0.0, 1.0) * (1.0 - _lens) * (1.0 - _back)
	var want := 0.0
	if tight > 0.0:
		var best := free + 0.35
		var v := player.planar()
		var way := signf(wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI)) if v.length() > 1.0 else signf(_squeeze)
		for a: float in [0.5, -0.5, 1.0, -1.0]:
			var room := soon.distance_to(_sweep(soon, soon + back.rotated(Vector3.UP, a) * _want_dist))
			room += 0.6 if signf(a) == way else 0.0 # behind the run, or on as before
			if room > best:
				best = room
				want = tight * signf(a)
	_squeeze = lerpf(_squeeze, want, 1.0 - exp(-10.0 * dt))


## Cloth never pushes the view about, so what hangs in between turns sheer.
func _thin_cloth(dt: float) -> void:
	var seen := {}
	var from := camera.global_position
	var world := get_world_3d().direct_space_state
	for h: float in [0.6, 1.5]:
		var to := _pivot + Vector3.UP * h
		to += (from - to).limit_length(0.45) # not the cloth he is running through
		var q := PhysicsRayQueryParameters3D.create(from, to, 1 << 3)
		q.collide_with_areas = true
		q.collide_with_bodies = false
		q.hit_from_inside = true
		for i in 3:
			var r := world.intersect_ray(q)
			if r.is_empty():
				break
			if r.collider is Cloth:
				seen[r.collider] = true
				if not _thinned.has(r.collider):
					_thinned[r.collider] = 0.0
			q.exclude = q.exclude + [r.rid]
	for c: Variant in _thinned.keys():
		if not is_instance_valid(c):
			_thinned.erase(c)
			continue
		var k := move_toward(_thinned[c], THIN if seen.has(c) and _lens < 0.5 else 0.0, dt * 5.0)
		(c as Cloth).thin(k)
		if k > 0.0:
			_thinned[c] = k
		else:
			_thinned.erase(c)


## Tips the view just far enough to show the landing, never against the hand on
## the stick or mouse.
func _nod_to_landing(dt: float) -> void:
	var want := 0.0
	if assist and _landing != Vector3.INF:
		var to := _landing - camera.global_position
		var ahead := Vector2(to.x, to.z).length()
		var way := Vector2(to.x, to.z).dot(Vector2(-sin(yaw), -cos(yaw)))
		if way > 0.3 * ahead: # not when jumping towards the view
			var down := atan2(-to.y, maxf(way, 0.5))
			want = clampf(down + pitch - _tilt - LOW_EDGE * deg_to_rad(camera.fov) * 0.5, 0.0, NOD)
	if _quiet < 0.35:
		want = minf(want, _nod)
	_nod_v += ((want - _nod) * 60.0 - _nod_v * 15.5) * minf(dt, 0.033)
	_nod = clampf(_nod + _nod_v * minf(dt, 0.033), 0.0, NOD)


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
