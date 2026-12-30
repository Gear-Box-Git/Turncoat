class_name WallTales
extends RefCounted
## Small things on walls at eye height that say somebody lives here: a mended crack, a chalk
## game, a coat on a peg, dye run down from a sill. All of it goes into the merged shell.
## A layout asks for one with {kind "landmark", building, make "tale", side, at, tale, dye?};
## it settles on the nearest stretch of wall without a window, a door or a ladder.

const WIDTH := {"mended": 1.5, "chalk": 2.1, "pegs": 1.6, "notices": 1.5, "shrine": 0.9, "blocked": 1.7, "heights": 0.6}
const CHALK := Color(0.93, 0.92, 0.88)
const TIMBER := Color(0.5, 0.4, 0.32)
const SALT := 1 ## chosen so that no two chalk walls match; test_city_days checks

static var lost: Array[String] = [] ## those that found no room, for the tests
static var drawn := {} ## wall -> the chalk drawings on it, for the tests

var m: CityLandmarks
var f: Transform3D
var rng := RandomNumberGenerator.new()
var wall := ""


static func hang(e: Dictionary, b: Dictionary, p_m: CityLandmarks) -> void:
	var t := WallTales.new()
	t.m = p_m
	t.rng.seed = hash([b.id, e.side, e.at])
	var half: float = (b.size.y if e.side % 2 == 0 else b.size.x) * 0.5
	var foot: Vector3 = Vector3(e.at, 0, b.pos.z) if e.side % 2 == 0 else Vector3(b.pos.x, 0, e.at)
	t.f = CityLandmarks.frame(foot + LayoutKit.normal(e.side) * half, e.side * 90.0)
	var span: float = (b.size.x if e.side % 2 == 0 else b.size.y) * 0.5
	var centre: float = (t.f.affine_inverse() * (b.pos as Vector3)).x
	var x := NAN
	if e.tale == "dye_run":
		x = t._under_a_window(centre, span)
	else:
		x = t._free(WIDTH[e.tale], centre, span)
	if is_nan(x):
		lost.append("%s on %s, side %d" % [e.tale, b.id, e.side])
		push_warning("WallTales: no room for " + lost[-1])
		return
	t.f = t.f * Transform3D(Basis(), Vector3(x, 0, 0))
	t.m.shell.aim(t.f.origin)
	t.wall = "%s %d %.1f" % [b.id, e.side, e.at]
	t.call(StringName("_" + str(e.tale)), e)


# --- where --------------------------------------------------------------------

## What already takes up this wall below 3 m: [x, half width, is a window].
func _taken() -> Array:
	var out := []
	var inv := f.affine_inverse()
	var batch := m.props.batch
	for key: Vector3i in batch._lists:
		var n := String(batch._names[key.z])
		var half := 0.0
		if n.begins_with("win_") and not n.begins_with("win_far") and n != "win_inner":
			half = 1.3 if not n.ends_with("bare") else 0.75
		elif n.begins_with("door_"):
			half = 1.35 if n == "door_b" else 1.0
		elif n == "downpipe":
			half = 0.18
		else:
			continue
		var rows: PackedFloat32Array = batch._lists[key].f
		for i in range(0, rows.size(), 16):
			var p := inv * Vector3(rows[i + 3], rows[i + 7], rows[i + 11])
			if absf(p.z) < 0.5 and p.y < 2.6 and absf(p.x) < 14.0:
				out.append([p.x, half, n.begins_with("win_")])
	for l in m.city.layouts:
		for c: Dictionary in l.climbs:
			var p := inv * (c.pos as Vector3)
			if absf(p.z) < 0.8 and p.y < 2.0:
				out.append([p.x, float(c.size.x) * 0.5 + 0.15, false])
		for c: Dictionary in l.banners:
			var p := inv * (c.bottom as Vector3)
			if absf(p.z) < 1.2 and p.y < 2.4:
				out.append([p.x, float(c.w) * 0.5, false])
	return out


func _free(w: float, centre: float, span: float) -> float:
	var taken := _taken()
	for i in 80:
		var x := 0.12 * ceilf(i * 0.5) * (1.0 if i % 2 == 0 else -1.0)
		if absf(x - centre) + w * 0.5 > span - 0.15:
			continue
		if taken.all(func(t: Array) -> bool: return absf(t[0] - x) > t[1] + w * 0.5):
			return x
	return NAN


