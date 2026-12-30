class_name CharacterVisual
extends Node3D
## One dressed, animated figure. Everything that moves or recolours a person
## goes through here; nobody else touches the skeleton or the materials.

const DIR := "res://assets/characters/"
const CastData := preload("res://assets/characters/cast_data.gd")
const COAT := preload("res://player/shaders/coat.gdshader")
const SKIN := preload("res://player/shaders/skin.gdshader")
const HAIR := preload("res://player/shaders/hair.gdshader")
const EYE := preload("res://player/shaders/eye.gdshader")
const ANIMS := DIR + "anims.res"
const LOD1_AT := 9.0
const LOD2_AT := 24.0
const HIPS_REF := 0.9506 ## hip height the clips were made for (Ilo)
const GAITS: Array[StringName] = [&"walk", &"jog", &"sprint"]
const CHAINS: Array[String] = ["CoatFL", "CoatFR", "CoatSL", "CoatSR", "CoatBL", "CoatBR", "ScarfL", "ScarfR"]
## Clips whose feet are not on the ground below: foot IK keeps out.
const AIRBORNE: Array[StringName] = [&"jump_start", &"fall", &"roll", &"vault", &"step_up", &"wallrun_up", &"hang", &"shimmy_l", &"shimmy_r",
	&"mantle", &"climb_up", &"climb_down", &"slide", &"banner_slide", &"swing", &"awning_bounce", &"balance_walk", &"balance_idle", &"sit", &"crouch_perch"]
const SPRING_FAR := 14.0 ## springs and foot IK rest beyond this distance from the camera

@export var character := "ilo"
## Crowd figures: no springs, no IK, lower LODs sooner, animation at a reduced rate.
@export var cheap := false

var skeleton: Skeleton3D
var player: AnimationPlayer
var info: Dictionary
var helmet: MeshInstance3D ## wardens: a rigid mesh on the head that may be knocked off, else null
var foot_ik := true ## set false to keep feet as the clip has them; clips in AIRBORNE do so anyway
var hand_rate := 7.0 ## how fast hand_ik takes over, per second
var wind := Vector3.ZERO ## world space, moves coat tails and scarf

static var _mats: Dictionary = {} ## shared per character, so crowds batch

var _model: Node3D
var _meshes: Array[MeshInstance3D] = []
var _springs: SpringBoneSimulator3D
var _look: LookAtModifier3D
var _look_target: Marker3D
var _face: FaceLife
var _hand: Array[TwoBoneIK3D] = [] ## left, right
var _hand_target: Array[Marker3D] = []
var _hand_want: Array[float] = [0.0, 0.0]
var _foot: Array[TwoBoneIK3D] = []
var _foot_target: Array[Marker3D] = []
var _foot_lift: Array[float] = [0.0, 0.0]
var _foot_pin: Array = [null, null] ## Transform3D of an ankle on a wall or rung, else null
var _foot_hold: Array[float] = [0.0, 0.0]
var _grip: GripPose
var _brace: Brace
var _debt := 0.0
var _phase_seed := 0.0


static func create(who: String, cheap_mode := false) -> CharacterVisual:
	var v := CharacterVisual.new()
	v.character = who
	v.cheap = cheap_mode
	return v


func _ready() -> void:
	info = CastData.CAST[character]
	var scene: PackedScene = load(DIR + character + ".glb")
	_model = scene.instantiate()
	add_child(_model)
	skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		_dress(m)
		if m.name == &"Helmet":
			helmet = _loosen(m)
		else:
			_meshes.append(m)
	_set_lods()
	skeleton.motion_scale = float(info.hips) / HIPS_REF
	player = AnimationPlayer.new()
	_model.add_child(player)
	player.root_node = player.get_path_to(skeleton.get_parent())
	player.add_animation_library(&"", load(ANIMS))
	_phase_seed = randf()
	if cheap:
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	else:
		_add_modifiers()
	var settings := get_node_or_null(^"/root/Settings")
	if settings:
		_boost(settings.get_v("patterns_boost"))
		settings.changed.connect(func(k: String) -> void:
			if k == "patterns_boost":
				_boost(settings.get_v(k)))
	play(&"idle", 0.0)
	player.seek(_phase_seed * player.current_animation_length, true)


