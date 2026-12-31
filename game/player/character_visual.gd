class_name CharacterVisual
extends Node3D
## One dressed, animated figure. Everything that moves or recolours a person
## goes through here; nobody else touches the skeleton or the materials.

const DIR := "res://assets/characters/"
const CastData := preload("res://assets/characters/cast_data.gd")
const Body := preload("res://player/body_modifiers.gd")
const Acting := preload("res://player/acting.gd")
const COAT := preload("res://player/shaders/coat.gdshader")
const SKIN := preload("res://player/shaders/skin.gdshader")
const HAIR := preload("res://player/shaders/hair.gdshader")
const EYE := preload("res://player/shaders/eye.gdshader")
const ANIMS := DIR + "anims.res"
const WASHING := preload("res://player/shaders/washing.gdshader")
const LOD1_AT := 9.0
const LOD2_AT := 24.0
const HIPS_REF := 0.9506 ## hip height the clips were made for (Ilo)
const GAITS: Array[StringName] = [&"walk", &"jog", &"sprint"]
const CHAINS: Array[String] = ["CoatFL", "CoatFR", "CoatSL", "CoatSR", "CoatBL", "CoatBR", "ScarfL", "ScarfR"]
## Clips whose feet are not on the ground below: foot IK keeps out.
const AIRBORNE: Array[StringName] = [&"jump_start", &"fall", &"roll", &"roll_quick", &"soar", &"vault", &"step_up", &"wallrun_up", &"hang", &"shimmy_l", &"shimmy_r",
	&"mantle", &"climb_up", &"climb_down", &"slide", &"banner_slide", &"swing", &"awning_bounce", &"balance_walk", &"balance_idle", &"sit", &"crouch_perch"]
const LEG_PARAMS: Array[StringName] = [&"leg_hip_l", &"leg_knee_l", &"leg_foot_l", &"leg_hip_r", &"leg_knee_r", &"leg_foot_r"]
const LID_REST := 4.0 ## degrees the upper lid is lowered
## Linear colours for vary(): skin, hair, and what is worn but never dyed.
const SKINS: Array[Vector3] = [Vector3(0.52, 0.325, 0.24), Vector3(0.47, 0.285, 0.19), Vector3(0.41, 0.24, 0.155), Vector3(0.30, 0.165, 0.10),
	Vector3(0.20, 0.105, 0.062), Vector3(0.125, 0.062, 0.038), Vector3(0.078, 0.038, 0.024)]
const HAIRS: Array[Vector3] = [Vector3(0.016, 0.011, 0.009), Vector3(0.045, 0.026, 0.015), Vector3(0.10, 0.055, 0.028), Vector3(0.20, 0.075, 0.028),
	Vector3(0.30, 0.19, 0.085), Vector3(0.42, 0.41, 0.39)]
const TINTS: Array[Vector3] = [Vector3(1.0, 1.0, 1.0), Vector3(1.25, 0.95, 0.72), Vector3(0.72, 0.86, 1.15), Vector3(0.85, 1.05, 0.72),
	Vector3(0.55, 0.55, 0.60), Vector3(1.45, 1.35, 1.20), Vector3(1.05, 0.72, 0.62)]
const WEAR := Vector4(0.5, 0.5, 0.34, 0.4) ## how many have a shawl, the first cut of coat, shirt sleeves, a dyed apron
const ACT_FAR := 10.0 ## faces and turning heads of crowd figures rest beyond this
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

static var _born: Dictionary = {} ## how many of each townsperson so far, for vary()
static var _mats: Dictionary = {} ## shared per character, so crowds batch

