class_name CityFoot
extends RefCounted
## Where walls meet the street: a dished stone gutter, a base course, weeds, dirt and hollows that
## hold the rain. The stones go into the city's own shell and the dirt is one thin mesh a chunk,
## so all of it together costs a handful of draw calls. Nothing here can be stood on or bumped into.

const CHUNK := 48.0
const STEP := 1.15 ## metres of gutter in one stone
const PROFILE := [Vector2(0.0, 0.042), Vector2(0.12, 0.03), Vector2(0.24, 0.012), Vector2(0.35, 0.018)] ## out, up
const KERB := 0.16
const BASE := 0.34 ## height of the base course
const PROUD := 0.045
const DOORS := {"a": 1.62, "b": 2.42} ## width kept clear, frame and all
const PAVED := ["cobble", "flags", "quay", "gravel", "slate"]

var city: City
var shell: CityShell
var grounds: Array = []
var rng := RandomNumberGenerator.new()
var _dirt := {} ## Vector2i -> CityShell.Part
var _weeds := {} ## [Vector2i, piece] -> CityBatch.Rows


static func add(p_city: City, layouts: Array, p_shell: CityShell) -> void:
	var n := CityFoot.new()
	n.city = p_city
	n.shell = p_shell
	for l: Dictionary in layouts:
		n.grounds.append_array(l.grounds)
	for l: Dictionary in layouts:
		for b: Dictionary in l.buildings:
			if not b.get("open", false):
				n._house(b)
		for w: Dictionary in l.walls:
			n._garden_wall(w)
		for s: Dictionary in l.streets:
			n._hollows(s)
	CityGrowth.add(p_city, layouts, n)
	n._finish()


## What the ground is made of at p, by the same squares that CityGround lays.
func ground(p: Vector3) -> String:
	var mid := (Vector2(p.x, p.z) / CityGround.CELL).floor() * CityGround.CELL + Vector2.ONE * CityGround.CELL * 0.5
	var kind := "cobble"
	for g: Dictionary in grounds:
		if (g.rect as Rect2).has_point(mid):
			if g.layer == "water":
				return "water"
			kind = g.layer
	return kind


func _house(b: Dictionary) -> void:
	rng.seed = hash("foot%s%s" % [b.get("id", ""), b.pos])
	var turn := Basis(Vector3.UP, deg_to_rad(b.get("rot", 0.0)))
	var stone := Color(0.80, 0.77, 0.70).lerp(Color(0.95, 0.93, 0.87), rng.randf())
	var course := rng.randf() < 0.6
	for side in 4:
		var out: float = (b.size.y if side % 2 == 0 else b.size.x) * 0.5
		var half: float = (b.size.x if side % 2 == 0 else b.size.y) * 0.5
		var bs := turn * Basis(Vector3.UP, side * PI * 0.5)
		var f := Transform3D(bs, b.pos + bs * Vector3(0, 0, out))
		f.origin.y = 0.0
		var doors: Array[Vector2] = []
		for e: Dictionary in b.get("doors", []):
			if e.side == side:
				doors.append(Vector2(float(e.get("at", 0.0)), float(DOORS.get(e.get("kind", "a"), 1.62)) * 0.5))
		_side(f, half, doors, stone if course else Color.TRANSPARENT, 1.0 if side == 2 else 0.25, rng.randf() < 0.72)


func _side(f: Transform3D, half: float, doors: Array[Vector2], stone: Color, damp: float, gutter: bool) -> void:
	var n := maxi(1, roundi(half * 2.0 / STEP))
	var w := half * 2.0 / n
	var s := rng.randf()
	for i in n:
		var x0 := -half + w * i
		var x1 := x0 + w
		var mid := f * Vector3((x0 + x1) * 0.5, 0.3, 0.3)
		if city.occupied(mid):
			continue
		var kind := ground(mid)
		if kind == "water":
			continue
		var at_door := false
		for d in doors:
			at_door = at_door or (x1 > d.x - d.y and x0 < d.x + d.y)
		if stone.a > 0.0:
			_course(f, x0, x1, doors, stone)
		if gutter and kind in PAVED and not at_door:
			_gutter(f, x0, x1)
		_dirt_on(f, x0, x1, not at_door, damp, s)
		if not at_door:
			if rng.randf() < (0.42 if kind in PAVED else 0.7):
				_weed(f * Transform3D(Basis(), Vector3(rng.randf_range(x0, x1), 0.02, PROUD + 0.01)), damp > 0.5)


