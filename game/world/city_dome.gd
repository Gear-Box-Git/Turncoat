class_name CityDome
extends RefCounted
## The Red Dome: places the landmark pieces and their colliders.
## Numbers match tools/city/kit_landmark.py (24 facets, 15 degrees each).

const R_OUT := 8.6
const R_IN := 8.2
const H1 := 9.6
const H2 := 15.2
const DOOR_LOW := [0]
const DOOR_HIGH := [3, 15]
const HOLE := [11, 12, 13, 14, 15]
const STAIR0 := 2.0
const STAIR1 := 14.5


static func at_facet(k: float, r: float, y: float) -> Vector3:
	var a := deg_to_rad(15.0 * k)
	return Vector3(sin(a) * r, y, cos(a) * r)


static func build(at: Vector3, batch: CityBatch, solids: CitySolids, markers: Dictionary) -> void:
	var o := Transform3D(Basis(), at)
	var red := CityPalette.custom(Color.WHITE, 0.37)
	for p: StringName in [&"drum", &"stair"]:
		batch.put(p, o, red)
	batch.put(&"dome", o * Transform3D(Basis(), Vector3(0, H2, 0)), red)
	for k: int in [3, 9, 15, 21]:
		var t := o * Transform3D(Basis(), at_facet(k, 11.35, 0))
		batch.put(&"dome_tower", t, red)
		var c := CylinderShape3D.new()
		c.radius = 1.5
		c.height = 18.5
		solids.add(t * Transform3D(Basis(), Vector3(0, 9.25, 0)), c, &"stone")
		for y: float in [4.2, 9.6, 14.2, 18.3]:
			var ring := CylinderShape3D.new()
			ring.radius = 1.7 if y < 18.0 else 2.0
			ring.height = 0.2
			solids.add(t * Transform3D(Basis(), Vector3(0, y, 0)), ring, &"stone")
	var mid := (R_OUT + R_IN) * 0.5
	var w := 2.0 * R_OUT * sin(deg_to_rad(7.5)) + 0.02
	for k in 24:
		var bs := Basis(Vector3.UP, deg_to_rad(15.0 * k))
		var c := cos(deg_to_rad(7.5))
		_facet(solids, o, bs, mid * c, w, 0.0, H1, 0.95 if k in DOOR_LOW else 0.0, 3.2)
		_facet(solids, o, bs, mid * c, w, H1, H2 - H1, 0.65 if k in DOOR_HIGH else 0.0, 2.5)
		# balcony, its rail, and the mouldings
		solids.box(o * Transform3D(bs, bs * Vector3(0, H1 - 0.15, R_OUT + 0.62)), Vector3(2.75, 0.3, 1.6), &"stone")
		if k % 6 != 3:
			solids.box(o * Transform3D(bs, bs * Vector3(0, H1 + 0.37, R_OUT + 1.3)), Vector3(2.7, 0.75, 0.2), &"stone")
		for m: Vector2 in [Vector2(3.35, 0.22), Vector2(6.7, 0.22), Vector2(H2 - 0.35, 0.5)]:
			solids.box(o * Transform3D(bs, bs * Vector3(0, m.x + 0.1, R_OUT * c + m.y * 0.5)), Vector3(w + m.y * 0.26, 0.2, m.y), &"stone")
		# upper floor: full wedge, or only the room side of it over the stair
		var inner := 6.5 if k in HOLE else R_IN + 0.1
		var pts := PackedVector3Array()
		for y: float in [H1 - 0.3, H1]:
			pts.append(Vector3(0, y, 0))
			pts.append(at_facet(k - 0.5, inner, y))
			pts.append(at_facet(k + 0.5, inner, y))
		solids.hull(o, pts, &"stone")
		if k in HOLE and k != 15:
			solids.box(o * Transform3D(bs, bs * Vector3(0, H1 + 1.45, 6.53)), Vector3(1.75, 3.5, 0.16), &"stone")
	# landing
	var land := PackedVector3Array()
	for y: float in [H1 - 0.3, H1]:
		for k: float in [14.5, 15.0, 15.5]:
			land.append(at_facet(k, 6.4, y))
			land.append(at_facet(k, R_IN + 0.1, y))
	solids.hull(o, land, &"stone")
	# the stair is a smooth ramp underfoot
	var n := 25
	for i in n:
		var k0 := lerpf(STAIR0, STAIR1, float(i) / n)
		var k1 := lerpf(STAIR0, STAIR1, float(i + 1) / n)
		var y0 := H1 * i / n
		var y1 := H1 * (i + 1) / n
		var pts := PackedVector3Array()
		for e: float in [0.02, -0.4]:
			for r: float in [6.55, R_IN + 0.1]:
				pts.append(at_facet(k0, r, y0 + e))
				pts.append(at_facet(k1, r, y1 + e))
		solids.hull(o, pts, &"stone")
	# ceiling and dome
	var cap := CylinderShape3D.new()
	cap.radius = R_OUT
	cap.height = 0.2
	solids.add(o * Transform3D(Basis(), Vector3(0, H2 - 0.08, 0)), cap, &"stone")
	var shell := PackedVector3Array()
	for j in 9:
		var a := PI * 0.5 * j / 8.0
		for i in 24:
			shell.append(at_facet(i, maxf(0.75, (R_OUT + 0.1) * pow(cos(a), 0.96)), H2 + 9.1 * sin(a)))
	solids.hull(o, shell, &"tile")
	solids.box(o * Transform3D(Basis(), Vector3(0, H2 + 10.4, 0)), Vector3(1.7, 3.0, 1.7), &"stone")
	_furnish(o, batch, solids, markers)
	var city := solids.root as City
	if city != null:
		var props := CityProps.new(batch, solids)
		CityDomeDress.build(o, city, props)
		CityDomeDress.square(city, props)