var _act: Acting
var _word: StringName = &"" ## what act() was asked for
var _way := 0
var _way_left := 0.0
var _washing: MeshInstance3D
var _dyed := 0
var _model: Node3D
var _meshes: Array[MeshInstance3D] = []
var _springs: SpringBoneSimulator3D
var _look: LookAtModifier3D
var _look_target: Marker3D
var _face: Body.FaceLife
var _hand: Array[TwoBoneIK3D] = [] ## left, right
var _hand_target: Array[Marker3D] = []
var _hand_want: Array[float] = [0.0, 0.0]
var _foot: Array[TwoBoneIK3D] = []
var _foot_target: Array[Marker3D] = []
var _foot_lift: Array[float] = [0.0, 0.0]
var _foot_pin: Array = [null, null] ## Transform3D of an ankle on a wall or rung, else null
var _foot_hold: Array[float] = [0.0, 0.0]
var _grip: Body.GripPose
var _brace: Body.Brace
var _debt := 0.0
var _phase_seed := 0.0
var _far := 0.0 ## metres from the camera
var _sheer := 0.0 ## see sheer()
var _leg_bones := PackedInt32Array()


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
	_debt = _phase_seed / 11.0 # or people who appear together are all posed in the same frame
	_act = Acting.new(skeleton, character, int(_born.get(character, 0)))
	if cheap:
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	else:
		_add_modifiers()
	if info.hats > 0 or character == "warden":
		_born[character] = int(_born.get(character, -1)) + 1
		vary(_born[character])
	var settings := get_node_or_null(^"/root/Settings")
	if settings:
		_boost(settings.get_v("patterns_boost"))
		settings.changed.connect(func(k: String) -> void:
			if k == "patterns_boost":
				_boost(settings.get_v(k)))
	for b: String in ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
		_leg_bones.append(skeleton.find_bone(b))
	for b: String in ["LeftLid", "RightLid"]: # at ease, not staring
		skeleton.set_bone_pose_rotation(skeleton.find_bone(b), Quaternion(Vector3.RIGHT, deg_to_rad(-LID_REST)))
	skeleton.skeleton_updated.connect(_tell_legs)
	play(&"idle", 0.0)
	player.seek(_phase_seed * player.current_animation_length, true)


## ---- animation -----------------------------------------------------------

## Crossfade to a clip. `speed` scales its rate. Moving between walk, jog,
## sprint and the other gaits keeps the feet in step.
func play(anim: StringName, blend := 0.15, speed := 1.0) -> void:
	if not player.has_animation(anim):
		push_warning("CharacterVisual: no clip " + anim)
		return
	_word = &""
	_act.clip(anim)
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


## Do something for as long as it takes: a word from Acting.WAYS, or a clip. Two
## people asked for the same do it differently, and each changes now and then.
func act(word: StringName, speed := 1.0) -> void:
	if word == _word:
		return
	_way = _act.number + randi() % 2
	_next_way(word, speed, 0.25)


