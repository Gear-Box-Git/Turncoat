class_name NpcProps
extends RefCounted
## Things people hold: a market basket, a besom broom and the wardens' bucket.
## Each is one small vertex-coloured mesh, and all share one material.
##
## A bone alone can hold a thing (`grip`), but where both hands are on it, or
## where it hangs, `place` follows the hands themselves and looks better.
##   basket  origin under the middle of the floor, handle along X
##   broom   origin between the hands, +Y up the shaft, twigs at the bottom
##   bucket  origin in the hand on the bail, body hanging along -Y, bail in YZ

const KINDS: Array[StringName] = [&"basket", &"broom", &"bucket", &"apple"]
const BROOM_DOWN := 1.16 ## from between the hands to the tips of the twigs
const BROOM_UP := 0.34
const BAIL := 0.17 ## from the grip on the bail down to the rim
const BUCKET_H := 0.25
const BUCKET_R := 0.135
const FINGERS: Array[String] = ["Middle1", "Middle3", "Index3", "Ring3"]
## Best rigid fits to `place` over the clips each thing is used with.
const GRIPS := {
	&"basket": ["RightHand", Vector3(0.0625, -0.1740, -0.0874), Quaternion(-0.1223, -0.0820, 0.8696, 0.4712)],
	&"broom": ["LeftHand", Vector3(0.0276, -0.0617, -0.1445), Quaternion(-0.4886, -0.0806, -0.5239, 0.6931)],
	&"bucket": ["RightHand", Vector3(0.0287, -0.0892, -0.0950), Quaternion(0.0317, -0.1808, 0.4191, 0.8892)],
}

static var _meshes: Dictionary = {}
static var _mat: StandardMaterial3D
static var _bones := PackedInt32Array() ## finger joints, left then right; one skeleton for all


static func mesh(kind: StringName) -> Mesh:
	if not _meshes.has(kind):
		var b := Build.new(hash(kind))
		match kind:
			&"basket": _basket(b)
			&"broom": _broom(b)
			&"bucket": _bucket(b)
			&"apple": _apple(b)
			_:
				push_error("NpcProps: no such thing as a " + kind)
				return null
		_meshes[kind] = b.done(material())
	return _meshes[kind]


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.82
		_mat.metallic_specular = 0.35
	return _mat


## Where to hang it from one bone: `at` is in the space of `bone`.
static func grip(kind: StringName) -> Dictionary:
	var g: Array = GRIPS[kind]
	return {bone = g[0], at = Transform3D(Basis((g[2] as Quaternion).normalized()), g[1] as Vector3)}


## Where a thing sits in the hands as they are now, in the skeleton's own space:
## make it a child of the skeleton and set its transform to this after the
## animation has moved. `time` is only needed for the bucket in throw_water.
static func place(kind: StringName, sk: Skeleton3D, clip: StringName = &"", time := 0.0) -> Transform3D:
	var l := _hand(sk, 0)
	var r := _hand(sk, 1)
	match kind:
		&"basket":
			var across := (r - l) * Vector3(1, 0.5, 1)
			return Transform3D(_frame(Vector3.UP, across), (l + r) * 0.5 + Vector3(0, 0.022, -0.01))
		&"broom":
			return _place_broom(l, r)
		&"apple":
			return Transform3D(Basis.IDENTITY, r + Vector3(0, 0.02, -0.02))
	if clip == &"throw_water":
		return _place_throw(l, r, time)
	return _hang(r)


## Middle of a closed hand.
static func _hand(sk: Skeleton3D, side: int) -> Vector3:
	if _bones.is_empty():
		for s: String in ["Left", "Right"]:
			for f in FINGERS:
				_bones.append(sk.find_bone(s + f))
	var at := Vector3.ZERO
	for i in 4:
		at += sk.get_bone_global_pose(_bones[side * 4 + i]).origin
	return at * 0.25


static func _frame(y: Vector3, x_hint: Vector3) -> Basis:
	y = y.normalized()
	var z := x_hint.cross(y).normalized()
	return Basis(y.cross(z), y, z)


## Through both fists, but leaning as steeply as their width allows, so that the
## twigs come down in front of the feet; the shaft slides to keep them there.
static func _place_broom(l: Vector3, r: Vector3) -> Transform3D:
	var up := (r - l).normalized()
	var want := Vector3(0.38, 0.8, 0.46).normalized()
	var turn := up.angle_to(want)
	if turn > 0.001:
		up = up.slerp(want, minf(1.0, deg_to_rad(15.0) / turn))
	var mid := (l + r) * 0.5
	var slide := clampf(mid.y / maxf(up.y, 0.2) - BROOM_DOWN, -0.12, 0.12)
	return Transform3D(_frame(up, Vector3.BACK), mid - up * slide)


