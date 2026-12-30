class_name HumanDriver
extends Node
## Turns the mapped actions into PlayerIntent. The actions and their bindings
## belong to Bindings and Settings; this only reads them.

const DEAD := 0.18

var rig: CameraRig
var _run_on := false
var _slide_on := false
var _yaw := 0.0
var _held_stick := Vector2.ZERO
var _latched := false


func _init(p_rig: CameraRig = null) -> void:
	rig = p_rig


func _ready() -> void:
	if not InputMap.has_action(&"jump"):
		Bindings.apply(Settings.get_v("bindings"))
	Input.joy_connection_changed.connect(_on_pad)


func _on_pad(_id: int, on: bool) -> void:
	if not on and Settings.using_pad():
		Events.mission_event.emit(&"controller_lost", {})


func fill(i: PlayerIntent, player: Node3D, _dt: float) -> void:
	var stick := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back", DEAD)
	if Input.is_action_pressed(&"walk"):
		stick = stick.limit_length(0.45)
	var yaw := _reference(stick)
	i.dir = Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	i.look = rig.forward() if rig != null else -player.global_basis.z
	i.run = _held(&"run", "hold_run", stick)
	i.slide = _held(&"slide", "hold_slide", stick)
	i.jump = Input.is_action_just_pressed(&"jump")
	i.jump_held = Input.is_action_pressed(&"jump")
	i.interact = Input.is_action_just_pressed(&"interact")
	i.interact_held = Input.is_action_pressed(&"interact")
	i.let_go = Input.is_action_just_pressed(&"let_go")


## The yaw the stick is read against. While the camera swings round to a wall
## by itself, a stick that is simply being held keeps its meaning; otherwise
## holding "out" would turn into "up" halfway.
func _reference(stick: Vector2) -> float:
	if rig == null:
		return 0.0
	var held := stick != Vector2.ZERO and _held_stick != Vector2.ZERO and absf(stick.angle_to(_held_stick)) < 0.5
	if not held or not (rig.coming_round or _latched):
		_yaw = rig.yaw
		_held_stick = stick
		_latched = false
	else:
		_latched = true
	return _yaw


## Hold, or press once to switch on. A toggle switches itself off when the
## player stops moving, so it is never left on by surprise.
func _held(action: StringName, setting: String, stick: Vector2) -> bool:
	if bool(Settings.get_v(setting)):
		return Input.is_action_pressed(action)
	var on := _run_on if action == &"run" else _slide_on
	if Input.is_action_just_pressed(action):
		on = not on
	elif stick == Vector2.ZERO:
		on = false
	if action == &"run":
		_run_on = on
	else:
		_slide_on = on
	return on
