class_name CrowdCues
extends RefCounted
## The people round the player as sound: feet, boots that can be heard coming, the
## murmur of a street, a gasp when it sees a coat change, water thrown and landing.
## A gathered square is one body: it hums, hushes for a letter and answers it.

const EAR := 24.0
const BOOTS := 36.0
const FEET := 5 ## neighbours whose steps are heard, the nearest ones
const LOOK_EVERY := 0.2
const AT_ONCE := 40 ## people looked at in one frame
const HANDS_EVERY := 0.03
const FULL := 14.0 ## people close by for a full murmur
const SQUARE := 32.0
const FEW := 15.0 ## gathered people within SQUARE at which the hum is first heard
const MANY := 90.0
const ASIDE := 9.0 ## metres from the ear at which a shuffle to one side is heard
const STRIDE := {"walk": 0.72, "run": 1.15}

var pool: SoundPool
var hub := Vector3.ZERO ## middle of the people nearby
var near := 0.0 ## how many there are, the close ones counting for more
var steps := 0 ## for tests
var gathered := 0.0 ## 0..1, how full the square round the ear is
var heat := 0.0 ## 0..1, how far the square has come round
var hands := HandCues.new()
var parting := 0.0 ## 0..1, how many are stepping aside just now
var _stood: Dictionary = {} ## gathered person close by: where they stood at the last look
var _still := 0.0 ## seconds of quiet left while something is read
var _wet_at := -9.0
var _clock := 0.0
var _middle := Vector3.ZERO ## of the gathered
var _aside := Vector3.ZERO ## middle of those stepping aside
var _close: Array = [] ## people near enough to see their hands
var _wardens: Array = []
var _crowd: Node
var _look := 0.0
var _turn := false ## a look at the walkers, then one at the gathered
var _next := 0 ## person at whom the look now going on has arrived; what follows is what it found
var _sum := 0.0
var _mid := Vector3.ZERO
var _nearest: Array = [] ## [metres, person], FEET of them
var _found: Array = []
var _found_wardens: Array = []
var _hands_in := 0.0 ## seconds that the hands have not been looked at
var _feet: Dictionary = {} ## person: [last position, metres since the last step, warden]


func enter(crowd: Node) -> void:
	if crowd == _crowd:
		return
	_crowd = crowd
	_start_over()
	_feet.clear()
	hands.clear()
	heat = 0.0
	if crowd.has_signal(&"splashed") and not crowd.is_connected(&"splashed", _on_splashed):
		crowd.connect(&"splashed", _on_splashed)


func here() -> bool:
	return is_instance_valid(_crowd) and _crowd.is_inside_tree()


func city_folk() -> Node:
	return _crowd if here() else null


func advance(dt: float, ear: Vector3, alarm: int) -> void:
	_clock += dt
	_still -= dt
	hands.pool = pool
	if not here():
		_crowd = null
		_start_over()
		_feet.clear()
		_close.clear()
		_wardens.clear()
		near = 0.0
		gathered = 0.0
		parting = 0.0
		_stood.clear()
	else:
		_look -= dt
		if _next > 0:
			_choose(ear)
		elif _look <= 0.0:
			_look = LOOK_EVERY * 0.5
			_turn = not _turn
			if _turn:
				_choose(ear)
			else:
				_count_square(ear)
		_walk(dt)
	_hands_in += dt
	if _hands_in >= HANDS_EVERY:
		hands.advance(_hands_in, _close, _wardens)
		_hands_in = 0.0
	var full := clampf(near / FULL, 0.0, 1.0)
	var at := ear.lerp(hub, 0.7) if near > 0.0 else ear
	var hushed := _still > 0.0
	var quick := 0.6 if hushed else 1.6
	var talk := 0.2 if hushed else 1.0
	pool.loop("murmur", "murmur_loop", talk * full * (0.25 if alarm >= 2 else 0.85), at, 1.0, &"Ambience", quick)
	pool.loop("murmur_tense", "murmur_tense_loop", talk * full * [0.0, 0.45, 1.0, 1.0][clampi(alarm, 0, 3)], at, 1.0, &"Ambience", minf(quick, 1.0))
	pool.loop("square", "square_loop", (0.1 if hushed else 0.4 + 0.6 * heat) * gathered, ear.lerp(_middle, 0.5) if gathered > 0.0 else ear, 1.0, &"Ambience", quick)
	pool.loop("part", "part_loop", 1.4 * parting, ear.lerp(_aside, 0.7) if parting > 0.0 else ear, 1.0, &"Sfx", 0.2)


