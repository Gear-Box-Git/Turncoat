extends SceneTree
## Clips that are posed on the finished figure instead of solved in motion.py.
## build_anims.py runs this last; it also mends an anims.res on its own:
##   godot --headless --path game -s "$PWD/tools/characters/anim/mend_clips.gd"
##
## sit  A skirt or coat follows the lap: over the knees in front, tucked under the
##      thighs behind. The solver let the back hang through the seat to the ground.
## eat  An apple goes to the mouth and back to the chest. (whisper held it to the brow.)
## don  A warden squats for the helmet he lost and puts it on. Until this it flew back by itself.
## carry_walk, carry_idle  Hands nearer to the chest: the basket hung out in front.
## slide  The tails leave the belt clear of the seat, which came through them.

const FILE := "res://assets/characters/anims.res"
## Where the four joints and the hem of a panel go, from the hips: aside, up, ahead.
const LAP := {
	"F": [Vector3(0.09, 0.075, 0.13), Vector3(0.115, 0.105, 0.30), Vector3(0.13, 0.085, 0.47), Vector3(0.13, -0.08, 0.525), Vector3(0.13, -0.25, 0.53)],
	"S": [Vector3(0.15, 0.08, 0.0), Vector3(0.195, 0.02, 0.15), Vector3(0.215, 0.0, 0.32), Vector3(0.205, -0.08, 0.47), Vector3(0.19, -0.25, 0.49)],
	"B": [Vector3(0.09, 0.08, -0.12), Vector3(0.10, -0.085, -0.185), Vector3(0.11, -0.150, -0.02), Vector3(0.12, -0.150, 0.15), Vector3(0.12, -0.16, 0.32)],
}
const ARM: Array[String] = ["RightArm", "RightForeArm", "RightForeArmTwist", "RightHand"]
const BITE := [[0.0, 0.0], [0.7, 0.0], [1.25, 1.0], [1.75, 1.0], [2.4, 0.0], [5.0, 0.0]] ## seconds, how near the mouth


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var lib: AnimationLibrary = load(FILE)
	var v := CharacterVisual.create("ilo")
	root.add_child(v)
	await process_frame
	_sit(lib.get_animation(&"sit"), v.skeleton)
	_lift_tails(lib.get_animation(&"slide"), 1, 62.0)
	_lift_tails(lib.get_animation(&"slide"), 2, 34.0)
	for n: StringName in [&"carry_walk", &"carry_idle"]:
		_hold_close(lib.get_animation(n), v.skeleton, 0.1)
	var eat := await _eat(lib.get_animation(&"idle"), v)
	if lib.has_animation(&"eat"):
		lib.remove_animation(&"eat")
	lib.add_animation(&"eat", eat)
	v.free()
	var don := await _don(lib)
	if lib.has_animation(&"don"):
		lib.remove_animation(&"don")
	lib.add_animation(&"don", don)
	var err := ResourceSaver.save(lib, FILE, ResourceSaver.FLAG_COMPRESS)
	print("mended sit, eat and don, error ", err)
	quit(err)


func _track(an: Animation, bone: String) -> int:
	var path := NodePath("Skeleton3D:" + bone)
	var t := an.find_track(path, Animation.TYPE_ROTATION_3D)
	if t >= 0:
		an.remove_track(t)
	t = an.add_track(Animation.TYPE_ROTATION_3D)
	an.track_set_path(t, path)
	return t


func _sit(an: Animation, sk: Skeleton3D) -> void:
	var hips := an.rotation_track_interpolate(an.find_track(^"Skeleton3D:Hips", Animation.TYPE_ROTATION_3D), 0.0)
	for kind: String in LAP:
		for side in 2:
			var name_: String = "Coat" + kind + ["L", "R"][side]
			var at: Array[Vector3] = []
			for p: Vector3 in LAP[kind]:
				at.append(Vector3(p.x * (1.0 if side == 1 else -1.0), p.y, -p.z))
			var up := hips
			for k in 4:
				var here := sk.get_bone_global_rest(sk.find_bone(name_ + str(k + 1))).origin
				var next := sk.get_bone_global_rest(sk.find_bone(name_ + str(mini(k + 2, 4)))).origin
				if k == 3:
					here = sk.get_bone_global_rest(sk.find_bone(name_ + "3")).origin
				var way := at[k + 1] - at[k]
				# swing it forwards about the hips' cross axis, so that the outside stays outside
				var rest := (next - here).normalized()
				var tilt := Quaternion(Vector3.RIGHT, _angle(way) - _angle(rest))
				var turned := Quaternion((tilt * rest).normalized(), way.normalized()) * tilt
				var t := _track(an, name_ + str(k + 1))
				an.rotation_track_insert_key(t, 0.0, (up.inverse() * turned).normalized())
				up = turned