## The clips that show a word given to act(), for people drawn some other way.
static func clips_for(word: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(Acting.WAYS.get(word, [word]))
	return out


func _next_way(word: StringName, speed: float, blend: float) -> void:
	var ways := clips_for(word)
	var anim: StringName = ways[_way % ways.size()]
	play(anim, blend, speed)
	if player.has_animation(anim) and player.get_animation(anim).loop_mode != Animation.LOOP_NONE and Acting.WAYS.has(word):
		player.seek(randf() * player.get_animation(anim).length)
	_word = word
	_way += 1
	_way_left = randf_range(7.0, 14.0)


## Once a clip of act() has had its time, on to the next way of doing it.
func _go_on(dt: float) -> void:
	if _word == &"":
		return
	_way_left -= dt
	if not player.is_playing():
		if clips_for(_word).size() > 1:
			_next_way(_word, 1.0, 0.35)
		else: # done: stand and watch
			var word := _word
			play(&"idle", 0.35)
			_word = word
	elif _way_left <= 0.0:
		_way_left = 9.0
		if clips_for(_word).size() > 1:
			_next_way(_word, player.speed_scale, 0.5)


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
	_far = dist
	if cheap:
		# Distant people move at a third of the frame rate, then a sixth. Out of view
		# it is a step less: only their shadows may show.
		_debt += delta
		var seen := cam == null or cam.global_basis.z.dot(cam.global_position - global_position) > dist * 0.34 - 1.0
		var step := 1.0 / 11.0
		if dist < 8.0:
			step = 1.0 / 60.0 if seen else 1.0 / 24.0
		elif dist < 22.0 and seen:
			step = 1.0 / 24.0
		if _debt >= step:
			player.advance(_debt)
			_go_on(_debt)
			if dist < ACT_FAR:
				_act.apply(_debt, true, LID_REST)
			_hold_washing(dist)
			_debt = 0.0
		return
	_go_on(delta)
	_hold_washing(dist)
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
## With `above` (a world direction) hands come down on their holds from that side.
func hand_ik(left: Variant, right: Variant, bend := Vector3(20, 25, 15), above := Vector3.ZERO) -> void:
	if cheap:
		return
	_grip.bend = bend
	_grip.above = above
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


## Look at a world point, or null to stop: eyes first, then the head, then the
## shoulders. For anybody, crowd figures too; turn the body yourself, a little later.
func look_towards(p: Variant) -> void:
	_act.look(p)


## An expression from Acting.MOODS that stays until the next; "" returns to the
## person's own nature and to what the clip brings.
func mood(m: StringName) -> void:
	if m != &"" and not Acting.MOODS.has(m):
		push_warning("CharacterVisual: no mood " + m)
		return
	_act.asked = m


## The sheet between the hands of someone folding.
func _hold_washing(dist: float) -> void:
	var on := player.current_animation == "fold_wash" and dist < LOD2_AT
	if _washing == null:
		if not on:
			return
		_washing = MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		sheet.orientation = PlaneMesh.FACE_Z
		sheet.size = Vector2.ONE
		sheet.subdivide_width = 31
		sheet.subdivide_depth = 13
		_washing.mesh = sheet
		if not _mats.has("washing"):
			var m := ShaderMaterial.new()
			m.shader = WASHING
			_mats["washing"] = m
		_washing.material_override = _mats["washing"]
		_washing.custom_aabb = AABB(Vector3(-1, -1.5, -1), Vector3(2, 2, 2))
		skeleton.add_child(_washing)
		_washing.set_instance_shader_parameter(&"linen", float(_act.number % 3 == 0))
		_dye_washing()
	_washing.visible = on
	if not on:
		return
	var l := _fingers("Left")
	var r := _fingers("Right")
	var across := r - l
	var wide := maxf(across.length(), 0.03)
	var x := across / wide
	var z := x.cross(Vector3.UP).normalized()
	_washing.transform = Transform3D(Basis(x * maxf(wide, 0.14), z.cross(x), z), (l + r) * 0.5)
	# Folded once when the hands have met, and again on the way down.
	_washing.set_instance_shader_parameter(&"wide", maxf(wide, 0.14))
	var t := player.current_animation_position / player.current_animation_length
	var fresh := smoothstep(0.84, 0.97, t) # takes up the next one
	var once := smoothstep(0.36, 0.5, t) * (1.0 - fresh)
	var twice := smoothstep(0.42, 0.56, t) * (1.0 - fresh)
	var laid := smoothstep(0.72, 0.8, t) * (1.0 - fresh)
	var cloth := lerpf(0.72, 0.36, once)
	_washing.set_instance_shader_parameter(&"sag", 0.5 * sqrt(maxf(cloth * cloth - wide * wide, 0.0004)))
	_washing.set_instance_shader_parameter(&"drop", lerpf(0.62, 0.3, twice) * (1.0 - laid * 0.8))


func _dye_washing() -> void:
	_washing.set_instance_shader_parameter(&"colour", Dye.color(_dyed))
	_washing.set_instance_shader_parameter(&"pattern", _dyed)


func _fingers(side: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(side + "Index2")).origin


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
	_face = Body.FaceLife.new()
	_face.act = _act
	_face.lid_rest = LID_REST
	skeleton.add_child(_face)
	_brace = Body.Brace.new()
	skeleton.add_child(_brace)
	for i in 2:
		var side: String = ["Left", "Right"][i]
		_hand_target.append(_marker())
		_hand.append(_limb(side + "Arm", side + "ForeArm", side + "Hand", _hand_target[i], Vector3(-0.5 if i == 0 else 0.5, -0.6, 0.8)))
		_hand[i].influence = 0.0
		_foot_target.append(_marker())
		_foot.append(_limb(side + "UpLeg", side + "Leg", side + "Foot", _foot_target[i], Vector3(-0.12 if i == 0 else 0.12, 0.0, -1.0)))
	_grip = Body.GripPose.new()
	skeleton.add_child(_grip)
	_grip.setup(self)
	if info.chains:
		var follow := Body.CoatFollow.new()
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


## The cloth shader keeps coat and skirt outside the legs of the final pose.
func _tell_legs() -> void:
	if _far > LOD2_AT * (0.6 if cheap else 1.0):
		return # the farthest model does without
	for i in LEG_PARAMS.size():
		var at := skeleton.get_bone_global_pose(_leg_bones[i]).origin
		for m in _meshes:
			if m.name != &"LOD2":
				m.set_instance_shader_parameter(LEG_PARAMS[i], at)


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
				mat.set_shader_parameter("split_front", 1.0 if info.get("split", false) else 0.0)
				mat.set_shader_parameter("cuts", info.get("cuts", false))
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


## The farthest model has its helmet painted on, so who lost it keeps the next one.
func bareheaded(on: bool) -> void:
	var end := 0.0 if on else LOD2_AT * (0.6 if cheap else 1.0)
	if helmet:
		helmet.visibility_range_end = end
	for m in _meshes:
		if m.name == &"LOD1":
			m.visibility_range_end = end
		elif m.name == &"LOD2":
			m.visible = not on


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


## Make this one person among the many who share the model: height, build, skin,
## hair, headgear, shawl, apron and the colour of what is not dyed. It costs no
## draw calls: the shaders tint, and fold away what is not worn. Following numbers
## differ in most of it, so nobody stands beside a twin.
func vary(n: int, wear := WEAR) -> void:
	var tall := _spread(n, 0.618034)
	var broad := _spread(n, 0.754878)
	var h := lerpf(0.94, 1.06, tall)
	var w := h * lerpf(0.95, 1.08, broad)
	if character == "warden":
		h = lerpf(0.975, 1.035, tall)
		w = h * lerpf(0.97, 1.05, broad)
	_model.scale = Vector3(w, h, w)
	var tone := Vector3(info.tone[0], info.tone[1], info.tone[2])
	var near_tones := SKINS.filter(func(c: Vector3) -> bool: return c.x < tone.x * 1.9 and c.x > tone.x * 0.45)
	var skin: Vector3 = near_tones[n * 2 % near_tones.size()] / tone
	var old: bool = info.hair[0] > 0.3 # white hair stays white or grey
	var hair: Vector3 = HAIRS[(n * 3 + n / 6) % (HAIRS.size() - 1)] / Vector3(info.hair[0], info.hair[1], info.hair[2])
	if info.hair[0] < 0.025: # black hair varies little
		hair = Vector3(1.0, 0.95, 0.9) * [1.0, 1.7, 0.7][n % 3]
	if old:
		hair = Vector3.ONE * [1.0, 0.45, 0.75, 1.25][n % 4]
	var bits := 1 << 5
	var hat: int = n % (int(info.hats) + 1) # the last is bare-headed
	if character == "warden" or hat == int(info.hats):
		bits |= 1 << 6 | 1 << 7
	else:
		bits |= 1 << (hat + 1)
		if not (hat == 0 and info.scarf_on_head):
			bits |= 1 << 7
	if info.shawl and _spread(n, 0.569840) < wear.x:
		bits |= 1 << 4
	if info.get("cuts", false):
		if _spread(n, 0.445042) < wear.y:
			bits |= 1 << 8
		else:
			bits = bits & ~(1 << 5) | 1 << 9 # the bib goes with the first cut's apron
		if _spread(n, 0.285714) < wear.z:
			bits = bits & ~(1 << 4) | 1 << 10 # a waistcoat over shirt sleeves; with a shawl too, little dye would show
	var tint := TINTS[(n * 4 + n / 7) % TINTS.size()]
	if character == "warden":
		tint = Vector3.ONE # a uniform
	_instance_param(&"look_skin", Vector4(skin.x, skin.y, skin.z, bits))
	var woven := _spread(n, 0.850651)
	_instance_param(&"look_hair", Vector4(hair.x, hair.y, hair.z, 1.0 if character == "warden" or woven > 0.35 else lerpf(1.45, 1.8, woven / 0.35)))
	_instance_param(&"look_cloth", Vector4(tint.x, tint.y, tint.z, 1.0 if _spread(n, 0.324718) < wear.w or bits & 1 << 10 else 0.0))


## How see-through somebody standing at `feet` should be for a view from `eye`: 0 solid,
## 1 left out. It starts when the view is about to be inside their clothes.
static func sheer(eye: Vector3, feet: Vector3) -> float:
	var near := eye.distance_to(Geometry3D.get_closest_point_to_segment(eye, feet + Vector3.UP * 0.4, feet + Vector3.UP * 1.62))
	return snappedf(smoothstep(0.62, 0.5, near), 0.05)


func seen_from(eye: Vector3) -> void:
	var by := sheer(eye, global_position)
	if by != _sheer:
		_sheer = by
		thin(self, by)


## Draws everything under `who` that sheer, or its shadow alone.
static func thin(who: Node, by: float) -> void:
	for m: GeometryInstance3D in who.find_children("*", "GeometryInstance3D", true, false):
		m.transparency = by
		if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if by >= 1.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Evenly spread over 0..1 for n = 0, 1, 2 ...
static func _spread(n: int, step: float) -> float:
	return fposmod(0.37 + n * step, 1.0)


## Colour the clothes. `soak` 0..1 climbs from the hem: 0 shows only `from`,
## 1 only `to`. Patterns follow the dye.
func set_dye(from: int, to: int, soak := 1.0) -> void:
	_instance_param(&"dye_from", Dye.color(from))
	_instance_param(&"dye_to", Dye.color(to))
	_instance_param(&"pattern_from", from)
	_instance_param(&"pattern_to", to)
	_instance_param(&"soak", clampf(soak, 0.0, 1.0))
	_dyed = to
	if _washing:
		_dye_washing()


func set_wet(amount: float) -> void:
	_instance_param(&"wetness", clampf(amount, 0.0, 1.0))
