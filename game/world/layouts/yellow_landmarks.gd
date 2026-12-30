extends RefCounted
## What makes the market the market: the noon tower, the canopy over the well,
## the dotted gates, the market house loggia and the trade signs. Called by
## CityLandmarks; see there for the frame's axes.

const STONE := Color(0.95, 0.9, 0.8)
const PLASTER := Color("ecd6a4")
const TIMBER := Color(0.62, 0.5, 0.4)
const GOLD := Color("ffb81f")
const PAPER := Color("f6ecd2")
const INK := Color("2a2230")


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(x, y, z))


static func _box(m: CityLandmarks, f: Transform3D, lo: Vector3, hi: Vector3) -> void:
	m.shell.box(f, lo, hi, true)


## A timber from a to b, only to look at.
static func _bar(m: CityLandmarks, a: Vector3, b: Vector3, w := 0.14) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
	var f := Transform3D(Basis(x, y, x.cross(y)), a)
	m.shell.box(f, Vector3(-w * 0.5, 0, -w * 0.5), Vector3(w * 0.5, a.distance_to(b), w * 0.5), true)


## An upright with the grain running up it.
static func _post(m: CityLandmarks, f: Transform3D, r: float, y0: float, y1: float) -> void:
	for i in 4:
		var g := f * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		m.shell.quad(g * Vector3(-r, y0, r), g * Vector3(r, y0, r), g * Vector3(r, y1, r), g * Vector3(-r, y1, r), Vector2(y0, i * r * 2), Vector2(y0, (i + 1) * r * 2), Vector2(y1, (i + 1) * r * 2), Vector2(y1, i * r * 2))


## Over the y8 lookout: an open belfry on the west side of the roof, a clock
## stage above it. The roof stays a place to stand, and both ladders stay free.
static func noon_tower(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	var y := CityBuilding.height(b)
	var o := CityLandmarks.frame(Vector3(41.05, y, 34.75))
	var hx := 2.75
	var hz := 2.95
	m.ink(o.origin, CityShell.PLASTER, PLASTER, 0.3)
	m.arch(o * _at(0, 0, hz - 0.25), hx * 2, 4.3, 0.5, 4.2, 1.95)
	m.arch(o * _at(0, 0, -hz + 0.25), hx * 2, 4.3, 0.5, 4.2, 1.95)
	for s: float in [-1.0, 1.0]:
		m.arch(o * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * (hx - 0.25), 0, 0)), hz * 2 - 1.0, 4.3, 0.5, 3.9, 2.0)
	m.ink(o.origin, CityShell.STONE, STONE)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(m, o * _at(x * (hx - 0.3), 0, z * (hz - 0.25)), Vector3(-0.38, 1.8, -0.33), Vector3(0.38, 1.98, 0.33))
	m.block(o * _at(0, 4.3, 0), Vector3(hx * 2 + 0.6, 0.28, hz * 2 + 0.6))
	# the clock stage
	m.ink(o.origin, CityShell.PLASTER, PLASTER, 0.22)
	m.block(o * _at(0, 4.58, 0), Vector3(3.5, 2.5, 3.5))
	m.ink(o.origin, CityShell.FRIEZE, Dye.color(Dye.YELLOW), 0.0, Dye.YELLOW)
	m.shell.moulding(o, hx, hz, 3.86, PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.02), Vector2(0.03, 0.4)]))
	m.ink(o.origin, CityShell.STONE, STONE)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(m, o * _at(x * 1.72, 4.58, z * 1.72), Vector3(-0.16, 0, -0.16), Vector3(0.16, 2.5, 0.16))
			m.lathe(o * _at(x * (hx - 0.05), 4.58, z * (hz - 0.05)), PackedVector2Array([Vector2(0.24, 0), Vector2(0.24, 0.14), Vector2(0.1, 0.22), Vector2(0.24, 0.46), Vector2(0.17, 0.68), Vector2(0.0, 0.95)]), 10)
	m.block(o * _at(0, 7.08, 0), Vector3(4.1, 0.22, 4.1))
	for i in 4:
		_clock(m, o * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Basis(Vector3.UP, i * PI * 0.5) * Vector3(0, 5.84, 1.76)), 1.02)
	m.cap(o * _at(0, 7.3, 0), 2.25, 2.25, 2.5, Dye.YELLOW)
	m.ink(o.origin, CityShell.BRASS, Color("d8a640"))
	m.lathe(o * _at(0, 9.7, 0), PackedVector2Array([Vector2(0.1, 0), Vector2(0.1, 0.25), Vector2(0.27, 0.48), Vector2(0.27, 0.6), Vector2(0.08, 0.84), Vector2(0.03, 1.0), Vector2(0.0, 1.7)]), 12)
	# the bell that ends the second job
	m.ink(o.origin, CityShell.PLANK, TIMBER)
	_box(m, o * _at(0, 3.72, 0), Vector3(-hx + 0.4, 0, -0.14), Vector3(hx - 0.4, 0.26, 0.14))
	m.bell(o * _at(0, 3.72, 0), 1.3)
	TowerNooks.watcher(m, o)


