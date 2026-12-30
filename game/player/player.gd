class_name Player
extends CharacterBody3D
## The runner. Holds the coat, the current move and what every other system may
## ask; the moves themselves live in player/moves. Reads only PlayerIntent.
## The origin is between the feet; forward is -Z.
##
## `state`: ground, slide, balance, bow, roll, stumble, cut, caught, air,
## vault, mantle, wallrun, hang, climb, swing, banner, fallen.

signal fade(to_alpha: float, seconds: float) ## black, for the respawn
signal jumped(kind: StringName) ## run, stand, wall, hang, swing, banner, climb
signal timed(kind: StringName) ## well timed, and paid in speed: swing (let go of a line), landing (rolled out of a drop)
signal item_dropped(item: StringName)

const T := preload("res://player/move_tune.gd")
const UP := Vector3.UP
const MOVES := {
	&"ground": preload("res://player/moves/ground.gd"), &"air": preload("res://player/moves/air.gd"),
	&"path": preload("res://player/moves/path.gd"), &"hang": preload("res://player/moves/hang.gd"),
	&"wallrun": preload("res://player/moves/wallrun.gd"), &"climb": preload("res://player/moves/climb.gd"),
	&"swing": preload("res://player/moves/swing.gd"), &"banner": preload("res://player/moves/banner.gd"),
	&"fallen": preload("res://player/moves/fallen.gd"),
}

var coat := CoatState.new()
var intent := PlayerIntent.new()
var driver: Object ## has fill(intent, player, dt)
var state: StringName = &"air"
var carrying: StringName = &"":
	set(v):
		if carrying != v and v == &"":
			item_dropped.emit(carrying)
		carrying = v
var last_safe := Transform3D.IDENTITY
var looking_closer := false ## set by the camera, read by the HUD
var pose_info := {}
var probe: MoveProbe

# Shared by the moves.
var facing := Vector3.FORWARD
var ground_surface: StringName = &"stone"
var fall_ref := 0.0 ## height a fall is measured from
var carry_speed := 0.0 ## speed remembered through a catch
var clock := 0.0
var visual_offset := Vector3.ZERO ## smooths small teleports, decays to zero
var busy := 0.0 ## seconds left in a bow, stumble, cut, being caught
var pose := PlayerPose.new()
var chain := RunChain.new()
var grounded_for := 0.0
var line_lock := {} ## SwingLine instance id -> clock when it may be grabbed again
var catch_after := 0.0
var catch_below := INF
var line_reach := 0.0 ## extra metres to a washing line, while the line hook is out

var _move: MoveState
var _moves := {}
var _control := true
var _jump_at := -9.0
var _slide_at := -9.0 ## when slide was last pressed, not held
var _slid := false
var _group_blend := false
var _touch_at := {}
var _near := {}
var _near_at := {}
var _safe_for := 0.0
var _stuck := 0.0
var _step_len := 0.0
var _mercy_until := 0.0 ## no walking straight back off the edge after a fall
var _capsule: CapsuleShape3D
var _col: CollisionShape3D
var _visual: PlayerVisual


func _init() -> void:
	collision_layer = 1 << 1
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.42
	floor_constant_speed = true
	floor_block_on_wall = false
	safe_margin = 0.01
	_capsule = CapsuleShape3D.new()
	_capsule.radius = T.RADIUS
	_capsule.height = T.HEIGHT
	_col = CollisionShape3D.new()
	_col.shape = _capsule
	_col.position.y = T.HEIGHT * 0.5
	add_child(_col)
	probe = MoveProbe.new(self)
	for k: StringName in MOVES:
		_moves[k] = (MOVES[k] as GDScript).new()
		(_moves[k] as MoveState).p = self


func _ready() -> void:
	add_to_group(&"player")
	Game.player = self
	facing = -global_basis.z
	facing = Vector3(facing.x, 0, facing.z).normalized()
	last_safe = global_transform
	fall_ref = global_position.y
	coat.changed.connect(func(a: int, b: int, mixed: bool) -> void:
		Events.coat_changed.emit(a, b, mixed, global_position))
	coat.expired.connect(func(d: int) -> void: Events.coat_expired.emit(d))
	coat.wet_time = Game.tune("wet_time")
	coat.drain_scale = Game.tune("drain")
	jumped.connect(func(kind: StringName) -> void: chain.jumped(kind, global_position))
	_visual = PlayerVisual.new()
	add_child(_visual)
	go(&"air")
	pose.update(self, _move, 1.0 / 60.0)
	pose_info = pose.info


