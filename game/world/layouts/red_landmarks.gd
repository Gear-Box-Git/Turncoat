extends RefCounted
## What makes the courts the courts. Called by CityLandmarks; frames run x along
## the front, y up, z out. Everything is drawn into the shell.

const STONE := Color(0.96, 0.9, 0.8)
const PALE := Color(1.0, 0.95, 0.86)
const DARK := Color(0.62, 0.56, 0.5)
const SOOT := Color("3a3a3e")


static func _on(f: Transform3D, x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return f * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(x, y, z))


## A plain block for looks, lo to hi.
static func _look(m: CityLandmarks, f: Transform3D, lo: Vector3, hi: Vector3) -> void:
	m.shell.box(f, lo, hi, true)


static func _face(m: CityLandmarks, f: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	m.shell.quad(f * Vector3(x0, y0, z), f * Vector3(x1, y0, z), f * Vector3(x1, y1, z), f * Vector3(x0, y1, z),
		Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1))


## A painted panel of the quarter's diamonds in a stone frame, facing +z.
static func _diamonds(m: CityLandmarks, f: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	m.ink(f.origin, CityShell.FRIEZE, Dye.color(Dye.RED), 0.0, Dye.RED)
	_face(m, f, x0, x1, y0, y1, z)


## Cut stones up a corner, long and short.
static func _quoins(m: CityLandmarks, f: Transform3D, hw: float, hd: float, top: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var y := 0.0
			var i := 0
			while y < top - 0.3:
				var a := 0.95 if i % 2 == 0 else 0.6
				var b := 0.6 if i % 2 == 0 else 0.95
				var p := Vector3(sx * hw, y, sz * hd)
				_look(m, f, Vector3(minf(p.x + sx * 0.07, p.x - sx * a), y + 0.02, minf(p.z + sz * 0.07, p.z - sz * b)),
					Vector3(maxf(p.x + sx * 0.07, p.x - sx * a), y + 0.53, maxf(p.z + sz * 0.07, p.z - sz * b)))
				y += 0.55
				i += 1


## Gable-shaped pediment standing on y 0: w wide, `rise` high, d deep.
static func _pediment(m: CityLandmarks, f: Transform3D, w: float, rise: float, d: float) -> void:
	var h := w * 0.5
	var z := d * 0.5
	m.ink(f.origin, CityShell.STONE, STONE)
	m.shell.tri(f * Vector3(-h, 0, z - 0.18), f * Vector3(h, 0, z - 0.18), f * Vector3(0, rise, z - 0.18), Vector2(-h, 0), Vector2(h, 0), Vector2(0, rise))
	var slope := Vector2(h, rise).length()
	var tilt := rad_to_deg(atan2(rise, h))
	for s: float in [-1.0, 1.0]: # raking cornices, with tiles behind
		var r := f * Transform3D(Basis(Vector3.BACK, deg_to_rad(-tilt * s)), Vector3(s * h * 0.5, rise * 0.5, 0))
		m.ink(f.origin, CityShell.STONE, PALE)
		_look(m, r, Vector3(-slope * 0.5 - 0.1, -0.12, z - 0.4), Vector3(slope * 0.5 + 0.1, 0.16, z + 0.08))
		m.ink(f.origin, CityShell.TILEFAR, Color.WHITE, 0.88, Dye.RED)
		var a := Vector3(s * h, 0.06, 0)
		var b := Vector3(0, rise + 0.06, 0)
		var p: Array[Vector3] = [a + Vector3(0, 0, z - 0.3), a - Vector3(0, 0, z), b - Vector3(0, 0, z), b + Vector3(0, 0, z - 0.3)]
		if s > 0:
			m.shell.plane(f * p[0], f * p[1], f * p[2], f * p[3])
		else:
			m.shell.plane(f * p[1], f * p[0], f * p[3], f * p[2])
	var pts := PackedVector3Array()
	for e: float in [-z, z]:
		pts.append_array(PackedVector3Array([Vector3(-h, 0, e), Vector3(h, 0, e), Vector3(0, rise + 0.12, e)]))
	m.solids.hull(f, pts, &"tile")


## Iron bars over an opening, centred on x.
static func _grille(m: CityLandmarks, f: Transform3D, x: float, y0: float, y1: float, w: float, z: float, n := 4) -> void:
	for i in n:
		var u := x + w * ((i + 0.5) / n - 0.5)
		_look(m, f, Vector3(u - 0.018, y0, z - 0.018), Vector3(u + 0.018, y1, z + 0.018))
	for v: float in [0.22, 0.78]:
		var y := lerpf(y0, y1, v)
		_look(m, f, Vector3(x - w * 0.5 - 0.05, y - 0.025, z - 0.03), Vector3(x + w * 0.5 + 0.05, y + 0.025, z + 0.03))


## The campanile's open bell stage: four arches on the parapet line, a bell, a
## tiled cap. The deck stays free to stand on and the view open on every side.
static func belfry(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	var foot := CityLandmarks.frame(Vector3(b.pos.x, 0, b.pos.z))
	var hw: float = b.size.x * 0.5
	var top := CityBuilding.height(b)
	m.ink(b.pos, CityShell.STONE, PALE)
	_quoins(m, foot, hw, hw, top - 0.9)
	for side in 4: # blind niches and painted panels up the shaft
		var f := CityLandmarks.frame(b.pos + LayoutKit.normal(side) * hw, side * 90.0)
		_diamonds(m, f, -1.9, 1.9, 19.32, 20.1, 0.05)
		m.ink(b.pos, CityShell.STONE, PALE)
		_look(m, f, Vector3(-2.05, 19.17, 0), Vector3(2.05, 19.32, 0.12))
		_look(m, f, Vector3(-2.05, 20.1, 0), Vector3(2.05, 20.25, 0.12))
	var d := CityLandmarks.frame(b.pos + Vector3.UP * top)
	var tall := 4.6
	for side in 4:
		var f := d * CityLandmarks.frame(LayoutKit.normal(side) * (hw - 0.4), side * 90.0)
		m.ink(b.pos, CityShell.STONE, STONE)
		m.arch(f, hw * 2.0 - 0.2, tall, 0.5, 4.0, 2.2, false, 14)
		for s: float in [-1.0, 1.0]: # impost blocks where the curve starts
			_look(m, f, Vector3(minf(s * 1.92, s * 2.75), 2.05, -0.3), Vector3(maxf(s * 1.92, s * 2.75), 2.25, 0.32))
		_look(m, f, Vector3(-0.2, 4.1, 0.2), Vector3(0.2, 4.6, 0.36)) # keystone
		m.solids.box(f * Transform3D(Basis(), Vector3(0, 4.4, 0)), Vector3(hw * 2.0, 0.4, 0.5), &"stone")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			m.solids.box(d * Transform3D(Basis(), Vector3(sx * 2.5, tall * 0.5, sz * 2.5)), Vector3(0.8, tall, 0.8), &"stone")
	m.ink(b.pos, CityShell.STONE, PALE)
	m.shell.moulding(_on(d, 0, 0, 0), hw - 0.1, hw - 0.1, tall + 0.36, CityBuilding.CORNICE)
	m.cap(_on(d, 0, tall + 0.36, 0), hw + 0.3, hw + 0.3, 3.9, Dye.RED)
	m.ink(b.pos, CityShell.BRASS, Color("d2a44c"))
	m.lathe(_on(d, 0, tall + 4.1, 0), PackedVector2Array([Vector2(0.12, 0), Vector2(0.08, 0.35), Vector2(0.26, 0.55), Vector2(0.3, 0.75), Vector2(0.2, 0.98), Vector2(0.04, 1.08), Vector2(0.03, 1.9), Vector2(0.0, 1.95)]), 12)
	m.bell(_on(d, 0, tall - 0.35, 0), 1.15)
	m.ink(b.pos, CityShell.PLANK, Color(0.5, 0.4, 0.32))
	_look(m, d, Vector3(-2.5, tall - 0.4, -0.13), Vector3(2.5, tall - 0.12, 0.13))
	_look(m, d, Vector3(-0.13, tall - 0.4, -2.5), Vector3(0.13, tall - 0.12, 2.5))
	TowerNooks.ringer(m, d)


## The Courts: four columns two floors tall, steps and a pediment.
static func court_front(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	var f := CityLandmarks.frame(Vector3(b.pos.x, 0, b.pos.z + b.size.y * 0.5))
	m.ink(f.origin, CityShell.FLAGS, Color(1.0, 0.95, 0.88))
	m.block(_on(f, 0, 0, 1.35), Vector3(9.4, 0.17, 2.7))
	m.block(_on(f, 0, 0.17, 1.15), Vector3(9.0, 0.17, 2.3))
	m.ink(f.origin, CityShell.STONE, PALE)
	for x: float in [-3.75, -1.6, 1.6, 3.75]:
		m.column(_on(f, x, 0.34, 1.7), 5.5, 0.3)
		_look(m, f, Vector3(x - 0.32, 0.34, 0), Vector3(x + 0.32, 5.84, 0.12)) # flat pilaster behind each
	m.block(_on(f, 0, 5.84, 1.05), Vector3(8.8, 0.95, 2.1))
	_look(m, f, Vector3(-4.55, 6.65, -0.02), Vector3(4.55, 6.87, 2.3))
	_diamonds(m, f, -4.2, 4.2, 6.02, 6.52, 2.115)
	_pediment(m, _on(f, 0, 6.85, 1.1), 9.1, 1.75, 2.3)
	# brass scales in the pediment
	m.ink(f.origin, CityShell.BRASS, Color("d2a44c"))
	_balance(m, _on(f, 0, 7.0, 2.12), 0.95, 0.75, 0.0)


## A pair of scales on a stem: h high, arms `a` long.
static func _balance(m: CityLandmarks, f: Transform3D, h: float, a: float, tip := 0.1) -> void:
	var t := a * 0.045
	_look(m, f, Vector3(-t, 0, -t), Vector3(t, h, t))
	var beam := f * Transform3D(Basis(Vector3.BACK, tip), Vector3(0, h, 0))
	_look(m, beam, Vector3(-a, -t, -t), Vector3(a, t, t))
	for s: float in [-1.0, 1.0]:
		var hang: Vector3 = beam * Vector3(s * a, 0, 0)
		var g := Transform3D(f.basis, hang)
		var drop := a * 0.75
		var r := a * 0.36
		for k in 3: # chains
			var q := Vector3(sin(TAU * k / 3.0), 0, cos(TAU * k / 3.0)) * r * 0.92
			var way := Vector3(q.x, -drop, q.z)
			var up := -way.normalized()
			var x := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
			_look(m, g * Transform3D(Basis(x, up, x.cross(up)), way), Vector3(-0.012, 0, -0.012), Vector3(0.012, way.length(), 0.012))
		m.lathe(g * Transform3D(Basis(), Vector3(0, -drop, 0)), PackedVector2Array([Vector2(0.0, -r * 0.4), Vector2(r * 0.6, -r * 0.28), Vector2(r, 0.0), Vector2(r * 1.05, 0.02), Vector2(r * 0.95, 0.02), Vector2(r * 0.55, -r * 0.2), Vector2(0.0, -r * 0.3)]), 14)


## The Scales, in the middle of the great court. One pan hangs lower.
static func scales(e: Dictionary, _b: Dictionary, m: CityLandmarks) -> void:
	var f := CityLandmarks.frame(e.at, e.get("yaw", 0.0))
	m.ink(e.at, CityShell.FLAGS, Color(1.0, 0.95, 0.88))
	m.block(f, Vector3(2.7, 0.22, 2.7))
	m.block(_on(f, 0, 0.22, 0), Vector3(2.1, 0.22, 2.1))
	m.ink(e.at, CityShell.STONE, PALE)
	m.block(_on(f, 0, 0.44, 0), Vector3(1.3, 1.25, 1.3))
	_look(m, f, Vector3(-0.74, 0.44, -0.74), Vector3(0.74, 0.62, 0.74))
	_look(m, f, Vector3(-0.76, 1.6, -0.76), Vector3(0.76, 1.78, 0.76))
	for side in 4:
		_diamonds(m, _on(f, 0, 0, 0, side * 90.0), -0.48, 0.48, 0.78, 1.45, 0.66)
	m.ink(e.at, CityShell.STONE, PALE)
	m.column(_on(f, 0, 1.78, 0), 2.5, 0.24)
	m.ink(e.at, CityShell.BRASS, Color("d2a44c"))
	m.lathe(_on(f, 0, 4.28, 0), PackedVector2Array([Vector2(0.3, 0), Vector2(0.22, 0.12), Vector2(0.1, 0.24), Vector2(0.09, 0.9)]), 12)
	_balance(m, _on(f, 0, 4.4, 0), 1.25, 1.25, 0.13)
	m.lathe(_on(f, 0, 5.62, 0), PackedVector2Array([Vector2(0.05, 0), Vector2(0.16, 0.1), Vector2(0.17, 0.2), Vector2(0.08, 0.32), Vector2(0.0, 0.36)]), 12)


## A gate where a street enters the courts: {at, yaw, w, span, spring, h, t?}.
static func gate(e: Dictionary, _b: Dictionary, m: CityLandmarks) -> void:
	var f := CityLandmarks.frame(e.at, e.get("yaw", 0.0))
	var w: float = e.w
	var h: float = e.h
	var t: float = e.get("t", 1.1)
	var span: float = e.span
	var crown: float = e.spring + span * 0.5
	m.ink(e.at, CityShell.STONE, STONE)
	m.arch(f, w, h, t, span, e.spring, true, 16)
	var big := w > 6.0
	for s: float in [1.0, -1.0]:
		var g := _on(f, 0, 0, 0, 0.0 if s > 0 else 180.0)
		var z := t * 0.5
		m.ink(e.at, CityShell.STONE, PALE)
		# voussoirs: a raised ring of cut stones
		var n := 13 if big else 9
		for i in n:
			var a := PI * (i + 0.5) / n
			var lift := 0.16 if i == n / 2 else 0.08
			var len := 0.72 if i == n / 2 else 0.5
			var half := span * 0.5 * PI / n * 0.5 - 0.012
			_look(m, g * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * span * 0.5, e.spring + sin(a) * span * 0.5, 0)), Vector3(-half, 0.0, z - 0.02), Vector3(half, len, z + lift))
		for x: float in [-1.0, 1.0]:
			var x0 := x * span * 0.5
			var x1 := x * w * 0.5
			_look(m, g, Vector3(minf(x0, x1), e.spring - 0.22, z - 0.02), Vector3(maxf(x0, x1), e.spring, z + 0.1))
			_look(m, g, Vector3(minf(x0, x1), 0, z - 0.02), Vector3(maxf(x0, x1), 0.7, z + 0.08))
		_look(m, g, Vector3(-w * 0.5, crown + 0.5, z - 0.02), Vector3(w * 0.5, crown + 0.64, z + 0.12))
		_diamonds(m, g, -w * 0.5, w * 0.5, crown + 0.66, h - 0.24, z + 0.03)
	m.ink(e.at, CityShell.STONE, PALE)
	_look(m, f, Vector3(-w * 0.5, h - 0.22, -t * 0.5 - 0.22), Vector3(w * 0.5, h + 0.02, t * 0.5 + 0.22))
	if big:
		for x: float in [-w * 0.5 + 0.7, w * 0.5 - 0.7]:
			_urn(m, _on(f, x, h, 0), 1.0)
	_look(m, f, Vector3(-0.35, h, -0.3), Vector3(0.35, h + 0.35, 0.3))
	m.ink(e.at, CityShell.BRASS, Color("d2a44c"))
	_balance(m, _on(f, 0, h + 0.35, 0), 0.9 if big else 0.6, 0.8 if big else 0.5, 0.0)


static func _urn(m: CityLandmarks, f: Transform3D, k: float) -> void:
	m.lathe(f, PackedVector2Array([Vector2(0.3, 0) * k, Vector2(0.3, 0.12) * k, Vector2(0.12, 0.22) * k, Vector2(0.14, 0.34) * k, Vector2(0.34, 0.6) * k, Vector2(0.38, 0.85) * k, Vector2(0.28, 1.0) * k, Vector2(0.32, 1.08) * k, Vector2(0.12, 1.2) * k, Vector2(0.0, 1.36) * k]), 12)


## Low posts with stone balls: {posts [[x, z], ...]}.
static func posts(e: Dictionary, _b: Dictionary, m: CityLandmarks) -> void:
	for p: Array in e.posts:
		var f := CityLandmarks.frame(Vector3(p[0], 0, p[1]))
		m.ink(f.origin, CityShell.STONE, PALE)
		m.block(f, Vector3(0.52, 0.8, 0.52))
		_look(m, f, Vector3(-0.32, 0, -0.32), Vector3(0.32, 0.14, 0.32))
		_look(m, f, Vector3(-0.32, 0.78, -0.32), Vector3(0.32, 0.9, 0.32))
		m.lathe(_on(f, 0, 0.9, 0), PackedVector2Array([Vector2(0.12, 0), Vector2(0.1, 0.06), Vector2(0.21, 0.16), Vector2(0.25, 0.3), Vector2(0.21, 0.44), Vector2(0.11, 0.53), Vector2(0.0, 0.55)]), 12)


## A stone doorcase on a wall: {side, at, w?, arms?}. Sits behind banners.
static func portal(e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	var n := LayoutKit.normal(e.side)
	var half: float = b.size.x * 0.5 if e.side % 2 == 1 else b.size.y * 0.5
	var at: Vector3 = b.pos + n * half
	if e.side % 2 == 1:
		at.z = e.at
	else:
		at.x = e.at
	at.y = 0.0
	var f := CityLandmarks.frame(at, e.side * 90.0)
	m.ink(at, CityShell.STONE, PALE)
	for s: float in [-1.0, 1.0]:
		m.block(_on(f, s * 1.5, 0, 0.17), Vector3(0.42, 3.3, 0.34))
		_look(m, f, Vector3(s * 1.5 - 0.28, 0, 0), Vector3(s * 1.5 + 0.28, 0.35, 0.42))
		_look(m, f, Vector3(s * 1.5 - 0.27, 3.1, 0), Vector3(s * 1.5 + 0.27, 3.3, 0.42))
	m.block(_on(f, 0, 3.3, 0.18), Vector3(3.6, 0.6, 0.36))
	_diamonds(m, f, -1.6, 1.6, 3.38, 3.78, 0.37)
	_pediment(m, _on(f, 0, 3.9, 0.22), 3.9, 0.8, 0.5)


## Notice board on a wall: {side, at}.
static func notices(e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	var at: Vector3 = b.pos + LayoutKit.normal(e.side) * (b.size.x if e.side % 2 == 1 else b.size.y) * 0.5
	if e.side % 2 == 1:
		at.z = e.at
	else:
		at.x = e.at
	var f := CityLandmarks.frame(at, e.side * 90.0)
	m.ink(at, CityShell.PLANK, Color(0.5, 0.36, 0.28))
	_look(m, f, Vector3(-1.1, 1.0, 0.0), Vector3(1.1, 2.25, 0.07))
	_look(m, f, Vector3(-1.25, 2.25, 0.0), Vector3(1.25, 2.33, 0.26))
	var i := 0
	for p: Array in [[-0.95, 1.55, 0.42, 0.55], [-0.45, 1.35, 0.5, 0.72], [0.14, 1.62, 0.36, 0.5], [0.58, 1.3, 0.42, 0.62], [0.12, 1.12, 0.38, 0.4], [-0.92, 1.1, 0.36, 0.36]]:
		m.ink(at, CityShell.PLAIN, [Color("efe4c8"), Color("e4d3ac"), Color("f4ecd8")][i % 3])
		_face(m, f, p[0], p[0] + p[2], p[1], p[1] + p[3], 0.078)
		m.ink(at, CityShell.PLAIN, Color("6b5a4a"))
		for k in 4: # lines of writing
			_face(m, f, p[0] + 0.05, p[0] + p[2] * (0.9 if k < 3 else 0.55), p[1] + p[3] * (0.3 + 0.15 * k), p[1] + p[3] * (0.3 + 0.15 * k) + 0.015, 0.082)
		if i % 2 == 0:
			m.ink(at, CityShell.PLAIN, Color("a3221f"))
			_face(m, f, p[0] + p[2] * 0.62, p[0] + p[2] * 0.62 + 0.07, p[1] + 0.05, p[1] + 0.12, 0.083)
		i += 1


## Outside of the jail: a heavy arch, sloping buttresses, bars on every window.
static func jail_front(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	var f := CityLandmarks.frame(Vector3(b.pos.x, 0, b.pos.z + b.size.y * 0.5))
	m.ink(f.origin, CityShell.STONE, DARK)
	m.arch(_on(f, 0, 0, 0.35), 4.0, 3.7, 0.7, 2.2, 1.85, true, 12)
	_look(m, f, Vector3(-2.15, 3.62, 0), Vector3(2.15, 3.84, 0.85))
	for i in 11:
		var a := PI * (i + 0.5) / 11.0
		var lift := 0.16 if i == 5 else 0.07
		_look(m, f * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * 1.1, 1.85 + sin(a) * 1.1, 0)), Vector3(-0.145, 0, 0.68), Vector3(0.145, 0.55 if i != 5 else 0.75, 0.7 + lift))
	m.ink(f.origin, CityShell.IRON, SOOT)
	for i in 7: # the foot of a raised portcullis
		var x := -0.9 + 0.3 * i
		_look(m, f, Vector3(x - 0.03, 2.3, 0.05), Vector3(x + 0.03, 3.0, 0.11))
		_look(m, f, Vector3(x - 0.015, 2.2, 0.065), Vector3(x + 0.015, 2.3, 0.095))
	_look(m, f, Vector3(-1.0, 2.42, 0.04), Vector3(1.0, 2.48, 0.12))
	m.ink(f.origin, CityShell.STONE, DARK)
	for x: float in [-6.75, 6.75]:
		m.block(_on(f, x, 0, 0.3), Vector3(0.75, 2.9, 0.6))
		m.block(_on(f, x, 2.9, 0.2), Vector3(0.62, 2.0, 0.4))
		_look(m, f, Vector3(x - 0.42, 0, 0), Vector3(x + 0.42, 0.5, 0.75))
		_look(m, f, Vector3(x - 0.4, 2.82, 0), Vector3(x + 0.4, 2.98, 0.68))
		_look(m, f, Vector3(x - 0.36, 4.82, 0), Vector3(x + 0.36, 4.98, 0.48))
	m.ink(f.origin, CityShell.IRON, SOOT)
	for fl in 3:
		for x: float in [-5.6, -2.8, 0.0, 2.8, 5.6]:
			if fl == 0 and x == 0.0:
				continue # the door
			_grille(m, f, x, fl * 3.2 + 0.9, fl * 3.2 + 2.4, 1.1, 0.14, 5)
	# the wall somebody scratched on, round the east side
	m.ink(f.origin, CityShell.PLAIN, Color("6e5a4c"))
	_tally(m, CityLandmarks.frame(b.pos + Vector3(b.size.x * 0.5, 0, 0), 90.0), -0.75, 1.0, 5, 0.012)


## Days counted on a wall in fives.
static func _tally(m: CityLandmarks, f: Transform3D, x: float, y: float, groups: int, z: float) -> void:
	for g in groups:
		var u := x + (g % 3) * 0.5
		var v := y + (g / 3) * 0.34
		for i in 4:
			_face(m, f, u + i * 0.085, u + i * 0.085 + 0.018, v + 0.02 * (i % 2), v + 0.24, z)
		var a := f * Transform3D(Basis(Vector3.BACK, 0.62), Vector3(u - 0.04, v, 0))
		_face(m, a, 0.0, 0.42, 0.0, 0.018, z + 0.001)


## A bed of loose straw: a low heap, and stalks lying every way over it.
static func _straw(m: CityLandmarks, f: Transform3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(f.origin)
	m.ink(f.origin, CityShell.PLAIN, Color(0.4, 0.3, 0.14))
	m.lathe(f * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.62)), Vector3.ZERO), PackedVector2Array([Vector2(0.72, 0), Vector2(0.5, 0.05), Vector2(0.22, 0.08), Vector2(0, 0.085)]), 14)
	for i in 260:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf())
		var at := Vector3(cos(a) * d * 0.82, 0, sin(a) * d * 0.52)
		at.y = 0.1 * (1.0 - d * d) + 0.012 + rng.randf() * 0.025
		var s := f * Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), at)
		var l := rng.randf_range(0.09, 0.2)
		m.ink(f.origin, CityShell.PLAIN, Color(0.85, 0.68, 0.34).lerp(Color(0.62, 0.46, 0.2), rng.randf()))
		var up := Vector3(0, 0.007, 0)
		for side: float in [-0.006, 0.006]: # two faces with a ridge between, like a split stalk
			var p := [Vector3(-l, 0, side), Vector3(l, 0, side), Vector3(l, 0, 0) + up, Vector3(-l, 0, 0) + up]
			if side < 0.0:
				p.reverse()
			m.shell.quad(s * p[0], s * p[1], s * p[2], s * p[3], Vector2.ZERO, Vector2(l, 0), Vector2(l, 0.01), Vector2(0, 0.01))


