extends SceneTree
## Clips that are posed on the finished figure instead of solved in motion.py.
## build_anims.py runs this last; it also mends an anims.res on its own:
##   godot --headless --path game -s "$PWD/tools/characters/anim/mend_clips.gd"
##
## sit  A skirt or coat follows the lap: over the knees in front, tucked under the
##      thighs behind. The solver let the back hang through the seat to the ground.
## eat  An apple goes to the mouth and back to the chest. (whisper held it to the brow.)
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
	var eat := await _eat(lib.get_animation(&"idle"), v)
	if lib.has_animation(&"eat"):
		lib.remove_animation(&"eat")
	lib.add_animation(&"eat", eat)
	var err := ResourceSaver.save(lib, FILE, ResourceSaver.FLAG_COMPRESS)
	print("mended sit and eat, error ", err)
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
	for i in BITE.size() - 1:
		if s <= BITE[i + 1][0]:
			return lerpf(BITE[i][1], BITE[i + 1][1], smoothstep(BITE[i][0], BITE[i + 1][0], s))
	return 0.0