## ---- animation -----------------------------------------------------------

## Crossfade to a clip. `speed` scales its rate. Moving between walk, jog,
## sprint and the other gaits keeps the feet in step.
func play(anim: StringName, blend := 0.15, speed := 1.0) -> void:
	if not player.has_animation(anim):
		push_warning("CharacterVisual: no clip " + anim)
		return
	if player.current_animation == anim:
		player.speed_scale = speed
		if player.is_playing():
			return
	var from := player.current_animation
	var phase := -1.0
	if from != "" and _is_gait(from) and _is_gait(anim):
		phase = player.current_animation_position / player.current_animation_length
	player.play(anim, blend)
	player.speed_scale = speed
	if phase >= 0.0:
		player.seek(phase * player.current_animation_length)
	elif player.get_animation(anim).loop_mode == Animation.LOOP_NONE:
		player.seek(0.0)


## Pick and pace the gait for a ground speed in m/s, so planted feet do not slide.
func locomotion(ground_speed: float, blend := 0.2, idle := &"idle") -> void:
	if ground_speed < 0.15:
		play(idle, blend)
		return
	var g: StringName = GAITS[0] if ground_speed < 2.9 else (GAITS[1] if ground_speed < 6.0 else GAITS[2])
	play(g, blend, ground_speed / clip_speed(g))


func current() -> StringName:
	return player.current_animation


## Travel speed in m/s that a clip was made for (0: on the spot).
func clip_speed(anim: StringName) -> float:
	return float(player.get_animation(anim).get_meta("speed", 0.0)) * skeleton.motion_scale


func clip_length(anim: StringName) -> float:
	return player.get_animation(anim).length


## Where the origin should be `t` seconds into a clip that moves the body over an
## obstacle (vault, step_up, mantle, wallrun_up), in local metres: -Z forward.
## Hands and feet hold still in the world when the controller follows this.
func clip_path(anim: StringName, t: float) -> Vector3:
	var pts: PackedVector3Array = player.get_animation(anim).get_meta("path", PackedVector3Array())
	if pts.is_empty():
		return Vector3.ZERO
	var x := clampf(t * 30.0, 0.0, pts.size() - 1.0)
	var i := mini(int(x), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], x - i)


static func _is_gait(n: StringName) -> bool:
	return n in GAITS or n == &"carry_walk" or n == &"warden_run"


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var dist := cam.global_position.distance_to(global_position) if cam else 0.0
	if cheap:
		# Distant people move at a third of the frame rate, then a sixth.
		_debt += delta
		var step := 1.0 / 60.0 if dist < 8.0 else (1.0 / 24.0 if dist < 22.0 else 1.0 / 11.0)
		if _debt >= step:
			player.advance(_debt)
			_debt = 0.0
		return
	var near := dist < SPRING_FAR
	_springs.active = near
	# At a run the clip's own cloth keeps closest to the legs.
	var share := 0.5 if _is_gait(player.current_animation) and not player.current_animation in [&"walk", &"carry_walk"] else 1.0
	_springs.influence = move_toward(_springs.influence, share, delta * 3.0)
	_springs.external_force = skeleton.global_basis.orthonormalized().inverse() * wind
	_face.active = near
	for i in 2:
		var inf := move_toward(_hand[i].influence, _hand_want[i], delta * hand_rate)
		_hand[i].influence = inf
		_hand[i].active = inf > 0.001