## Ten minutes to noon, as it always is when Oda sends you out.
static func _clock(m: CityLandmarks, f: Transform3D, r: float) -> void:
	m.shell.ink(CityShell.BRASS, Color("c8963a"))
	m.disc(f, r)
	m.shell.ink(CityShell.PLAIN, PAPER)
	m.disc(f * _at(0, 0, 0.02), r * 0.9, 28)
	m.shell.ink(CityShell.PLAIN, GOLD)
	m.disc(f * _at(0, 0, 0.03), r * 0.3, 16)
	m.shell.ink(CityShell.PLAIN, INK)
	for i in 12:
		var g := f * Transform3D(Basis(Vector3.BACK, -TAU * i / 12.0), Vector3(0, 0, 0.03))
		var w := 0.055 if i % 3 == 0 else 0.03
		_face(m, g, -w * r, w * r, r * (0.62 if i % 3 == 0 else 0.72), r * 0.84)
	for e: Array in [[-60.0, 0.76, 0.035], [-5.0, 0.5, 0.055]]:
		_face(m, f * Transform3D(Basis(Vector3.BACK, deg_to_rad(-e[0])), Vector3(0, 0, 0.045)), -e[2] * r, e[2] * r, -0.16 * r, e[1] * r)


static func _face(m: CityLandmarks, f: Transform3D, x0: float, x1: float, y0: float, y1: float) -> void:
	m.shell.plane(f * Vector3(x0, y0, 0), f * Vector3(x1, y0, 0), f * Vector3(x1, y1, 0), f * Vector3(x0, y1, 0))


## The market cross: four columns, four arches and a tiled roof over the well.
static func well_canopy(e: Dictionary, _b: Dictionary, m: CityLandmarks) -> void:
	var o := CityLandmarks.frame(e.at)
	var h := 2.7
	var r := 1.95
	m.ink(o.origin, CityShell.STONE, STONE)
	for x: float in [-r, r]:
		for z: float in [-r, r]:
			m.column(o * _at(x, 0, z), h, 0.17)
	m.ink(o.origin, CityShell.PLASTER, PLASTER, 0.12)
	for i in 4:
		var bs := Basis(Vector3.UP, i * PI * 0.5)
		m.arch(o * Transform3D(bs, bs * Vector3(0, 0, r) + Vector3(0, h, 0)), r * 2 + (0.36 if i % 2 == 0 else -0.36), 1.95, 0.36, 3.3, 0.0, true, 12)
	m.ink(o.origin, CityShell.FRIEZE, Dye.color(Dye.YELLOW), 0.0, Dye.YELLOW)
	m.shell.moulding(o, r + 0.18, r + 0.18, h + 1.72, PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.02), Vector2(0.03, 0.34)]))
	m.ink(o.origin, CityShell.STONE, STONE)
	m.block(o * _at(0, h + 2.06, 0), Vector3(r * 2 + 0.9, 0.16, r * 2 + 0.9))
	m.cap(o * _at(0, h + 2.22, 0), r + 0.62, r + 0.62, 1.55, Dye.YELLOW)
	m.ink(o.origin, CityShell.BRASS, Color("d8a640"))
	m.lathe(o * _at(0, h + 3.7, 0), PackedVector2Array([Vector2(0.12, 0), Vector2(0.09, 0.2), Vector2(0.24, 0.4), Vector2(0.24, 0.5), Vector2(0.07, 0.72), Vector2(0.0, 1.05)]), 12)


