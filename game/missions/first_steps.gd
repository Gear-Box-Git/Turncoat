class_name FirstSteps
extends RefCounted
## The first minute of a new game, in the first job or in the yard: one key at a time until each has been used,
## then never again. Coach asks for the prompt and keeps the rest quiet.

const KEY := "first_steps" ## in Save.data.heard once it is over
const LIST := [["move", "Walk"], ["look", "Look round"], ["run", "Run"], ["jump", "Jump"]]
const PATIENCE := 12.0 ## seconds before going on without it; walking has to be found

var player: Player
var step := 0
var _done := 0.0
var _t := 0.0
var _at := Vector3.INF
var _yaw := INF


static func wanted(r: MissionRunner) -> bool:
	if Save.data.heard.has(KEY) or JobBook.is_done(MissionDef.IDS[0]):
		return false
	return Game.mode == Game.Mode.PRACTICE or (r != null and Game.mode == Game.Mode.STORY and r.def.get("id", "") == MissionDef.IDS[0])


func _init(p: Player) -> void:
	player = p


func over() -> bool:
	return step >= LIST.size()


func prompt() -> Array:
	if over():
		return []
	var s: Array = LIST[step]
	return [["hold:run" if s[0] == "run" and Settings.get_v("hold_run") else s[0], s[1]]]


func tick(dt: float) -> void:
	if over() or not player.driver is HumanDriver:
		return
	_t += dt
	var at := player.global_position
	var moved := 0.0 if _at == Vector3.INF else Vector2(at.x - _at.x, at.z - _at.z).length()
	_at = at
	var cam := player.get_viewport().get_camera_3d()
	var yaw := cam.global_rotation.y if cam != null else 0.0
	var turned := 0.0 if _yaw == INF else absf(angle_difference(_yaw, yaw))
	_yaw = yaw
	match LIST[step][0]:
		"move": _done += moved / 2.0
		"look": _done += turned / 0.6
		"run": _done += dt / 0.6 if player.pace() == CoatState.Pace.SPRINT else 0.0
		"jump": _done += 1.0 if player.state == &"air" and player.velocity.y > 1.0 else 0.0
	if _done >= 1.0 or (step > 0 and _t > PATIENCE):
		step += 1
		_done = 0.0
		_t = 0.0
		if over():
			finish()


func finish() -> void:
	step = LIST.size()
	if not Save.data.heard.has(KEY):
		Save.data.heard.append(KEY)