## One joint of the back panels stands off by so many degrees; what follows it in the
## panel keeps its way. Done once: the clip remembers.
func _lift_tails(an: Animation, joint: int, degrees: float) -> void:
	var mark := "tails%d" % joint
	var more := deg_to_rad(degrees - float(an.get_meta(mark, 0.0)))
	an.set_meta(mark, degrees)
	for side: String in ["L", "R"]:
		var a := an.find_track(NodePath("Skeleton3D:CoatB%s%d" % [side, joint]), Animation.TYPE_ROTATION_3D)
		var b := an.find_track(NodePath("Skeleton3D:CoatB%s%d" % [side, joint + 1]), Animation.TYPE_ROTATION_3D)
		var was: Array[Quaternion] = []
		var next: Array[Quaternion] = []
		var n := ceili(an.length * 30.0)
		for i in n + 1:
			was.append(an.rotation_track_interpolate(a, minf(i / 30.0, an.length)))
			next.append(an.rotation_track_interpolate(b, minf(i / 30.0, an.length)))
		a = _track(an, "CoatB%s%d" % [side, joint])
		for i in n + 1:
			var out := (Quaternion(Vector3.RIGHT, -more) * was[i]).normalized()
			an.rotation_track_insert_key(a, minf(i / 30.0, an.length), out)
			next[i] = (out.inverse() * was[i] * next[i]).normalized()
		b = _track(an, "CoatB%s%d" % [side, joint + 1])
		for i in n + 1:
			an.rotation_track_insert_key(b, minf(i / 30.0, an.length), next[i])


static func _angle(way: Vector3) -> float: ## about +X, 0 hanging, a quarter turn ahead
	return atan2(-way.z, -way.y)


func _eat(from: Animation, v: CharacterVisual) -> Animation:
	var sk := v.skeleton
	var bones := ARM.duplicate()
	for f: String in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
		for k in 3:
			bones.append("Right%s%d" % [f, k + 1])
	v.play(&"idle", 0.0)
	v.player.speed_scale = 0.0
	var eye := Vector3(v.info.eye[0], v.info.eye[1], v.info.eye[2])
	var mouth := eye + Vector3(0.012, -0.085, -0.035)
	var chest := eye + Vector3(0.10, -0.36, -0.20)
	var poses: Array[Dictionary] = []
	for near in 2:
		var fingers := (Vector3(-0.75, 0.55, -0.25) if near == 1 else Vector3(-0.8, 0.25, -0.5)).normalized()
		var palm := Vector3(-0.35, 0.05, 1.0) if near == 1 else Vector3(-0.2, 0.8, 0.5)
		var at := mouth if near == 1 else chest
		palm = (palm - fingers * palm.dot(fingers)).normalized()
		v.hand_ik(null, v.hand_pose(1, v.to_global(at), fingers, palm, 0.095, 0.045), Vector3(38, 42, 24))
		for i in 60:
			await process_frame
		var pose := {}
		var note := func() -> void:
			for b: String in bones:
				pose[b] = sk.get_bone_pose_rotation(sk.find_bone(b))
		sk.skeleton_updated.connect(note)
		await process_frame
		await process_frame
		sk.skeleton_updated.disconnect(note)
		poses.append(pose)
	var an: Animation = from.duplicate(true)
	an.length = 5.0
	an.set_meta("source", "keyed")
	for t in an.get_track_count(): # the idle's sway, stretched to the new length
		for k in range(an.track_get_key_count(t) - 1, -1, -1):
			an.track_set_key_time(t, k, an.track_get_key_time(t, k) * 5.0 / from.length)
	for b: String in bones:
		var t := _track(an, b)
		for i in 76:
			var s := i / 15.0
			if s <= 5.0:
				an.rotation_track_insert_key(t, s, (poses[0][b] as Quaternion).slerp(poses[1][b], _bite(s)))
	var head := an.find_track(^"Skeleton3D:Head", Animation.TYPE_ROTATION_3D)
	var base := an.rotation_track_interpolate(head, 0.0)
	_track(an, "Head")
	var jaw := _track(an, "Jaw")
	head = an.find_track(^"Skeleton3D:Head", Animation.TYPE_ROTATION_3D) # making the jaw's moved it
	for i in 76:
		var s := i / 15.0
		if s > 5.0:
			break
		var b := _bite(s)
		an.rotation_track_insert_key(head, s, base * Quaternion(Vector3.RIGHT, deg_to_rad(-5.0 * b)))
		var chew := maxf(0.0, sin(s * TAU * 1.6)) * 4.0 * smoothstep(2.0, 2.4, s) * smoothstep(5.0, 4.6, s)
		var open := 12.0 * smoothstep(0.95, 1.2, s) * smoothstep(1.6, 1.4, s)
		an.rotation_track_insert_key(jaw, s, Quaternion(Vector3.RIGHT, deg_to_rad(-(open + chew))))
	return an


