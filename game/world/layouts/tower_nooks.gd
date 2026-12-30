class_name TowerNooks
## What waits at the top of the two towers for anyone who climbs them. Nothing here
## is part of a job; it sits against the parapet, clear of the ladder.

const WOOD := Color(0.62, 0.48, 0.34)
const PAPER := Color(0.93, 0.88, 0.76)
const INKED := Color("3a3129")
const BRASS := Color("d2a44c")


static func _t(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


static func _box(m: CityLandmarks, f: Transform3D, lo: Vector3, hi: Vector3) -> void:
	m.shell.box(f, lo, hi, true)


## A thin round bar from a to b.
static func _rod(m: CityLandmarks, f: Transform3D, a: Vector3, b: Vector3, r0: float, r1: float, sides := 8) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	m.lathe(f * Transform3D(Basis(side, up, side.cross(up)), a), PackedVector2Array([Vector2(r0, 0), Vector2(r1, (b - a).length()), Vector2(0, (b - a).length())]), sides)


static func _crate(m: CityLandmarks, f: Transform3D, w: float, h: float) -> void:
	m.ink(f.origin, CityShell.PLANK, WOOD)
	m.block(f, Vector3(w, h, w), &"wood")
	for y: float in [0.0, h - 0.08]:
		_box(m, f, Vector3(-w * 0.5 - 0.015, y, -w * 0.5 - 0.015), Vector3(w * 0.5 + 0.015, y + 0.08, w * 0.5 + 0.015))


## The campanile: the bell-ringer lives up here, and wears all four colours.
static func ringer(m: CityLandmarks, d: Transform3D) -> void:
	var bed := d * _t(0.1, 0, 2.2)
	m.ink(d.origin, CityShell.LINEN, Color(0.78, 0.7, 0.55))
	_box(m, bed, Vector3(-1.0, 0.0, -0.38), Vector3(1.0, 0.13, 0.38))
	m.ink(d.origin, CityShell.LINEN, Color(0.92, 0.88, 0.8))
	_box(m, bed, Vector3(-0.96, 0.13, -0.26), Vector3(-0.6, 0.23, 0.26))
	for i in 12: # the blanket: patches of every quarter, sewn by someone with no quarter
		var dye: int = [Dye.RED, Dye.YELLOW, Dye.BLUE, Dye.GREEN][(i + i / 4) % 4]
		var x := -0.5 + (i % 4) * 0.37
		var z := -0.41 + (i / 4) * 0.275
		m.ink(d.origin, CityShell.FRIEZE, Dye.color(dye).lerp(Color(0.5, 0.42, 0.36), 0.25), 0.0, dye)
		_box(m, bed, Vector3(x, 0.05, z), Vector3(x + 0.365, 0.155 + 0.008 * (i % 3), z + 0.27))
	# supper
	var table := d * _t(1.62, 0, 2.05, 0.2)
	_crate(m, table, 0.46, 0.42)
	m.ink(d.origin, CityShell.CLAY, Color(0.8, 0.5, 0.36))
	m.lathe(table * _t(0.1, 0.42, 0.08), PackedVector2Array([Vector2(0.05, 0), Vector2(0.085, 0.07), Vector2(0.07, 0.15), Vector2(0.035, 0.19), Vector2(0.05, 0.23), Vector2(0, 0.22)]), 12)
	m.ink(d.origin, CityShell.PLASTER, Color(0.72, 0.46, 0.22))
	m.lathe(table * _t(-0.1, 0.42, -0.06), PackedVector2Array([Vector2(0.09, 0), Vector2(0.105, 0.03), Vector2(0.075, 0.075), Vector2(0, 0.09)]), 12)
	# washing between the western piers: one stocking of each colour, and one odd one
	var a := Vector3(-2.45, 1.95, -2.1)
	var b := Vector3(-2.45, 1.95, 2.1)
	var rope := func(u: float) -> Vector3: return a.lerp(b, u) + Vector3.DOWN * 0.22 * (4.0 * u * (1.0 - u))
	m.ink(d.origin, CityShell.PLAIN, Color(0.6, 0.52, 0.4))
	for i in 8:
		_rod(m, d, rope.call(i / 8.0), rope.call((i + 1) / 8.0), 0.008, 0.008, 5)
	for i in 5:
		var dye: int = [Dye.RED, Dye.YELLOW, Dye.BLUE, Dye.GREEN, Dye.NONE][i]
		var p: Vector3 = rope.call(0.2 + i * 0.15)
		var s := d * Transform3D(Basis(Vector3.UP, 0.12 * (i % 3 - 1)), p)
		if dye == Dye.NONE:
			m.ink(d.origin, CityShell.LINEN, Color(0.9, 0.86, 0.76))
		else:
			m.ink(d.origin, CityShell.FRIEZE, Dye.color(dye), 0.0, dye)
		_box(m, s, Vector3(-0.012, -0.36, -0.055), Vector3(0.012, 0.01, 0.055))
		_box(m, s, Vector3(-0.012, -0.45, -0.055), Vector3(0.012, -0.34, 0.15))


## The noon tower: somebody has been watching the Purple Room, and drawing it.
static func watcher(m: CityLandmarks, o: Transform3D) -> void:
	# a spyglass on three legs, trained on the drum of the dome
	var head := Vector3(-1.45, 1.22, -0.35)
	m.ink(o.origin, CityShell.PLANK, Color(0.5, 0.36, 0.24))
	for i in 3:
		var a := TAU * i / 3 + 0.4
		_rod(m, o, Vector3(head.x + cos(a) * 0.42, 0, head.z + sin(a) * 0.42), head, 0.02, 0.016, 6)
	var aim := (Vector3(0, 12.4, 0) - o * head).normalized()
	m.ink(o.origin, CityShell.PLANK, Color(0.36, 0.2, 0.13))
	_rod(m, o, head - aim * 0.3 + Vector3.UP * 0.05, head + aim * 0.26 + Vector3.UP * 0.05, 0.036, 0.046, 14)
	m.ink(o.origin, CityShell.BRASS, BRASS)
	_rod(m, o, head - aim * 0.52 + Vector3.UP * 0.05, head - aim * 0.3 + Vector3.UP * 0.05, 0.026, 0.028, 14)
	_rod(m, o, head + aim * 0.24 + Vector3.UP * 0.05, head + aim * 0.32 + Vector3.UP * 0.05, 0.053, 0.053, 14)
	# a crate to draw on: the round room, its table, and a cross at each guard
	var desk := o * _t(-1.55, 0, 1.0, 0.25)
	_crate(m, desk, 0.62, 0.56)
	var page := desk * _t(0, 0.562, 0, -0.35)
	m.ink(o.origin, CityShell.LINEN, PAPER)
	_box(m, page, Vector3(-0.25, 0, -0.19), Vector3(0.25, 0.004, 0.19))
	m.ink(o.origin, CityShell.PLAIN, INKED)
	_ring(m, page, 0.0, 0.0, 0.15, 0.007)
	_ring(m, page, 0.0, 0.0, 0.142, 0.003)
	m.ink(o.origin, CityShell.PLAIN, Dye.color(Dye.PURPLE))
	_ring(m, page, 0.0, 0.0, 0.05, 0.05)
	m.ink(o.origin, CityShell.PLAIN, Color("a02822"))
	for c: Vector2 in [Vector2(0.1, 0.02), Vector2(-0.07, 0.08), Vector2(-0.04, -0.1)]:
		for turn: float in [0.785, -0.785]:
			_box(m, page * _t(c.x, 0.0, c.y, turn), Vector3(-0.018, 0.004, -0.003), Vector3(0.018, 0.0065, 0.003))
	m.ink(o.origin, CityShell.PLAIN, INKED)
	_box(m, page * _t(0.3, 0, 0.05, 0.9), Vector3(-0.07, 0.0, -0.005), Vector3(0.07, 0.01, 0.005))
	# the messengers, at home against the southern parapet
	var loft := o * _t(0.35, 0, 2.2, PI)
	m.ink(o.origin, CityShell.PLANK, WOOD)
	for x: float in [-0.62, 0.56]:
		_box(m, loft, Vector3(x, 0, -0.12), Vector3(x + 0.06, 0.95, 0.12))
	m.block(loft * _t(0, 0.9, 0), Vector3(1.4, 0.56, 0.42), &"wood")
	_box(m, loft, Vector3(-0.74, 0.9, 0.2), Vector3(0.74, 0.94, 0.36))
	m.ink(o.origin, CityShell.CLAY, Color(0.86, 0.6, 0.46))
	for s: float in [-1.0, 1.0]:
		_box(m, loft * Transform3D(Basis(Vector3.RIGHT, 0.42 * s), Vector3(0, 1.53, 0.15 * s)), Vector3(-0.8, -0.02, -0.19), Vector3(0.8, 0.02, 0.19))
	m.ink(o.origin, CityShell.PLAIN, Color(0.07, 0.05, 0.04))
	for i in 4:
		m.disc(loft * _t(-0.51 + i * 0.34, 1.16, 0.214), 0.095, 18)
	_pigeon(m, loft * _t(-0.34, 0.94, 0.29, 1.2), Color(0.62, 0.64, 0.7))
	_pigeon(m, loft * _t(0.44, 0.94, 0.28, -0.7), Color(0.9, 0.88, 0.84))
	_pigeon(m, o * _t(1.2, 0.0, 1.3, 2.3), Color(0.5, 0.52, 0.58))


static func _ring(m: CityLandmarks, f: Transform3D, x: float, z: float, r: float, w: float) -> void:
	for i in 28:
		var a := TAU * i / 28
		var b := TAU * (i + 1) / 28
		var p := func(t: float, q: float) -> Vector3: return f * Vector3(x + sin(t) * q, 0.0055, z + cos(t) * q)
		m.shell.quad(p.call(a, r), p.call(b, r), p.call(b, r - w), p.call(a, r - w), Vector2(0, 0), Vector2(0.02, 0), Vector2(0.02, w), Vector2(0, w))


## A pigeon looking along its own +z.
static func _pigeon(m: CityLandmarks, f: Transform3D, tint: Color) -> void:
	m.ink(f.origin, CityShell.PLAIN, tint)
	m.lathe(f * Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0, 0.085, -0.13)), PackedVector2Array([Vector2(0.022, -0.1), Vector2(0.03, 0.0), Vector2(0.062, 0.08), Vector2(0.066, 0.15), Vector2(0.045, 0.22), Vector2(0, 0.25)]), 12)
	m.ink(f.origin, CityShell.PLAIN, tint.lerp(Color("2f5a56"), 0.55))
	m.lathe(f * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.13, 0.055)), PackedVector2Array([Vector2(0.045, 0), Vector2(0.028, 0.06), Vector2(0.032, 0.09), Vector2(0.022, 0.118), Vector2(0, 0.126)]), 10)
	m.ink(f.origin, CityShell.PLAIN, Color("c8674a"))
	m.lathe(f * Transform3D(Basis(Vector3.RIGHT, 1.7), Vector3(0, 0.222, 0.1)), PackedVector2Array([Vector2(0.009, 0), Vector2(0, 0.03)]), 6)
	for x: float in [-0.022, 0.022]:
		_box(m, f, Vector3(x - 0.004, 0, -0.004), Vector3(x + 0.004, 0.05, 0.004))
