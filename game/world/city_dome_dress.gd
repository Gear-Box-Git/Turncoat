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
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.28
	# kerb stones, each cut and worn by itself; a few are lost
	for edge: float in [14.2, 15.2]:
		for i in 110:
			if rng.randf() < 0.13:
				continue
			var a := TAU * (i + 0.04) / 110
			var b := TAU * (i + 0.96) / 110
			var h := rng.randf_range(0.07, 0.11)
			m.shell.aim(o * Vector3(sin(a) * 14.7, 0, cos(a) * 14.7), false)
			m.shell.ink(CityShell.STONE, Color(0.72, 0.68, 0.6) * rng.randf_range(0.82, 1.08))
			_flat(o, a, b, edge - h, edge + h, 0.012)
	# paint, thin where the avenues cross it and gone in patches
	for i in 4:
		# yellow lies south-east, green north-east, blue north-west, red south-west
		var dye: int = SIGNS[i]
		var a0 := TAU * i / 4
		_worn(60, 4, rng, func(u: float, v: float) -> Vector3:
			var t := a0 + u * TAU / 4
			var r := lerpf(14.31, 15.09, v)
			return o * Vector3(sin(t) * r, 0.015, cos(t) * r),
			Vector2(TAU / 4 * 14.7, 0.78), func(u: float, _v: float, at: Vector3) -> float:
				return 0.62 - 0.4 * absf(u - 0.5) * 2.0 + 0.9 * noise.get_noise_2d(at.x, at.z), dye, false)


static func _flat(o: Transform3D, a: float, b: float, r0: float, r1: float, y: float) -> void:
	var p := func(t: float, r: float) -> Vector3: return o * Vector3(sin(t) * r, y, cos(t) * r)
	m.shell.quad(p.call(a, r1), p.call(b, r1), p.call(b, r0), p.call(a, r0),
		Vector2(a * 14.7, 0), Vector2(b * 14.7, 0), Vector2(b * 14.7, r1 - r0), Vector2(a * 14.7, r1 - r0))


## Old paint: a sheet of small uneven pieces over the stone. `place` maps u, v (0 to 1) to a
## point and `left` says how much paint is left there: below 0.25 it is bare, above 1 fresh.
static func _worn(nu: int, nv: int, rng: RandomNumberGenerator, place: Callable, size: Vector2, left: Callable, dye: int, shadow := true) -> void:
	var at: Array[Vector2] = []
	for y in nv + 1:
		for x in nu + 1:
			var inner := Vector2(float(x > 0 and x < nu), float(y > 0 and y < nv))
			at.append((Vector2(x, y) + inner * Vector2(rng.randf_range(-0.36, 0.36), rng.randf_range(-0.36, 0.36))) / Vector2(nu, nv))
	var fresh := Dye.color(dye)
	var dust := Color(0.74, 0.68, 0.58)
	for y in nv:
		for x in nu:
			var k := y * (nu + 1) + x
			for t: Array in [[k, k + nu + 2, k + 1], [k, k + nu + 1, k + nu + 2]]:
				var c: Vector2 = (at[t[0]] + at[t[1]] + at[t[2]]) / 3.0
				var mid: Vector3 = place.call(c.x, c.y)
				var paint: float = left.call(c.x, c.y, mid) + rng.randf_range(-0.1, 0.1)
				if paint < 0.25:
					continue
				m.shell.aim(mid, shadow)
				m.shell.ink(CityShell.FRIEZE, fresh.lerp(dust, clampf(0.72 - paint * 0.6, 0.12, 0.62)), 0.0, dye)
				var q: Array = [t[0], t[1], t[2]].map(func(n: int) -> Vector3: return place.call(at[n].x, at[n].y))
				m.shell.tri(q[0], q[1], q[2], at[t[0]] * size, at[t[1]] * size, at[t[2]] * size)


