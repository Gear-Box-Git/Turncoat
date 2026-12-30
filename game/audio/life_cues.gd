class_name LifeCues
extends RefCounted
## Small life of a city, from the `life` its layouts list: bees round the hives, a galley at work,
## nets that drip, loads that sway on their hoists. Gulls speak for themselves (small_life.gd).

const LOOK_EVERY := 0.25
const BEES := 14.0
const GALLEY := 26.0
const NETS := 11.0
const HOISTS := 26.0

var pool: SoundPool
var _at: Dictionary = {} ## kind: [[position, how many], ...]
var _look := 0.0
var _drip := 0.0
var _creak := 2.0


func enter(layouts: Array) -> void:
	_at.clear()
	for l: Dictionary in layouts:
		for e: Dictionary in l.get("life", []):
			if not _at.has(e.kind):
				_at[e.kind] = []
			_at[e.kind].append([e.at, int(e.get("n", 1))])


## `still`: reduced motion, so nothing drips or sways.
func advance(dt: float, ear: Vector3, raining: bool, wind: float, still: bool) -> void:
	_drip -= dt
	_creak -= dt
	_look -= dt
	if _look <= 0.0:
		_look = LOOK_EVERY
		var hive := _nearest("bee", ear, BEES)
		pool.loop("bees", "bee_loop", 0.0 if hive.is_empty() or raining else clampf(hive[1] / 6.0, 0.35, 1.0), hive[0] if hive else ear, 1.0, &"Ambience", 0.8)
		var stove := _nearest("smoke", ear, GALLEY)
		pool.loop("galley", "galley_loop", 0.0 if stove.is_empty() else 1.0, stove[0] if stove else ear, 1.0, &"Ambience", 0.8)
	if still:
		return
	if _drip <= 0.0:
		_drip = pool.rng.randf_range(0.35, 1.3)
		var net := _any("drip", ear, NETS)
		if net:
			pool.at("drip", net[0] + Vector3.DOWN * 0.5, -3.0, 0.9, &"Ambience")
	if _creak <= 0.0:
		_creak = pool.rng.randf_range(2.5, 6.0) * (1.4 - wind)
		var hoist := _any("hoist", ear, HOISTS)
		if hoist:
			pool.at("rope_creak", hoist[0], -9.0 + 9.0 * wind, 0.72, &"Ambience", -1, JobCues.CRANE)


## [position, how many], or empty.
func _nearest(kind: String, ear: Vector3, reach: float) -> Array:
	var best: Array = []
	var most := 0.0
	for e: Array in _at.get(kind, []):
		var near := (1.0 - ear.distance_to(e[0]) / reach) * minf(1.0, 0.4 + 0.1 * e[1]) # a hive beats two bees on a flower
		if near > most:
			most = near
			best = e
	return best


func _any(kind: String, ear: Vector3, reach: float) -> Array:
	var list: Array = _at.get(kind, [])
	for i in mini(4, list.size()):
		var e: Array = list[pool.rng.randi() % list.size()]
		if ear.distance_to(e[0]) < reach:
			return e
	return []
