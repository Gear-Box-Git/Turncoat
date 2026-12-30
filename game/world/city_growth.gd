class_name CityGrowth
extends RefCounted
## What time has planted on the houses: holes in old tiles where weeds have taken root, and ivy that has come
## over the eaves. Looks only. The ivy ends well above anybody's reach, for only trellis, net and ladder mean "climb".

const REACH := 3.3 ## metres of wall below the ivy
const LONG := 3.0 ## the ivy piece, from its top down
const UNDER := 0.42 ## it starts below the cornice
const TILES := 0.55 ## how many tiled roofs have a hole
const IVY := 0.42 ## how many houses have ivy on a corner

var city: City
var foot: CityFoot
var rng := RandomNumberGenerator.new()
var _climbs: Array[Vector3] = []


static func add(p_city: City, layouts: Array, p_foot: CityFoot) -> void:
	var n := CityGrowth.new()
	n.city = p_city
	n.foot = p_foot
	for l: Dictionary in layouts:
		for c: Dictionary in l.climbs:
			n._climbs.append(c.pos)
	for l: Dictionary in layouts:
		for b: Dictionary in l.buildings:
			if b.get("plain", false) or b.get("open", false):
				continue
			n.rng.seed = hash("growth%s%s" % [b.get("id", ""), b.pos])
			var roof := n.rng.randf()
			var wall := n.rng.randf()
			if roof < TILES and b.roof != "flat":
				n._hole(b)
			if wall < IVY:
				n._ivy(b)


## On the slope, clear of ridge and eave, and of the end where chimneys stand.
func _hole(b: Dictionary) -> void:
	var along_x: bool = b.roof == "gable_x"
	var half: float = (b.size.y if along_x else b.size.x) * 0.5
	var run: float = (b.size.x if along_x else b.size.y) * 0.5
	if half < 2.2 or run < 3.2:
		return
	var out := rng.randf_range(0.9, half - 0.8)
	var at := rng.randf_range(0.0, run - 2.3) * (1.0 if rng.randf() < 0.5 else -1.0)
	var side := PI if rng.randf() < 0.5 else 0.0
	for c: Vector2 in b.get("chimneys", []):
		var p := Basis(Vector3.UP, -side - (0.0 if along_x else PI * 0.5)) * Vector3(c.x, 0, c.y)
		if Vector2(p.x - at, p.z - out).length() < 1.3:
			return
	var turn := Basis(Vector3.UP, deg_to_rad(b.get("rot", 0.0)) + side + (0.0 if along_x else PI * 0.5))
	var y := CityBuilding.height(b) + (half - out) * CityBuilding.PITCH + 0.06
	var bs := turn * Basis(Vector3.RIGHT, atan(CityBuilding.PITCH))
	foot.plant(&"broken_tiles_b" if rng.randf() < 0.4 else &"broken_tiles_a", Transform3D(bs, Vector3(b.pos.x, y, b.pos.z) + turn * Vector3(at, 0, out)), rng.randf())


## Round one corner, on both walls that meet there.
func _ivy(b: Dictionary) -> void:
	var top := CityBuilding.height(b) - UNDER
	if top - LONG < REACH - 0.3:
		return
	var corner := rng.randi() % 4
	var turn := Basis(Vector3.UP, deg_to_rad(b.get("rot", 0.0)))
	for k in 2:
		var side := (corner + k) % 4
		var bs := turn * Basis(Vector3.UP, side * PI * 0.5)
		var out: float = (b.size.y if side % 2 == 0 else b.size.x) * 0.5
		var half: float = (b.size.x if side % 2 == 0 else b.size.y) * 0.5
		var hand := 1.0 if k == 0 else -1.0
		var p: Vector3 = b.pos + bs * Vector3((half - 0.42) * hand, 0, out)
		p.y = top
		var drop := minf(1.0, (top - REACH) / LONG) * (1.0 if k == 0 else rng.randf_range(0.6, 0.9))
		if city.occupied(Vector3(p.x, top - 1.0, p.z) + bs.z * 0.5) or _climbs.any(func(c: Vector3) -> bool: return Vector2(c.x - p.x, c.z - p.z).length() < 2.2):
			continue
		foot.plant(&"ivy_hang_r" if k == 0 else &"ivy_hang_l", Transform3D(bs.scaled_local(Vector3(1.0, drop, 1.0)), p), rng.randf())
