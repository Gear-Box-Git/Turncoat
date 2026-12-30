extends RefCounted
## What a face and a head do on top of the clip: expressions, blinks, and turning
## to look, eyes first, then the head, then the shoulders. Used by CharacterVisual
## for everybody near the camera.

## [left brow up mm, its inner end raised in degrees, the same for the right brow],
## [left mouth corner out and up mm, the same for the right], [jaw open, lids lowered, degrees]
const MOODS := {
	&"calm": [Vector4.ZERO, Vector4.ZERO, Vector2.ZERO],
	&"kind": [Vector4(0.8, 3, 0.8, 3), Vector4(1.6, 2.2, 1.6, 2.2), Vector2(0, 2)],
	&"pleased": [Vector4(1.8, 2, 1.8, 2), Vector4(3.4, 4.6, 3.4, 4.6), Vector2(2, 5)],
	&"stern": [Vector4(-2.8, -11, -2.8, -11), Vector4(-0.6, -1.6, -0.6, -1.6), Vector2(0, 3)],
	&"cold": [Vector4(-1.8, -8, -0.4, -5), Vector4(0.2, -1.8, 0.2, -1.2), Vector2(0, 7)],
	&"haughty": [Vector4(2.2, -3, 3.0, -3), Vector4(-0.6, -2.2, -0.6, -2.2), Vector2(0, 9)],
	&"worried": [Vector4(1.6, 15, 1.6, 15), Vector4(-0.8, -2.6, -0.8, -2.6), Vector2(1, -1)],
	&"startled": [Vector4(5.5, 5, 5.5, 5), Vector4(-2.4, -1.0, -2.4, -1.0), Vector2(11, -7)],
	&"sly": [Vector4(-1.4, -7, 3.2, 1), Vector4(0.4, 0.4, 3.0, 4.2), Vector2(0, 6)],
	&"drowsy": [Vector4(1.5, 4, 1.5, 4), Vector4(0, -1.2, 0, -1.2), Vector2(2, 19)],
	&"angry": [Vector4(-3.8, -16, -3.8, -16), Vector4(1.0, -2.4, 1.0, -2.4), Vector2(6, 0)],
}
## A clip brings its own face unless a mood was asked for.
const CLIP_MOOD := {
	&"gasp": &"startled", &"caught": &"startled", &"point_shout": &"angry", &"point_after": &"worried", &"stare": &"stern",
	&"shade_eyes": &"stern", &"look_up": &"startled", &"whisper": &"sly", &"call_wares": &"pleased", &"collar": &"stern",
	&"throw_water": &"angry", &"buried": &"startled", &"bow": &"kind",
}
const NATURE := {"oda": &"kind", "mordant": &"cold", "judge": &"haughty", "warden": &"stern"}
## Faces that give little away at rest must do more to be read from a few metres.
const STRONG := {"mordant": 1.8, "judge": 1.7, "oda": 1.25}
const SOME: Array[StringName] = [&"calm", &"kind", &"calm", &"stern", &"pleased", &"calm", &"worried"]
## What somebody may be asked to do, and the clips that show it. Longer business
## moves from one clip to another, so nobody repeats the same few seconds.
const WAYS := {
	&"idle": [&"idle", &"idle_hip", &"idle_crossed", &"idle_brow"],
	&"talk": [&"talk_a", &"idle_hip", &"talk_b", &"nod", &"haggle", &"idle_crossed"],
	&"call": [&"call_wares", &"call_wares", &"idle_hip"], &"browse": [&"browse", &"browse", &"haggle"],
	&"chore": [&"sweep"], &"fold": [&"fold_wash"], &"point": [&"point_after"], &"shout": [&"point_shout"],
	&"throw": [&"throw_water"], &"stumble": [&"land"], &"struggle": [&"buried"], &"climb": [&"climb_up"],
}
const HEAD_MOST := Vector2(1.25, 0.6) ## radians the head may turn aside and up or down
const EYES_MOST := 0.42
const GIVE_UP := 2.0 ## beyond this angle a person would turn the body: eyes ahead