static func _hall(o: Transform3D) -> void:
	# columns carry the stair where it is high enough to walk under
	m.ink(o.origin, CityShell.SCREED, Color("8a4a58"))
	for k: float in [8.0, 9.75, 11.5, 13.25]:
		var under := CityDome.H1 * (k - CityDome.STAIR0) / (CityDome.STAIR1 - CityDome.STAIR0) - 0.5
		m.column(o * Transform3D(Basis(Vector3.UP, deg_to_rad(15.0 * k)), CityDome.at_facet(k, 6.95, 0.03)), under, 0.22)
	for k: float in [16.0, 17.0, 19.5, 22.0, 23.0]:
		m.column(_wall(o, k, 7.95, 0.03), 8.9, 0.2, false)
	# stone skirting, broken at the door; the drum has its own painted frieze
	for k in range(1, 24):
		var c := cos(deg_to_rad(7.5))
		var w := CityDome.R_IN * sin(deg_to_rad(7.5))
		var f := _wall(o, k, 0.0, 0.0)
		m.ink(o.origin, CityShell.STONE, STONE)
		m.shell.box(f, Vector3(-w, 0.03, -CityDome.R_IN * c), Vector3(w, 0.5, -CityDome.R_IN * c + 0.07))
	# the quarters' banners, hung apart from one another
	for i in 4:
		_banner(_wall(o, [16.5, 18.75, 20.25, 22.5][i], 7.84, 6.9), 1.15, 4.6, SIGNS[i])
	# a seal in the floor
	for e: Array in [[2.6, CityShell.STONE, STONE, 0], [2.4, CityShell.SCREED, Color("5b2c8c"), 0], [1.5, CityShell.STONE, STONE, 0]]:
		m.ink(o.origin, e[1], e[2])
		m.disc(o * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.034 + 0.003 * (2.6 - e[0]), 0)), e[0], 36)
	m.ink(o.origin, CityShell.SCREED, Color("5b2c8c"))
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
	_carpet(up)
	for i in 4: # the wall that hides the stair: each quarter's cloth, where the judges can see it
		_hanging(_wall(up, 11.0 + i, 6.42, 0.0), 1.24, 0.62, 2.86, SIGNS[i])
	for k: float in [10.5, 11.5, 12.5, 13.5, 14.5]:
		_sconce(_wall(up, k, 6.44, 1.85))
	for i in 3:
		_candelabrum(up * Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(sin(TAU * i / 3 + 0.5) * 1.55, 0.9, cos(TAU * i / 3 + 0.5) * 1.55)))
	# The Chancellor, by a painter who was paid by the yard.
	var f := _wall(up, 16.0, 8.02, 0.95)
	m.ink(up.origin, CityShell.BRASS, GILT)
	for e: Array in [[-0.82, -0.68, 0.0, 2.5], [0.68, 0.82, 0.0, 2.5], [-0.82, 0.82, 0.0, 0.14], [-0.82, 0.82, 2.36, 2.5]]:
		m.shell.box(f, Vector3(e[0], e[2], -0.05), Vector3(e[1], e[3], 0.09), true)
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 2.3)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://assets/city/tex/portrait.png")
	paint.roughness = 0.5
	paint.metallic_specular = 0.35
	q.material = paint
	var canvas := MeshInstance3D.new()
	canvas.name = "Portrait"
	canvas.mesh = q
	canvas.transform = f * Transform3D(Basis(), Vector3(0, 1.25, 0.012))
	canvas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canvas.visibility_range_end = 40.0
	m.city.add_child(canvas)