func _under_a_window(centre: float, span: float) -> float:
	var best := NAN
	for t: Array in _taken():
		if t[2] and absf(t[0] - centre) < span and (is_nan(best) or absf(t[0]) < absf(best)):
			best = t[0]
	return best


# --- drawing ------------------------------------------------------------------

func _p(x: float, y: float, z := 0.012) -> Vector3:
	return f * Vector3(x, y, z)


## A stroke on the wall, a little uneven, as a hand would draw it.
func _line(a: Vector2, b: Vector2, w: float, z := 0.012) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 0.16))
	var side := (b - a).normalized().orthogonal() * w * 0.5
	var last := a
	var lw := side * rng.randf_range(0.6, 1.2)
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n) + (side.normalized() * rng.randf_range(-0.012, 0.012) if i < n else Vector2.ZERO)
		var nw := side * rng.randf_range(0.6, 1.2)
		m.shell.quad(_p(last.x + lw.x, last.y + lw.y, z), _p(last.x - lw.x, last.y - lw.y, z), _p(q.x - nw.x, q.y - nw.y, z), _p(q.x + nw.x, q.y + nw.y, z), last, last, q, q)
		m.shell.quad(_p(q.x + nw.x, q.y + nw.y, z), _p(q.x - nw.x, q.y - nw.y, z), _p(last.x - lw.x, last.y - lw.y, z), _p(last.x + lw.x, last.y + lw.y, z), q, q, last, last)
		last = q
		lw = nw


func _loop(c: Vector2, r: Vector2, w: float, z := 0.012) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		_line(c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(b), sin(b)) * r, w, z)


## A patch with a ragged edge.
func _patch(c: Vector2, r: Vector2, layer: int, tint: Color, z: float, rough := 0.22) -> void:
	m.shell.ink(layer, tint)
	var pts: Array[Vector2] = []
	for i in 22:
		var a := TAU * i / 22.0
		# between an oval and a box, as a trowel leaves it
		var d := Vector2(cos(a), sin(a))
		d /= pow(pow(absf(d.x), 3.0) + pow(absf(d.y), 3.0), 1.0 / 3.0)
		pts.append(c + d * r * rng.randf_range(1.0 - rough, 1.0))
	for i in 22:
		var a := pts[i]
		var b := pts[(i + 1) % 22]
		m.shell.tri(_p(c.x, c.y, z), _p(a.x, a.y, z), _p(b.x, b.y, z), c, a, b)


func _box(lo: Vector3, hi: Vector3) -> void:
	m.shell.box(f, lo, hi, true)


# --- the tales ----------------------------------------------------------------

## A long crack somebody has filled twice, and stitched with iron the second time.
func _mended(_e: Dictionary) -> void:
	var pts: Array[Vector2] = [Vector2(-0.5, 0.3), Vector2(-0.22, 0.8), Vector2(-0.3, 1.2), Vector2(0.1, 1.65), Vector2(0.06, 2.1), Vector2(0.42, 2.6)]
	for i in pts.size() - 1:
		_patch((pts[i] + pts[i + 1]) * 0.5, Vector2(0.24, 0.36), CityShell.PLASTER, Color(0.97, 0.95, 0.9) * rng.randf_range(0.9, 1.0), 0.006 + i * 0.001, 0.3)
	m.shell.ink(CityShell.PLAIN, Color("6b5f50"))
	for i in pts.size() - 1:
		_line(pts[i], pts[i + 1], 0.022, 0.014)
	m.shell.ink(CityShell.IRON, Color(0.3, 0.27, 0.25))
	for i in [1, 2, 3, 4]:
		var c := pts[i]
		_box(Vector3(c.x - 0.2, c.y - 0.018, 0.01), Vector3(c.x + 0.2, c.y + 0.018, 0.035))
		for s: float in [-0.2, 0.2]:
			_box(Vector3(c.x + s - 0.02, c.y - 0.05, 0.0), Vector3(c.x + s + 0.02, c.y + 0.05, 0.04))


