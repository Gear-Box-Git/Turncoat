class_name NpcLook
extends Node3D
## What a person looks like and is doing. Townsfolk, wardens and bystanders each
## own one; it is drawn wherever it stands. CrowdFigures draws most people from
## baked poses, and lends a real CharacterVisual to the few who are close.

## What each quarter puts on, as CharacterVisual.WEAR has it: shawls, first cut, shirt sleeves, dyed aprons.
const HABITS: Array[Vector4] = [
	Vector4(0.45, 0.50, 0.35, 0.25), # the market: white aprons
	Vector4(0.75, 0.25, 0.10, 0.55), # the courts
	Vector4(0.35, 0.75, 0.50, 0.40), # the harbour
	Vector4(0.30, 0.60, 0.60, 0.20), # the gardens: sleeves up
]
const FOLK: Array[String] = ["folk_a", "folk_b", "folk_c", "folk_d", "folk_e", "folk_f"]
const STORY: Array[String] = ["oda", "mordant", "judge"] ## met face to face: the full figure
const BLEND := 0.25
const BODY_AFTER := 0.35 ## seconds from the eyes to the body when someone turns
## Words come from CharacterVisual.clips_for, and these on top. One clip is picked,
## and changed now and then, so that a talking circle isn't all doing the same.
const CLIPS := {&"look_about": [&"look_about", &"idle_look"], &"look_up": [&"look_up", &"stare"]}
## Clips that look where the hands are, or up and down the street.
const OWN_EYES: Array[StringName] = [&"browse", &"call", &"fold", &"sweep", &"sit", &"shade_eyes", &"look_about"]
## Cloth has a life: what a dye fades towards in the sun and goes down to when dyed
## twice, each with how far at most. Any further and some eye, with or without the
## colour filters, would take it for another dye (test_crowd_cloth).
const FADED := {Dye.NONE: ["ffffff", 0.4], Dye.RED: ["d98c6c", 0.32], Dye.YELLOW: ["f2e2da", 0.45], Dye.BLUE: ["809fff", 0.2],
	Dye.ORANGE: ["f2d379", 0.22], Dye.GREEN: ["91f2cc", 0.34], Dye.PURPLE: ["ccadd9", 0.1]}
const DEEP := {Dye.NONE: ["f0e6cf", 0.0], Dye.RED: ["800036", 0.45], Dye.YELLOW: ["803a19", 0.1], Dye.BLUE: ["000980", 0.08],
	Dye.ORANGE: ["801a00", 0.12], Dye.GREEN: ["00807b", 0.45], Dye.PURPLE: ["710080", 0.45]}

var model := ""
var number := 0 ## the same number makes the same person
var dye := 0
var dye_from := 0
var soak := 1.0
var actor: CharacterVisual ## only while this person is close to the camera
var helmet: Node3D: ## only while there is an actor
	get:
		return actor.helmet if actor else null
var doing: StringName = &"idle" ## the word last asked for
var clip: StringName = &""
var clip_t := 0.0
var clip_speed := 1.0
var before := 0.0 ## row the last clip was left at
var blend := 1.0 ## how far from there to the present one
var bake: PoseBake
var row_in_people := -1
var batch: RefCounted ## the CrowdFigures.Batch of this model
var strip := PackedFloat32Array() ## what goes into its multimesh
var at := Transform3D(Basis(), Vector3.INF) ## where it was last drawn
var away := 0.0 ## from the camera
var reach := 0.0 ## nearer than this it gets a real figure
var owed := 0.0 ## time not yet played
var home := -1 ## the quarter whose habits this person dresses by
var fitted := false ## false: CrowdFigures has to choose the clothes again
var dressed := false ## false: CrowdFigures has to write the colours again
var carrying := false
var armed := false ## a warden with a bucket at the ready
var sheet := false ## holds something else than a basket: a big sheet with a friend, a tray
var eating := false ## the apple he bought
var pinned := false ## needs a real figure however far off
var _rng := RandomNumberGenerator.new()
var _roll: HelmetRoll
var _bare := false
var _buried := false
var _wobble := 0.0
var _gaze := Vector3.INF
var _body_in := 0.0
var _mood: StringName = &""


func build(who: String, wears: int, seed_id: int) -> void:
	model = who
	number = seed_id
	home = Quarter.DYES.find(wears)
	_rng.seed = hash(seed_id)
	set_dye(wears, wears)
	clip_t = _rng.randf() * 4.0


