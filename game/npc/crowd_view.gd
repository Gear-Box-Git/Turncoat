class_name CrowdView
extends RefCounted
## What the player could see at this moment, so that nobody appears or vanishes
## in plain view. Generous on purpose: a wide frame, and a whole body instead of
## one point. Without a camera the player is taken to look every way at once.

const MARGIN := 2.0 ## metres round the picture's edge
const CLOSE := 16.0 ## this near counts as seen even behind the camera
const SEE := 200.0
const LOOKS := 4 ## people checked a tick
const HEIGHTS: Array[float] = [1.65, 0.95, 0.2]
const SHOULDER := 0.4

var crowd: Crowd
var _eye := Vector3.ZERO
var _planes: Array[Plane] = []
var _frame := -1
var _cursor := 0


func _init(owner_crowd: Crowd) -> void:
	crowd = owner_crowd


## Takes turns noting who can be seen.
func tick() -> void:
	if crowd.player == null or not crowd.refill.active():
		return
	for i in mini(LOOKS, crowd.people.size()):
		_cursor = (_cursor + 1) % crowd.people.size()
		var n := crowd.people[_cursor]
		if n is Townsfolk and covers(n.position):
			n.shown_at = crowd.now


## Is any part of somebody standing at p in view?
func covers(p: Vector3) -> bool:
	if crowd.player == null:
		return false
	_aim()
	var mid := p + Vector3.UP * 0.95
	var to := mid - _eye
	var d := to.length()
	if d > SEE:
		return false
	if mid.distance_to(crowd.player_pos) > CLOSE:
		for plane in _planes:
			if plane.distance_to(mid) > MARGIN:
				return false
	for h in HEIGHTS:
		if _open(p + Vector3.UP * h):
			return true
	var side := to.cross(Vector3.UP).normalized() * SHOULDER
	return _open(p + Vector3.UP * 1.3 + side) or _open(p + Vector3.UP * 1.3 - side)


func _open(p: Vector3) -> bool:
	return crowd.ray(_eye, p, Npc.MASK_SOLID).is_empty()


## The camera, read once a tick.
func _aim() -> void:
	if _frame == crowd.ticks:
		return
	_frame = crowd.ticks
	var cam := crowd.get_viewport().get_camera_3d()
	_planes = []
	_eye = crowd.player_pos + Vector3.UP * 1.6
	if cam:
		_eye = cam.global_position
		for plane: Plane in cam.get_frustum():
			_planes.append(plane)