static func _bite(s: float) -> float:
	return _along(BITE, s)


## Three poses run into one another: standing, the low squat with a hand at the ground,
## and the hand at the brow. The feet move straight from stance to stance meanwhile.
const DON := [[0.0, 0.0], [0.65, 1.0], [0.95, 1.0], [1.55, 2.0], [2.05, 2.0], [2.6, 3.0]] ## seconds, which pose

func _don(lib: AnimationLibrary) -> Animation:
	var v := CharacterVisual.create("warden")
	root.add_child(v)
	await process_frame
	var sk := v.skeleton
	var from: Array = [[lib.get_animation(&"idle"), 0.0], [lib.get_animation(&"crouch_perch"), 0.0], [lib.get_animation(&"shade_eyes"), 0.5], [lib.get_animation(&"idle"), 0.0]]
	var an: Animation = (from[0][0] as Animation).duplicate(true)
	an.length = DON[-1][0]
	an.loop_mode = Animation.LOOP_NONE
	an.set_meta("source", "keyed")
	for m: String in ["speed", "path"]:
		if an.has_meta(m):
			an.remove_meta(m)
	var times: Array[float] = []
	for i in int(an.length * 30.0) + 1:
		times.append(i / 30.0)
	for t in an.get_track_count():
		var path := an.track_get_path(t)
		var kind := an.track_get_type(t)
		var ends: Array = []
		for f: Array in from:
			var a: Animation = f[0]
			var k := a.find_track(path, kind)
			var at: float = f[1] * a.length
			if k < 0:
				ends.append(ends[0] if not ends.is_empty() else null)
			elif kind == Animation.TYPE_ROTATION_3D:
				ends.append(a.rotation_track_interpolate(k, at))
			elif kind == Animation.TYPE_POSITION_3D:
				ends.append(a.position_track_interpolate(k, at))
		if kind not in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D] or null in ends:
			continue
		for k in range(an.track_get_key_count(t) - 1, -1, -1):
			an.track_remove_key(t, k)
		for s in times:
			var w := _along(DON, s)
			var i := mini(int(w), 2)
			if kind == Animation.TYPE_ROTATION_3D:
				an.rotation_track_insert_key(t, s, (ends[i] as Quaternion).slerp(ends[i + 1], w - i))
			else:
				an.position_track_insert_key(t, s, (ends[i] as Vector3).lerp(ends[i + 1], w - i))
	# the feet, by the figure's own solver
	v.player.get_animation_library(&"").add_animation(&"raw", an)
	v.foot_ik = false
	v.player.speed_scale = 0.0
	var feet: Array = []
	for f: Array in [[&"idle", 0.0], [&"crouch_perch", 0.0], [&"shade_eyes", 0.5]]:
		v.play(f[0], 0.0)
		v.player.speed_scale = 0.0
		v.player.seek(f[1] * v.player.current_animation_length, true)
		var pair: Array[Transform3D] = []
		for side: String in ["LeftFoot", "RightFoot"]:
			pair.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side)))
		feet.append(pair)
	feet.append(feet[0])
	v.play(&"raw", 0.0)
	v.player.speed_scale = 0.0
	var legs: Array[String] = ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]
	var seen: Array[Dictionary] = []
	var now := {}
	sk.skeleton_updated.connect(func() -> void:
		for b in legs:
			now[b] = sk.get_bone_pose_rotation(sk.find_bone(b)))
	for i in times.size():
		v.player.seek(minf(times[i], an.length - 0.001), true)
		var w := _along(DON, times[i])
		var j := mini(int(w), 2)
		v.foot_pin((feet[j][0] as Transform3D).interpolate_with(feet[j + 1][0], w - j), (feet[j][1] as Transform3D).interpolate_with(feet[j + 1][1], w - j))
		for k in 40 if i == 0 else 3:
			await process_frame
		seen.append(now.duplicate())
	for b in legs:
		var t := _track(an, b)
		for i in times.size():
			an.rotation_track_insert_key(t, times[i], seen[i][b])
	v.player.get_animation_library(&"").remove_animation(&"raw")
	v.free()
	return an