func _enter_tree() -> void:
	CrowdFigures.join(self)


func _exit_tree() -> void:
	CrowdFigures.part(self)


func play(word: StringName, speed := 1.0) -> void:
	clip_speed = speed
	if sheet and carrying and word != &"carry_walk":
		word = &"carry_idle" # hands stay under what they hold
	if word == doing and clip != &"":
		return
	doing = word
	if bake:
		_pick(true)


func walk(speed: float) -> void:
	if model.ends_with(PoseBake.CHILD):
		speed /= PoseBake.CHILD_SIZE ## short legs
	if carrying and speed < 2.4:
		play(&"carry_walk", speed / 1.4)
	elif speed < 2.4:
		play(&"walk", speed / 1.6)
	elif speed < 6.6:
		play(&"warden_run" if model == "warden" else &"jog", speed / (5.0 if model == "warden" else 4.6))
	else:
		play(&"sprint", speed / 7.4)


func carry(on: bool) -> void:
	carrying = on


## Colour the clothes: `soak` 0..1 climbs from the hem, 0 all `from`, 1 all `to`.
func set_dye(from: int, to: int, how_far := 1.0) -> void:
	dye_from = maxi(from, 0)
	dye = maxi(to, 0)
	soak = how_far
	dressed = false
	if actor and model != "warden":
		_colour_actor()


## Moved to another quarter, out of sight: dresses as they do there.
func settle(quarter: int) -> void:
	if quarter != home:
		home = quarter
		fitted = false
		if actor and model not in STORY:
			actor.vary(number, wear())


func wear() -> Vector4:
	return CharacterVisual.WEAR if home < 0 else HABITS[home]


## The dye as this person's coat shows it: new, faded in the sun, or dyed deep.
static func cloth(of_dye: int, who: int) -> Color:
	var age := fposmod(0.21 + who * 0.414214, 1.0) * 2.0 - 1.0 ## -1 twice dyed, 1 long in the sun
	var to: Array = FADED[of_dye] if age > 0.0 else DEEP[of_dye]
	return Dye.color(of_dye).lerp(Color(to[0]), float(to[1]) * absf(age))


func _colour_actor() -> void:
	actor.set_dye(dye_from, dye, soak)
	if model in STORY:
		return
	for m: Node in actor.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).set_instance_shader_parameter(&"dye_from", cloth(dye_from, number))
		(m as MeshInstance3D).set_instance_shader_parameter(&"dye_to", cloth(dye, number))


## What this person holds just now, or &"".
func holding() -> StringName:
	if clip == &"sweep":
		return &"broom"
	if clip == &"carry_walk" or clip == &"carry_idle":
		return &"" if sheet else &"basket"
	if clip == &"eat":
		return &"apple" if eating else &""
	return &"bucket" if clip == &"throw_water" or (armed and clip == &"warden_run") else &""


## Look at a point near someone's feet, or INF for nothing: eyes, then head. True
## once the body should follow.
func turns_to(at: Vector3, dt: float) -> bool:
	if at == Vector3.INF:
		if _gaze != at:
			_gaze = at
			_aim()
		return false
	if _gaze == Vector3.INF or _gaze.distance_squared_to(at) > 4.0:
		_body_in = BODY_AFTER
	_body_in -= dt
	if _gaze != at:
		_gaze = at
		_aim()
	return _body_in <= 0.0


## An expression that stays until the next.
func mood(m: StringName) -> void:
	_mood = m
	if actor and m != &"" and actor.has_method(&"mood"):
		actor.call(&"mood", m)


## --- a sheet came down on top ------------------------------------------------

func helmet_off() -> void:
	if model != "warden" or (_bare and not donning()):
		return
	if donning(): # half on, and down comes another sheet
		_roll.cancel()
		_roll = null
	_bare = true
	pinned = true
	if actor:
		_knock()


func helmet_on() -> void:
	_bare = false
	if _roll:
		_roll.cancel()
		_roll = null
	pinned = _buried
	if actor:
		actor.bareheaded(false)


## Where it lies, or INF if there is nothing to pick up.
func helmet_at() -> Vector3:
	return _roll.helmet.global_position if _roll and is_instance_valid(_roll.helmet) else Vector3.INF


## Stoop for the helmet, which must lie half a metre ahead, and put it on.
func don() -> void:
	play(&"don")
	if _roll and actor:
		_roll.pick_up(actor.skeleton)