func _physics_process(delta: float) -> void:
	if cheap or _foot.is_empty():
		return
	var on := foot_ik and player.current_animation not in AIRBORNE and _springs.active and is_visible_in_tree()
	var space := get_world_3d().direct_space_state if on else null
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var bone := skeleton.find_bone(side + "Foot")
		var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
		if _foot_pin[i] != null or _foot_hold[i] > 0.0:
			_foot_hold[i] = move_toward(_foot_hold[i], 0.0 if _foot_pin[i] == null else 1.0, delta * 9.0)
			_foot_lift[i] = 0.0
			_foot[i].active = _foot_hold[i] > 0.0
			_foot[i].influence = _foot_hold[i] if _foot[i].active else 1.0
			continue
		var want := 0.0
		if on:
			var base := Vector3(at.x, global_position.y, at.z)
			var q := PhysicsRayQueryParameters3D.create(base + Vector3.UP * 0.45, base + Vector3.DOWN * 0.30, 1)
			var hit := space.intersect_ray(q)
			if hit and hit.normal.y > 0.6:
				want = hit.position.y - global_position.y
		_foot_lift[i] = lerpf(_foot_lift[i], want, 1.0 - exp(-14.0 * delta))
		var off := absf(_foot_lift[i]) > 0.004
		_foot[i].active = off
		if off:
			_foot_target[i].global_position = at + Vector3.UP * _foot_lift[i]
	# Let the hips sink so that the lower foot can reach.
	_model.position.y = lerpf(_model.position.y, minf(0.0, minf(_foot_lift[0], _foot_lift[1])) * 0.9 if on else 0.0, 1.0 - exp(-10.0 * delta))


## ---- hands, head, cloth ----------------------------------------------------

## Pin hands to the world; pass null to leave a hand to the clip. A Vector3 places
## the wrist alone. A Transform3D from hand_pose() also turns the hand, and `bend`
## then bends the three joints of every finger, in degrees from the open hand.
func hand_ik(left: Variant, right: Variant, bend := Vector3(20, 25, 15)) -> void:
	if cheap:
		return
	_grip.bend = bend
	for i in 2:
		var v: Variant = left if i == 0 else right
		_hand_want[i] = 0.0 if v == null else 1.0
		if v != null:
			_grip.turned[i] = v is Transform3D
		if v is Transform3D:
			_hand_target[i].global_transform = v
		elif v is Vector3:
			_hand_target[i].global_position = v


func clear_ik() -> void:
	_hand_want = [0.0, 0.0]


## Wrist transform (world) that puts the palm at `at`. `fingers` and `palm` are the
## directions they point; `along` is how far from the wrist towards the knuckles
## (0.11 m) the contact lies, `lift` how far the hand's middle stays off it.
func hand_pose(side: int, at: Vector3, fingers: Vector3, palm: Vector3, along := 0.06, lift := 0.016) -> Transform3D:
	var f := _grip.reach[side]
	var b := _frame(fingers, palm) * _frame(f, _grip.palm[side]).transposed()
	return Transform3D(b, at - fingers.normalized() * along - (b * _grip.palm[side]) * lift)


## Pin feet with ankle transforms from foot_pose(); null leaves a foot to the clip.
func foot_pin(left: Variant, right: Variant) -> void:
	if cheap:
		return
	_foot_pin = [left, right]
	for i in 2:
		if _foot_pin[i] != null:
			_foot_target[i].global_transform = _foot_pin[i]


## Bend the back forwards and to the left on top of the clip, in radians, to bring
## a shoulder within reach of what its hand rests on.
func brace(forward: float, left := 0.0) -> void:
	if not cheap:
		_brace.to = Vector2(forward, left)


## Ankle transform (world) with the ball of the foot at `at`, toes pointing along
## `toes` and the sole facing `sole`.
func foot_pose(side: int, at: Vector3, toes: Vector3, sole: Vector3) -> Transform3D:
	var b := _frame(-toes, -sole)
	b = Basis(b.y.cross(b.x), b.y, b.x) # x right, y out of the instep, z to the heel
	var name_: String = ["Left", "Right"][side]
	var ball := skeleton.get_bone_global_rest(skeleton.find_bone(name_ + "ToeBase")).origin
	var ankle := skeleton.get_bone_global_rest(skeleton.find_bone(name_ + "Foot")).origin
	return Transform3D(b, at - b * (Vector3(ball.x, 0.0, ball.z) - ankle))