## What the children draw: strokes as x0, y0, x1, y1 and loops as x, y, rx, ry, about 0.7 m across.
const DRAWINGS := {
	"house": [[[-0.3, -0.25, 0.3, -0.25], [0.3, -0.25, 0.3, 0.12], [0.3, 0.12, -0.3, 0.12], [-0.3, 0.12, -0.3, -0.25], [-0.35, 0.12, 0, 0.4], [0, 0.4, 0.35, 0.12], [-0.08, -0.25, -0.08, 0.0], [-0.08, 0, 0.08, 0], [0.08, 0, 0.08, -0.25], [0.17, 0.27, 0.17, 0.45]], []],
	"sun": [[[0.17, 0, 0.3, 0.02], [0.12, 0.12, 0.22, 0.22], [0, 0.17, 0.01, 0.31], [-0.12, 0.12, -0.21, 0.2], [-0.17, 0, -0.3, -0.01], [-0.12, -0.12, -0.2, -0.22], [0, -0.17, 0, -0.29], [0.12, -0.12, 0.22, -0.2]], [[0, 0, 0.13, 0.13]]],
	"cat": [[[0.13, 0.09, 0.15, 0.24], [0.15, 0.24, 0.21, 0.15], [0.25, 0.15, 0.31, 0.24], [0.31, 0.24, 0.32, 0.09], [-0.14, -0.13, -0.14, -0.28], [0.06, -0.13, 0.06, -0.28], [-0.24, 0, -0.36, 0.25]], [[-0.04, -0.03, 0.2, 0.13], [0.22, 0.07, 0.1, 0.09]]],
	"boat": [[[-0.34, -0.1, 0.34, -0.1], [0.34, -0.1, 0.2, -0.28], [0.2, -0.28, -0.2, -0.28], [-0.2, -0.28, -0.34, -0.1], [0, -0.1, 0, 0.4], [0.03, 0.36, 0.28, -0.02], [0.28, -0.02, 0.03, -0.02], [-0.03, 0.28, -0.22, -0.02], [-0.22, -0.02, -0.03, -0.02], [-0.4, -0.35, -0.2, -0.32], [-0.12, -0.35, 0.1, -0.32], [0.18, -0.35, 0.38, -0.32]], []],
	"warden": [[[-0.2, 0.3, 0.2, 0.3], [-0.12, 0.3, -0.1, 0.42], [-0.1, 0.42, 0.1, 0.42], [0.1, 0.42, 0.12, 0.3], [-0.07, 0.13, 0, 0.16], [0, 0.16, 0.07, 0.13], [0, 0.07, -0.2, -0.24], [0, 0.07, 0.2, -0.24], [-0.2, -0.24, 0.2, -0.24], [-0.07, -0.24, -0.07, -0.37], [0.07, -0.24, 0.07, -0.37], [-0.07, -0.03, -0.27, 0.1], [0.07, -0.03, 0.3, -0.03], [0.3, -0.35, 0.3, 0.35]], [[0, 0.18, 0.11, 0.11]]],
	"fish": [[[-0.2, 0, -0.36, 0.15], [-0.36, 0.15, -0.33, -0.15], [-0.33, -0.15, -0.2, 0], [0.09, 0.12, 0.05, -0.12], [-0.04, 0.12, -0.08, -0.12]], [[0.05, 0, 0.26, 0.14], [0.2, 0.04, 0.018, 0.018]]],
	"goose": [[[0.17, -0.02, 0.2, 0.24], [0.33, 0.29, 0.43, 0.26], [0.43, 0.26, 0.33, 0.24], [-0.05, -0.17, -0.05, -0.33], [0.08, -0.17, 0.08, -0.33], [-0.05, -0.33, 0.02, -0.33], [0.08, -0.33, 0.15, -0.33], [-0.25, 0, -0.38, 0.1]], [[-0.02, -0.04, 0.24, 0.14], [0.26, 0.27, 0.075, 0.065]]],
	"noughts": [[[-0.1, -0.28, -0.1, 0.28], [0.1, -0.28, 0.1, 0.28], [-0.3, -0.1, 0.3, -0.1], [-0.3, 0.1, 0.3, 0.1], [-0.25, 0.15, -0.15, 0.25], [-0.25, 0.25, -0.15, 0.15], [-0.05, -0.05, 0.05, 0.05], [-0.05, 0.05, 0.05, -0.05], [0.15, -0.25, 0.25, -0.15], [0.15, -0.15, 0.25, -0.25], [-0.3, 0.31, 0.31, -0.3]], [[0.2, 0.2, 0.055, 0.055], [-0.2, -0.2, 0.055, 0.055]]],
	"dome": [[[-0.3, -0.3, 0.3, -0.3], [-0.24, -0.3, -0.24, 0], [0.24, -0.3, 0.24, 0], [-0.28, 0, 0.28, 0], [-0.24, 0, -0.17, 0.2], [-0.17, 0.2, 0, 0.29], [0, 0.29, 0.17, 0.2], [0.17, 0.2, 0.24, 0], [0, 0.29, 0, 0.42]], [[0, -0.14, 0.07, 0.09]]],
	"friends": [[[-0.18, 0.13, -0.18, -0.1], [-0.18, -0.1, -0.27, -0.33], [-0.18, -0.1, -0.1, -0.33], [0.18, 0.05, 0.18, -0.12], [0.18, -0.12, 0.1, -0.33], [0.18, -0.12, 0.27, -0.33], [-0.18, 0.05, 0, -0.03], [0, -0.03, 0.18, 0], [-0.18, 0.05, -0.34, -0.05], [0.18, 0, 0.35, 0.1]], [[-0.18, 0.23, 0.1, 0.1], [0.18, 0.14, 0.09, 0.09]]],
}