static func _at(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z + 0.01)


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
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(f.origin)
	var old := STONE * rng.randf_range(0.8, 0.9)
	m.ink(f.origin, CityShell.STONE, old.darkened(0.16))
	m.block(f, Vector3(1.3, 0.4, 1.3))
	# four drums, never quite in line
	for i in 4:
		var turn := Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))
		m.ink(f.origin, CityShell.STONE, old * rng.randf_range(0.9, 1.06))
		m.block(f * Transform3D(turn, Vector3(rng.randf_range(-0.012, 0.012), 0.4 + i * 0.825, rng.randf_range(-0.012, 0.012))), Vector3(0.9, 0.825, 0.9))
	m.ink(f.origin, CityShell.STONE, old)
	m.block(f * Transform3D(Basis(), Vector3(0, 3.7, 0)), Vector3(1.2, 0.22, 1.2))
	# the sign, painted long ago: rain takes it from the top, hands and coats from below
	for i in 4:
		var g := f * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		var off := rng.randf() * 40.0
		var noise := FastNoiseLite.new()
		noise.seed = rng.randi() % 999
		noise.frequency = 0.9
		_worn(8, 22, rng, func(u: float, v: float) -> Vector3: return g * Vector3(lerpf(-0.36, 0.36, u), lerpf(3.42, 0.95, v), 0.481),
			Vector2(0.72, 2.47), func(u: float, v: float, _at: Vector3) -> float:
				var rim := minf(minf(u, 1.0 - u) * 4.0, minf(v * 6.0, (1.0 - v) * 2.6))
				return minf(1.0, 0.28 + rim) * 0.95 + 1.0 * noise.get_noise_2d(u * 0.72 + off, v * 2.47), dye)
	m.cap(f * Transform3D(Basis(), Vector3(0, 3.92, 0)), 0.68, 0.68, 0.7, dye)
	m.ink(f.origin, CityShell.BRASS, GILT.darkened(0.38).lerp(Color("5f7a68"), 0.3), 0.6)
	m.lathe(f * Transform3D(Basis(), Vector3(0, 4.5, 0)), _ball(), 28)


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


## A neck and a ball, round enough to look at against the sky.
static func _ball() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(0.09, 0), Vector2(0.06, 0.05), Vector2(0.055, 0.13), Vector2(0.09, 0.18)])
	for i in range(2, 13):
		var a := PI * i / 12.0
		out.append(Vector2(sin(a) * 0.24, 0.42 - cos(a) * 0.24))
	return out


# --- the Purple Room's furnishings ----------------------------------------------

## A round carpet under the table: dark field, a band of the purple sign, a gilt cord and a fringe.
static func _carpet(up: Transform3D) -> void:
	var n := 72
	for e: Array in [[0.6, 3.35, CityShell.LINEN, Color("3a1a52"), 0], [3.35, 3.43, CityShell.LINEN, GILT, 0], [3.43, 4.03, CityShell.FRIEZE, Dye.color(Dye.PURPLE).lerp(Color("5a2038"), 0.25), Dye.PURPLE],
			[4.03, 4.11, CityShell.LINEN, GILT, 0], [4.11, 4.32, CityShell.LINEN, Color("4a1630"), 0]]:
		m.ink(up.origin, e[2], e[3], 0.0, e[4])
		for i in n:
			_flat(up, TAU * i / n, TAU * (i + 1) / n, e[0], e[1], 0.022)
	m.ink(up.origin, CityShell.LINEN, Color(0.8, 0.7, 0.5))
	for i in n * 3:
		_flat(up, TAU * (i + 0.2) / (n * 3), TAU * (i + 0.75) / (n * 3), 4.32, 4.42, 0.016)


## A heavy cloth on a gilt rod, falling in pleats that open towards the hem.
static func _hanging(f: Transform3D, w: float, y0: float, y1: float, dye: int) -> void:
	var tint := Dye.color(dye).lerp(Color(0.32, 0.22, 0.2), 0.45) # old and dry, not washing
	var n := 30
	var fold := func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * w * (1.0 + 0.05 * v), lerpf(y1, y0, v) + 0.018 * sin(u * 31.0) * v, 0.07 + (0.018 + 0.034 * v) * sin(u * TAU * 5.0 + 0.5 * v))
	m.ink(f.origin, CityShell.FRIEZE, tint, 0.0, dye)
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		for j in 3:
			var v0 := j / 3.0
			var v1 := (j + 1) / 3.0
			m.shell.quad(f * fold.call(u0, v1), f * fold.call(u1, v1), f * fold.call(u1, v0), f * fold.call(u0, v0),
				Vector2(u0 * w, lerpf(y1, y0, v1)), Vector2(u1 * w, lerpf(y1, y0, v1)), Vector2(u1 * w, lerpf(y1, y0, v0)), Vector2(u0 * w, lerpf(y1, y0, v0)))
	m.ink(f.origin, CityShell.LINEN, GILT)
	for i in n: # the hem follows the pleats
		var a: Vector3 = fold.call(float(i) / n, 1.0)
		var b: Vector3 = fold.call(float(i + 1) / n, 1.0)
		var drop := Vector3(0, -0.07, 0)
		m.shell.quad(f * (a + drop), f * (b + drop), f * b, f * a, Vector2(a.x, 0), Vector2(b.x, 0), Vector2(b.x, 0.07), Vector2(a.x, 0.07))
	m.ink(f.origin, CityShell.BRASS, GILT)
	m.shell.box(f, Vector3(-w * 0.56, y1 - 0.02, 0.045), Vector3(w * 0.56, y1 + 0.025, 0.09), true)
	for s: float in [-1.0, 1.0]:
		m.lathe(f * Transform3D(Basis(Vector3.BACK, -PI * 0.5 * s), Vector3(w * 0.56 * s, y1, 0.068)), PackedVector2Array([Vector2(0.025, 0), Vector2(0.05, 0.03), Vector2(0.045, 0.07), Vector2(0, 0.1)]), 10)


