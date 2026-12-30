class_name HumanDriver
extends Node
## Turns the mapped actions into PlayerIntent. The actions and their bindings
## belong to Bindings and Settings; this only reads them.

const DEAD := 0.18
const WALK_BAND := 0.05 ## the stick must pass the walk line by this much to change gait
const TOGGLE_GRACE := 0.3 ## seconds the stick may rest before a toggled run ends

var rig: CameraRig
var _run_on := false
var _slide_on := false
var _yaw := 0.0
var _held_stick := Vector2.ZERO
var _latched := false
var _walking := true
var _rest := 0.0
var _spent_slide := false ## the trigger was used to look closer; needs a fresh pull
var _tick := -9 ## physics frame of the last fill
var _swallow := {} ## buttons that were down when the game resumed


func _init(p_rig: CameraRig = null) -> void:
	rig = p_rig


func _ready() -> void:
	if not InputMap.has_action(&"jump"):
		Bindings.apply(Settings.get_v("bindings"))
	Input.joy_connection_changed.connect(_on_pad)
	add_child(PadRumble.new(rig.player if rig != null else null))


func _on_pad(_id: int, on: bool) -> void:
	if not on:
		# nobody is left to let these go
		for a in Bindings.actions():
			Input.action_release(a)
	if not on and Settings.using_pad():
		Events.mission_event.emit(&"controller_lost", {})


func fill(i: PlayerIntent, player: Node3D, dt: float) -> void:
	_notice_pause()
	var stick := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back", DEAD)
	if Input.is_action_pressed(&"walk"):
		stick = stick.limit_length(0.45)
	stick = _steady(stick)
	_rest = _rest + dt if stick == Vector2.ZERO else 0.0
	var yaw := _reference(stick, dt)
	i.dir = Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	i.look = rig.forward() if rig != null else -player.global_basis.z
	i.run = _held(&"run", "hold_run")
	i.slide = _held(&"slide", "hold_slide")
	if player.get(&"looking_closer"):
		_spent_slide = true
	elif not Input.is_action_pressed(&"slide"):
		_spent_slide = false
	if _spent_slide:
		i.slide = false
		_slide_on = false
	i.jump = _pressed(&"jump")
	i.jump_held = Input.is_action_pressed(&"jump") and not _swallow.has(&"jump")
	i.interact = _pressed(&"interact")
	i.interact_held = Input.is_action_pressed(&"interact") and not _swallow.has(&"interact")
	i.let_go = _pressed(&"let_go")


## The button that closed a menu must not also jump, cut or let go of a ledge.
func _notice_pause() -> void:
	var now := Engine.get_physics_frames()
	var resumed := now - _tick > 1
	_tick = now
	for a: StringName in [&"jump", &"interact", &"let_go"]:
		if not Input.is_action_pressed(a):
			_swallow.erase(a)
		elif resumed:
			_swallow[a] = true


func _pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(action) and not _swallow.has(action)


## Keeps a thumb resting near the line between walk and jog on one side of it.
func _steady(stick: Vector2) -> Vector2:
	var k := stick.length()
	if k == 0.0:
		_walking = true
		return stick
	var line := MoveTune.WALK_STICK
	if k > line + WALK_BAND:
		_walking = false
	elif k < line - WALK_BAND:
		_walking = true
	return stick / k * (minf(k, line - 0.001) if _walking else maxf(k, line))


## The yaw the stick is read against. While the camera swings round to a wall
## by itself, a stick that is simply being held keeps its meaning; otherwise
## holding "out" would turn into "up" halfway. Off the wall again, the meaning
## drifts back to the picture.
func _reference(stick: Vector2, dt: float) -> float:
	if rig == null:
		return 0.0
	var held := stick != Vector2.ZERO and _held_stick != Vector2.ZERO and absf(stick.angle_to(_held_stick)) < 0.5
	if not held or not (rig.coming_round or _latched):
		_yaw = rig.yaw
		_held_stick = stick
		_latched = false
	else:
		_latched = true
		if not rig.coming_round:
			_yaw = rotate_toward(_yaw, rig.yaw, 1.2 * dt)
			_latched = absf(angle_difference(_yaw, rig.yaw)) > 0.01
	return _yaw


## Hold, or press once to switch on. A toggle switches itself off when the
## player stops moving, so it is never left on by surprise.
func _held(action: StringName, setting: String) -> bool:
	if bool(Settings.get_v(setting)):
		return Input.is_action_pressed(action)
	var on := _run_on if action == &"run" else _slide_on
	if Input.is_action_just_pressed(action):
		on = not on
	elif _rest > TOGGLE_GRACE:
		on = false
	if action == &"run":
		_run_on = on
	else:
		_slide_on = on
	return on
