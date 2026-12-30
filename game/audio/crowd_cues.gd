class_name CrowdCues
extends RefCounted
## The people round the player as sound: feet, boots that can be heard coming, the
## murmur of a street, a gasp when it sees a coat change, water thrown and landing.

const EAR := 24.0
const BOOTS := 36.0
const FEET := 5 ## neighbours whose steps are heard, the nearest ones
const LOOK_EVERY := 0.2
const FULL := 14.0 ## people close by for a full murmur
const STRIDE := {"walk": 0.72, "run": 1.15}

var pool: SoundPool
var hub := Vector3.ZERO ## middle of the people nearby
var near := 0.0 ## how many there are, the close ones counting for more
var steps := 0 ## for tests
var _crowd: Node
var _look := 0.0
var _feet: Dictionary = {} ## person: [last position, metres since the last step, warden]


func enter(crowd: Node) -> void:
	if crowd == _crowd:
		return
	_crowd = crowd
	_feet.clear()
	if crowd.has_signal(&"splashed") and not crowd.is_connected(&"splashed", _on_splashed):
		crowd.connect(&"splashed", _on_splashed)


func here() -> bool:
	return is_instance_valid(_crowd) and _crowd.is_inside_tree()


func advance(dt: float, ear: Vector3, alarm: int) -> void:
	if not here():
		_crowd = null
		_feet.clear()
		near = 0.0
	else:
		_look -= dt
		if _look <= 0.0:
			_look = LOOK_EVERY
			_choose(ear)
		_walk(dt)
	var full := clampf(near / FULL, 0.0, 1.0)
	var at := ear.lerp(hub, 0.7) if near > 0.0 else ear
	pool.loop("murmur", "murmur_loop", full * (0.25 if alarm >= 2 else 0.85), at, 1.0, &"Ambience", 1.6)
	pool.loop("murmur_tense", "murmur_tense_loop", full * [0.0, 0.45, 1.0, 1.0][clampi(alarm, 0, 3)], at, 1.0, &"Ambience", 1.0)


## A breath from the people who saw it.
func gasp(at: Vector3) -> void:
	pool.at("crowd_gasp", at + Vector3.UP * 1.5, 0.0, 1.0, &"Voice", -1, "voice")


func cheer(at: Vector3) -> void:
	pool.at("crowd_cheer", at + Vector3.UP * 1.5, 0.0, 1.0, &"Voice", -1, "shout")


func bucket(b: Node3D) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		pool.at("bucket_throw", b.global_position, 0.0, 1.0, &"Sfx", -1, "bucket")


func _choose(ear: Vector3) -> void:
	near = 0.0
	hub = Vector3.ZERO
	var folk: Array = []
	var keep := {}
	for n: Node3D in _crowd.get("people"):
		if not is_instance_valid(n):
			continue
		var d := n.global_position.distance_to(ear)
		var boots := n.is_in_group(&"warden")
		if boots and d < BOOTS:
			keep[n] = _feet.get(n, [n.global_position, 0.0, true])
		elif not boots and d < EAR:
			folk.append([d, n])
			var w := 1.0 - d / EAR
			near += w * 1.5
			hub += n.global_position * w * 1.5
	if near > 0.0:
		hub = hub / near + Vector3.UP * 1.5
	folk.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in folk.slice(0, FEET):
		keep[e[1]] = _feet.get(e[1], [(e[1] as Node3D).global_position, 0.0, false])
	_feet = keep


func _walk(dt: float) -> void:
	for n: Variant in _feet:
		if not is_instance_valid(n):
			continue
		var f: Array = _feet[n]
		var at := (n as Node3D).global_position
		var gone := Vector2(at.x - f[0].x, at.z - f[0].z).length()
		f[0] = at
		if gone > 1.5: # moved by the crowd, not on foot
			continue
		var run := gone / maxf(dt, 0.0001) > 2.6
		f[1] += gone
		if f[1] < float(STRIDE.run if run else STRIDE.walk):
			continue
		f[1] = 0.0
		steps += 1
		var ground := "tile" if n.get("on_roof") == true else "stone"
		var sound := "step_%s_%s" % [ground, "run" if run else "walk"]
		if f[2]:
			pool.at(sound, at, 1.0 if run else -5.0, 0.82, &"Sfx", -1, "boots")
		else:
			pool.at(sound, at, -6.0 if run else -11.0)


func _on_splashed(pos: Vector3, hit: bool) -> void:
	if not hit: # a hit empties the coat, which has its own splash
		pool.at("land_water", pos, 0.0, 1.0, &"Sfx", -1, "bucket")
