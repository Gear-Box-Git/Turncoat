class_name CityLandmarks
extends RefCounted
## Masonry for the landmarks: arches, columns, turned stone, tiled caps. All of
## it goes into the merged shell, so a landmark adds no draw calls.
##
## A layout lists a landmark under `interiors` as
##   {kind "landmark", building <id>, make <function name>, ...}
## and `layouts/<set>_landmarks.gd` builds it, where <set> is the quarter:
##   static func <make>(e: Dictionary, b: Dictionary, m: CityLandmarks) -> void
## Frames are Transform3D: x along the front, y up, z out towards the viewer.

var city: City
var shell: CityShell
var props: CityProps
var solids: CitySolids


static func build(e: Dictionary, b: Dictionary, p_city: City, p_props: CityProps) -> void:
	var m := CityLandmarks.new()
	m.city = p_city
	m.shell = p_city.shell
	m.props = p_props
	m.solids = p_props.solids
	var name: String = "yellow" if b.quarter == Quarter.YELLOW else "red"
	(load("res://world/layouts/%s_landmarks.gd" % name) as GDScript).call(StringName(e.make), e, b, m)


static func frame(at: Vector3, yaw_deg := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), at)


## Pick a material before drawing. `at` also picks the chunk.
func ink(at: Vector3, layer: int, tint := Color.WHITE, wear := 0.0, pattern := 0) -> void:
	shell.aim(at)
	shell.ink(layer, tint, wear, pattern)


## A drawn block with its collider; centre of the base at the frame's origin.
func block(f: Transform3D, size: Vector3, surface := &"stone", solid := true) -> void:
	shell.box(f, Vector3(-size.x * 0.5, 0, -size.z * 0.5), Vector3(size.x * 0.5, size.y, size.z * 0.5), true)
	if solid:
		solids.box(f * Transform3D(Basis(), Vector3(0, size.y * 0.5, 0)), size, surface)


## Turned stone or metal. prof: (radius, height) from the bottom up; smooth round
## the axis, flat along it. The collider, if any, is a cylinder of `solid_r`.
func lathe(f: Transform3D, prof: PackedVector2Array, sides := 16, solid_r := 0.0, surface := &"stone") -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		var run := 0.0
		for k in prof.size() - 1:
			var p := prof[k]
			var q := prof[k + 1]
			var len := p.distance_to(q)
			if len < 0.001:
				continue
			var at := shell.part.v.size()
			var r := maxf(p.x, q.x)
			shell.quad(f * (da * p.x + Vector3.UP * p.y), f * (db * p.x + Vector3.UP * p.y), f * (db * q.x + Vector3.UP * q.y), f * (da * q.x + Vector3.UP * q.y),
				Vector2(a * r, run), Vector2(b * r, run), Vector2(b * r, run + len), Vector2(a * r, run + len))
			var up := (p.x - q.x) / len
			var out := (q.y - p.y) / len
			for v: int in 4:
				var d := da if v == 0 or v == 3 else db
				shell.part.n[at + v] = (f.basis * (d * out + Vector3.UP * up)).normalized()
			run += len
	if solid_r > 0.0:
		var c := CylinderShape3D.new()
		c.radius = solid_r
		c.height = prof[-1].y - prof[0].y
		solids.add(f * Transform3D(Basis(), Vector3(0, (prof[0].y + prof[-1].y) * 0.5, 0)), c, surface)


## A column with base and capital, `h` tall.
func column(f: Transform3D, h: float, r := 0.2, solid := true) -> void:
	lathe(f, PackedVector2Array([Vector2(r * 1.55, 0.0), Vector2(r * 1.55, 0.12), Vector2(r * 1.35, 0.2), Vector2(r * 1.05, 0.26), Vector2(r, 0.32),
		Vector2(r * 0.88, h - 0.42), Vector2(r * 1.05, h - 0.38), Vector2(r * 0.95, h - 0.32), Vector2(r * 1.5, h - 0.14)]), 14)
	shell.box(f, Vector3(-r * 1.6, h - 0.14, -r * 1.6), Vector3(r * 1.6, h, r * 1.6), true)
	if solid:
		solids.box(f * Transform3D(Basis(), Vector3(0, h * 0.5, 0)), Vector3(r * 2.2, h, r * 2.2), &"stone")