## The base course: a low band of stone, broken where doors stand.
func _course(f: Transform3D, x0: float, x1: float, doors: Array[Vector2], stone: Color) -> void:
	for d in doors:
		if x0 < d.x and x1 > d.x - d.y:
			x1 = d.x - d.y
		elif x1 > d.x and x0 < d.x + d.y:
			x0 = d.x + d.y
	if x1 - x0 < 0.05:
		return
	shell.aim(f.origin)
	shell.seed_v = 0.5
	shell.ink(CityShell.STONE, stone * rng.randf_range(0.92, 1.03))
	var top := BASE + rng.randf_range(-0.012, 0.012)
	shell.quad(f * Vector3(x0, 0, PROUD), f * Vector3(x1, 0, PROUD), f * Vector3(x1, top, PROUD), f * Vector3(x0, top, PROUD), Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, top), Vector2(x0, top))
	shell.quad(f * Vector3(x0, top, PROUD), f * Vector3(x1, top, PROUD), f * Vector3(x1, top + 0.035, 0), f * Vector3(x0, top + 0.035, 0), Vector2(x0, top), Vector2(x1, top), Vector2(x1, top + 0.06), Vector2(x0, top + 0.06))
	for x: float in [x0, x1]:
		var a := f * Vector3(x, 0, 0)
		var b := f * Vector3(x, 0, PROUD)
		var up := Vector3.UP * top
		if x == x0:
			shell.quad(a, b, b + up, a + up, Vector2.ZERO, Vector2(PROUD, 0), Vector2(PROUD, top), Vector2(0, top))
		else:
			shell.quad(b, a, a + up, b + up, Vector2.ZERO, Vector2(PROUD, 0), Vector2(PROUD, top), Vector2(0, top))


func _gutter(f: Transform3D, x0: float, x1: float) -> void:
	shell.aim(f.origin, false)
	shell.seed_v = 0.3
	shell.ink(CityShell.FLAGS, Color(0.78, 0.74, 0.66), 0.7)
	for k in PROFILE.size() - 1:
		var p: Vector2 = PROFILE[k]
		var q: Vector2 = PROFILE[k + 1]
		shell.quad(f * Vector3(x0, q.y, q.x), f * Vector3(x1, q.y, q.x), f * Vector3(x1, p.y, p.x), f * Vector3(x0, p.y, p.x), Vector2(x0, -q.x), Vector2(x1, -q.x), Vector2(x1, -p.x), Vector2(x0, -p.x))
	# kerb stones, no two laid quite level
	var a: float = PROFILE[-1].x + rng.randf_range(-0.012, 0.012)
	var tone := rng.randf_range(0.72, 0.92)
	var y := 0.036 + rng.randf_range(-0.01, 0.012)
	shell.ink(CityShell.STONE, Color(tone, tone * 0.97, tone * 0.91))
	shell.seed_v = rng.randf()
	shell.box(f, Vector3(x0 + 0.008, -0.02, a), Vector3(x1 - 0.008, y, a + KERB))


func _garden_wall(w: Dictionary) -> void:
	var a: Vector3 = w.a
	var b: Vector3 = w.b
	var x := (b - a).normalized()
	rng.seed = hash("wall%s" % a)
	for s: float in [1.0, -1.0]:
		var out := x.cross(Vector3.UP) * s
		var f := Transform3D(Basis(x * s, Vector3.UP, out), (a + b) * 0.5 + out * 0.22)
		f.origin.y = 0.0
		_side(f, a.distance_to(b) * 0.5, [], Color.TRANSPARENT, 0.7 if out.z < -0.5 else 0.35, false)


## Low places in the paving, off the middle of the way, where rain stands longest.
func _hollows(s: Dictionary) -> void:
	for i in (s.points as Array).size() - 1:
		var a: Vector2 = s.points[i]
		var b: Vector2 = s.points[i + 1]
		var run := a.distance_to(b)
		rng.seed = hash("hollow%s%s" % [a, b])
		var way := (b - a) / maxf(run, 0.01)
		var t := rng.randf_range(1.0, 6.0)
		while t < run:
			var c := a + way * t + way.orthogonal() * rng.randf_range(-0.36, 0.36) * float(s.width)
			var r := Vector2(rng.randf_range(0.6, 1.5), rng.randf_range(0.35, 0.8))
			t += rng.randf_range(5.0, 11.0)
			var p := Vector3(c.x, 0.014, c.y)
			var kind := ground(p)
			if not kind in PAVED or city.occupied(p + Vector3.UP * 0.3, r.x):
				continue
			var bs := Basis(Vector3.UP, -way.angle() + rng.randf_range(-0.4, 0.4))
			var x := bs.x * r.x
			var z := bs.z * r.y
			_sheet(p, [p - x + z, p + x + z, p + x - z, p - x - z], [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)], Vector2(2, rng.randf()), float(rng.randf() < 0.35))