static func _along(keys: Array, s: float) -> float:
	for i in keys.size() - 1:
		if s <= keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], smoothstep(keys[i][0], keys[i + 1][0], s))
	return keys[-1][1]


## Draw both hands back by so many metres in every key; the elbows give way, the palms stay turned.
func _hold_close(an: Animation, sk: Skeleton3D, by: float) -> void:
	by -= float(an.get_meta("close", 0.0))
	if absf(by) < 0.001:
		return
	an.set_meta("close", float(an.get_meta("close", 0.0)) + by)
	for side: String in ["Left", "Right"]:
		var chain: Array[int] = []
		var b := sk.find_bone(side + "Hand")
		while b >= 0:
			chain.push_front(b)
			b = sk.get_bone_parent(b)
		var arm := chain.find(sk.find_bone(side + "Arm"))
		var fore := chain.find(sk.find_bone(side + "ForeArm"))
		var hand := chain.size() - 1
		var turns: Array[int] = []
		for c in chain:
			turns.append(an.find_track(NodePath("Skeleton3D:" + sk.get_bone_name(c)), Animation.TYPE_ROTATION_3D))
		var new: Array = []
		var n := roundi(an.length * 30.0)
		for i in n + 1:
			var s := minf(i / 30.0, an.length)
			var all: Array[Transform3D] = []
			var at := Transform3D.IDENTITY
			for k in chain.size():
				var rest := sk.get_bone_rest(chain[k])
				var q := an.rotation_track_interpolate(turns[k], s) if turns[k] >= 0 else rest.basis.get_rotation_quaternion()
				at = at * Transform3D(Basis(q), rest.origin)
				all.append(at)
			var from := all[arm].origin
			var elbow := all[fore].origin
			var to := all[hand].origin + Vector3(0, 0, by)
			var a := from.distance_to(elbow)
			var c := elbow.distance_to(all[hand].origin)
			var d := clampf(from.distance_to(to), absf(a - c) + 0.01, a + c - 0.001)
			var way := (to - from).normalized()
			var pole := elbow - from
			pole = (pole - way * pole.dot(way)).normalized()
			var x := (a * a - c * c + d * d) / (2.0 * d)
			var bent := from + way * x + pole * sqrt(maxf(0.0, a * a - x * x))
			var up := Quaternion((elbow - from).normalized(), (bent - from).normalized()) * all[arm].basis.get_rotation_quaternion()
			var low := Quaternion((all[hand].origin - elbow).normalized(), (from + way * d - bent).normalized()) * all[fore].basis.get_rotation_quaternion()
			var last := low * all[fore].basis.get_rotation_quaternion().inverse() * all[hand - 1].basis.get_rotation_quaternion()
			new.append([s, all[arm - 1].basis.get_rotation_quaternion().inverse() * up, up.inverse() * low, last.inverse() * all[hand].basis.get_rotation_quaternion()])
		for j in 3:
			var t := _track(an, sk.get_bone_name(chain[[arm, fore, hand][j]]))
			for e: Array in new:
				an.rotation_track_insert_key(t, e[0], (e[j + 1] as Quaternion).normalized())