# --- Public API ----------------------------------------------------------------

func planar() -> Vector3:
	return Vector3(velocity.x, 0, velocity.z)


func speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func pace() -> CoatState.Pace:
	var s := velocity.length() if state in [&"air", &"swing", &"banner"] else speed()
	if s < 0.3:
		return CoatState.Pace.STILL
	if s <= 2.4:
		return CoatState.Pace.WALK
	return CoatState.Pace.RUN if s <= 5.6 else CoatState.Pace.SPRINT


func is_running() -> bool:
	return pace() >= CoatState.Pace.RUN


func is_climbing() -> bool:
	return state in [&"hang", &"climb", &"wallrun", &"mantle", &"swing", &"banner"]


func is_blending() -> bool:
	if is_running() or is_climbing() or state == &"air":
		return false
	return state == &"bow" or _group_blend or carrying != &""


func set_group_blend(on: bool) -> void:
	_group_blend = on


func set_control(enabled: bool) -> void:
	_control = enabled


func has_control() -> bool:
	return _control


func warp(t: Transform3D) -> void:
	var f := -t.basis.z
	f = Vector3(f.x, 0, f.z)
	facing = f.normalized() if f.length_squared() > 0.001 else Vector3.FORWARD
	global_transform = Transform3D(Basis.looking_at(facing), t.origin)
	velocity = Vector3.ZERO
	visual_offset = Vector3.ZERO
	busy = 0.0
	carry_speed = 0.0
	chain.reset()
	fall_ref = t.origin.y
	_near.clear()
	_near_at.clear()
	last_safe = global_transform
	go(&"air")
	reset_physics_interpolation()


## Wet cloth dyes the coat. Any cloth breaks a fall.
func touch_cloth(cloth: Node3D) -> void:
	var wet: bool = cloth.get(&"wet")
	var id: int = cloth.get(&"uid")
	if clock - float(_touch_at.get(id, -9.0)) > 0.8:
		Events.cloth_touched.emit(cloth, wet)
		if wet:
			coat.touch(int(cloth.get(&"dye")), id)
	_touch_at[id] = clock
	if state == &"air" and velocity.y < -6.0:
		velocity.y = maxf(velocity.y, -9.0)
		fall_ref = minf(fall_ref, global_position.y + 2.0)


## Held by wardens for a while: no moves until it passes.
func be_caught(seconds := 1.5) -> void:
	velocity = Vector3.ZERO
	go(&"ground", {"busy": &"caught", "time": seconds})


## What X would do now: {kind: "interact"|"cut"|"", node}.
func interact_target() -> Dictionary:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 1.7
	q.shape = s
	q.transform.origin = global_position + UP * 0.9 + facing * 0.4
	q.collide_with_areas = true
	q.collision_mask = 1 << 5
	var best: Node = null
	var best_d := INF
	for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
		var n := h.collider as Node3D
		if n != null and n.has_method(&"interact") and (not n.has_method(&"can_interact") or n.call(&"can_interact", self)):
			var d := n.global_position.distance_to(global_position)
			if n.has_method(&"extra") and n.call(&"extra"):
				d += 0.6 # somebody who has the job to offer and small talk too offers the job first
			if d < best_d:
				best_d = d
				best = n
	if best != null:
		return {"kind": "interact", "node": best}
	best_d = 2.3
	for l: SwingLine in near(&"swing_line"):
		var on := Geometry3D.get_closest_point_to_segment(global_position + UP * 1.4, l.a, l.b)
		var d := on.distance_to(global_position + UP * 1.4)
		if d < best_d:
			best_d = d
			best = l
	for c: Cloth in near(&"cloth"):
		if c.kind != "sheet" or (c.line != null and is_instance_valid(c.line)):
			continue
		var d := c.global_position.distance_to(global_position + UP * 1.4) - c.size.x * 0.5
		if d < best_d:
			best_d = d
			best = c
	return {"kind": "cut" if best != null else "", "node": best}