var nature: StringName = &"calm"
var number := 0 ## which of the people who share a model
var asked: StringName = &""
var target: Variant = null ## world point to look at
var eyes := Vector2.ZERO ## yaw, pitch of the eyes in the head
var lids := 0.0 ## degrees lowered, for whoever owns the lids

var _sk: Skeleton3D
var _clip: StringName = &""
var _brow := Vector4.ZERO
var _mouth := Vector4.ZERO
var _jaw := 0.0
var _strong := 1.0
var _still := false
var _head := Vector2.ZERO
var _wait := 0.0
var _blink_in := randf_range(0.5, 4.0)
var _b_left_brow: int
var _b_right_brow: int
var _b_left_smile: int
var _b_right_smile: int
var _b_jaw: int
var _b_left_lid: int
var _b_right_lid: int
var _b_left_eye: int
var _b_right_eye: int
var _b_head: int
var _b_neck: int
var _b_spine1: int
var _b_top: int
var _b_low: int
var _at_left_brow: Vector3
var _at_right_brow: Vector3
var _at_left_smile: Vector3
var _at_right_smile: Vector3


func _init(sk: Skeleton3D, who: String, n: int) -> void:
	_sk = sk
	number = n
	_strong = STRONG.get(who, 1.0)
	nature = NATURE.get(who, SOME[n % SOME.size()] if who.begins_with("folk") else &"calm")
	_b_left_brow = sk.find_bone("LeftBrow")
	_b_right_brow = sk.find_bone("RightBrow")
	_b_left_smile = sk.find_bone("LeftSmile")
	_b_right_smile = sk.find_bone("RightSmile")
	_b_jaw = sk.find_bone("Jaw")
	_b_left_lid = sk.find_bone("LeftLid")
	_b_right_lid = sk.find_bone("RightLid")
	_b_left_eye = sk.find_bone("LeftEye")
	_b_right_eye = sk.find_bone("RightEye")
	_b_head = sk.find_bone("Head")
	_b_neck = sk.find_bone("Neck")
	_b_spine1 = sk.find_bone("Spine1")
	_at_left_brow = sk.get_bone_rest(_b_left_brow).origin
	_at_right_brow = sk.get_bone_rest(_b_right_brow).origin
	_at_left_smile = sk.get_bone_rest(_b_left_smile).origin
	_at_right_smile = sk.get_bone_rest(_b_right_smile).origin
	_b_top = sk.get_bone_parent(_b_neck)
	_b_low = sk.get_bone_parent(_b_spine1)


func clip(anim: StringName) -> void:
	_clip = anim


func look(p: Variant) -> void:
	if (target == null) != (p == null):
		_wait = 0.14 # the eyes are there first
	target = p


## After the clip has set the pose. `own_lids`: nobody else moves lids and eyes.
func apply(dt: float, own_lids: bool, lid_rest: float) -> void:
	var m: Array = MOODS[asked if asked != &"" else CLIP_MOOD.get(_clip, nature)]
	var k := 1.0 - exp(-11.0 * dt)
	var brow_to: Vector4 = m[0] * _strong
	var mouth_to: Vector4 = m[1] * _strong
	var jaw_was := _jaw
	if not (_still and _brow.is_equal_approx(brow_to) and _mouth.is_equal_approx(mouth_to)):
		_brow = _brow.lerp(brow_to, k)
		_mouth = _mouth.lerp(mouth_to, k)
		_still = _brow.distance_to(brow_to) < 0.02 and _mouth.distance_to(mouth_to) < 0.02
		if _still:
			_brow = brow_to
			_mouth = mouth_to
		_set_face()
	elif not own_lids:
		_set_face() # modifiers start from the clip each frame
	_jaw = lerpf(_jaw, m[2].x, k)
	lids = lerpf(lids, m[2].y, k)
	if _jaw > 0.05:
		_sk.set_bone_pose_rotation(_b_jaw, Quaternion(Vector3.RIGHT, -deg_to_rad(_jaw)))
	elif jaw_was > 0.05 and own_lids:
		_sk.set_bone_pose_rotation(_b_jaw, Quaternion.IDENTITY)
	_turn(dt)
	if own_lids:
		_blink_in -= dt
		if _blink_in < -0.17:
			_blink_in = randf_range(1.8, 5.0)
		var shut := sin(PI * sqrt(clampf(-_blink_in / 0.17, 0.0, 1.0))) * 30.0
		var lid := Quaternion(Vector3.RIGHT, -deg_to_rad(maxf(lid_rest + lids, 30.0 if _clip == &"sleep_stand" else 0.0) + shut))
		var eye := Quaternion.from_euler(Vector3(eyes.y, eyes.x, 0.0))
		_sk.set_bone_pose_rotation(_b_left_lid, lid)
		_sk.set_bone_pose_rotation(_b_right_lid, lid)
		_sk.set_bone_pose_rotation(_b_left_eye, eye)
		_sk.set_bone_pose_rotation(_b_right_eye, eye)


