class_name CityDomeDress
extends RefCounted
## Dresses the Red Dome: the portal, the hall under the stair, the portrait and
## chandeliers of the Purple Room, and the inlaid ring of the four quarters.
## All of it goes into the merged shell. Facets as in CityDome, 15 degrees each.

const STONE := Color(0.93, 0.89, 0.8)
const GILT := Color("d8ac52")
const DARK := Color(0.3, 0.2, 0.15)
const SIGNS := [Dye.YELLOW, Dye.GREEN, Dye.BLUE, Dye.RED] ## from the south, turning east

static var m: CityLandmarks


static func build(o: Transform3D, city: City, props: CityProps) -> void:
	m = CityLandmarks.new()
	m.city = city
	m.shell = city.shell
	m.props = props
	m.solids = props.solids
	_portal(o)
	_ring(o)
	_hall(o)
	_room(o * Transform3D(Basis(), Vector3(0, CityDome.H1, 0)))
	m = null


## A frame on the wall of facet k looking inwards, or outwards.
static func _wall(o: Transform3D, k: float, r: float, y: float, inward := true) -> Transform3D:
	return o * Transform3D(Basis(Vector3.UP, deg_to_rad(15.0 * k + (180.0 if inward else 0.0))), CityDome.at_facet(k, r, y))


static func _portal(o: Transform3D) -> void:
	var f := o * Transform3D(Basis(), Vector3(0, 0, 8.95))
	m.ink(f.origin, CityShell.STONE, STONE)
	m.arch(f, 4.9, 4.5, 0.95, 2.3, 2.35)
	for x: float in [-2.0, 2.0]:
		var c := f * Transform3D(Basis(), Vector3(x, 0, 0.78))
		m.block(c, Vector3(0.85, 0.55, 0.62))
		m.column(c * Transform3D(Basis(), Vector3(0, 0.55, 0)), 3.6, 0.23)
	m.block(f * Transform3D(Basis(), Vector3(0, 4.15, 0.35)), Vector3(5.3, 0.55, 1.65))
	m.ink(f.origin, CityShell.FRIEZE, Dye.color(Dye.PURPLE), 0.0, Dye.PURPLE)
	m._face(f, -2.55, 2.55, 4.2, 4.62, 1.185)
	# pediment, with the four signs in a gilt round
	m.ink(f.origin, CityShell.STONE, STONE)
	var y := 4.7
	for s: float in [1.0, -1.0]:
		var z := 0.35 + s * 0.82
		var a := f * Vector3(-2.75 * s, y, z)
		var b := f * Vector3(2.75 * s, y, z)
		var t := f * Vector3(0, y + 1.35, z)
		m.shell.tri(a, b, t, Vector2(-2.75, 0), Vector2(2.75, 0), Vector2(0, 1.35))
		var slope := atan2(1.35, 2.75)
		var g := f * Transform3D(Basis(Vector3.BACK, slope * s), Vector3(-1.375 * s, y + 0.675, 0.35))
		m.shell.box(g, Vector3(-1.62, 0.0, -0.95), Vector3(1.62, 0.16, 0.95), true)
	var pts := PackedVector3Array()
	for z: float in [-0.6, 1.3]:
		for p: Vector2 in [Vector2(-2.85, y), Vector2(2.85, y), Vector2(0, y + 1.5)]:
			pts.append(Vector3(p.x, p.y, z))
	m.solids.hull(f, pts, &"stone")
	var face := f * Transform3D(Basis(), Vector3(0, y + 0.55, 1.19))
	m.ink(f.origin, CityShell.BRASS, GILT)
	m.disc(face, 0.42)
	for i in 4:
		m.ink(f.origin, CityShell.PAINT, Dye.color(SIGNS[i]))
		var a0 := i * PI * 0.5
		var n := 6
		for j in n:
			var a := a0 + PI * 0.5 * j / n
			var b := a0 + PI * 0.5 * (j + 1) / n
			m.shell.tri(face * Vector3(0, 0, 0.012), face * Vector3(cos(a) * 0.35, sin(a) * 0.35, 0.012), face * Vector3(cos(b) * 0.35, sin(b) * 0.35, 0.012), Vector2.ZERO, Vector2(cos(a), sin(a)), Vector2(cos(b), sin(b)))
	# two leaves standing open against the inside wall
	for s: float in [-1.0, 1.0]:
		var leaf := o * Transform3D(Basis(Vector3.UP, s * 1.12), Vector3(s * 0.98, 0.04, 8.1))
		m.ink(leaf.origin, CityShell.PAINT, Color("5b2c8c"))
		m.shell.box(leaf, Vector3(-0.95 if s > 0 else 0.0, 0, -0.04), Vector3(0.0 if s > 0 else 0.95, 3.1, 0.04), true)
		m.ink(leaf.origin, CityShell.BRASS, GILT)
		for h: float in [0.35, 1.5, 2.65]:
			m.shell.box(leaf, Vector3(-0.95 if s > 0 else 0.0, h, -0.06), Vector3(0.0 if s > 0 else 0.95, h + 0.09, 0.06), true)