# --- For the moves ----------------------------------------------------------------

func go(move: StringName, data := {}) -> void:
	if _move != null:
		_move.leave()
	_move = _moves[move]
	if move != &"ground":
		grounded_for = 0.0
	_move.enter(data)


func move_name() -> StringName:
	return _moves.find_key(_move)


func moves(move: StringName) -> MoveState:
	return _moves[move]


func set_state(s: StringName) -> void:
	if state == s:
		return
	if state == &"air":
		chain.landed(self)
	state = s
	chain.entered(s)
	Events.player_state.emit(s)


func assist() -> float:
	return 1.0 + 0.6 * float(Settings.get_v("timing_assist"))


## Wider still for well-timed moves on the gentle difficulty: they are a treat, not a test.
func timing() -> float:
	return assist() * (1.5 if int(Settings.get_v("difficulty")) == 0 else 1.0)


## Seconds since slide went down.
func slide_age() -> float:
	return clock - _slide_at


## Paid for good timing: the speed is already set, this shows it.
func well_timed(kind: StringName) -> void:
	_slide_at = -9.0
	chain.timed()
	timed.emit(kind)


func jump_buffered() -> bool:
	return clock - _jump_at <= T.BUFFER * assist()


func use_jump() -> void:
	_jump_at = -9.0


## Keeps an early press alive through a scripted move, so it chains.
func hold_buffer() -> void:
	if _jump_at > -1.0 and clock - _jump_at < 0.6:
		_jump_at = clock


func set_low(low: bool) -> void:
	var h := T.LOW_HEIGHT if low else T.HEIGHT
	if not is_equal_approx(_capsule.height, h):
		_capsule.height = h
		_col.position.y = h * 0.5


func is_low() -> bool:
	return _capsule.height < T.HEIGHT - 0.1


func turn_to(dir: Vector3, rate := 14.0) -> void:
	var d := Vector3(dir.x, 0, dir.z)
	if d.length_squared() < 0.0001:
		return
	d = d.normalized()
	var a := facing.signed_angle_to(d, UP)
	facing = facing.rotated(UP, a * minf(1.0, rate * get_physics_process_delta_time())).normalized()


func near(group: StringName) -> Array:
	if clock - float(_near_at.get(group, -9.0)) > 0.25:
		var out := []
		for n: Node3D in get_tree().get_nodes_in_group(group):
			var at := n.global_position
			var r := 12.0
			if n is SwingLine or n is Beam:
				at = Geometry3D.get_closest_point_to_segment(global_position, n.get(&"a"), n.get(&"b"))
			elif n is Cloth:
				r += maxf((n as Cloth).size.x, (n as Cloth).size.y)
			elif n is ClimbSurface:
				r += (n as ClimbSurface).size.y
			if at.distance_to(global_position) < r:
				out.append(n)
		_near[group] = out
		_near_at[group] = clock
	var live := []
	for n: Variant in _near[group]:
		if is_instance_valid(n) and (n as Node).is_inside_tree() and (n as Node).is_in_group(group):
			live.append(n)
	return live


## The fastest the legs go now: a sprint, and more in a long chain of moves.
func top_speed() -> float:
	return T.SPRINT + T.CHAIN_SPEED * chain.level


## A clean take-off: velocity is set, the air move starts, height is remembered.
func leap(vel: Vector3, kind: StringName) -> void:
	velocity = vel
	use_jump()
	jumped.emit(kind)
	go(&"air", {"jump": kind})


func footfall(loud: float) -> void:
	Events.footstep.emit(global_position, ground_surface, loud)


func landed(fall_speed: float) -> void:
	pose.landing_speed = fall_speed
	Events.player_landed.emit(fall_speed, ground_surface)


## Too far, or into deep water: back to the last safe ledge.
func fall_out() -> void:
	if state != &"fallen":
		go(&"fallen")


func mercy(seconds: float) -> void:
	_mercy_until = clock + seconds


func read_surface() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.5 and c.get_collider() != null:
			ground_surface = c.get_collider().get_meta(&"surface", &"stone")
			return


