class_name CrowdKnots
extends RefCounted
## Where the bystanders of a CrowdMass stand: knots of two to five from one
## quarter, never in anything solid and never on each other.

const GAP := 0.8 ## between two people of a knot
const KNOT_GAP := 1.9 ## between a new knot and everybody else
const CELL := 2.0
const OFF_STREET := 14.0

var mass: CrowdMass
var middle := Vector3.INF ## of the knot being filled
var quarter := 0 ## its people's
var _left := 0
var _centre := Vector3.ZERO
var _radius := 0.0
var _quarters: Array = []
var _homes: Dictionary = {} ## cell -> Array of places taken
var _rng: RandomNumberGenerator


func _init(owner_mass: CrowdMass, rng: RandomNumberGenerator) -> void:
	mass = owner_mass
	_rng = rng


func begin(centre: Vector3, radius: float, quarters: Array) -> void:
	_centre = centre
	_radius = radius
	_quarters = quarters.duplicate() if not quarters.is_empty() else [Quarter.YELLOW, Quarter.RED, Quarter.BLUE, Quarter.GREEN]
	clear()


func clear() -> void:
	_left = 0
	_homes.clear()


## The next place of the knot being filled, or of a new one; INF if none was found.
func find(tries: int) -> Vector3:
	for attempt in tries:
		var p: Vector3
		var a := _rng.randf() * TAU
		if _left > 0:
			p = middle + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(GAP * 0.7, 1.35)
			if _rng.randf() < 0.12:
				_left = 0 ## no more room here
			if _taken(p, GAP):
				continue
		else:
			p = _centre + Vector3(cos(a), 0, sin(a)) * _radius * pow(_rng.randf(), 0.62)
			if _taken(p, KNOT_GAP if attempt < 40 else GAP * 1.3):
				continue
		var floor_y := _stand(p)
		if is_nan(floor_y):
			continue
		p.y = floor_y
		if _left > 0:
			_left -= 1
		else:
			middle = p
			_left = _rng.randi_range(1, 4)
			quarter = _quarters[_rng.randi_range(0, _quarters.size() - 1)]
		book(p)
		return p
	return Vector3.INF


func book(p: Vector3) -> void:
	var c := _cell(p)
	if not _homes.has(c):
		_homes[c] = []
	_homes[c].append(p)


func unbook(p: Vector3) -> void:
	_homes.get(_cell(p), []).erase(p)


## Height of the ground at p if a person can stand there and get there; NAN otherwise.
func _stand(p: Vector3) -> float:
	var crowd := mass.crowd
	if _flat(p - _centre) > _radius:
		return NAN
	for k: Array in mass.keep_clear:
		if _flat(p - k[0]) < float(k[1]):
			return NAN
	if Game.city and Game.city.has_method(&"occupied") and Game.city.call(&"occupied", Vector3(p.x, 0.5, p.z), 0.4):
		return NAN
	var hit := crowd.ray(Vector3(p.x, _centre.y + 2.2, p.z), Vector3(p.x, _centre.y - 1.0, p.z), Npc.MASK_SOLID)
	if hit.is_empty() or hit.normal.y < 0.9 or absf(hit.position.y - _centre.y) > 0.35:
		return NAN
	if not crowd.refill.is_free(hit.position):
		return NAN
	for n in crowd.people:
		if n.position.distance_squared_to(hit.position) < 0.8:
			return NAN
	var near := crowd.graph.nearest_on(hit.position)
	if near.dist > OFF_STREET or not crowd.is_clear(near.pos, hit.position):
		return NAN
	return hit.position.y


func _taken(p: Vector3, gap: float) -> bool:
	var c := _cell(p)
	for x in range(c.x - 1, c.x + 2):
		for z in range(c.y - 1, c.y + 2):
			for q: Vector3 in _homes.get(Vector2i(x, z), []):
				if _flat(q - p) < gap:
					return true
	return false


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
