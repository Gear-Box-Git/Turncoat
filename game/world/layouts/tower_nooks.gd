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


# --- high flat roofs ------------------------------------------------------------

static func _roof(b: Dictionary, x: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(b.pos.x + x, CityBuilding.height(b), b.pos.z + z))


## Beans, lettuces, and something to frighten the birds that frightens people more.
static func scarecrow(m: CityLandmarks, b: Dictionary) -> void:
	var f := _roof(b, -2.6, 2.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30
	for row in 2:
		var bed := f * _t(0.0, 0, -0.85 + row * 1.7)
		m.ink(f.origin, CityShell.PLANK, WOOD)
		m.block(bed, Vector3(3.2, 0.3, 0.72), &"wood")
		m.ink(f.origin, CityShell.SOIL, Color(0.6, 0.5, 0.42))
		_box(m, bed, Vector3(-1.53, 0.28, -0.3), Vector3(1.53, 0.33, 0.3))
		for i in 6:
			var at := bed * _t(-1.3 + i * 0.52, 0.31, rng.randf_range(-0.05, 0.05), rng.randf() * TAU)
			if row == 0: # beans up their canes
				m.ink(f.origin, CityShell.PLANK, Color(0.72, 0.6, 0.38))
				_rod(m, at, Vector3.ZERO, Vector3(0.03, 1.25, 0), 0.012, 0.009, 5)
				for k in 34:
					var up := k / 33.0
					var lean := Basis(Vector3.UP, k * 2.4) * Basis(Vector3.BACK, rng.randf_range(-0.7, 0.1))
					_leaf(m, at * Transform3D(lean, Vector3(0.03 * up, 0.08 + up * 1.14, 0)), rng.randf_range(0.12, 0.17) - up * 0.05, Color(0.13, 0.25, 0.07).lerp(Color(0.27, 0.4, 0.12), rng.randf()))
				m.ink(f.origin, CityShell.PLAIN, Color(0.3, 0.42, 0.13))
				for k in 4: # the beans
					var hang := Vector3(cos(k * 1.9) * 0.08, 0.45 + k * 0.17, sin(k * 1.9) * 0.08)
					_rod(m, at, hang, hang + Vector3(0.01, -0.15, 0), 0.007, 0.005, 5)
			else: # lettuces, open like roses
				for k in 22:
					var out := k / 21.0
					var c := Color(0.5, 0.6, 0.24).lerp(Color(0.17, 0.31, 0.09), out) * rng.randf_range(0.88, 1.08)
					_leaf(m, at * Transform3D(Basis(Vector3.UP, k * 2.4) * Basis(Vector3.BACK, 1.35 - out * 1.1), Vector3.ZERO), 0.1 + out * 0.1, Color(c, 1.0))
	# the scarecrow: a broom, a straw head, a warden's old hat
	var s := f * _t(0.1, 0, 0.0, 0.5)
	m.ink(f.origin, CityShell.PLANK, Color(0.55, 0.42, 0.3))
	_rod(m, s, Vector3.ZERO, Vector3(0, 1.5, 0), 0.026, 0.022)
	_rod(m, s, Vector3(-0.62, 1.2, 0), Vector3(0.62, 1.29, 0), 0.02, 0.018)
	m.ink(f.origin, CityShell.LINEN, Color(0.36, 0.34, 0.37))
	m.lathe(s * _t(0, 0.62, 0), PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.24, 0.25), Vector2(0.19, 0.52), Vector2(0.21, 0.62), Vector2(0.07, 0.72)]), 11)
	for x: float in [-1.0, 1.0]:
		_rod(m, s, Vector3(0.12 * x, 1.23 + 0.01 * x, 0), Vector3(0.52 * x, 1.24 + 0.035 * x, 0), 0.075, 0.09)
		m.ink(f.origin, CityShell.WICKER, Color(0.9, 0.74, 0.42))
		for k in 7:
			_rod(m, s, Vector3(0.52 * x, 1.24 + 0.035 * x, 0), Vector3(0.7 * x, 1.2 + 0.03 * k, -0.08 + 0.03 * (k * 3 % 6)), 0.008, 0.003, 4)
		m.ink(f.origin, CityShell.LINEN, Color(0.36, 0.34, 0.37))
	m.ink(f.origin, CityShell.LINEN, Color(0.84, 0.74, 0.54))
	m.lathe(s * _t(0, 1.36, 0), PackedVector2Array([Vector2(0.05, 0), Vector2(0.12, 0.06), Vector2(0.135, 0.15), Vector2(0.1, 0.25), Vector2(0, 0.29)]), 12)
	m.ink(f.origin, CityShell.PLAIN, INKED)
	for x: float in [-0.045, 0.045]:
		m.disc(s * _t(x, 1.53, 0.137), 0.016, 8)
	_box(m, s, Vector3(-0.05, 1.455, 0.125), Vector3(0.05, 1.463, 0.137))
	m.ink(f.origin, CityShell.LINEN, Color(0.17, 0.16, 0.19))
	m.lathe(s * Transform3D(Basis(Vector3.BACK, 0.16), Vector3(0, 1.58, 0)), PackedVector2Array([Vector2(0.27, 0.0), Vector2(0.27, 0.015), Vector2(0.135, 0.03), Vector2(0.12, 0.16), Vector2(0.0, 0.17)]), 16)
	_pigeon(m, s * _t(0.45, 1.36, 0, 0.9), Color(0.55, 0.57, 0.63)) # not frightened
	# from the ladder to the next roof: a lettuce bed to vault, the cucumbers to slide under
	var v := _roof(b, 3.0, -1.5)
	m.ink(f.origin, CityShell.PLANK, WOOD)
	m.block(v, Vector3(2.4, 0.72, 0.6), &"wood")
	m.ink(f.origin, CityShell.SOIL, Color(0.6, 0.5, 0.42))
	_box(m, v, Vector3(-1.13, 0.7, -0.24), Vector3(1.13, 0.74, 0.24))
	for i in 5:
		for k in 16:
			var out := k / 15.0
			var c := Color(0.42, 0.2, 0.2).lerp(Color(0.2, 0.32, 0.1), out) if i % 2 == 0 else Color(0.5, 0.6, 0.24).lerp(Color(0.17, 0.31, 0.09), out)
			_leaf(m, v * _t(-0.92 + i * 0.46, 0.73, 0) * Transform3D(Basis(Vector3.UP, k * 2.4 + i) * Basis(Vector3.BACK, 1.35 - out * 1.0), Vector3.ZERO), 0.08 + out * 0.09, c)
	var g := _roof(b, 3.0, 2.0)
	_under(m, g, 2.1, 1.16, 0.12, 1.0)
	m.ink(f.origin, CityShell.PLANK, Color(0.72, 0.6, 0.38))
	for x: float in [-1.05, 1.05]:
		for z: float in [-0.5, 0.5]:
			_rod(m, g, Vector3(x, 0, z), Vector3(x, 1.34, z), 0.022, 0.018, 6)
	for i in 8:
		_rod(m, g, Vector3(-1.05 + i * 0.3, 1.2, -0.58), Vector3(-1.05 + i * 0.3, 1.2, 0.58), 0.012, 0.012, 5)
	for z: float in [-0.5, 0.0, 0.5]:
		_rod(m, g, Vector3(-1.15, 1.23, z), Vector3(1.15, 1.23, z), 0.014, 0.014, 5)
	for i in 150: # up two corners and all over the top
		var at := Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(1.2, 1.32), rng.randf_range(-0.6, 0.6))
		if i < 44:
			at = Vector3(1.05 if i % 2 else -1.05, rng.randf_range(0.05, 1.2), 0.5 if i % 2 else -0.5)
		var lean := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.3))
		_leaf(m, g * Transform3D(lean, at), rng.randf_range(0.14, 0.22), Color(0.14, 0.27, 0.08).lerp(Color(0.3, 0.43, 0.13), rng.randf()))
	m.ink(f.origin, CityShell.PLAIN, Color(0.2, 0.34, 0.1))
	for i in 6:
		var hang := Vector3(-0.85 + i * 0.34, 1.2, 0.35 * sin(i * 2.3))
		_rod(m, g, hang, hang + Vector3(0.01, -0.17, 0.01), 0.02, 0.016, 7)