## Where the clip has a joint, in the world, before any IK.
func joint_at(bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


## Orthonormal axes: x along a, y the part of b square to it.
static func _frame(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## Turn the head towards a world position, or pass null to stop.
func look_at_point(p: Variant) -> void:
	if cheap:
		return
	if p == null:
		_look.influence = 0.0
		_look.active = false
		return
	_look_target.global_position = p
	_look.active = true
	_look.influence = 0.85


## Call after a teleport so that cloth does not whip across the level.
func settle() -> void:
	if _springs:
		_springs.reset()


func _add_modifiers() -> void:
	_look_target = _marker()
	_look = LookAtModifier3D.new()
	skeleton.add_child(_look)
	_look.bone_name = "Head"
	_look.forward_axis = SkeletonModifier3D.BONE_AXIS_MINUS_Z
	_look.primary_rotation_axis = Vector3.AXIS_Y
	_look.use_angle_limitation = true
	_look.symmetry_limitation = true
	_look.primary_limit_angle = deg_to_rad(130.0)
	_look.secondary_limit_angle = deg_to_rad(70.0)
	_look.duration = 0.3
	_look.target_node = _look.get_path_to(_look_target)
	_look.active = false
	_face = FaceLife.new()
	skeleton.add_child(_face)
	_brace = Brace.new()
	skeleton.add_child(_brace)
	for i in 2:
		var side: String = ["Left", "Right"][i]
		_hand_target.append(_marker())
		_hand.append(_limb(side + "Arm", side + "ForeArm", side + "Hand", _hand_target[i], Vector3(-0.5 if i == 0 else 0.5, -0.6, 0.8)))
		_hand[i].influence = 0.0
		_foot_target.append(_marker())
		_foot.append(_limb(side + "UpLeg", side + "Leg", side + "Foot", _foot_target[i], Vector3(-0.12 if i == 0 else 0.12, 0.0, -1.0)))
	_grip = GripPose.new()
	skeleton.add_child(_grip)
	_grip.setup(self)
	if info.chains:
		var follow := CoatFollow.new()
		follow.face = _face
		skeleton.add_child(follow)
	_add_springs()


func _marker() -> Marker3D:
	var m := Marker3D.new()
	add_child(m)
	return m


func _limb(root_bone: String, mid: String, end: String, target: Marker3D, pole: Vector3) -> TwoBoneIK3D:
	var ik := TwoBoneIK3D.new()
	skeleton.add_child(ik)
	ik.setting_count = 1
	ik.set_root_bone_name(0, root_bone)
	ik.set_middle_bone_name(0, mid)
	ik.set_end_bone_name(0, end)
	var p := Marker3D.new()
	skeleton.add_child(p)
	p.position = skeleton.get_bone_global_rest(skeleton.find_bone(mid)).origin + pole.normalized() * 0.8
	ik.set_pole_node(0, ik.get_path_to(p))
	ik.set_target_node(0, ik.get_path_to(target))
	ik.active = false
	return ik


func _add_springs() -> void:
	_springs = SpringBoneSimulator3D.new()
	skeleton.add_child(_springs)
	_springs.setting_count = 0
	if not info.chains:
		_springs.active = false
	var n := 0
	for c in CHAINS:
		var scarf := c.begins_with("Scarf")
		if scarf and not info.scarf:
			continue
		_springs.setting_count = n + 1
		_springs.set_root_bone_name(n, c + "1")
		_springs.set_end_bone_name(n, c + "4")
		_springs.set_extend_end_bone(n, true)
		_springs.set_end_bone_direction(n, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		_springs.set_end_bone_length(n, 0.12)
		# The clips already carry the swing of the cloth; springs add what the
		# clip cannot know: turns, stops, falls and gusts.
		_springs.set_stiffness(n, 1.1 if scarf else 4.5)
		_springs.set_drag(n, 0.42 if scarf else 0.55)
		_springs.set_gravity(n, 0.25 if scarf else 0.1)
		_springs.set_radius(n, 0.02 if scarf else 0.028)
		n += 1
	for side: String in ["Left", "Right"]:
		_capsule(side + "UpLeg", side + "Leg", 0.096)
		_capsule(side + "Leg", side + "Foot", 0.07)
	_capsule("Hips", "Spine1", 0.115)


func _capsule(a: String, b: String, r: float) -> void:
	var c := SpringBoneCollisionCapsule3D.new()
	_springs.add_child(c)
	c.bone_name = a
	var d := skeleton.get_bone_global_rest(skeleton.find_bone(b)).origin - skeleton.get_bone_global_rest(skeleton.find_bone(a)).origin
	c.radius = r
	c.height = d.length() + r
	c.position_offset = d * 0.5
	c.rotation_offset = Quaternion(Vector3.UP, d.normalized())


## See brace(). Runs before the arms are solved.
class Brace extends SkeletonModifier3D:
	var to := Vector2.ZERO
	var _now := Vector2.ZERO

	func _process_modification_with_delta(delta: float) -> void:
		_now = _now.move_toward(to, delta * 5.0)
		if _now.length() < 0.001:
			return
		var sk := get_skeleton()
		for b: String in ["LowerBack", "Spine"]:
			var i := sk.find_bone(b)
			sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(-_now.x, 0.0, _now.y) * 0.5) * sk.get_bone_pose_rotation(i))
		var h := sk.find_bone("Head") # eyes stay ahead
		sk.set_bone_pose_rotation(h, Quaternion.from_euler(Vector3(_now.x, 0.0, -_now.y) * 0.6) * sk.get_bone_pose_rotation(h))


## Turns hands and feet to what they hold, after IK has put them there.
class GripPose extends SkeletonModifier3D:
	const FINGERS: Array[String] = ["Index", "Middle", "Ring", "Pinky"]
	var bend := Vector3.ZERO
	var turned: Array[bool] = [false, false]
	var reach: Array[Vector3] = [] ## rest direction wrist to knuckles
	var palm: Array[Vector3] = [] ## rest direction out of the palm
	var _v: CharacterVisual
	var _arm: Array[PackedInt32Array] = [] ## forearm, twist, hand per side
	var _tips: Array[PackedInt32Array] = []
	var _axis: Array[Vector3] = [] ## along the forearm
	var _feet: Array[PackedInt32Array] = [] ## shin, foot, toes

	func setup(v: CharacterVisual) -> void:
		_v = v
		var sk := v.skeleton
		for i in 2:
			var s: String = ["Left", "Right"][i]
			var at := func(b: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(s + b)).origin
			_arm.append(PackedInt32Array([sk.find_bone(s + "ForeArm"), sk.find_bone(s + "ForeArmTwist"), sk.find_bone(s + "Hand")]))
			_feet.append(PackedInt32Array([sk.find_bone(s + "Leg"), sk.find_bone(s + "Foot"), sk.find_bone(s + "ToeBase")]))
			var tips := PackedInt32Array()
			for f in FINGERS:
				for k in 3:
					tips.append(sk.find_bone("%s%s%d" % [s, f, k + 1]))
			_tips.append(tips)
			reach.append((at.call("Middle1") - at.call("Hand") as Vector3).normalized())
			palm.append(reach[i].cross(at.call("Index1") - at.call("Pinky1")).normalized() * (1.0 if i == 0 else -1.0))
			_axis.append((at.call("Hand") - at.call("ForeArm") as Vector3).normalized())

	## TwoBoneIK3D is a frame behind when the body moves (38 mm at climbing speed):
	## open or close the elbow or knee, then swing the limb, to end on the target.
	func _settle(sk: Skeleton3D, root: int, mid: int, end: int, to: Vector3, w: float) -> void:
		var a := sk.get_bone_global_pose(root).origin
		var b := sk.get_bone_global_pose(mid).origin
		var c := sk.get_bone_global_pose(end).origin
		to = c.lerp(to, w)
		if to.distance_to(c) < 0.0005:
			return
		var la := a.distance_to(b)
		var lb := b.distance_to(c)
		var d := clampf(a.distance_to(to), absf(la - lb) + 0.01, (la + lb) * 0.9995)
		var axis := (a - b).cross(c - b)
		if axis.length() > 0.00001:
			var want := acos(clampf((la * la + lb * lb - d * d) / (2.0 * la * lb), -1.0, 1.0))
			_swing(sk, mid, Quaternion(axis.normalized(), want - (a - b).angle_to(c - b)))
			c = sk.get_bone_global_pose(end).origin
		_swing(sk, root, Quaternion((c - a).normalized(), (to - a).normalized()))

	func _swing(sk: Skeleton3D, bone: int, by: Quaternion) -> void:
		var up := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(bone, (up.inverse() * by * up * sk.get_bone_pose_rotation(bone)).normalized())

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		var home := sk.global_basis.orthonormalized().inverse()
		for i in 2:
			var w := _v._hand[i].influence
			if w > 0.001 and turned[i]:
				var want := (home * _v._hand_target[i].global_basis.orthonormalized()).get_rotation_quaternion()
				var a := _arm[i]
				_settle(sk, sk.get_bone_parent(a[0]), a[0], a[2], sk.to_local(_v._hand_target[i].global_position), w)
				var rel := sk.get_bone_global_pose(a[0]).basis.get_rotation_quaternion().inverse() * want
				# The forearm takes half of the turn, or the wrist would wring.
				var turn := Quaternion(_axis[i], 0.55 * wrapf(2.0 * atan2(Vector3(rel.x, rel.y, rel.z).dot(_axis[i]), rel.w), -PI, PI))
				sk.set_bone_pose_rotation(a[1], sk.get_bone_pose_rotation(a[1]).slerp(turn, w))
				sk.set_bone_pose_rotation(a[2], sk.get_bone_pose_rotation(a[2]).slerp(turn.inverse() * rel, w))
				var hinge := reach[i].cross(palm[i]).normalized()
				for k in _tips[i].size():
					var q := Quaternion(hinge, deg_to_rad(bend[k % 3]))
					sk.set_bone_pose_rotation(_tips[i][k], sk.get_bone_pose_rotation(_tips[i][k]).slerp(q, w))
			w = _v._foot_hold[i]
			if w > 0.001:
				var want := (home * _v._foot_target[i].global_basis.orthonormalized()).get_rotation_quaternion()
				var f := _feet[i]
				_settle(sk, sk.get_bone_parent(f[0]), f[0], f[1], sk.to_local(_v._foot_target[i].global_position), w)
				var rel := sk.get_bone_global_pose(f[0]).basis.get_rotation_quaternion().inverse() * want
				sk.set_bone_pose_rotation(f[1], sk.get_bone_pose_rotation(f[1]).slerp(rel, w))
				sk.set_bone_pose_rotation(f[2], sk.get_bone_pose_rotation(f[2]).slerp(Quaternion.IDENTITY, w))


## Blinks and small eye movements, which is most of what makes a face look awake.
class FaceLife extends SkeletonModifier3D:
	var _t := randf() * 3.0
	var _next := 2.0
	var _gaze := Vector2.ZERO
	var _gaze_to := Vector2.ZERO
	var _shift := 0.5
	var _ids := PackedInt32Array()
	var thighs: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY] ## as the clip has them, before foot IK

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		for i in 2:
			thighs[i] = sk.get_bone_pose_rotation(sk.find_bone(["LeftUpLeg", "RightUpLeg"][i]))
		if _ids.is_empty():
			for n: String in ["LeftLid", "RightLid", "LeftEye", "RightEye"]:
				_ids.append(sk.find_bone(n))
		_t += delta
		_shift -= delta
		if _shift < 0.0:
			_shift = randf_range(0.4, 2.2)
			_gaze_to = Vector2(randf_range(-7.0, 7.0), randf_range(-3.0, 2.0))
		_gaze = _gaze.move_toward(_gaze_to, delta * 160.0)
		if _t > _next + 0.17:
			_t = 0.0
			_next = randf_range(1.8, 5.0) if randf() > 0.15 else 0.12
		var x := clampf((_t - _next) / 0.17, 0.0, 1.0)
		var shut := sin(PI * sqrt(x)) * 30.0 + maxf(-_gaze.y, 0.0) * 0.6
		for i in 2:
			sk.set_bone_pose_rotation(_ids[i], sk.get_bone_pose_rotation(_ids[i]) * Quaternion(Vector3.RIGHT, deg_to_rad(-shut)))
			sk.set_bone_pose_rotation(_ids[i + 2], Quaternion.from_euler(Vector3(deg_to_rad(_gaze.y), deg_to_rad(_gaze.x), 0.0)))