## A quarter gate between two facing walls. e: at, yaw, w. Its top is a way across.
static func gate(e: Dictionary, _b: Dictionary, m: CityLandmarks) -> void:
	var o := CityLandmarks.frame(e.at, e.yaw)
	var w: float = e.w
	var h := 6.5
	m.ink(o.origin, CityShell.PLASTER, PLASTER, 0.34)
	m.arch(o, w, h, 1.0, 5.6, 2.5, true, 16)
	m.ink(o.origin, CityShell.STONE, STONE)
	for s: float in [1.0, -1.0]:
		var g := o * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO)
		for x: float in [-1.0, 1.0]:
			_box(m, g, Vector3(minf(x * 2.8, x * w * 0.5), 0, 0.5), Vector3(maxf(x * 2.8, x * w * 0.5), 0.55, 0.6))
			_box(m, g, Vector3(minf(x * 2.74, x * w * 0.5), 2.36, 0.5), Vector3(maxf(x * 2.74, x * w * 0.5), 2.56, 0.62))
		# voussoirs
		for i in 15:
			var a := PI * (i + 0.5) / 15.0
			var v := g * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * 2.8, 2.5 + sin(a) * 2.8, 0.5))
			var tall := 0.62 if i == 7 else 0.4
			_box(m, v, Vector3(-0.27, 0, 0), Vector3(0.27, tall, 0.1 if i == 7 else 0.05))
		m.shell.ink(CityShell.FRIEZE, Dye.color(Dye.YELLOW), 0.0, Dye.YELLOW)
		_face(m, g * _at(0, 0, 0.53), -w * 0.5, w * 0.5, 5.86, 6.3)
		m.shell.ink(CityShell.BRASS, Color("d8a640"))
		m.disc(g * _at(0, 5.98, 0.63), 0.5)
		m.shell.ink(CityShell.PLAIN, GOLD)
		m.disc(g * _at(0, 5.98, 0.645), 0.43)
		m.shell.ink(CityShell.PLAIN, PAPER)
		for i in 7:
			var a := TAU * i / 6.0
			m.disc(g * _at(0.0 if i == 6 else cos(a) * 0.27, 5.98 + (0.0 if i == 6 else sin(a) * 0.27), 0.655), 0.08, 10)
		m.shell.ink(CityShell.STONE, STONE)
	m.block(o * _at(0, h, 0), Vector3(w, 0.16, 1.36))


## A tiled walk along the front of the market house. e: at (middle of the wall's
## foot), bays, step, out.
static func loggia(e: Dictionary, _b: Dictionary, m: CityLandmarks) -> void:
	var o := CityLandmarks.frame(e.at)
	var n: int = e.bays
	var s: float = e.step
	var out: float = e.out
	var hw := n * s * 0.5
	var eave := 3.15
	var top := 4.0
	m.ink(o.origin, CityShell.PLASTER, PLASTER, 0.26)
	for i in n:
		m.arch(o * _at((i - (n - 1) * 0.5) * s, 0, out), s, eave, 0.36, s - 0.42, 1.85, true, 10)
	m.ink(o.origin, CityShell.STONE, STONE)
	for i in n + 1:
		_box(m, o * _at((i - n * 0.5) * s, 0, out), Vector3(-0.25, 0, -0.23), Vector3(0.25, 0.3, 0.23))
		_box(m, o * _at((i - n * 0.5) * s, 0, out), Vector3(-0.25, 1.76, -0.23), Vector3(0.25, 1.9, 0.23))
	var a := Vector3(-hw - 0.15, eave, out + 0.42)
	var c := Vector3(hw + 0.15, eave, out + 0.42)
	var w := hw * 2 + 0.3
	var sl := Vector2(out + 0.42, top - eave).length()
	m.shell.ink(CityShell.TILEFAR, Color.WHITE, 0.88, Dye.YELLOW)
	m.shell.quad(o * a, o * c, o * Vector3(c.x, top, 0), o * Vector3(a.x, top, 0), Vector2.ZERO, Vector2(w, 0), Vector2(w, sl), Vector2(0, sl))
	m.shell.ink(CityShell.PLANK, TIMBER)
	var dn := Vector3(0, -0.12, 0)
	m.shell.plane(o * (Vector3(a.x, top, 0) + dn), o * (Vector3(c.x, top, 0) + dn), o * (c + dn), o * (a + dn))
	m.shell.plane(o * (a + dn), o * (c + dn), o * c, o * a)
	for x: float in [a.x, c.x]:
		_bar(m, o * Vector3(x, eave - 0.1, out + 0.4), o * Vector3(x, top - 0.1, 0), 0.16)
	for i in n * 2 + 1:
		_bar(m, o * Vector3((i / (n * 2.0) - 0.5) * hw * 1.96, eave - 0.2, out + 0.36), o * Vector3((i / (n * 2.0) - 0.5) * hw * 1.96, top - 0.2, 0.02), 0.1)
	var pts := PackedVector3Array()
	for x: float in [a.x, c.x]:
		for p: Vector2 in [Vector2(eave, out + 0.42), Vector2(eave - 0.14, out + 0.42), Vector2(top, 0), Vector2(top - 0.14, 0)]:
			pts.append(Vector3(x, p.x, p.y))
	m.solids.hull(o, pts, &"tile")