func donning() -> bool:
	return _roll != null and _roll.in_hand()


## Under a sheet, struggling; back to normal with on = false.
func lump(on: bool) -> void:
	_buried = on
	pinned = on or _bare or _roll != null
	if not on:
		rotation.z = 0.0
	play(&"struggle" if on else &"idle")


## Only needed while buried; the helmet rolls by itself.
func tick(dt: float, _floor_y: float) -> void:
	_wobble += dt
	rotation.z = sin(_wobble * 11.0) * 0.05 if _buried else 0.0


func _knock() -> void:
	if actor.helmet == null or not actor.helmet.is_inside_tree():
		return
	var away := Vector3(_rng.randf_range(-1.0, 1.0), 0, -1.6).normalized() * _rng.randf_range(1.3, 2.2)
	actor.bareheaded(true)
	_roll = HelmetRoll.start(actor.helmet, global_basis.orthonormalized() * away + Vector3.UP * 1.5)


func _physics_process(dt: float) -> void:
	if _roll == null:
		return
	_roll.step(dt, _ray)
	if _roll.done():
		_roll = null
		pinned = _buried or _bare


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Npc.MASK_SOLID))


## --- called by CrowdFigures ---------------------------------------------------

func use(b: PoseBake) -> void:
	bake = b
	_pick(false)


## Move the clip on; the actor, if any, keeps to the same time.
func advance(dt: float) -> void:
	clip_t += dt * clip_speed
	blend = minf(1.0, blend + dt / BLEND)
	var l: float = bake.length[clip]
	if clip_t < l:
		return
	if _ways().size() > 1 and (not bake.loops[clip] or _rng.randf() < 0.4):
		_pick(true)
	elif bake.loops[clip]:
		clip_t = fmod(clip_t, l)
	else:
		clip_t = l


func row() -> float:
	return bake.row(clip, clip_t)


## A real figure stays in the tree beside the crowd's drawing and is set where this
## person stands: moving it under them made it look up all its bones again.
func lend(v: CharacterVisual) -> void:
	actor = v
	v.global_transform = at
	v.process_mode = Node.PROCESS_MODE_INHERIT
	v.show()
	if v.has_method(&"vary") and model not in STORY:
		v.vary(number, wear())
	if model != "warden":
		_colour_actor()
	v.play(clip, 0.0, clip_speed)
	v.player.seek(minf(clip_t, bake.length[clip]), true)
	mood(_mood)
	_aim()
	if _bare and _roll == null:
		_knock()


func give_up_actor() -> CharacterVisual:
	var v := actor
	if _roll:
		_roll.cancel()
		_roll = null
	actor = null
	if not is_instance_valid(v) or v.is_queued_for_deletion():
		return null
	v.bareheaded(false)
	if v.has_method(&"look_towards"):
		v.call(&"look_towards", null)
	rest(v)
	return v


static func rest(v: CharacterVisual) -> void:
	v.hide()
	v.process_mode = Node.PROCESS_MODE_DISABLED


func _ways() -> Array:
	return CLIPS[doing] if CLIPS.has(doing) else CharacterVisual.clips_for(doing)


func _pick(fade: bool) -> void:
	var from := row() if clip != &"" else -1.0
	var gait := clip in CharacterVisual.GAITS or clip == &"carry_walk" or clip == &"warden_run"
	var phase := clip_t / float(bake.length[clip]) if clip != &"" else 0.0
	var can: Array = _ways().filter(func(c: StringName) -> bool: return bake.has(c))
	var next: StringName = can[_rng.randi() % can.size()] if not can.is_empty() else &"idle"
	var on := next in CharacterVisual.GAITS or next == &"carry_walk" or next == &"warden_run"
	clip = next
	if fade and from >= 0.0:
		before = from
		blend = 0.0
		clip_t = phase * float(bake.length[clip]) if gait and on else 0.0
		if not on and bake.loops[clip] and actor == null:
			clip_t = _rng.randf() * float(bake.length[clip])
	else:
		clip_t = fmod(clip_t, bake.length[clip])
	if actor:
		actor.play(clip, BLEND if fade else 0.0, clip_speed)
		if actor.current() == clip:
			actor.player.seek(clip_t)
	_aim()


func _aim() -> void:
	if actor and actor.has_method(&"look_towards"):
		actor.call(&"look_towards", null if _gaze == Vector3.INF or doing in OWN_EYES else _gaze + Vector3.UP * 1.45)