static func _facet(solids: CitySolids, o: Transform3D, bs: Basis, r: float, w: float, y: float, h: float, door: float, top: float) -> void:
	var t := R_OUT - R_IN
	if door <= 0.0:
		solids.box(o * Transform3D(bs, bs * Vector3(0, y + h * 0.5, r)), Vector3(w, h, t), &"stone")
		return
	var s := w * 0.5 - door
	for e: float in [-1.0, 1.0]:
		solids.box(o * Transform3D(bs, bs * Vector3(e * (door + s * 0.5), y + h * 0.5, r)), Vector3(s, h, t), &"stone")
	solids.box(o * Transform3D(bs, bs * Vector3(0, y + top + (h - top) * 0.5, r)), Vector3(door * 2.0, h - top, t), &"stone")


static func _furnish(o: Transform3D, batch: CityBatch, solids: CitySolids, markers: Dictionary) -> void:
	var up := o * Transform3D(Basis(), Vector3(0, H1, 0))
	batch.put(&"table_round", up, Color(1, 1, 1, 0.4))
	var tc := CylinderShape3D.new()
	tc.radius = 2.3
	tc.height = 0.9
	solids.add(up * Transform3D(Basis(), Vector3(0, 0.45, 0)), tc, &"wood")
	batch.put(&"letter", up * Transform3D(Basis(Vector3.UP, 0.2), Vector3(-0.6, 0.9, 1.0)), Color(1, 1, 1, 0.5))
	for k: float in [2, 4, 6, 8, 10, 18, 20, 22, 0]: # the portrait has 16
		var a := deg_to_rad(15.0 * k + 180.0)
		batch.put(&"curtain", up * Transform3D(Basis(Vector3.UP, a), at_facet(k, 8.02, 0.55)), Color(1, 1, 1, k * 0.09))
	for k: float in [2, 6, 10, 18, 22]:
		batch.put(&"floor_lamp", up * Transform3D(Basis(), at_facet(k, 6.6 if k != 10 else 5.8, 0)), Color(1, 1, 1, 0.5))
		solids.box(up * Transform3D(Basis(), at_facet(k, 6.6 if k != 10 else 5.8, 0.9)), Vector3(0.2, 1.8, 0.2), &"metal")
	var put := func(id: String, p: Vector3, yaw: float) -> void:
		markers[id] = {"pos": o * p, "yaw": yaw}
	put.call("dome_door", at_facet(0, 10.4, 0), 0.0)
	put.call("dome_hall", Vector3(0, 0.05, 4), 0.0)
	put.call("dome_landing", at_facet(15, 7.4, H1), deg_to_rad(225.0))
	put.call("dome_balcony", at_facet(1, 9.3, H1), 0.0)
	put.call("dome_balcony_door", at_facet(3.0, 9.0, H1), deg_to_rad(45.0))
	put.call("purple_room", Vector3(-1.2, H1, 4.2), 0.0)
	put.call("purple_letter", Vector3(-0.6, H1 + 0.9, 1.0), 0.0)
	put.call("purple_guard", at_facet(4.6, 6.8, H1), deg_to_rad(69.0))
	for i in 5:
		put.call("purple_guest_%d" % i, at_facet(5 + i * 3.6, 3.2, H1), deg_to_rad(15.0 * (5 + i * 3.6)))