## A painted board on an iron arm. e: building, side, at, sign, tint.
static func sign(e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	var half: float = b.size.y * 0.5 if e.side % 2 == 0 else b.size.x * 0.5
	var foot: Vector3 = Vector3(e.at, 0, b.pos.z) if e.side % 2 == 0 else Vector3(b.pos.x, 0, e.at)
	var wall := CityLandmarks.frame(foot + LayoutKit.normal(e.side) * half + Vector3(0, e.get("y", 3.45), 0), e.side * 90.0)
	m.ink(b.pos, CityShell.IRON, Color(0.32, 0.32, 0.34))
	_box(m, wall, Vector3(-0.02, 0.86, -0.02), Vector3(0.02, 0.91, 1.32))
	_bar(m, wall * Vector3(0, 0.4, 0), wall * Vector3(0, 0.88, 0.5), 0.035)
	for z: float in [0.4, 1.12]:
		_box(m, wall, Vector3(-0.01, 0.74, z - 0.01), Vector3(0.01, 0.88, z + 0.01))
	var tint := Color.html(e.get("tint", "24427a"))
	m.shell.ink(CityShell.PLANK, TIMBER)
	_box(m, wall, Vector3(-0.03, -0.06, 0.28), Vector3(0.03, 0.74, 1.24))
	for s: float in [1.0, -1.0]:
		var f := wall * Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3(0.035 * s, 0.34, 0.76))
		m.shell.ink(CityShell.PAINT, tint)
		_face(m, f, -0.43, 0.43, -0.35, 0.35)
		_picture(m, f * _at(0, 0, 0.006), e.sign)


static func _spot(m: CityLandmarks, f: Transform3D, x: float, y: float, r: float, c: Color, z := 0.0) -> void:
	m.shell.ink(CityShell.PLAIN, c)
	m.disc(f * _at(x, y, z), r, 14)


static func _slab(m: CityLandmarks, f: Transform3D, x: float, y: float, w: float, h: float, c: Color, turn := 0.0, z := 0.0) -> void:
	m.shell.ink(CityShell.PLAIN, c)
	_face(m, f * Transform3D(Basis(Vector3.BACK, deg_to_rad(turn)), Vector3(x, y, z)), -w * 0.5, w * 0.5, -h * 0.5, h * 0.5)