## Paving inlaid round the dome: each quarter's sign faces that quarter.
static func _ring(o: Transform3D) -> void:
	var n := 96
	for band: Array in [[14.1, 14.3, CityShell.STONE, false], [14.3, 15.1, CityShell.FRIEZE, true], [15.1, 15.3, CityShell.STONE, false]]:
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var at := o * Vector3(sin(a) * 14.7, 0, cos(a) * 14.7)
			# yellow lies south-east, green north-east, blue north-west, red south-west
			var dye: int = SIGNS[i * 4 / n]
			if band[3]:
				m.shell.aim(at, false)
				m.shell.ink(band[2], Dye.color(dye), 0.0, dye)
			else:
				m.shell.aim(at, false)
				m.shell.ink(band[2], Color(0.84, 0.8, 0.72))
			var y := 0.014
			var p := func(t: float, r: float) -> Vector3: return o * Vector3(sin(t) * r, y, cos(t) * r)
			m.shell.quad(p.call(a, band[1]), p.call(b, band[1]), p.call(b, band[0]), p.call(a, band[0]),
				Vector2(a * 14.7, 0), Vector2(b * 14.7, 0), Vector2(b * 14.7, band[1] - band[0]), Vector2(a * 14.7, band[1] - band[0]))


static func _hall(o: Transform3D) -> void:
	# columns carry the stair where it is high enough to walk under
	m.ink(o.origin, CityShell.SCREED, Color("8a4a58"))
	for k: float in [8.0, 9.75, 11.5, 13.25]:
		var under := CityDome.H1 * (k - CityDome.STAIR0) / (CityDome.STAIR1 - CityDome.STAIR0) - 0.5
		m.column(o * Transform3D(Basis(Vector3.UP, deg_to_rad(15.0 * k)), CityDome.at_facet(k, 6.95, 0.03)), under, 0.22)
	for k: float in [16.0, 17.0, 19.5, 22.0, 23.0]:
		m.column(_wall(o, k, 7.95, 0.03), 8.9, 0.2, false)
	# painted band and stone skirting, broken at the door
	for k in range(1, 24):
		var c := cos(deg_to_rad(7.5))
		var w := CityDome.R_IN * sin(deg_to_rad(7.5))
		var f := _wall(o, k, 0.0, 0.0)
		m.ink(o.origin, CityShell.STONE, STONE)
		m.shell.box(f, Vector3(-w, 0.03, -CityDome.R_IN * c), Vector3(w, 0.5, -CityDome.R_IN * c + 0.07))
		m.ink(o.origin, CityShell.FRIEZE, Dye.color(Dye.PURPLE), 0.0, Dye.PURPLE)
		m._face(f, -w, w, 7.6, 8.2, -CityDome.R_IN * c + 0.02)
	# the quarters' banners, hung apart from one another
	for i in 4:
		_banner(_wall(o, [16.5, 18.75, 20.25, 22.5][i], 7.84, 6.9), 1.15, 4.6, SIGNS[i])
	# a seal in the floor
	for e: Array in [[2.6, CityShell.STONE, STONE, 0], [2.4, CityShell.SCREED, Color("5b2c8c"), 0], [1.5, CityShell.STONE, STONE, 0]]:
		m.ink(o.origin, e[1], e[2])
		m.disc(o * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.034 + 0.003 * (2.6 - e[0]), 0)), e[0], 36)
	m.ink(o.origin, CityShell.BRASS, GILT)
	for i in 8:
		var a := TAU * i / 8
		var r := 1.4 if i % 2 == 0 else 0.8
		var tip := Vector3(sin(a) * r, 0.045, cos(a) * r)
		var side := Vector3(cos(a), 0, -sin(a)) * 0.2
		m.shell.tri(o * (Vector3(0, 0.045, 0) - side), o * (Vector3(0, 0.045, 0) + side), o * tip, Vector2.ZERO, Vector2(0.4, 0), Vector2(0.2, r))
		m.shell.tri(o * (Vector3(0, 0.045, 0) + side), o * (Vector3(0, 0.045, 0) - side), o * tip, Vector2.ZERO, Vector2(0.4, 0), Vector2(0.2, r))
	_chandelier(o * Transform3D(Basis(), Vector3(0, 6.2, 0)), 1.5, 3.1, 10)


