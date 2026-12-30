class_name MockPlayer
extends Node3D
## The least a Crowd needs from a player. Walks through a list of points.

var coat := CoatState.new()
var speed := 0.0
var route: Array[Vector3] = []
var climbing := false
var blending := false
var group := false
var control := true
var warped := 0


func _init() -> void:
	coat.changed.connect(func(a: int, b: int, m: bool) -> void: Events.coat_changed.emit(a, b, m, global_position))
	coat.expired.connect(func(d: int) -> void: Events.coat_expired.emit(d))


func step(dt: float) -> void:
	if not control or route.is_empty():
		return
	global_position = global_position.move_toward(route[0], speed * dt)
	if global_position.distance_to(route[0]) < 0.05:
		route.pop_front()


func is_running() -> bool:
	return speed > 3.0 and not route.is_empty()


func is_climbing() -> bool:
	return climbing


func is_blending() -> bool:
	return blending or group


func set_group_blend(on: bool) -> void:
	group = on


func set_control(on: bool) -> void:
	control = on


func warp(t: Transform3D) -> void:
	global_transform = t
	warped += 1