## Three drawings, no two walls with the same three, and a game on the paving below.
func _chalk(_e: Dictionary) -> void:
	m.shell.ink(CityShell.PLAIN, CHALK)
	rng.seed = hash([wall, SALT])
	var left := DRAWINGS.keys()
	var picked: Array[String] = []
	for i in 3:
		var pick: String = left.pop_at(rng.randi() % left.size())
		picked.append(pick)
		var at := Vector2(-0.72 + i * 0.72 + rng.randf_range(-0.04, 0.04), rng.randf_range(0.72, 1.12))
		var k := Vector2(rng.randf_range(0.78, 1.0), rng.randf_range(0.78, 1.0))
		if rng.randf() < 0.5 and pick != "noughts":
			k.x = -k.x
		for l: Array in DRAWINGS[pick][0]:
			_line(at + Vector2(l[0], l[1]) * k, at + Vector2(l[2], l[3]) * k, 0.024)
		for l: Array in DRAWINGS[pick][1]:
			_loop(at + Vector2(l[0], l[1]) * k, Vector2(l[2], l[3]) * k.abs(), 0.024 if l[2] > 0.03 else 0.014)
	picked.sort()
	drawn[wall] = " ".join(picked)
	# the paving: the same strokes, laid flat
	var upright := f
	f = f * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(rng.randf_range(-0.3, 0.3), 0.005, 0.5))
	if rng.randf() < 0.35: # a snail to hop round instead
		var last := Vector2(0.62, -0.75)
		for i in range(1, 34):
			var q := Vector2(0, -0.75) + Vector2.from_angle(i * 0.42) * (0.62 - i * 0.0165)
			_line(last, q, 0.03, 0.02)
			if i % 3 == 0 and i < 20:
				_line(q, Vector2(0, -0.75) + Vector2.from_angle(i * 0.42) * (0.62 - (i + 15) * 0.0165), 0.026, 0.02)
			last = q
		f = upright
		return
	var y := 0.0
	var rows: Array = [[1, 1, 2, 1, 2, 1], [1, 2, 1, 2, 1], [1, 1, 1, 2, 1, 2]][rng.randi() % 3]
	for row: int in rows:
		for c in row:
			var x0 := -0.24 * row + c * 0.48
			for l: Array in [[x0, y, x0 + 0.46, y], [x0 + 0.46, y, x0 + 0.46, y - 0.42], [x0 + 0.46, y - 0.42, x0, y - 0.42], [x0, y - 0.42, x0, y]]:
				_line(Vector2(l[0], l[1]), Vector2(l[2], l[3]), 0.03, 0.02)
		y -= 0.44
	f = upright