static func _banner(f: Transform3D, w: float, h: float, dye: int) -> void:
	m.ink(f.origin, CityShell.BRASS, GILT)
	m.shell.box(f, Vector3(-w * 0.5 - 0.12, 0, -0.04), Vector3(w * 0.5 + 0.12, 0.07, 0.04), true)
	m.ink(f.origin, CityShell.FRIEZE, Dye.color(dye), 0.0, dye)
	var n := 8
	for i in n: # soft folds, and a forked tail
		var a := -w * 0.5 + w * i / n
		var b := -w * 0.5 + w * (i + 1) / n
		var za := 0.05 * sin(i * 1.7)
		var zb := 0.05 * sin((i + 1) * 1.7)
		var ya := -h + 0.45 * (1.0 - absf(a) / (w * 0.5))
		var yb := -h + 0.45 * (1.0 - absf(b) / (w * 0.5))
		m.shell.quad(f * Vector3(a, ya, za), f * Vector3(b, yb, zb), f * Vector3(b, 0, zb * 0.3), f * Vector3(a, 0, za * 0.3), Vector2(a, ya), Vector2(b, yb), Vector2(b, 0), Vector2(a, 0))


static func _chandelier(f: Transform3D, r: float, drop: float, lamps: int) -> void:
	m.ink(f.origin, CityShell.BRASS, GILT)
	m.shell.box(f, Vector3(-0.025, 0.1, -0.025), Vector3(0.025, drop, 0.025))
	m.lathe(f, PackedVector2Array([Vector2(0, -0.28), Vector2(0.12, -0.2), Vector2(0.2, 0), Vector2(0.1, 0.2), Vector2(0.03, 0.5)]), 10)
	m.lathe(f, PackedVector2Array([Vector2(r, 0.0), Vector2(r + 0.05, 0.05), Vector2(r, 0.1), Vector2(r - 0.05, 0.05), Vector2(r, 0.0)]), 28)
	for i in 4:
		var g := f * Transform3D(Basis(Vector3.UP, PI * 0.25 * i), Vector3.ZERO)
		m.shell.box(g, Vector3(-r, 0.03, -0.025), Vector3(r, 0.075, 0.025), true)
	for i in lamps:
		var a := TAU * i / lamps
		var c := f * Transform3D(Basis(), Vector3(sin(a) * r, 0.1, cos(a) * r))
		m.ink(f.origin, CityShell.LINEN, Color(0.95, 0.9, 0.78))
		m.shell.box(c, Vector3(-0.03, 0, -0.03), Vector3(0.03, 0.17, 0.03))
		m.ink(f.origin, CityShell.LAMP, Color(1.0, 0.86, 0.6))
		m.lathe(c, PackedVector2Array([Vector2(0.0, 0.17), Vector2(0.032, 0.21), Vector2(0.0, 0.3)]), 6)