## Upright from the bail, pushed out by the leg and the coat as it passes them.
static func _hang(r: Vector3) -> Transform3D:
	var beside := smoothstep(-0.46, -0.22, r.z)
	var out := clampf((0.37 - r.x) / 0.30, 0.0, 0.52) * beside
	return Transform3D(Basis(Vector3.BACK, deg_to_rad(6.0) + asin(out) * 0.9), r)


## Hanging from the right fist for the back swing, then a hand on either side of the
## tub as the mouth comes round to face forward, then one hand again.
static func _place_throw(l: Vector3, r: Vector3, t: float) -> Transform3D:
	var tip := smoothstep(0.30, 0.52, t) * (1.0 - smoothstep(0.80, 1.12, t))
	var side := smoothstep(0.24, 0.44, t) * (1.0 - smoothstep(0.85, 1.05, t))
	var one := smoothstep(0.9, 1.15, t)
	var back := smoothstep(0.02, 0.24, t) * (1.0 - smoothstep(0.28, 0.42, t))
	var ahead := ((r - l) * Vector3(1, 0, 1)).normalized().cross(Vector3.DOWN)
	ahead = ahead.lerp(Vector3.FORWARD, clampf(1.0 - side, 0.0, 1.0)).normalized()
	var x := ahead.cross(Vector3.UP).normalized()
	var b := Basis(x, deg_to_rad(back * 22.0 - tip * 98.0)) * Basis(x, Vector3.UP, x.cross(Vector3.UP))
	var hold := Vector3(0, -(BAIL + BUCKET_H * 0.42) * side, 0)
	var rest := _hang(r)
	var out := Transform3D(b, r.lerp((l + r) * 0.5, side) - b * hold)
	return out.interpolate_with(rest, one)


## --- the things ------------------------------------------------------------

static func _apple(b: Build) -> void:
	for ring in 5:
		for i in 8:
			var at := func(k: int, j: int) -> Vector3:
				var up := PI * k / 5.0
				return Vector3(sin(up) * cos(TAU * j / 8.0), cos(up) * 0.92, sin(up) * sin(TAU * j / 8.0)) * 0.042
			var mid: Vector3 = at.call(ring, i) + at.call(ring + 1, i + 1)
			b.quad(at.call(ring, i), at.call(ring, i + 1), at.call(ring + 1, i + 1), at.call(ring + 1, i), b.vary(Color("b8322a"), 0.12), mid)