static func _picture(m: CityLandmarks, f: Transform3D, kind: String) -> void:
	match kind:
		"pear":
			_slab(m, f, 0.03, 0.24, 0.035, 0.14, Color("5a3a22"), -14)
			_spot(m, f, 0, -0.08, 0.2, GOLD)
			_spot(m, f, 0, 0.1, 0.12, GOLD, 0.002)
			_slab(m, f, 0.13, 0.22, 0.17, 0.08, Color("4f8a4a"), 24, 0.004)
		"loaf":
			for i in 3:
				_spot(m, f, (i - 1) * 0.16, 0.0, 0.16, Color("c98644"), i * 0.002)
			for i in 3:
				_slab(m, f, (i - 1) * 0.16, 0.04, 0.03, 0.17, Color("f0d9a8"), -24, 0.01)
		"fish":
			_spot(m, f, -0.08, 0.0, 0.15, Color("dfe8ea"))
			_spot(m, f, 0.05, 0.0, 0.12, Color("dfe8ea"), 0.002)
			_slab(m, f, 0.22, 0.07, 0.06, 0.2, Color("dfe8ea"), -42, 0.004)
			_slab(m, f, 0.22, -0.07, 0.06, 0.2, Color("dfe8ea"), 42, 0.004)
			_spot(m, f, -0.15, 0.04, 0.025, INK, 0.008)
		"jug":
			_spot(m, f, 0.16, 0.05, 0.12, PAPER)
			_spot(m, f, 0.16, 0.05, 0.075, Color("24427a"), 0.002)
			_spot(m, f, 0, -0.06, 0.18, PAPER, 0.004)
			_slab(m, f, 0, 0.14, 0.17, 0.22, PAPER, 0, 0.006)
			_slab(m, f, 0, -0.06, 0.34, 0.05, Color("c8202f"), 0, 0.008)
		"shears":
			for s: float in [-1.0, 1.0]:
				_slab(m, f, s * 0.05, 0.1, 0.05, 0.4, PAPER, s * 14)
				_spot(m, f, s * 0.12, -0.17, 0.095, PAPER, 0.002)
				_spot(m, f, s * 0.12, -0.17, 0.055, Color("7a2430"), 0.004)
			_spot(m, f, 0, -0.03, 0.03, INK, 0.008)
		"boot":
			_slab(m, f, 0.07, 0.07, 0.17, 0.36, Color("8a5230"))
			_slab(m, f, -0.03, -0.14, 0.36, 0.13, Color("8a5230"), 0, 0.002)
			_slab(m, f, -0.03, -0.225, 0.38, 0.05, INK, 0, 0.004)
			_slab(m, f, 0.07, 0.22, 0.2, 0.07, PAPER, 0, 0.004)
		_: # the dyers: three drops of dye
			for i in 3:
				var c: Color = Dye.color([Dye.RED, Dye.YELLOW, Dye.BLUE][i])
				_spot(m, f, (i - 1) * 0.25, -0.06, 0.1, c)
				_slab(m, f, (i - 1) * 0.25, 0.01, 0.142, 0.142, c, 45, 0.002)


## Frame, lamps and hangings of the market house; f stands on its floor.
static func hall_frame(f: Transform3D, hw: float, hd: float, m: CityLandmarks) -> void:
	var xs := [-hw * 0.4, hw * 0.4]
	var zs := [-hd * 0.5, 0.0, hd * 0.5]
	var y := 5.62
	m.ink(f.origin, CityShell.PLANK, Color(0.66, 0.5, 0.36))
	for x: float in xs:
		_box(m, f, Vector3(x - 0.16, y, -hd + 0.25), Vector3(x + 0.16, y + 0.34, hd - 0.25))
		for z: float in zs:
			_post(m, f * _at(x, 0, z), 0.13, 0.3, y)
			for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				_bar(m, f * (Vector3(x, y - 0.95, z) + d * 0.1), f * (Vector3(x, y + 0.08, z) + d * 1.05), 0.15)
	for z: float in zs:
		_box(m, f, Vector3(-hw + 0.25, y + 0.1, z - 0.12), Vector3(hw - 0.25, y + 0.38, z + 0.12))
	for i in 13: # joists
		var x := lerpf(-hw + 0.6, hw - 0.6, i / 12.0)
		_box(m, f, Vector3(x - 0.06, y + 0.38, -hd + 0.25), Vector3(x + 0.06, y + 0.53, hd - 0.25))
	m.ink(f.origin, CityShell.STONE, STONE)
	for x: float in xs:
		for z: float in zs:
			_box(m, f, Vector3(x - 0.2, 0, z - 0.2), Vector3(x + 0.2, 0.32, z + 0.2))
			m.solids.box(f * _at(x, y * 0.5, z), Vector3(0.28, y, 0.28), &"wood")
	# a painted band of dots round the room, over the doors
	m.ink(f.origin, CityShell.FRIEZE, Dye.color(Dye.YELLOW), 0.0, Dye.YELLOW)
	for i in 4:
		var bs := Basis(Vector3.UP, i * PI * 0.5)
		var far := hd if i % 2 == 0 else hw
		var half := (hw if i % 2 == 0 else hd) - 0.26
		_face(m, f * Transform3D(bs, bs * Vector3(0, 0, -far + 0.27)), -half, half, 3.34, 3.74)
	# lengths of finished cloth over the ties, out of reach
	var dyes := [Color("e9b13a"), Color("efe4c8"), Color("d99a2c"), Color("f1cf72"), Color("efe4c8"), Color("e0a634")]
	var k := 0
	for x: float in xs:
		for z: float in [hd * 0.24, hd * 0.72, -hd * 0.25]:
			_drape(m, f * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, y + 0.36, z)), 1.5, 1.45, dyes[k])
			k += 1
	for x: float in [-hw * 0.72, 0.0, hw * 0.72]:
		_lamp(m, f * _at(x, y + 0.1, hd * 0.25 if x != 0.0 else 0.0))