## Something to slide under: solid from `low` up, `w` wide, across the runner's way along z.
static func _under(m: CityLandmarks, f: Transform3D, w: float, low: float, h: float, d: float) -> void:
	m.solids.box(f * _t(0, low + h * 0.5, 0), Vector3(w, h, d), &"wood")


## A rail on two trestles, to hang things over.
static func _rail(m: CityLandmarks, f: Transform3D, w: float, y: float) -> void:
	m.ink(f.origin, CityShell.PLANK, Color(0.5, 0.37, 0.26))
	_rod(m, f, Vector3(-w * 0.5 - 0.12, y, 0), Vector3(w * 0.5 + 0.12, y, 0), 0.025, 0.025, 7)
	for x: float in [-w * 0.5, w * 0.5]:
		for z: float in [-0.3, 0.3]:
			_rod(m, f, Vector3(x, 0, z), Vector3(x, y + 0.04, -z * 0.1), 0.022, 0.02, 6)


static func _wig(m: CityLandmarks, s: Transform3D) -> void:
	m.ink(s.origin, CityShell.LINEN, Color(0.93, 0.91, 0.86))
	m.lathe(s, PackedVector2Array([Vector2(0.135, 0), Vector2(0.14, 0.07), Vector2(0.09, 0.15), Vector2(0, 0.175)]), 14)
	for i in 4: # rows of curls down both sides
		for x: float in [-1.0, 1.0]:
			_rod(m, s, Vector3(0.13 * x, -0.01 - i * 0.075, -0.08), Vector3(0.13 * x, -0.01 - i * 0.075, 0.09), 0.036, 0.036, 9)