## A breath from the people who saw it.
func gasp(at: Vector3) -> void:
	pool.at("crowd_gasp", at + Vector3.UP * 1.5, 0.0, 1.0, &"Voice", -1, "voice")


## `joined` quarters have heard their letter; at four the whole square answers.
func cheer(at: Vector3, joined := 1) -> void:
	heat = maxf(heat, joined / 4.0)
	_still = 0.0
	var all := joined >= 4 and gathered > 0.0
	pool.at("crowd_cheer_all" if all else "crowd_cheer", (_middle if all else at) + Vector3.UP * 1.5, -5.0 if all else -8.5 + 1.5 * joined, 1.0, &"Voice", -1, "square" if all else "shout")


## Somebody is about to read aloud: people stop talking to listen.
func hush(seconds: float) -> void:
	if _still <= 0.0 and gathered > 0.25:
		pool.at("crowd_hush", _middle + Vector3.UP * 1.5, -14.0, 1.0, &"Voice", -1, "square")
	_still = maxf(_still, seconds)


## The square did not like that, or liked it very much.
func stir() -> void:
	if gathered > 0.25 and _still <= 0.0:
		pool.at("crowd_swell", _middle + Vector3.UP * 1.5, -30.0 + 8.0 * heat, 1.0, &"Voice", -1, "square")


func bucket(b: Node3D) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		pool.at("bucket_throw", b.global_position, 0.0, 1.0, &"Sfx", -1, "bucket")


## Goes through the people AT_ONCE a frame, then puts what it found to use.
func _choose(ear: Vector3) -> void:
	var people: Array = _crowd.get("people")
	var end := mini(_next + AT_ONCE, people.size())
	for i in range(_next, end):
		var n: Variant = people[i]
		if not is_instance_valid(n):
			continue
		var at: Vector3 = n.global_position
		var d := at.distance_to(ear)
		if d >= BOOTS:
			continue
		if n.is_in_group(&"warden"):
			_found_wardens.append(n)
		elif d < EAR:
			var w := (1.0 - d / EAR) * 1.5
			_sum += w
			_mid += at * w
			if d < HandCues.NEAR:
				_found.append(n)
			var k := _nearest.size()
			while k > 0 and _nearest[k - 1][0] > d:
				k -= 1
			if k < FEET:
				_nearest.insert(k, [d, n])
				_nearest.resize(mini(_nearest.size(), FEET))
	_next = end
	if end < people.size():
		return
	near = _sum
	hub = _mid / _sum + Vector3.UP * 1.5 if _sum > 0.0 else Vector3.ZERO
	var keep := {}
	for n: Variant in _found_wardens:
		if is_instance_valid(n):
			keep[n] = _feet.get(n, [n.global_position, 0.0, true])
	for e: Array in _nearest:
		if is_instance_valid(e[1]):
			keep[e[1]] = _feet.get(e[1], [e[1].global_position, 0.0, false])
	_feet = keep
	_wardens = _found_wardens
	_close = _found
	_start_over()


func _start_over() -> void:
	_next = 0
	_sum = 0.0
	_mid = Vector3.ZERO
	_nearest = []
	_found = []
	_found_wardens = []


## Those gathered have no body of their own; CrowdMass keeps them.
func _count_square(ear: Vector3) -> void:
	var mass: Variant = _crowd.get("mass")
	var sum := 0.0
	var mid := Vector3.ZERO
	var stood := {}
	var moved := 0.0
	var where := Vector3.ZERO
	if mass is Object:
		for b: Object in mass.get("people"):
			var p: Vector3 = b.get("pos")
			var w := clampf(2.0 - 2.0 * p.distance_to(ear) / SQUARE, 0.0, 1.0)
			sum += w
			mid += p * w
			if p.distance_to(ear) < ASIDE:
				stood[b] = p
				var gone: float = p.distance_to(_stood[b]) if _stood.has(b) else 0.0
				if gone > 0.06 and gone < 2.0:
					moved += 1.0
					where += p
	_stood = stood
	parting = clampf(moved / 5.0, 0.0, 1.0)
	if moved > 0.0:
		_aside = where / moved + Vector3.UP
	if sum > 0.0:
		_middle = mid / sum + Vector3.UP * 1.5
	gathered = smoothstep(FEW, MANY, sum)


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
			pool.at(sound, at, 0.0 if run else -4.0, 1.0, &"Sfx", -1, "feet")


func _on_splashed(pos: Vector3, hit: bool) -> void:
	_wet_at = _clock
	pool.at("bucket_hit" if hit else "bucket_land", pos, 0.0, 1.0, &"Sfx", -1, "bucket")


## A bucket has just been emptied over somebody.
func just_soaked() -> bool:
	return _clock - _wet_at < 0.3
