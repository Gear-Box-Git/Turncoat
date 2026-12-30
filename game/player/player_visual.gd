class_name PlayerVisual
extends Node3D
## Turns pose_info into a body: the character model when it exists, the dummy
## when it does not.

const SCRIPT := "res://player/character_visual.gd"
const MODEL := "res://assets/characters/ilo.glb"
const SOAK_TIME := 0.9
const BLEND := {&"jump_start": 0.06, &"vault": 0.06, &"roll": 0.05, &"land": 0.05, &"wallrun_up": 0.06,
	&"mantle": 0.08, &"slide": 0.1, &"swing": 0.12, &"awning_bounce": 0.05, &"cut": 0.08}

var body: Node3D ## CharacterVisual or StandIn
var _p: Player
var _real := false
var _anim: StringName = &""
var _from := Dye.NONE
var _to := Dye.NONE
var _soak := 1.0
var _at := Vector3.ZERO


func _ready() -> void:
	_p = get_parent() as Player
	# headless runs judge movement, not looks
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(SCRIPT) and ResourceLoader.exists(MODEL):
		var s := load(SCRIPT) as GDScript
		if s != null and s.can_instantiate():
			body = s.call(&"create", "ilo") as Node3D
			if body != null and not body.has_method(&"play"):
				body.free()
				body = null
	_real = body != null
	if not _real:
		body = StandIn.new()
	add_child(body)
	_p.coat.changed.connect(_on_dye.unbind(1))
	_p.coat.expired.connect(func(d: int) -> void: _on_dye(d, Dye.NONE))
	_from = _p.coat.dye
	_to = _from
	_paint()


func _on_dye(from: int, to: int) -> void:
	_from = from
	_to = to
	_soak = 0.0


func _physics_process(dt: float) -> void:
	position = _p.global_basis.inverse() * _p.visual_offset
	var i := _p.pose_info
	if i.is_empty():
		return
	if _soak < 1.0 or _p.coat.is_wet() or _to != _p.coat.dye:
		if _soak >= 1.0 and _to != _p.coat.dye:
			_from = _p.coat.dye # set directly: the hub vats, a checkpoint
			_to = _from
		_soak = minf(1.0, _soak + dt / SOAK_TIME)
		_paint()
	# hanging from a line the whole body follows the swing, feet at the origin
	var tilt := Vector3(float(i.swing_angle), 0, -float(i.lean))
	body.rotation = tilt if i.state == &"swing" else body.rotation.lerp(tilt, 1.0 - exp(-16.0 * dt))
	if not _real:
		(body as StandIn).pose(i, dt)
		return
	if body.has_method(&"settle"):
		if _p.global_position.distance_to(_at) > 2.0:
			body.call_deferred(&"settle")
		_at = _p.global_position
	_anim = i.anim
	body.call(&"play", _anim, BLEND.get(_anim, 0.15), _rate(i))
	if i.hand_l != null or i.hand_r != null:
		body.call(&"hand_ik", i.hand_l, i.hand_r)
	else:
		body.call(&"clear_ik")


## Feet keep pace with the ground, and timed moves end when the clip does.
func _rate(i: Dictionary) -> float:
	var rate: float = i.anim_speed
	if _anim in [&"walk", &"jog", &"sprint", &"carry_walk", &"balance_walk"] and body.has_method(&"clip_speed"):
		var made_for: float = body.call(&"clip_speed", _anim)
		if made_for > 0.1:
			return clampf(float(i.speed) / made_for, 0.4, 2.0)
	if float(i.duration) > 0.0 and body.has_method(&"clip_length"):
		return clampf(float(body.call(&"clip_length", _anim)) / float(i.duration), 0.5, 3.5)
	return rate


func _paint() -> void:
	if _real:
		body.call(&"set_dye", _from, _to, _soak)
		body.call(&"set_wet", _p.coat.wet_fraction())
	else:
		(body as StandIn).set_color(Dye.color(_from).lerp(Dye.color(_to), _soak), _p.coat.wet_fraction())