## Takes the coat along when foot IK lifts a thigh; the clips cannot know of it.
class CoatFollow extends SkeletonModifier3D:
	var face: FaceLife

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if not face.active:
			return
		for i in 2:
			var now := sk.get_bone_pose_rotation(sk.find_bone(["LeftUpLeg", "RightUpLeg"][i]))
			var turn := now * face.thighs[i].inverse()
			if turn.get_angle() < 0.01:
				continue
			for c: String in [["CoatFL1", "CoatSL1"], ["CoatFR1", "CoatSR1"]][i]:
				var b := sk.find_bone(c)
				sk.set_bone_pose_rotation(b, turn * sk.get_bone_pose_rotation(b))


## ---- materials ----------------------------------------------------------

func _dress(m: MeshInstance3D) -> void:
	for i in m.mesh.get_surface_count():
		var slot := m.mesh.surface_get_material(i).resource_name
		m.set_surface_override_material(i, _material(slot, m.name == &"LOD2"))


## Turn a skinned mesh that only follows the head into a rigid one hung from it.
func _loosen(m: MeshInstance3D) -> MeshInstance3D:
	var a := m.mesh.surface_get_arrays(0)
	var middle := m.mesh.get_aabb().get_center()
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in pts.size():
		pts[i] -= middle
	a[Mesh.ARRAY_VERTEX] = pts
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	var rigid := ArrayMesh.new()
	rigid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var hook := BoneAttachment3D.new()
	hook.bone_name = "Head"
	skeleton.add_child(hook)
	var h := MeshInstance3D.new()
	hook.add_child(h)
	h.name = &"Helmet"
	h.mesh = rigid
	h.position = middle - skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin
	h.set_surface_override_material(0, m.get_surface_override_material(0))
	h.visibility_range_end = LOD2_AT * (0.6 if cheap else 1.0)
	m.free()
	return h