## Oval, woven of split willow, with fruit and a loaf on a cloth.
static func _basket(b: Build) -> void:
	const N := 20
	const ROWS := 6
	const H := 0.17
	var straw := Color("b08a55")
	var wall := func(i: float, k: float, grow: float) -> Vector3:
		var a := TAU * i / N
		var s := lerpf(0.76, 1.0, sin(k * PI * 0.5)) + grow
		return Vector3(cos(a) * 0.195 * s, k * H + 0.012 * absf(cos(a)) * k, sin(a) * 0.145 * s)
	for j in ROWS:
		for i in N:
			## over one stake, under the next
			var over := (i + j) % 2 == 0
			var wide := 0.07 if over else 0.0
			var c := b.vary(straw, 0.10)
			if not over:
				c = c.darkened(0.24)
			var k0 := float(j) / ROWS
			var k1 := float(j + 1) / ROWS
			var p: Array[Vector3] = [wall.call(i - wide, k0, 0.0), wall.call(i + 1 + wide, k0, 0.0), wall.call(i + 1 + wide, k1, 0.0), wall.call(i - wide, k1, 0.0)]
			var mid: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25
			var out := (mid * Vector3(1, 0, 1)).normalized()
			var lift := out * (0.0035 if over else 0.0)
			## the band bows out in the middle: shade it by tilting the normals
			b.quad(p[1] + lift, p[0] + lift, p[3] + lift, p[2] + lift, c, out + Vector3(0, 0.25 if over else -0.2, 0))
	for i in N:
		var c := straw.darkened(0.5)
		var out: Vector3 = wall.call(i + 0.5, 0.0, 0.0)
		for side: float in [-1.0, 1.0]:
			b.quad(wall.call(i, 0.45, -0.04), wall.call(i + 1, 0.45, -0.04), wall.call(i + 1, 1.0, -0.04), wall.call(i, 1.0, -0.04), c, out * side)
		b.tri(wall.call(i, 0.0, 0.0), wall.call(i + 1, 0.0, 0.0), Vector3.ZERO, c, Vector3.DOWN)
	var rim: Array[Vector3] = []
	for i in N + 1:
		rim.append(wall.call(i, 1.0, 0.0))
	b.tube(rim, PackedFloat32Array([0.0095]), 3, straw.lightened(0.08), 0.12)
	var bow: Array[Vector3] = []
	for i in 9:
		var a := PI * i / 8.0
		bow.append(Vector3(cos(a) * 0.197, H + 0.012 + sin(a) * 0.175, 0))
	b.tube(bow, PackedFloat32Array([0.0085]), 4, straw.darkened(0.08), 0.10)
	## linen, loaf, oranges
	for i in 10:
		var a0 := TAU * i / 10.0
		var a1 := TAU * (i + 1) / 10.0
		var e := func(a: float, n: int) -> Vector3:
			return Vector3(cos(a) * 0.178, H * (0.90 + 0.10 * sin(n % 10 * 2.6)), sin(a) * 0.128)
		b.tri(e.call(a1, i + 1), e.call(a0, i), Vector3(0.0, H * 0.86, 0.0), b.vary(Color("bfb294"), 0.05), Vector3(cos(a0) * 0.3, 1.0, sin(a0) * 0.3))
	b.blob(Vector3(-0.055, H + 0.018, 0.012), Vector3(0.098, 0.048, 0.052), 8, 4, Color("a8672f"), Color("d29a55"), 0.5)
	b.blob(Vector3(0.088, H + 0.016, -0.042), Vector3.ONE * 0.040, 7, 4, Color("cf6a1c"), Color("e58a2c"))
	b.blob(Vector3(0.100, H + 0.012, 0.045), Vector3.ONE * 0.037, 7, 4, Color("c9611a"), Color("e07f28"))


## A besom: an ash pole and a bound bundle of birch twigs worn to one side.
static func _broom(b: Build) -> void:
	var ash := Color("9c7a50")
	var pole: Array[Vector3] = []
	for i in 6:
		var y := lerpf(BROOM_UP, -BROOM_DOWN + 0.34, i / 5.0)
		pole.append(Vector3(sin(i * 1.9) * 0.0035, y, cos(i * 2.7) * 0.0035))
	b.tube(pole, PackedFloat32Array([0.0125, 0.014, 0.0145]), 7, ash, 0.05, true)
	var top := -BROOM_DOWN + 0.42
	var neck: Array[Vector3] = [Vector3(0, top, 0), Vector3(0, top - 0.05, 0), Vector3(0, top - 0.14, 0), Vector3(0, top - 0.27, 0)]
	var birch := Color("5e4430")
	b.tube(neck, PackedFloat32Array([0.017, 0.030, 0.036, 0.055]), 9, birch, 0.22, true)
	for y: float in [0.055, 0.12]:
		var band: Array[Vector3] = [Vector3(0, top - y + 0.013, 0), Vector3(0, top - y - 0.013, 0)]
		var r := 0.036 if y < 0.1 else 0.0395
		b.tube(band, PackedFloat32Array([r]), 9, Color("b59a66"), 0.08)
	for i in 46:
		var a := i * 2.39996
		var q := sqrt((i + 0.5) / 46.0)
		var way := Vector3(cos(a), 0, sin(a))
		var from := way * 0.034 * q + Vector3(0, top - 0.10, 0)
		var to := way * (0.115 * q + b.rng.randf_range(-0.014, 0.016)) + Vector3(0.028, -BROOM_DOWN + b.rng.randf_range(0.0, 0.055), 0)
		var mid := from.lerp(to, 0.55) + way * 0.014
		var c := b.vary(birch.lerp(Color("8f6b45"), b.rng.randf()), 0.12)
		var w := way.cross(Vector3.UP).rotated(Vector3.UP, b.rng.randf_range(-0.7, 0.7)) * 0.0062
		var n := (way + Vector3(0, -0.25, 0)).normalized()
		b.quad(from - w, from + w, mid + w, mid - w, c.darkened(0.15), n, true)
		b.tri(mid - w, mid + w, to, c, n, true)