## A wall panel pierced by a round arch. It fills w by h, `t` thick, centred on the
## frame; the opening is `span` wide and its curve starts at `spring`.
## Colliders leave the opening free up to the spring line.
func arch(f: Transform3D, w: float, h: float, t: float, span: float, spring: float, solid := true, steps := 10) -> void:
	var r := span * 0.5
	var hz := t * 0.5
	for s: float in [1.0, -1.0]:
		var g := f * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO)
		for e: float in [-1.0, 1.0]:
			var x0 := minf(e * r, e * w * 0.5)
			var x1 := maxf(e * r, e * w * 0.5)
			_face(g, x0, x1, 0.0, spring, hz)
			_face(g, x0, x1, spring, h, hz)
		for i in steps:
			var a := PI * i / steps
			var b := PI * (i + 1) / steps
			var pa := Vector2(-cos(a) * r, spring + sin(a) * r)
			var pb := Vector2(-cos(b) * r, spring + sin(b) * r)
			shell.quad(g * Vector3(pa.x, pa.y, hz), g * Vector3(pb.x, pb.y, hz), g * Vector3(pb.x, h, hz), g * Vector3(pa.x, h, hz), pa, pb, Vector2(pb.x, h), Vector2(pa.x, h))
	for i in steps: # the underside of the curve
		var a := PI * i / steps
		var b := PI * (i + 1) / steps
		var pa := Vector3(-cos(a) * r, spring + sin(a) * r, 0)
		var pb := Vector3(-cos(b) * r, spring + sin(b) * r, 0)
		var z := Vector3(0, 0, hz)
		shell.quad(f * (pa - z), f * (pb - z), f * (pb + z), f * (pa + z), Vector2(a * r, 0), Vector2(b * r, 0), Vector2(b * r, t), Vector2(a * r, t))
	for e: float in [-1.0, 1.0]: # jambs and ends
		var x := e * r
		var o := e * w * 0.5
		shell.plane(f * Vector3(x, 0, -hz * e), f * Vector3(x, 0, hz * e), f * Vector3(x, spring, hz * e), f * Vector3(x, spring, -hz * e))
		shell.plane(f * Vector3(o, 0, hz * e), f * Vector3(o, 0, -hz * e), f * Vector3(o, h, -hz * e), f * Vector3(o, h, hz * e))
	shell.plane(f * Vector3(-w * 0.5, h, hz), f * Vector3(w * 0.5, h, hz), f * Vector3(w * 0.5, h, -hz), f * Vector3(-w * 0.5, h, -hz))
	if solid:
		var side := (w - span) * 0.5
		if side > 0.02:
			for e: float in [-1.0, 1.0]:
				solids.box(f * Transform3D(Basis(), Vector3(e * (r + side * 0.5), h * 0.5, 0)), Vector3(side, h, t), &"stone")
		if h - spring - r > 0.05:
			solids.box(f * Transform3D(Basis(), Vector3(0, (spring + r + h) * 0.5, 0)), Vector3(span, h - spring - r, t), &"stone")


func _face(g: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	if x1 - x0 > 0.005 and y1 - y0 > 0.005:
		shell.quad(g * Vector3(x0, y0, z), g * Vector3(x1, y0, z), g * Vector3(x1, y1, z), g * Vector3(x0, y1, z), Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1))


## A four sided tiled cap: half width, half depth, rise. Tiles carry the dye's sign.
func cap(f: Transform3D, hw: float, hd: float, rise: float, dye := 0, solid := true) -> void:
	shell.ink(CityShell.TILEFAR, Color.WHITE, 0.88, dye)
	var top := f * Vector3(0, rise, 0)
	var c: Array[Vector3] = [Vector3(-hw, 0, hd), Vector3(hw, 0, hd), Vector3(hw, 0, -hd), Vector3(-hw, 0, -hd)]
	for i in 4:
		var a := c[i]
		var b := c[(i + 1) % 4]
		var w := a.distance_to(b)
		var slope := Vector2((a + b).length() * 0.5, rise).length()
		shell.tri(f * a, f * b, top, Vector2(0, 0), Vector2(w, 0), Vector2(w * 0.5, slope))
	shell.ink(CityShell.PLANK, Color(0.55, 0.48, 0.42))
	shell.plane(f * c[3], f * c[2], f * c[1], f * c[0])
	if solid:
		var pts := PackedVector3Array([Vector3(0, rise, 0)])
		for p in c:
			pts.append(p)
			pts.append(p + Vector3(0, -0.12, 0))
		solids.hull(f, pts, &"tile")


## A round face looking along +z.
func disc(f: Transform3D, r: float, sides := 24) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var pa := Vector2(cos(a), sin(a)) * r
		var pb := Vector2(cos(b), sin(b)) * r
		shell.tri(f.origin, f * Vector3(pa.x, pa.y, 0), f * Vector3(pb.x, pb.y, 0), Vector2.ZERO, pa, pb)


## A bell hanging from the frame's origin.
func bell(f: Transform3D, h := 0.8) -> void:
	ink(f.origin, CityShell.BRASS, Color("c49a4a"))
	lathe(f * Transform3D(Basis(), Vector3(0, -h, 0)), PackedVector2Array([Vector2(0.0, 0.12) * h, Vector2(0.46, 0.0) * h, Vector2(0.56, 0.0) * h, Vector2(0.5, 0.14) * h, Vector2(0.38, 0.36) * h,
		Vector2(0.33, 0.68) * h, Vector2(0.22, 0.86) * h, Vector2(0.06, 0.94) * h, Vector2(0.05, 1.1) * h]), 18)