## One pointed leaf along +x, seen from both sides.
static func _leaf(m: CityLandmarks, f: Transform3D, l: float, c: Color) -> void:
	m.ink(f.origin, CityShell.PLAIN, c)
	var p := [Vector3.ZERO, Vector3(l * 0.5, l * 0.12, l * 0.36), Vector3(l, -l * 0.1, 0), Vector3(l * 0.5, l * 0.12, -l * 0.36)]
	m.shell.quad(f * p[0], f * p[1], f * p[2], f * p[3], Vector2.ZERO, Vector2(l, 0), Vector2(l, l), Vector2(0, l))
	m.shell.quad(f * p[3], f * p[2], f * p[1], f * p[0], Vector2(0, l), Vector2(l, l), Vector2(l, 0), Vector2.ZERO)


## Where a judge hears nothing at all: a deckchair, the wig on its stand, the case under a teapot.
static func recess(m: CityLandmarks, b: Dictionary) -> void:
	var f := _roof(b, -2.6, -0.6, 0.7)
	m.ink(f.origin, CityShell.PLANK, Color(0.66, 0.5, 0.34))
	for x: float in [-0.33, 0.33]:
		_rod(m, f, Vector3(x, 0.02, 0.62), Vector3(x, 1.02, -0.62), 0.021, 0.021, 6)
		_rod(m, f, Vector3(x * 0.9, 0.02, -0.6), Vector3(x * 0.9, 0.46, 0.55), 0.021, 0.021, 6)
	for e: Array in [[1.0, -0.6], [0.45, 0.53], [0.03, 0.62], [0.03, -0.6]]:
		_rod(m, f, Vector3(-0.35, e[0], e[1]), Vector3(0.35, e[0], e[1]), 0.02, 0.02, 6)
	for i in 14: # the canvas sags between its two rails; plain stripes, no quarter's
		for k in 8:
			var at := func(u: float, v: float) -> Vector3:
				return Vector3(-0.3 + 0.6 * u, lerpf(1.0, 0.45, v) - 0.3 * sin(PI * pow(v, 0.8)) + 0.02, lerpf(-0.6, 0.53, v))
			m.ink(f.origin, CityShell.LINEN, Color(0.88, 0.83, 0.72) if k % 2 == 0 else Color(0.45, 0.4, 0.36))
			var q := [at.call(k / 8.0, (i + 1) / 14.0), at.call((k + 1) / 8.0, (i + 1) / 14.0), at.call((k + 1) / 8.0, i / 14.0), at.call(k / 8.0, i / 14.0)]
			m.shell.quad(f * q[0], f * q[1], f * q[2], f * q[3], Vector2(k, i + 1) * 0.08, Vector2(k + 1, i + 1) * 0.08, Vector2(k + 1, i) * 0.08, Vector2(k, i) * 0.08)
			m.shell.quad(f * q[3], f * q[2], f * q[1], f * q[0], Vector2(k, i) * 0.08, Vector2(k + 1, i) * 0.08, Vector2(k + 1, i + 1) * 0.08, Vector2(k, i + 1) * 0.08)
	# the wig
	var s := f * _t(-0.95, 0, -0.25, 0.4)
	m.ink(f.origin, CityShell.PLANK, Color(0.4, 0.26, 0.17))
	m.lathe(s, PackedVector2Array([Vector2(0.17, 0), Vector2(0.16, 0.03), Vector2(0.03, 0.07), Vector2(0.022, 0.95), Vector2(0.085, 1.02), Vector2(0.09, 1.14), Vector2(0, 1.2)]), 12)
	_wig(m, s * _t(0, 1.08, -0.01))
	# tea, on top of the evidence
	var t := f * _t(0.85, 0, 0.1, -0.2)
	_crate(m, t, 0.5, 0.44)
	for i in 6:
		m.ink(f.origin, CityShell.LINEN, PAPER.darkened(0.05 * (i % 3)))
		_box(m, t * _t(-0.02, 0.44 + i * 0.012, 0, 0.13 * (i % 3 - 1)), Vector3(-0.17, 0, -0.13), Vector3(0.17, 0.011, 0.13))
	_teapot(m, t * _t(-0.03, 0.512, 0.0, 0.7))
	# on the way to the next roof: a year of cases to vault, and the other wigs, washed
	var v := _roof(b, 3.3, 0.9, -0.37)
	m.ink(f.origin, CityShell.PLANK, Color(0.42, 0.27, 0.18))
	m.block(v, Vector3(1.9, 0.62, 0.5), &"wood")
	for i in 9:
		var h := 1 + (i * 5) % 3
		for k in h:
			m.ink(f.origin, CityShell.LINEN, [Color(0.4, 0.2, 0.15), Color(0.33, 0.28, 0.22), Color(0.56, 0.44, 0.3), Color(0.24, 0.24, 0.26)][(i * 3 + k) % 4])
			var book := v * _t(-0.8 + i * 0.2, 0.62 + k * 0.05, 0.02 * ((i + k) % 3), 0.05 * ((i * 2 + k) % 5 - 2))
			_box(m, book, Vector3(-0.09, 0, -0.14), Vector3(0.09, 0.046, 0.14))
			m.ink(f.origin, CityShell.LINEN, PAPER)
			_box(m, book, Vector3(-0.08, 0.006, 0.12), Vector3(0.094, 0.04, 0.143))
	var r := _roof(b, 2.35, 3.4, -0.37)
	_rail(m, r, 2.1, 1.46)
	_under(m, r, 2.1, 1.16, 0.34, 0.24)
	for i in 5:
		_wig(m, r * _t(-0.8 + i * 0.4, 1.42, 0, 0.12 * (i % 3 - 1)))