## Staved oak with two iron hoops and a rope-worn grip on an iron bail.
static func _bucket(b: Build) -> void:
	const N := 14
	var oak := Color("8a6440")
	var iron := Color("3d3a38")
	var rim := -BAIL
	var foot := -BAIL - BUCKET_H
	var ring := func(i: float, k: float, r: float) -> Vector3:
		var a := TAU * i / N
		var s := lerpf(BUCKET_R, BUCKET_R * 0.80, k) + r
		return Vector3(cos(a) * s, lerpf(rim, foot, k), sin(a) * s)
	for i in N:
		var c := b.vary(oak, 0.16)
		var low := c.darkened(0.30) ## the wet comes up from the ground
		var up := b.rng.randf_range(-0.012, 0.006)
		var g := 0.035 ## the gap between staves
		b.quad(ring.call(i + 1 - g, up, 0.0), ring.call(i + g, up, 0.0), ring.call(i + g, 1.0, 0.0), ring.call(i + 1 - g, 1.0, 0.0), c, Vector3.INF, false, low)
		b.quad(ring.call(i + g, 1.0, 0.0), ring.call(i - g, 1.0, 0.0), ring.call(i - g, 0.0, 0.0), ring.call(i + g, 0.0, 0.0), oak.darkened(0.72), ring.call(i, 0.0, 0.0) * Vector3(1, 0, 1))
		b.quad(ring.call(i, up, -0.013), ring.call(i + 1, up, -0.013), ring.call(i + 1, 0.93, -0.013), ring.call(i, 0.93, -0.013), c.darkened(0.35), -(ring.call(i + 0.5, 0.0, 0.0) as Vector3) * Vector3(1, 0, 1), false, c.darkened(0.68))
		b.quad(ring.call(i, up, -0.013), ring.call(i, up, 0.0), ring.call(i + 1, up, 0.0), ring.call(i + 1, up, -0.013), c.lightened(0.12), Vector3.UP)
		b.tri(ring.call(i, 0.93, -0.013), ring.call(i + 1, 0.93, -0.013), Vector3(0, foot + 0.018, 0), oak.darkened(0.62), Vector3.UP)
		b.tri(ring.call(i + 1, 0.97, 0.0), ring.call(i, 0.97, 0.0), Vector3(0, foot + 0.008, 0), oak.darkened(0.5), Vector3.DOWN)
		for h: float in [0.16, 0.76]:
			var ic := b.vary(iron, 0.14)
			if b.rng.randf() < 0.3:
				ic = ic.lerp(Color("6e4128"), 0.6) ## rust
			b.quad(ring.call(i + 1, h, 0.005), ring.call(i, h, 0.005), ring.call(i, h + 0.10, 0.005), ring.call(i + 1, h + 0.10, 0.005), ic, Vector3.INF, false, ic, true)
			b.quad(ring.call(i + 1, h, 0.0), ring.call(i, h, 0.0), ring.call(i, h, 0.005), ring.call(i + 1, h, 0.005), ic.lightened(0.18), Vector3.UP)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(0, rim + 0.012, s * (BUCKET_R + 0.004)), Vector3(0.024, 0.062, 0.010), iron)
	var bail: Array[Vector3] = []
	for i in 11:
		var a := PI * i / 10.0
		bail.append(Vector3(0, rim + 0.022 + sin(a) * (BAIL - 0.022), cos(a) * (BUCKET_R + 0.008)))
	b.tube(bail, PackedFloat32Array([0.0045]), 4, iron.lightened(0.06), 0.06)
	var bar: Array[Vector3] = [Vector3(0, -0.006, 0.052), Vector3(0, 0, 0), Vector3(0, -0.006, -0.052)]
	b.tube(bar, PackedFloat32Array([0.012, 0.0135, 0.012]), 6, Color("7a5a3a"), 0.08, true)


## --- putting triangles together ---------------------------------------------