## Inside: a vaulted front to each cell, joists, the jailer's desk, keys.
static func jail_inside(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	var f := CityLandmarks.frame(b.pos)
	var hw: float = b.size.x * 0.5 - 0.25
	var z0: float = -b.size.y * 0.5 + 3.0
	m.ink(b.pos, CityShell.STONE, DARK)
	var w: float = (b.size.x - 0.6) / 3.0
	for i in 3:
		var cx: float = -b.size.x * 0.5 + 0.3 + w * (i + 0.5)
		m.arch(_on(f, cx, 0, z0 + 0.16), w, 2.95, 0.34, w - 0.7, 0.95, false, 14)
	for i in 4: # half columns between them
		var x: float = clampf(-b.size.x * 0.5 + 0.3 + w * i, -hw + 0.1, hw - 0.1)
		m.block(_on(f, x, 0, z0 + 0.38), Vector3(0.5, 0.95, 0.22))
		_look(m, f, Vector3(x - 0.32, 0.85, z0 + 0.2), Vector3(x + 0.32, 1.02, z0 + 0.58))
	m.ink(b.pos, CityShell.PLANK, Color(0.36, 0.27, 0.21))
	for z: float in [-1.6, 0.6, 2.8, 5.0]:
		_look(m, f, Vector3(-hw, 2.68, z - 0.13), Vector3(hw, 2.95, z + 0.13))
	for z: float in [-1.6, 0.6, 2.8, 5.0]: # brackets
		for s: float in [-1.0, 1.0]:
			_look(m, f, Vector3(minf(s * hw, s * (hw - 0.5)), 2.5, z - 0.09), Vector3(maxf(s * hw, s * (hw - 0.5)), 2.68, z + 0.09))
	# desk against the east wall
	var d := _on(f, hw - 0.42, 0, 4.25)
	m.ink(b.pos, CityShell.PLANK, Color(0.52, 0.34, 0.24))
	_look(m, d, Vector3(-0.42, 0.72, -0.85), Vector3(0.4, 0.8, 0.85))
	for z: float in [-0.75, 0.45]:
		_look(m, d, Vector3(-0.36, 0, z), Vector3(0.36, 0.72, z + 0.3))
	m.solids.box(d * Transform3D(Basis(), Vector3(0, 0.4, 0)), Vector3(0.8, 0.8, 1.7), &"wood")
	m.ink(b.pos, CityShell.PLAIN, Color("efe4c8"))
	_look(m, _on(d, -0.08, 0.8, 0.05, 8.0), Vector3(-0.16, 0, -0.24), Vector3(0.16, 0.012, 0.24))
	_look(m, _on(d, 0.18, 0.8, 0.5, -14.0), Vector3(-0.13, 0, -0.18), Vector3(0.13, 0.05, 0.18))
	m.ink(b.pos, CityShell.PLAIN, Color("8e1f18"))
	_look(m, _on(d, 0.12, 0.8, -0.32, 4.0), Vector3(-0.15, 0, -0.2), Vector3(0.15, 0.07, 0.2))
	_lamp(m, _on(d, 0.15, 0.8, -0.65))
	# keys on the wall over it
	var k := _on(f, hw, 0, 4.25, -90.0)
	m.ink(b.pos, CityShell.PLANK, Color(0.42, 0.3, 0.22))
	_look(m, k, Vector3(-0.6, 1.5, 0), Vector3(0.6, 1.72, 0.05))
	m.ink(b.pos, CityShell.IRON, SOOT)
	for i in 5:
		var x := -0.48 + 0.24 * i
		_look(m, k, Vector3(x - 0.012, 1.3, 0.05), Vector3(x + 0.012, 1.6, 0.075))
		_look(m, k, Vector3(x, 1.3, 0.05), Vector3(x + 0.06, 1.36, 0.075))
	# bars across the windows of the room
	for side: int in [0, 1, 3]:
		var wall := CityLandmarks.frame(b.pos + LayoutKit.normal(side) * ((b.size.y if side == 0 else b.size.x) * 0.5 - 0.3), side * 90.0 + 180.0)
		var n := int(((b.size.x if side == 0 else b.size.y) - 0.7) / 2.5)
		var step: float = (b.size.x if side == 0 else b.size.y) / n
		for i in n:
			var x := (i - (n - 1) * 0.5) * step
			if side != 0 or absf(x) > 1.9:
				_grille(m, wall, x, 0.92, 2.38, 1.05, 0.06)
	# a long bench, straw, and the count of days
	m.ink(b.pos, CityShell.PLANK, Color(0.48, 0.36, 0.27))
	m.block(_on(f, -hw + 0.28, 0.4, 0.4), Vector3(0.46, 0.07, 3.0), &"wood")
	for z: float in [-0.8, 1.6]:
		_look(m, f, Vector3(-hw + 0.1, 0, z - 0.05), Vector3(-hw + 0.46, 0.4, z + 0.05))
	var back := CityLandmarks.frame(b.pos + Vector3(0, 0, -b.size.y * 0.5 + 0.25))
	m.ink(b.pos, CityShell.PLAIN, Color("77675a"))
	_tally(m, back, 1.55, 1.05, 6, 0.012)
	_tally(m, back, -2.05, 1.2, 4, 0.012)
	_tally(m, back, 5.55, 1.0, 2, 0.012)
	for x: float in [-4.4, 0.35, 4.6]:
		_straw(m, _on(f, x, 0.012, -4.0, x * 40.0))
	var glow := OmniLight3D.new()
	glow.position = b.pos + Vector3(-0.2, 2.3, -1.9)
	glow.omni_range = 6.0
	glow.light_color = Color(1.0, 0.72, 0.42)
	glow.light_energy = 1.3
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 26.0
	glow.distance_fade_length = 8.0
	m.city.add_child(glow)
	for x: float in [-w * 0.5, w * 0.5]: # the lamps that light comes from
		_lamp(m, _on(f, x, 1.75, z0 + 0.45))


## A small oil lamp standing on the frame's origin.
static func _lamp(m: CityLandmarks, f: Transform3D) -> void:
	m.ink(f.origin, CityShell.BRASS, Color("b98d43"))
	m.lathe(f, PackedVector2Array([Vector2(0.09, 0), Vector2(0.09, 0.03), Vector2(0.03, 0.06), Vector2(0.07, 0.12), Vector2(0.08, 0.16)]), 10)
	m.ink(f.origin, CityShell.LAMP, Color(1.0, 0.86, 0.6))
	m.lathe(f, PackedVector2Array([Vector2(0.05, 0.16), Vector2(0.075, 0.24), Vector2(0.05, 0.34), Vector2(0.03, 0.38)]), 10)


## Small things on a wall at eye height: see WallTales.
static func tale(e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	WallTales.hang(e, b, m)


static func recess(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	TowerNooks.recess(m, b)


static func knitting(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	TowerNooks.knitting(m, b)


static func draughts(_e: Dictionary, b: Dictionary, m: CityLandmarks) -> void:
	TowerNooks.draughts(m, b)