## A rail by a door that is not there any more: a coat, a hat, one peg free.
func _pegs(_e: Dictionary) -> void:
	m.shell.ink(CityShell.PLANK, TIMBER)
	_box(Vector3(-0.72, 1.72, 0.0), Vector3(0.72, 1.84, 0.035))
	for i in 4:
		var x := -0.54 + i * 0.36
		_box(Vector3(x - 0.015, 1.755, 0.03), Vector3(x + 0.015, 1.785, 0.13))
	# undyed wool, so that nobody takes it for cloth that is wet or worth stealing
	var cloth: Color = [Color(0.42, 0.35, 0.28), Color(0.5, 0.46, 0.4), Color(0.33, 0.29, 0.26)][rng.randi() % 3]
	# the coat: folds from the peg outwards, longer at the back
	var n := 14
	for i in n:
		var u := float(i) / n
		var v := float(i + 1) / n
		var za := 0.07 + 0.045 * sin(u * 21.0)
		var zb := 0.07 + 0.045 * sin(v * 21.0)
		m.shell.ink(CityShell.LINEN, cloth.darkened(0.16 + 0.16 * sin(u * 21.0 + 0.9)))
		var top := func(t: float) -> Vector2: return Vector2(-0.18 + (t - 0.5) * 0.3, 1.77 - 0.16 * absf(t - 0.5))
		var hem := func(t: float) -> Vector2: return Vector2(-0.18 + (t - 0.5) * 0.62, 0.62 + 0.06 * sin(t * 9.0))
		var a: Vector2 = top.call(u)
		var b: Vector2 = top.call(v)
		var c: Vector2 = hem.call(v)
		var d: Vector2 = hem.call(u)
		m.shell.quad(_p(d.x, d.y, za), _p(c.x, c.y, zb), _p(b.x, b.y, 0.09), _p(a.x, a.y, 0.09), d, c, b, a)
	m.shell.ink(CityShell.WICKER, Color(0.86, 0.72, 0.46))
	m.lathe(f * Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(0.54, 1.68, 0.05)), PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.215, 0.015), Vector2(0.12, 0.03), Vector2(0.11, 0.12), Vector2(0.0, 0.145)]), 14)


## Bills pasted over older bills; somebody has torn the newest across.
func _notices(_e: Dictionary) -> void:
	for i in 7:
		var c := Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(1.1, 1.85))
		var h := Vector2(rng.randf_range(0.15, 0.22), rng.randf_range(0.2, 0.29))
		var turn := rng.randf_range(-0.1, 0.1)
		var z := 0.008 + i * 0.003
		var torn := rng.randf_range(0.2, 0.7) if i in [2, 4, 6] else 0.0
		var at := func(x: float, y: float) -> Vector2: return c + (Vector2(x, y) * h).rotated(turn)
		m.shell.ink(CityShell.LINEN, Color(0.9, 0.84, 0.7) * rng.randf_range(0.74, 1.0))
		var cut: Array[float] = []
		for k in 7:
			cut.append(-1.0 + (torn * 1.6 + rng.randf_range(-0.12, 0.12) if torn > 0.0 else 0.0))
		for k in 6:
			var x0 := -1.0 + k / 3.0
			var x1 := x0 + 1.0 / 3.0
			var q: Array = [at.call(x0, cut[k]), at.call(x1, cut[k + 1]), at.call(x1, 1.0), at.call(x0, 1.0)]
			m.shell.quad(_p(q[0].x, q[0].y, z), _p(q[1].x, q[1].y, z), _p(q[2].x, q[2].y, z), _p(q[3].x, q[3].y, z), q[0], q[1], q[2], q[3])
		m.shell.ink(CityShell.PLAIN, Color("3a3129"))
		for k in 6:
			var y := 0.76 - k * 0.25
			if y < -0.9 + torn * 1.6 + 0.2:
				break
			var long := 0.72 if k > 0 else 0.45
			_line(at.call(-long, y), at.call(long if k % 3 != 2 else 0.2, y), 0.05 if k == 0 else 0.018, z + 0.0015)