## Collects coloured triangles. With a normal given, corners may go either way
## round; without one, clockwise seen from outside.
class Build:
	var rng := RandomNumberGenerator.new()
	var _p := PackedVector3Array()
	var _n := PackedVector3Array()
	var _c := PackedColorArray()

	func _init(s: int) -> void:
		rng.seed = s

	func vary(c: Color, by: float) -> Color:
		var k := 1.0 + rng.randf_range(-by, by)
		return Color(c.r * k, c.g * k, c.b * k * (1.0 + rng.randf_range(-by, by) * 0.3))

	func add(p: Vector3, n: Vector3, c: Color) -> void:
		_p.append(p)
		_n.append(n)
		_c.append(c)

	## Without a normal it is faceted. `both` shows the back too.
	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, n := Vector3.INF, both := false) -> void:
		if n == Vector3.INF:
			n = (c - a).cross(b - a)
		elif n.dot((c - a).cross(b - a)) < 0.0:
			var swap := b
			b = c
			c = swap
		n = n.normalized()
		add(a, n, col)
		add(b, n, col)
		add(c, n, col)
		if both:
			add(a, n, col)
			add(c, n, col)
			add(b, n, col)

	## `low` colours the last two corners; `round_y` rounds the normals about Y.
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n := Vector3.INF, both := false, low := Color.TRANSPARENT, round_y := false) -> void:
		if n == Vector3.INF:
			n = (c - a).cross(b - d)
			if n.dot((c - a).cross(b - a)) < 0.0:
				n = -n
		n = n.normalized()
		if low.a == 0.0:
			low = col
		var q := [a, b, c, a, c, d]
		var cols := [col, col, low, col, low, low]
		if n.dot((c - a).cross(b - a)) < 0.0:
			q = [a, c, b, a, d, c]
			cols = [col, low, col, col, low, low]
		for i in 6:
			var p: Vector3 = q[i]
			add(p, (p * Vector3(1, 0, 1)).normalized() if round_y else n, cols[i])
		if both:
			for i: int in [0, 2, 1, 3, 5, 4]:
				add(q[i], n, cols[i])

	## Round section along a path; `radii` are spread evenly along it.
	func tube(path: Array[Vector3], radii: PackedFloat32Array, sides: int, col: Color, by := 0.0, caps := false) -> void:
		var rings: Array[PackedVector3Array] = []
		var last := path.size() - 1
		var side := Vector3.ZERO
		for i in path.size():
			var t := (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
			if path[0].is_equal_approx(path[last]) and (i == 0 or i == last):
				t = (path[1] - path[last - 1]).normalized()
			if side == Vector3.ZERO:
				side = t.cross(Vector3.RIGHT if absf(t.x) < 0.8 else Vector3.UP)
			side = (side - t * side.dot(t)).normalized()
			var x := float(i) / last * (radii.size() - 1)
			var r := lerpf(radii[int(x)], radii[mini(int(x) + 1, radii.size() - 1)], fmod(x, 1.0))
			var ring := PackedVector3Array()
			for k in sides + 1:
				ring.append(path[i] + side.rotated(t, TAU * k / sides) * r)
			rings.append(ring)
		for i in last:
			for k in sides:
				var c := vary(col, by)
				var q := [rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i][k], rings[i + 1][k + 1], rings[i + 1][k]]
				for j in 6:
					add(q[j], (q[j] - path[i if j in [0, 1, 3] else i + 1]).normalized(), c)
		if caps:
			for e: int in [0, last]:
				var n := (path[0] - path[1]) if e == 0 else (path[last] - path[last - 1])
				for k in range(1, sides - 1):
					if e == 0:
						tri(rings[e][0], rings[e][k + 1], rings[e][k], col.lightened(0.1), n)
					else:
						tri(rings[e][0], rings[e][k], rings[e][k + 1], col.lightened(0.1), n)

	## An egg, `low` underneath and `high` on top; `cuts` scores it like a loaf.
	func blob(at: Vector3, size: Vector3, sides: int, rows: int, low: Color, high: Color, cuts := 0.0) -> void:
		var pt := func(i: int, j: int) -> Vector3:
			var v := PI * j / rows
			var u := TAU * i / sides
			return Vector3(sin(v) * cos(u), cos(v), sin(v) * sin(u))
		for j in rows:
			for i in sides:
				for k: Array in [[i, j, i, j + 1, i + 1, j + 1], [i, j, i + 1, j + 1, i + 1, j]]:
					if (j == 0 and k[5] == 0) or (j == rows - 1 and k[5] == rows):
						continue
					for m in 3:
						var s: Vector3 = pt.call(k[m * 2], k[m * 2 + 1])
						var c := low.lerp(high, clampf(s.y * 0.7 + 0.4, 0.0, 1.0))
						if cuts > 0.0 and k[m * 2] % 2 == 0:
							c = c.lerp(Color("e8cf9c"), cuts * maxf(s.y, 0.0))
						add(at + s * size, (s / size).normalized(), c)

	func box(at: Vector3, size: Vector3, col: Color) -> void:
		for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			var u := Vector3(n.y, n.z, n.x)
			var v := n.cross(u)
			var h := size * 0.5
			quad(at + (n - u - v) * h, at + (n - u + v) * h, at + (n + u + v) * h, at + (n + u - v) * h, col, n)

	func done(mat: Material) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _p
		a[Mesh.ARRAY_NORMAL] = _n
		a[Mesh.ARRAY_COLOR] = _c
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, mat)
		return m