static func _teapot(m: CityLandmarks, f: Transform3D) -> void:
	m.ink(f.origin, CityShell.CLAY, Color(0.62, 0.36, 0.28))
	m.lathe(f, PackedVector2Array([Vector2(0.055, 0), Vector2(0.1, 0.05), Vector2(0.095, 0.11), Vector2(0.05, 0.145), Vector2(0.045, 0.15), Vector2(0.012, 0.165), Vector2(0.018, 0.185), Vector2(0, 0.195)]), 14)
	_rod(m, f, Vector3(0.08, 0.06, 0), Vector3(0.17, 0.14, 0), 0.02, 0.01, 7)
	for i in 5:
		var a := -1.2 + i * 0.6
		var c := a + 0.6
		if i < 4:
			_rod(m, f, Vector3(-0.09 - cos(a) * 0.055, 0.085 + sin(a) * 0.05, 0), Vector3(-0.09 - cos(c) * 0.055, 0.085 + sin(c) * 0.05, 0), 0.009, 0.009, 6)


## The lookout sees nothing up here, and has got on with something else.
static func knitting(m: CityLandmarks, b: Dictionary) -> void:
	var f := _roof(b, 1.5, -3.6, -0.5)
	m.ink(f.origin, CityShell.PLANK, Color(0.52, 0.38, 0.27))
	m.lathe(f * _t(0, 0.44, 0), PackedVector2Array([Vector2(0.17, 0), Vector2(0.18, 0.02), Vector2(0.17, 0.04), Vector2(0, 0.045)]), 14)
	for i in 3:
		var a := TAU * i / 3
		_rod(m, f, Vector3(cos(a) * 0.19, 0, sin(a) * 0.19), Vector3(cos(a) * 0.09, 0.45, sin(a) * 0.09), 0.02, 0.018, 6)
	# the scarf: down off the stool and away over the paving, in bands of odd wool
	var wool := [Color(0.8, 0.74, 0.62), Color(0.3, 0.25, 0.23), Color(0.58, 0.42, 0.29), Color(0.46, 0.49, 0.52)]
	var curve := Curve3D.new()
	for q: Array in [[Vector3(-0.08, 0.5, 0), Vector3(0.05, 0, 0)], [Vector3(0.17, 0.5, 0), Vector3(0.04, 0, 0)], [Vector3(0.22, 0.4, 0.01), Vector3(0, -0.06, 0)],
			[Vector3(0.24, 0.1, 0.03), Vector3(0, -0.06, 0.01)], [Vector3(0.36, 0.02, 0.14), Vector3(0.09, 0, 0.08)], [Vector3(0.45, 0.025, 0.75), Vector3(-0.14, 0, 0.26)],
			[Vector3(-0.35, 0.02, 1.0), Vector3(-0.3, 0, 0.06)], [Vector3(-0.95, 0.025, 1.5), Vector3(-0.02, 0, 0.3)], [Vector3(-0.35, 0.02, 2.0), Vector3(0.3, 0, 0.1)], [Vector3(0.25, 0.02, 2.55), Vector3(0.08, 0, 0.3)]]:
		curve.add_point(q[0], -q[1], q[1])
	var n := int(curve.get_baked_length() / 0.05)
	var last := curve.sample_baked(0.0)
	var side := Vector3(0, 0, 0.12)
	for i in range(1, n + 1):
		var p := curve.sample_baked(curve.get_baked_length() * i / n)
		var way := Vector3(p.x - last.x, 0, p.z - last.z)
		var s := Vector3.UP.cross(way).normalized() * -0.12 if way.length() > 0.03 else side
		m.ink(f.origin, CityShell.LINEN, wool[i / 6 % 4])
		m.shell.quad(f * (last + side), f * (p + s), f * (p - s), f * (last - side), Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.24), Vector2(0, 0.24))
		m.shell.quad(f * (last - side), f * (p - s), f * (p + s), f * (last + side), Vector2(0, 0.24), Vector2(0.05, 0.24), Vector2(0.05, 0), Vector2(0, 0))
		last = p
		side = s
	m.ink(f.origin, CityShell.PLANK, Color(0.82, 0.68, 0.46))
	_rod(m, f, Vector3(-0.1, 0.52, -0.15), Vector3(0.12, 0.52, 0.17), 0.006, 0.005, 5)
	_rod(m, f, Vector3(0.12, 0.525, -0.15), Vector3(-0.08, 0.525, 0.16), 0.006, 0.005, 5)
	# balls of wool in a basket, and one that got away
	var k := f * _t(-0.5, 0, 0.25)
	m.ink(f.origin, CityShell.WICKER, Color(0.8, 0.62, 0.38))
	m.lathe(k, PackedVector2Array([Vector2(0.15, 0), Vector2(0.21, 0.12), Vector2(0.23, 0.2), Vector2(0.21, 0.2), Vector2(0.17, 0.1), Vector2(0, 0.08)]), 14)
	for e: Array in [[k, -0.08, 0.2, 0.02, 0], [k, 0.08, 0.2, 0.06, 1], [k, 0.02, 0.22, -0.09, 2], [f, -0.95, 0.075, 0.75, 3]]:
		m.ink(f.origin, CityShell.ROPE, wool[e[4]])
		m.lathe(e[0] * _t(e[1], e[2] - 0.075, e[3]), PackedVector2Array([Vector2(0.02, 0), Vector2(0.06, 0.025), Vector2(0.077, 0.075), Vector2(0.06, 0.125), Vector2(0, 0.15)]), 10)
	# on the way to the next roof: the wool chest to vault, last winter's scarf to slide under
	var v := _roof(b, -1.0, -1.7)
	m.ink(f.origin, CityShell.PLANK, Color(0.5, 0.36, 0.25))
	m.block(v, Vector3(1.5, 0.66, 0.6), &"wood")
	m.ink(f.origin, CityShell.PLANK, Color(0.6, 0.45, 0.31))
	_box(m, v, Vector3(-0.79, 0.62, -0.34), Vector3(0.79, 0.7, 0.34))
	m.ink(f.origin, CityShell.PLAIN, Color(0.2, 0.19, 0.2))
	for x: float in [-0.5, 0.5]:
		_box(m, v, Vector3(x - 0.03, 0.0, -0.31), Vector3(x + 0.03, 0.71, 0.31))
	var r := _roof(b, -1.0, 2.1)
	_rail(m, r, 1.9, 1.5)
	_under(m, r, 1.9, 1.16, 0.38, 0.2)
	for i in 15: # folded over the rail, both ends down
		m.ink(f.origin, CityShell.LINEN, wool[i / 2 % 4])
		var x := -0.88 + i * 0.118
		var low := 1.13 + 0.03 * sin(i * 0.7)
		_box(m, r, Vector3(x, low, 0.026), Vector3(x + 0.118, 1.53, 0.045))
		_box(m, r, Vector3(x, low + 0.05, -0.045), Vector3(x + 0.118, 1.53, -0.026))
		_box(m, r, Vector3(x, 1.522, -0.045), Vector3(x + 0.118, 1.54, 0.045))