static func _candle(f: Transform3D, h: float) -> void:
	m.ink(f.origin, CityShell.LINEN, Color(0.95, 0.91, 0.8))
	m.lathe(f, PackedVector2Array([Vector2(0.024, 0), Vector2(0.021, h), Vector2(0, h + 0.004)]), 8)
	if m.city.day.weather not in ["night", "dusk", "rain"]: # by day nobody wastes wax: only the wick
		m.ink(f.origin, CityShell.PLAIN, Color(0.08, 0.06, 0.05))
		m.lathe(f * Transform3D(Basis(), Vector3(0, h, 0)), PackedVector2Array([Vector2(0.004, 0), Vector2(0.003, 0.028), Vector2(0, 0.03)]), 5)
		return
	m.ink(f.origin, CityShell.LAMP, Color(1.0, 0.76, 0.36))
	m.lathe(f * Transform3D(Basis(), Vector3(0, h + 0.015, 0)), PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0.022), Vector2(0.009, 0.045), Vector2(0, 0.075)]), 7)


static func _sconce(f: Transform3D) -> void:
	m.ink(f.origin, CityShell.BRASS, GILT)
	m.disc(f * Transform3D(Basis(), Vector3(0, 0, 0.02)), 0.11, 16)
	m.shell.box(f, Vector3(-0.014, -0.03, 0.0), Vector3(0.014, 0.0, 0.2), true)
	var cup := f * Transform3D(Basis(), Vector3(0, -0.03, 0.2))
	m.lathe(cup, PackedVector2Array([Vector2(0.015, -0.05), Vector2(0.03, 0.0), Vector2(0.065, 0.03), Vector2(0.06, 0.045), Vector2(0, 0.045)]), 12)
	_candle(cup * Transform3D(Basis(), Vector3(0, 0.045, 0)), 0.16)


static func _candelabrum(f: Transform3D) -> void:
	m.ink(f.origin, CityShell.BRASS, GILT)
	m.lathe(f, PackedVector2Array([Vector2(0.11, 0), Vector2(0.1, 0.02), Vector2(0.03, 0.05), Vector2(0.02, 0.12), Vector2(0.036, 0.17), Vector2(0.016, 0.22), Vector2(0.016, 0.34), Vector2(0.045, 0.37), Vector2(0, 0.37)]), 12)
	m.shell.box(f, Vector3(-0.2, 0.25, -0.01), Vector3(0.2, 0.275, 0.01), true)
	for x: float in [-0.19, 0.19]:
		m.lathe(f * Transform3D(Basis(), Vector3(x, 0.27, 0)), PackedVector2Array([Vector2(0.012, 0), Vector2(0.042, 0.03), Vector2(0, 0.03)]), 10)
		_candle(f * Transform3D(Basis(), Vector3(x, 0.3, 0)), 0.15)
		m.ink(f.origin, CityShell.BRASS, GILT)
	_candle(f * Transform3D(Basis(), Vector3(0, 0.37, 0)), 0.18)