## A niche with a saint of no colour, a candle stub and this morning's flowers.
func _shrine(e: Dictionary) -> void:
	m.shell.ink(CityShell.STONE, Color(0.86, 0.82, 0.73))
	for x: float in [-0.34, 0.26]:
		_box(Vector3(x, 1.2, 0.0), Vector3(x + 0.08, 1.9, 0.15))
	_box(Vector3(-0.42, 1.1, 0.0), Vector3(0.42, 1.2, 0.24))
	m.shell.ink(CityShell.PLAIN, Color("2b3a5c"))
	m._face(f, -0.27, 0.27, 1.2, 1.92, 0.012)
	m.shell.ink(CityShell.CLAY, Color(0.86, 0.6, 0.46))
	for s: float in [-1.0, 1.0]:
		var slope := f * Transform3D(Basis(Vector3.BACK, -0.55 * s), Vector3(0.23 * s, 2.0, 0.0))
		m.shell.box(slope, Vector3(-0.29, -0.03, 0.0), Vector3(0.29, 0.03, 0.26), true)
	m.shell.ink(CityShell.STONE, Color(0.93, 0.9, 0.84))
	m.lathe(f * Transform3D(Basis(), Vector3(0, 1.2, 0.09)), PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.085, 0.12), Vector2(0.06, 0.3), Vector2(0.075, 0.37), Vector2(0.035, 0.43), Vector2(0.055, 0.49), Vector2(0.045, 0.55), Vector2(0, 0.585)]), 10)
	m.shell.ink(CityShell.LINEN, Color(0.94, 0.9, 0.78))
	m.lathe(f * Transform3D(Basis(), Vector3(-0.19, 1.2, 0.16)), PackedVector2Array([Vector2(0.03, 0), Vector2(0.028, 0.09), Vector2(0, 0.095)]), 8)
	m.shell.ink(CityShell.LAMP, Color(1.0, 0.72, 0.3))
	m.lathe(f * Transform3D(Basis(), Vector3(-0.19, 1.3, 0.16)), PackedVector2Array([Vector2(0.0, 0), Vector2(0.012, 0.018), Vector2(0, 0.05)]), 6)
	var bloom: Color = Dye.color(e.get("dye", Dye.RED))
	for i in 9:
		m.shell.ink(CityShell.PLAIN, bloom.lerp(Color.WHITE, rng.randf_range(0.0, 0.5)))
		m.lathe(f * Transform3D(Basis(Vector3.RIGHT, rng.randf_range(0.0, 1.0)), Vector3(rng.randf_range(0.1, 0.28), 1.2 + rng.randf_range(0.0, 0.1), rng.randf_range(0.13, 0.2))), PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.02), Vector2(0.0, 0.035)]), 6)


## A doorway bricked up long ago, with its step still there.
func _blocked(_e: Dictionary) -> void:
	m.shell.ink(CityShell.STONE, Color(0.85, 0.81, 0.72))
	for x: float in [-0.76, 0.56]:
		_box(Vector3(x, 0.0, 0.0), Vector3(x + 0.2, 2.25, 0.07))
	_box(Vector3(-0.84, 2.25, 0.0), Vector3(0.84, 2.5, 0.09))
	m.shell.box(f, Vector3(-0.72, 0.0, 0.0), Vector3(0.72, 0.12, 0.3), true)
	m.shell.ink(CityShell.BRICK, Color(0.9, 0.84, 0.78))
	m._face(f, -0.57, 0.57, 0.12, 2.25, 0.02)
	_patch(Vector2(-0.12, 0.62), Vector2(0.4, 0.44), CityShell.PLASTER, Color(0.9, 0.86, 0.78), 0.026, 0.34)


## Two children, measured against the wall every spring.
func _heights(_e: Dictionary) -> void:
	for c in 2:
		m.shell.ink(CityShell.PLAIN, [Color("5d3b2a"), Color("2e4a72")][c])
		var y := 0.86 + c * 0.05
		for i in 6:
			_line(Vector2(-0.2 + c * 0.24, y), Vector2(-0.06 + c * 0.24, y + 0.004), 0.016)
			_line(Vector2(-0.03 + c * 0.24, y + 0.012), Vector2(0.03 + c * 0.24, y + 0.012), 0.009)
			y += rng.randf_range(0.05, 0.12)


## Someone emptied a dye pan out of the window, more than once.
func _dye_run(e: Dictionary) -> void:
	var dye: int = e.get("dye", Dye.BLUE)
	for i in 13:
		var x := rng.randf_range(-0.55, 0.55)
		var w := rng.randf_range(0.03, 0.11)
		var low := rng.randf_range(0.05, 0.55) if i % 3 == 0 else rng.randf_range(0.35, 0.8)
		var tint := Dye.color(dye).lerp(Color(0.8, 0.74, 0.64), rng.randf_range(0.25, 0.6))
		m.shell.ink(CityShell.PLASTER, tint)
		var last := 1.0
		var wide := w
		for k in 5:
			var y := lerpf(0.98, low, (k + 1) / 5.0)
			var nw := w * (0.9 - 0.16 * k) if k < 4 else 0.004
			m.shell.quad(_p(x - nw, y, 0.006 + i * 0.0006), _p(x + nw, y, 0.006 + i * 0.0006), _p(x + wide, last, 0.006 + i * 0.0006), _p(x - wide, last, 0.006 + i * 0.0006), Vector2(x - nw, y), Vector2(x + nw, y), Vector2(x + wide, last), Vector2(x - wide, last))
			last = y
			wide = nw