## Draughts, abandoned one move from the end.
static func draughts(m: CityLandmarks, b: Dictionary) -> void:
	var f := _roof(b, -3.0, 1.7, 0.1)
	_crate(m, f, 0.62, 0.6)
	for i in 64:
		var x := -0.24 + (i % 8) * 0.06
		var z := -0.24 + (i / 8) * 0.06
		m.ink(f.origin, CityShell.PLAIN, Color(0.86, 0.78, 0.62) if (i + i / 8) % 2 == 0 else Color(0.25, 0.16, 0.12))
		_box(m, f, Vector3(x, 0.6, z), Vector3(x + 0.06, 0.612, z + 0.06))
	for e: Array in [[1, 0, 0, 1], [5, 2, 0, 1], [6, 5, 0, 2], [3, 4, 1, 1], [2, 7, 1, 1], [4, 7, 1, 2], [0, 5, 1, 1]]:
		m.ink(f.origin, CityShell.PLAIN, Color(0.93, 0.9, 0.82) if e[2] == 0 else Color(0.5, 0.14, 0.1))
		for k: int in e[3]:
			m.lathe(f * _t(-0.21 + e[0] * 0.06, 0.612 + k * 0.012, -0.21 + e[1] * 0.06), PackedVector2Array([Vector2(0.023, 0), Vector2(0.024, 0.006), Vector2(0.021, 0.012), Vector2(0, 0.011)]), 12)
	for e: Array in [[-0.8, 0.0, 0.0], [0.95, 0.25, 1.4]]: # one stool pushed over in a temper
		var s := f * Transform3D(Basis(Vector3.RIGHT, e[2]) if e[2] > 0.0 else Basis(), Vector3(e[0], 0.16 if e[2] > 0.0 else 0.0, e[1]))
		m.ink(f.origin, CityShell.PLANK, Color(0.52, 0.38, 0.27))
		m.lathe(s * _t(0, 0.4, 0), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.17, 0.02), Vector2(0.16, 0.04), Vector2(0, 0.045)]), 14)
		for i in 3:
			var a := TAU * i / 3 + 0.5
			_rod(m, s, Vector3(cos(a) * 0.17, 0, sin(a) * 0.17), Vector3(cos(a) * 0.09, 0.4, sin(a) * 0.09), 0.02, 0.018, 6)
	# what was left of the wine
	m.ink(f.origin, CityShell.CLAY, Color(0.45, 0.5, 0.36))
	m.lathe(f * _t(-0.55, 0, 0.35), PackedVector2Array([Vector2(0.05, 0), Vector2(0.055, 0.16), Vector2(0.02, 0.23), Vector2(0.018, 0.3), Vector2(0, 0.3)]), 12)
	# the pigeons they race, in a loft on legs: vault the game, slide under the birds
	var l := _roof(b, -3.0, -1.6)
	_under(m, l, 2.0, 1.16, 0.75, 0.8)
	m.ink(f.origin, CityShell.PLANK, Color(0.5, 0.38, 0.28))
	for x: float in [-0.96, 0.96]:
		for z: float in [-0.36, 0.36]:
			_box(m, l, Vector3(x - 0.04, 0, z - 0.04), Vector3(x + 0.04, 1.2, z + 0.04))
	m.ink(f.origin, CityShell.PLANK, Color(0.78, 0.74, 0.66))
	_box(m, l, Vector3(-1.0, 1.16, -0.4), Vector3(1.0, 1.21, 0.4))
	_box(m, l, Vector3(-1.0, 1.21, -0.4), Vector3(1.0, 1.72, 0.1))
	for i in 6: # the front, with five doorways
		_box(m, l, Vector3(-1.0 + i * 0.385, 1.21, 0.1), Vector3(-0.93 + i * 0.385, 1.72, 0.24))
	_box(m, l, Vector3(-1.0, 1.55, 0.1), Vector3(1.0, 1.72, 0.24))
	m.ink(f.origin, CityShell.PLANK, Color(0.44, 0.3, 0.22))
	for z: float in [-1.0, 1.0]:
		var o := l * Transform3D(Basis(Vector3.RIGHT, 0.42 * z), Vector3(0, 1.86, 0))
		_box(m, o, Vector3(-1.08, -0.02, minf(0, z * 0.52)), Vector3(1.08, 0.015, maxf(0, z * 0.52)))
	m.ink(f.origin, CityShell.PLAIN, Color(0.13, 0.11, 0.1))
	for i in 5:
		_box(m, l, Vector3(-0.92 + i * 0.385, 1.22, 0.098), Vector3(-0.63 + i * 0.385, 1.55, 0.104))
	for e: Array in [[-0.78, 1.21, 0.3, 0.3, 0.6], [0.0, 1.21, 0.3, -0.5, 0.75], [0.76, 1.21, 0.28, 0.2, 0.42], [0.4, 1.9, 0.0, 1.3, 0.9]]:
		_pigeon(m, l * _t(e[0], e[1], e[2], e[3]), Color(e[4], e[4] * 1.02, e[4] * 1.08))