func floor_meta(key: StringName) -> Object:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if c.get_normal().y > 0.3 and o != null and o.has_meta(key):
			return o.get_meta(key)
	return null


# --- Tick ----------------------------------------------------------------

func _physics_process(dt: float) -> void:
	clock += dt
	_read_intent(dt)
	busy = maxf(0.0, busy - dt)
	visual_offset *= exp(-14.0 * dt)
	var was := _move
	var at := global_position
	_move.tick(dt)
	if _move != was and global_position == at:
		# the change of move must not cost a frame of motion
		intent.let_go = false
		intent.interact = false
		_move.tick(dt)
	if not velocity.is_finite() or not global_position.is_finite():
		push_warning("player: bad numbers in %s" % state)
		velocity = Vector3.ZERO
		warp(last_safe)
	global_basis = Basis.looking_at(facing)
	coat.tick(dt, pace(), Game.raining)
	Game.quarter = Quarter.at(global_position)
	_check_water()
	_check_stuck(dt)
	_remember_safe(dt)
	_footsteps(dt)
	chain.tick(self, dt)
	pose.update(self, _move, dt)
	pose_info = pose.info


func _read_intent(dt: float) -> void:
	intent.jump = false
	intent.interact = false
	intent.let_go = false
	if driver != null and is_instance_valid(driver) and _control:
		driver.call(&"fill", intent, self, dt)
	else:
		intent.dir = Vector3.ZERO
		intent.run = false
		intent.jump_held = false
		intent.slide = false
		intent.interact_held = false
	if not intent.dir.is_finite() or clock < _mercy_until:
		intent.dir = Vector3.ZERO
	intent.dir.y = 0.0
	intent.dir = intent.dir.limit_length(1.0)
	if intent.jump:
		_jump_at = clock
	if intent.slide and not _slid:
		_slide_at = clock
	_slid = intent.slide


func _check_water() -> void:
	if state == &"fallen":
		return
	var q := PhysicsPointQueryParameters3D.new()
	q.position = global_position + UP * 0.3
	q.collision_mask = 1 << 6
	q.collide_with_areas = true
	if global_position.y < -40.0 or not get_world_3d().direct_space_state.intersect_point(q, 1).is_empty():
		fall_out()


## Geometry that moved, or a bad corner: get out rather than sit in a wall.
func _check_stuck(dt: float) -> void:
	if state == &"fallen" or probe.fits(global_position, T.LOW_HEIGHT, 0.2):
		_stuck = 0.0
		return
	_stuck += dt
	if _stuck < 0.4:
		return
	_stuck = 0.0
	for r: float in [0.3, 0.6, 1.0]:
		for i in 9:
			var o := Vector3.ZERO if i == 8 else Vector3(cos(i * PI / 4), 0, sin(i * PI / 4))
			for h: float in [0.05, 0.5, 1.2]:
				var at := global_position + o * r + UP * h
				if probe.fits(at) and probe.clear(at + UP * 0.9, at + UP * 0.2) and is_finite(probe.ground(at)):
					global_position = at
					go(&"air")
					return
	warp(last_safe)


func _remember_safe(dt: float) -> void:
	if not is_on_floor() or not state in [&"ground", &"bow"] or floor_meta(&"beam") != null or floor_meta(&"awning") != null:
		_safe_for = 0.0
		return
	_safe_for += dt
	if _safe_for < 0.25:
		return
	_safe_for = 0.1
	for i in 4:
		var o := Vector3(cos(i * PI / 2), 0, sin(i * PI / 2)) * 0.45
		if absf(probe.ground(global_position + o, 0.6, 0.8) - global_position.y) > 0.6:
			return
	last_safe = Transform3D(Basis.looking_at(facing), global_position)


func _footsteps(dt: float) -> void:
	if not state in [&"ground", &"balance", &"wallrun"]:
		return
	var s := velocity.length()
	_step_len += s * dt
	var stride := 0.75 if s < 2.4 else (1.25 if s < 5.6 else 1.75)
	if s > 0.4 and _step_len >= stride:
		_step_len = 0.0
		footfall(clampf(s / T.SPRINT, 0.15, 1.0))
