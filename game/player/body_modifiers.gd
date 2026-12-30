extends RefCounted
## Small passes over the finished pose, used by CharacterVisual.

const Acting := preload("res://player/acting.gd")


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
	var above := Vector3.ZERO ## world: hands come down on their holds from this side, never up through them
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

	## Where the wrist goes at weight w: on the way to `to`, but over `up`'s side of it.
	func _reach(sk: Skeleton3D, wrist: int, to: Vector3, w: float, up: Vector3) -> Vector3:
		var at := sk.get_bone_global_pose(wrist).origin.lerp(to, w)
		if up == Vector3.ZERO:
			return at
		return at + up * maxf(0.0, 0.05 * (1.0 - w) - (at - to).dot(up))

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
				_settle(sk, sk.get_bone_parent(a[0]), a[0], a[2], _reach(sk, a[2], sk.to_local(_v._hand_target[i].global_position), w, home * above), 1.0)
				if above != Vector3.ZERO:
					w = minf(1.0, w * 3.0) # flat before it lands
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
	const TOE_IN := 1.2 ## degrees; eyes that run parallel look through you
	var act: Acting
	var lid_rest := 0.0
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
		act.apply(delta, false, lid_rest)
		_t += delta
		_shift -= delta
		if _shift < 0.0:
			_shift = randf_range(0.4, 2.2)
			_gaze_to = Vector2(randf_range(-4.0, 4.0), randf_range(-2.0, 1.5))
		_gaze = _gaze.move_toward(_gaze_to, delta * 160.0)
		if _t > _next + 0.17:
			_t = 0.0
			_next = randf_range(1.8, 5.0) if randf() > 0.15 else 0.12
		var x := clampf((_t - _next) / 0.17, 0.0, 1.0)
		var shut : float = sin(PI * sqrt(x)) * 30.0 + maxf(-_gaze.y, 0.0) * 0.6 + act.lids
		for i in 2:
			sk.set_bone_pose_rotation(_ids[i], sk.get_bone_pose_rotation(_ids[i]) * Quaternion(Vector3.RIGHT, deg_to_rad(-shut)))
			sk.set_bone_pose_rotation(_ids[i + 2], Quaternion.from_euler(Vector3(deg_to_rad(_gaze.y) + act.eyes.y, act.eyes.x + deg_to_rad(_gaze.x + (TOE_IN if i == 1 else -TOE_IN)), 0.0)))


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