func _dirt_on(f: Transform3D, x0: float, x1: float, wall: bool, damp: float, s: float) -> void:
	var far := 1.15
	_sheet(f.origin, [f * Vector3(x0, 0.012, far), f * Vector3(x1, 0.012, far), f * Vector3(x1, 0.07, 0), f * Vector3(x0, 0.07, 0)],
		[Vector2(x0, far), Vector2(x1, far), Vector2(x1, 0), Vector2(x0, 0)], Vector2(0, s), damp)
	if wall:
		var z := PROUD + 0.006
		_sheet(f.origin, [f * Vector3(x0, 0, z), f * Vector3(x1, 0, z), f * Vector3(x1, 0.75, z), f * Vector3(x0, 0.75, z)],
			[Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, 0.75), Vector2(x0, 0.75)], Vector2(1, s), damp)


func _sheet(at: Vector3, p: Array, uv: Array, what: Vector2, damp: float) -> void:
	var c := Vector2i(floori(at.x / CHUNK), floori(at.z / CHUNK))
	if not _dirt.has(c):
		_dirt[c] = CityShell.Part.new()
	var part: CityShell.Part = _dirt[c]
	var k := part.v.size()
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	part.v.append_array(PackedVector3Array(p))
	part.n.append_array(PackedVector3Array([n, n, n, n]))
	part.uv.append_array(PackedVector2Array(uv))
	part.uv2.append_array(PackedVector2Array([what, what, what, what]))
	var tone := Color(damp, damp, damp)
	part.c.append_array(PackedColorArray([tone, tone, tone, tone]))
	part.i.append_array(PackedInt32Array([k, k + 2, k + 1, k, k + 3, k + 2]))


func _weed(at: Transform3D, rank: bool) -> void:
	var b := at.basis.scaled_local(Vector3([-1.0, 1.0][rng.randi() % 2], rng.randf_range(0.7, 1.25), 1.0))
	plant(&"weeds_b" if rank else &"weeds_a", Transform3D(b, at.origin), rng.randf())


## One more of a small piece that throws no shadow, drawn with the others of its kind in the same chunk.
func plant(piece: StringName, at: Transform3D, seed_v: float) -> void:
	var o := at.origin
	var b := at.basis
	var key := [Vector2i(floori(o.x / CHUNK), floori(o.z / CHUNK)), piece]
	if not _weeds.has(key):
		_weeds[key] = CityBatch.Rows.new()
	(_weeds[key] as CityBatch.Rows).f.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, 1.0, 1.0, 1.0, seed_v])


func _finish() -> void:
	for c: Vector2i in _dirt:
		var p: CityShell.Part = _dirt[c]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p.v
		a[Mesh.ARRAY_NORMAL] = p.n
		a[Mesh.ARRAY_TEX_UV] = p.uv
		a[Mesh.ARRAY_TEX_UV2] = p.uv2
		a[Mesh.ARRAY_COLOR] = p.c
		a[Mesh.ARRAY_INDEX] = p.i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, CityMaterials.get_mat(&"grime"))
		var mi := MeshInstance3D.new()
		mi.name = "grime_%d_%d" % [c.x, c.y]
		mi.mesh = m
		_hang(mi, 86.0)
	for key: Array in _weeds:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = CityKit.mesh(key[1])
		mm.instance_count = (_weeds[key] as CityBatch.Rows).f.size() / 16
		mm.buffer = (_weeds[key] as CityBatch.Rows).f
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d_%d" % [key[1], key[0].x, key[0].y]
		mi.multimesh = mm
		_hang(mi, 60.0 if String(key[1]).begins_with("weeds") else 90.0)


## `reach` is from the middle of a chunk, whose corners are 34 m off.
func _hang(mi: GeometryInstance3D, reach: float) -> void:
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	city.add_child(mi)