static func _room(up: Transform3D) -> void:
	_chandelier(up * Transform3D(Basis(), Vector3(0, 3.35, 0)), 1.9, 2.2, 14)
	var w := CityDome.R_IN * sin(deg_to_rad(7.5))
	var z := -CityDome.R_IN * cos(deg_to_rad(7.5)) + 0.02
	for k in 24:
		m.ink(up.origin, CityShell.FRIEZE, Dye.color(Dye.PURPLE).lightened(0.12), 0.0, Dye.PURPLE)
		m._face(_wall(up, k, 0.0, 0.0), -w, w, 4.9, 5.4, z)
	# The Chancellor, by a painter who was paid by the yard.
	var f := _wall(up, 16.0, 8.02, 0.95)
	m.ink(up.origin, CityShell.BRASS, GILT)
	for e: Array in [[-0.82, -0.68, 0.0, 2.5], [0.68, 0.82, 0.0, 2.5], [-0.82, 0.82, 0.0, 0.14], [-0.82, 0.82, 2.36, 2.5]]:
		m.shell.box(f, Vector3(e[0], e[2], -0.05), Vector3(e[1], e[3], 0.09), true)
	_paint(f, Color("3b3327"), [Vector2(-0.7, 0.1), Vector2(0.7, 0.1), Vector2(0.7, 2.4), Vector2(-0.7, 2.4)], 0.0)
	_paint(f, Color("6e5a3c"), [Vector2(-0.7, 0.1), Vector2(0.7, 0.1), Vector2(0.7, 0.62), Vector2(-0.7, 0.5)], 0.004)
	_paint(f, Color("4a2378"), [Vector2(-0.56, 0.1), Vector2(0.56, 0.1), Vector2(0.44, 1.2), Vector2(0.2, 1.56), Vector2(-0.2, 1.56), Vector2(-0.44, 1.2)], 0.008)
	_paint(f, Color("6d3aa6"), [Vector2(-0.12, 0.1), Vector2(0.34, 0.1), Vector2(0.12, 1.5), Vector2(-0.08, 1.5)], 0.012)
	_paint(f, Color("ece2cc"), [Vector2(-0.2, 1.46), Vector2(0.0, 1.3), Vector2(0.2, 1.46), Vector2(0.14, 1.62), Vector2(-0.14, 1.62)], 0.016)
	_paint(f, Color("b98a6c"), _oval(Vector2(0, 1.84), 0.17, 0.24), 0.02)
	_paint(f, Color("8f6650"), [Vector2(0.0, 1.76), Vector2(0.07, 1.77), Vector2(0.02, 1.9)], 0.024)
	_paint(f, Color("d9d4c8"), _oval(Vector2(0, 1.62), 0.1, 0.1), 0.024)
	_paint(f, Color("2a1640"), [Vector2(-0.2, 1.95), Vector2(0.2, 1.95), Vector2(0.25, 2.16), Vector2(-0.25, 2.16)], 0.026)
	for x: float in [-0.07, 0.07]:
		_paint(f, Color("20160f"), _oval(Vector2(x, 1.87), 0.022, 0.014), 0.028)
	_paint(f, Color("d8ac52"), _oval(Vector2(0, 1.2), 0.07, 0.07), 0.024)
	_paint(f, Color("f0e8d6"), [Vector2(0.3, 0.72), Vector2(0.56, 0.78), Vector2(0.52, 0.96), Vector2(0.26, 0.9)], 0.024)