func _set_face() -> void:
	_sk.set_bone_pose_position(_b_left_brow, _at_left_brow + Vector3(0, _brow.x, 0) * 0.001)
	_sk.set_bone_pose_position(_b_right_brow, _at_right_brow + Vector3(0, _brow.z, 0) * 0.001)
	_sk.set_bone_pose_rotation(_b_left_brow, Quaternion(Vector3.BACK, deg_to_rad(_brow.y)))
	_sk.set_bone_pose_rotation(_b_right_brow, Quaternion(Vector3.BACK, -deg_to_rad(_brow.w)))
	# A corner that goes up and out also goes back round the teeth.
	_sk.set_bone_pose_position(_b_left_smile, _at_left_smile + Vector3(-_mouth.x, _mouth.y, maxf(_mouth.x, 0.0) * 0.7) * 0.001)
	_sk.set_bone_pose_position(_b_right_smile, _at_right_smile + Vector3(_mouth.z, _mouth.w, maxf(_mouth.z, 0.0) * 0.7) * 0.001)


func _turn(dt: float) -> void:
	if target == null and _head.length_squared() < 0.00001:
		_head = Vector2.ZERO
		eyes = eyes.lerp(Vector2.ZERO, 1.0 - exp(-18.0 * dt))
		return
	var want := Vector2.ZERO
	var ahead := 0.0
	if target != null:
		var at := _sk.get_bone_global_pose(_b_head)
		var d: Vector3 = _sk.to_local(target) - at.origin - Vector3(0, 0.08, 0)
		var to := Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		if absf(to.x) < GIVE_UP:
			var f := -at.basis.z
			ahead = atan2(-f.x, -f.z)
			want = Vector2(clampf(to.x, -HEAD_MOST.x, HEAD_MOST.x) - ahead, clampf(to.y, -HEAD_MOST.y, HEAD_MOST.y) - asin(clampf(f.y, -1.0, 1.0)))
	_wait -= dt
	if _wait <= 0.0:
		_head = _head.lerp(want * 0.88, 1.0 - exp(-5.5 * dt))
	eyes = eyes.lerp((want - _head).limit_length(EYES_MOST), 1.0 - exp(-24.0 * dt))
	var body := signf(_head.x) * maxf(absf(_head.x) - 0.6, 0.0) * 0.35
	var rest := _head.x - body
	if absf(body) > 0.001:
		_add(_b_spine1, _b_low, Quaternion(Vector3.UP, body))
	var side := Vector3.RIGHT.rotated(Vector3.UP, ahead + _head.x)
	var up := _sk.get_bone_global_pose(_b_top).basis.get_rotation_quaternion()
	up = _add_under(_b_neck, up, Quaternion(side, _head.y * 0.4) * Quaternion(Vector3.UP, rest * 0.42))
	_add_under(_b_head, up, Quaternion(side, _head.y * 0.6) * Quaternion(Vector3.UP, rest * 0.58))


## Turn a bone by a rotation given in the space of the skeleton.
func _add(bone: int, parent: int, by: Quaternion) -> void:
	_add_under(bone, _sk.get_bone_global_pose(parent).basis.get_rotation_quaternion(), by)


## The same with the parent's rotation known; returns the bone's own.
func _add_under(bone: int, up: Quaternion, by: Quaternion) -> Quaternion:
	var now := (by * up * _sk.get_bone_pose_rotation(bone)).normalized()
	_sk.set_bone_pose_rotation(bone, (up.inverse() * now).normalized())
	return now
