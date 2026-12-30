class_name PadRumble
extends Node
## What the hands feel through a pad: landings, a line taking the weight, a
## catch, somebody shouting. Silent unless the pad is in use and Vibration is on.

## state -> [light motor, heavy motor, seconds]
const STATES := {
	&"swing": [0.25, 0.1, 0.12], &"hang": [0.2, 0.12, 0.09], &"wallrun": [0.12, 0.0, 0.08],
	&"banner": [0.18, 0.0, 0.2], &"stumble": [0.3, 0.6, 0.28], &"cut": [0.35, 0.0, 0.08], &"caught": [0.4, 0.7, 0.4],
}
const SHOUT_REACH := 25.0

var player: Player


func _init(p: Player = null) -> void:
	player = p


func _ready() -> void:
	Events.player_landed.connect(_on_landed)
	Events.player_state.connect(_on_state)
	Events.bark.connect(_on_bark)
	if player != null:
		player.timed.connect(func(_k: StringName) -> void: buzz(0.55, 0.0, 0.07))


func _exit_tree() -> void:
	Input.stop_joy_vibration(Settings.pad_id)


## A jog off a kerb is not felt; a long drop is.
static func landing(speed: float) -> float:
	return clampf((speed - 4.5) / 11.0, 0.0, 1.0)


func _on_landed(speed: float, _surface: StringName) -> void:
	var k := landing(speed)
	if k > 0.0:
		buzz(0.3 * k, 0.15 + 0.65 * k, 0.08 + 0.16 * k)


func _on_state(state: StringName) -> void:
	if STATES.has(state):
		var r: Array = STATES[state]
		buzz(r[0], r[1], r[2])


func _on_bark(npc: Node3D, _text: String, kind: String) -> void:
	if kind != "shout" or player == null or not is_instance_valid(npc):
		return
	var near := 1.0 - npc.global_position.distance_to(player.global_position) / SHOUT_REACH
	if near > 0.0:
		buzz(0.15 + 0.35 * near, 0.0, 0.18)


func buzz(light: float, heavy: float, seconds: float) -> void:
	if Settings.using_pad() and bool(Settings.get_v("vibration")):
		Input.start_joy_vibration(Settings.pad_id, light, heavy, seconds)
