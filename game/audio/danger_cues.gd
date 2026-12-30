class_name DangerCues
extends RefCounted
## Dangers for the ear alone. Whoever stares at the coat rings like a wet glass from where they
## stand, higher the surer they are; a warden's first look has a knock of its own; a bucket is
## heard coming up before the water leaves. The HUD shows the same three.

const LOOK_EVERY := 0.1
const FORGET := 6.0 ## seconds unwatched after which a warden's look is news again
const HUNT := 2 ## Suspicion.Level from which boots, shouts and the chase music take over
const FAINT := 0.12 ## `attention` is never under 0.1 while somebody watches

var pool: SoundPool
var raised := 0 ## buckets, for tests
var looks := 0 ## first looks of wardens, for tests
var _in := 0.0
var _clock := 0.0
var _level := 0.0
var _pitch := 1.0
var _at := Vector3.ZERO
var _watched: Dictionary = {} ## warden: when its eyes were last on the coat
var _arms: Dictionary = {} ## wardens with a bucket up


func clear() -> void:
	_watched.clear()
	_arms.clear()
	_level = 0.0


func advance(dt: float, crowd: Variant, alarm: int) -> void:
	_clock += dt
	if not is_instance_valid(crowd) or not (crowd as Node).is_inside_tree():
		clear()
	else:
		for n: Variant in crowd.get("wardens"):
			if is_instance_valid(n):
				_bucket(n)
		_in -= dt
		if _in <= 0.0:
			_in = LOOK_EVERY
			_eyes(crowd.get("people"), alarm)
	pool.loop("stare", "stare_loop", _level, _at if _level > 0.0 else null, _pitch, &"Sfx", 0.35)


func _bucket(w: Node3D) -> void:
	var up: bool = w.get("gesture") == &"throw"
	if up and not _arms.has(w):
		raised += 1
		pool.at("bucket_raise", w.global_position + Vector3.UP * 1.4, 3.0, 1.0, &"Sfx", -1, "bucket")
	if up:
		_arms[w] = true
	else:
		_arms.erase(w)


func _eyes(people: Array, alarm: int) -> void:
	var most := 0.0
	var who: Node3D
	for n: Variant in people:
		if not is_instance_valid(n):
			continue
		var v: Variant = n.get("attention")
		if not v is float or v <= 0.05:
			continue
		var boss: bool = n.is_in_group(&"warden")
		if boss:
			if alarm < HUNT and _clock - float(_watched.get(n, -99.0)) > FORGET:
				looks += 1
				pool.at("warden_look", n.global_position + Vector3.UP * 1.6, 5.0, 1.0, &"Sfx", -1, "look")
			_watched[n] = _clock
		var much: float = v + (0.05 if boss else 0.0) # of two alike the warden is the one to know about
		if much > most:
			most = much
			who = n
			_pitch = 1.0 + 0.5 * clampf(v, 0.0, 1.0)
	for n: Variant in _watched.keys():
		if not is_instance_valid(n):
			_watched.erase(n)
	if who == null or alarm >= HUNT or most < FAINT:
		_level = 0.0
		return
	_level = lerpf(0.25, 1.0, clampf(most, 0.0, 1.0))
	_at = who.global_position + Vector3.UP * 1.6