static func _paint(f: Transform3D, c: Color, pts: Array, z: float) -> void:
	m.ink(f.origin, CityShell.PLAIN, c)
	for i in range(1, pts.size() - 1):
		m.shell.tri(f * _at(pts[0], z), f * _at(pts[i], z), f * _at(pts[i + 1], z), pts[0], pts[i], pts[i + 1])


static func _at(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z + 0.01)


static func _oval(c: Vector2, rx: float, ry: float) -> Array:
	var out := []
	for i in 14:
		out.append(c + Vector2(cos(TAU * i / 14) * rx, sin(TAU * i / 14) * ry))
	return out


# --- the square ---------------------------------------------------------------

## Pillars where the avenues leave the square, and the old stone by the fountain.
static func square(city: City, props: CityProps) -> void:
	m = CityLandmarks.new()
	m.city = city
	m.shell = city.shell
	m.props = props
	m.solids = props.solids
	for e: Array in [[23.0, 6.0, Dye.YELLOW], [23.0, -6.0, Dye.GREEN], [6.0, 27.0, Dye.YELLOW], [-6.0, 27.0, Dye.RED], [-27.2, 7.0, Dye.RED], [-27.2, -7.0, Dye.BLUE], [-7.0, -23.4, Dye.BLUE], [7.0, -23.4, Dye.GREEN]]:
		_pillar(CityLandmarks.frame(Vector3(e[0], 0, e[1])), e[2])
	_old_stone(CityLandmarks.frame(Vector3(16.6, 0, -2.1), 0.0))
	m = null


static func _pillar(f: Transform3D, dye: int) -> void:
	m.ink(f.origin, CityShell.STONE, STONE)
	m.block(f, Vector3(1.3, 0.4, 1.3))
	m.block(f * Transform3D(Basis(), Vector3(0, 0.4, 0)), Vector3(0.9, 3.3, 0.9))
	m.block(f * Transform3D(Basis(), Vector3(0, 3.7, 0)), Vector3(1.2, 0.22, 1.2))
	m.ink(f.origin, CityShell.FRIEZE, Dye.color(dye), 0.0, dye)
	for i in 4:
		var g := f * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		m._face(g, -0.33, 0.33, 1.0, 3.3, 0.465)
	m.cap(f * Transform3D(Basis(), Vector3(0, 3.92, 0)), 0.68, 0.68, 0.7, dye)
	m.ink(f.origin, CityShell.BRASS, GILT)
	m.lathe(f * Transform3D(Basis(), Vector3(0, 4.5, 0)), PackedVector2Array([Vector2(0.05, 0), Vector2(0.06, 0.15), Vector2(0.2, 0.3), Vector2(0.24, 0.45), Vector2(0.17, 0.62), Vector2(0, 0.7)]), 12)


## The selvedge stone: older than the dome, and its cloth has no colour.
static func _old_stone(f: Transform3D) -> void:
	m.ink(f.origin, CityShell.STONE, Color(0.74, 0.72, 0.66))
	m.block(f, Vector3(1.3, 0.22, 0.75))
	m.block(f * Transform3D(Basis(), Vector3(0, 0.22, 0)), Vector3(0.95, 1.25, 0.34))
	m.lathe(f * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.47, -0.17)), PackedVector2Array([Vector2(0, 0), Vector2(0.475, 0), Vector2(0.475, 0.34), Vector2(0, 0.34)]), 20)
	m.ink(f.origin, CityShell.LINEN, Color(0.9, 0.86, 0.76))
	for s: float in [1.0, -1.0]:
		m._face(f * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO), -0.34, 0.34, 1.12, 1.6, 0.178)
	m.ink(f.origin, CityShell.PLAIN, Color("4a453c"))
	for i in 5:
		m._face(f, -0.34, 0.34 - 0.12 * (i % 3), 0.98 - i * 0.13, 1.01 - i * 0.13, 0.176)