func _material(slot: String, far: bool) -> ShaderMaterial:
	var key := character + "/" + slot + ("/far" if far else "")
	if _mats.has(key):
		return _mats[key]
	var mat := ShaderMaterial.new()
	match slot:
		"cloth", "skin":
			mat.shader = COAT if slot == "cloth" else SKIN
			for t: String in ["albedo", "normal", "orm"]:
				mat.set_shader_parameter(t + "_tex", load(DIR + "%s_%s_%s.webp" % [character, slot, t]))
			if slot == "cloth":
				mat.set_shader_parameter("weave_tex", load(DIR + "weave.webp"))
				mat.set_shader_parameter("far_model", far)
		"hair":
			mat.shader = HAIR
			mat.set_shader_parameter("hair_tex", load(DIR + "hair.webp"))
			mat.set_shader_parameter("hair_color", _linear(info.hair))
		"eye":
			mat.shader = EYE
			mat.set_shader_parameter("iris_color", _linear(info.iris))
	_mats[key] = mat
	return mat


static func _linear(a: Array) -> Color:
	return Color(a[0], a[1], a[2]).linear_to_srgb()


func _set_lods() -> void:
	var k := 0.6 if cheap else 1.0
	for m in _meshes:
		match m.name:
			&"LOD0": m.visibility_range_end = LOD1_AT * k
			&"LOD1":
				m.visibility_range_begin = LOD1_AT * k
				m.visibility_range_end = LOD2_AT * k
			&"LOD2": m.visibility_range_begin = LOD2_AT * k


func _boost(on: bool) -> void:
	for k: String in _mats:
		if k.contains("/cloth"):
			(_mats[k] as ShaderMaterial).set_shader_parameter("patterns_boost", 1.0 if on else 0.0)


func _instance_param(n: StringName, v: Variant) -> void:
	for m in _meshes:
		m.set_instance_shader_parameter(n, v)


## Colour the clothes. `soak` 0..1 climbs from the hem: 0 shows only `from`,
## 1 only `to`. Patterns follow the dye.
func set_dye(from: int, to: int, soak := 1.0) -> void:
	_instance_param(&"dye_from", Dye.color(from))
	_instance_param(&"dye_to", Dye.color(to))
	_instance_param(&"pattern_from", from)
	_instance_param(&"pattern_to", to)
	_instance_param(&"soak", clampf(soak, 0.0, 1.0))


func set_wet(amount: float) -> void:
	_instance_param(&"wetness", clampf(amount, 0.0, 1.0))