## Cloth hung double over a beam that runs along local x.
static func _drape(m: CityLandmarks, f: Transform3D, w: float, drop: float, c: Color) -> void:
	m.shell.ink(CityShell.LINEN, c)
	var n := 36
	for s: float in [1.0, -1.0]:
		for i in n:
			var p: Array[Vector3] = []
			for e: Vector2 in [Vector2(i, 1), Vector2(i + 1, 1), Vector2(i + 1, 0), Vector2(i, 0)]:
				var u := e.x / n
				p.append(Vector3((u - 0.5) * w, -drop * e.y * (1.0 + 0.04 * sin(u * 5.0 + s)), s * (0.18 + e.y * (0.02 + 0.03 * sin(u * 24.0)))))
			var uv := Vector2(float(i) / n * w, 0)
			var d := Vector2(w / n, 0)
			var v := Vector2(0, drop)
			m.shell.quad(f * p[0], f * p[1], f * p[2], f * p[3], uv, uv + d, uv + d + v, uv + v)
			m.shell.quad(f * p[1], f * p[0], f * p[3], f * p[2], uv + d, uv, uv + v, uv + d + v)
	_face(m, f * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.01, 0)), -w * 0.5, w * 0.5, -0.18, 0.18)


static func _lamp(m: CityLandmarks, f: Transform3D) -> void:
	m.shell.ink(CityShell.IRON, Color(0.3, 0.3, 0.32))
	_box(m, f, Vector3(-0.012, -1.0, -0.012), Vector3(0.012, 0.0, 0.012))
	_box(m, f, Vector3(-0.19, -1.06, -0.19), Vector3(0.19, -1.0, 0.19))
	_box(m, f, Vector3(-0.17, -1.46, -0.17), Vector3(0.17, -1.42, 0.17))
	m.shell.ink(CityShell.LAMP, Color(1.0, 0.9, 0.7))
	_box(m, f, Vector3(-0.13, -1.42, -0.13), Vector3(0.13, -1.06, 0.13))


## A dyers' drying screen: boards on two posts with a cloth thrown over. It
## stands high enough to walk under, and hides the drying stand from the corner
## of the square, where a searching warden would otherwise see Ilo for ever.
static func drying_screen(e: Dictionary, _b: Dictionary, m: CityLandmarks) -> void:
	var o := CityLandmarks.frame(e.at, e.yaw)
	var hw := 1.3
	m.ink(o.origin, CityShell.PLANK, Color(0.62, 0.5, 0.38))
	for x: float in [-hw, hw]:
		_post(m, o * _at(x, 0, 0), 0.08, 0.0, 4.3)
	m.block(o * _at(0, 2.2, 0), Vector3(hw * 2, 2.0, 0.08), &"wood")
	_drape(m, o * _at(0, 4.21, 0), hw * 2 - 0.3, 1.5, Color("efe4c8"))


## Small things on a wall at eye height: see WallTales.
static func tale(e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	WallTales.hang(e, b, m)


static func scarecrow(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	TowerNooks.scarecrow(m, b)
