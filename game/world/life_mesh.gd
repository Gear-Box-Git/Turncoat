class_name LifeMesh
extends RefCounted
## Meshes of the small animals, made in code: a few dozen triangles each.
## Vertex colour is the look, its alpha how far out on a wing the point is.

const WHITE := Color(0.86, 0.86, 0.83, 0.0)
const GREY := Color(0.42, 0.46, 0.50, 0.0)
const DARK := Color(0.05, 0.05, 0.06, 0.0)
const BILL := Color(0.85, 0.48, 0.06, 0.0)


## 0.4 m long, facing +z, feet at y 0, wings out.
static func gull() -> ArrayMesh:
	var st := _begin()
	# body: rings of [z, y, half width, half height]
	_loft(st, [[-0.27, 0.15, 0.012, 0.006], [-0.17, 0.15, 0.05, 0.035], [-0.02, 0.145, 0.078, 0.07], [0.1, 0.165, 0.062, 0.062], [0.155, 0.215, 0.038, 0.042], [0.2, 0.245, 0.036, 0.036], [0.235, 0.243, 0.012, 0.012]], WHITE)
	_loft(st, [[0.23, 0.243, 0.012, 0.012], [0.285, 0.235, 0.004, 0.006]], BILL)
	for s: float in [-1.0, 1.0]:
		_loft(st, [[0.198, 0.255, 0.007, 0.007], [0.212, 0.255, 0.007, 0.007]], DARK, Vector3(s * 0.033, 0, 0))
		_tri(st, Vector3(s * 0.03, 0.09, 0), Vector3(s * 0.038, 0.0, 0.0), Vector3(s * 0.03, 0.0, 0.035), BILL)
		var x := [0.05, 0.24, 0.46, 0.62]
		var front := [0.09, 0.13, 0.06, -0.08]
		var back := [-0.09, -0.06, -0.07, -0.1]
		for i in 3:
			var c := GREY if i < 2 else DARK
			_quad(st, [Vector3(s * x[i], 0.18, front[i]), Vector3(s * x[i + 1], 0.18, front[i + 1]), Vector3(s * x[i + 1], 0.18, back[i + 1]), Vector3(s * x[i], 0.18, back[i])],
				[_wing(c, i / 3.0 + 0.01), _wing(c, (i + 1) / 3.0), _wing(c, (i + 1) / 3.0), _wing(c, i / 3.0 + 0.01)])
	st.generate_normals()
	return st.commit()


static func bee() -> ArrayMesh:
	var st := _begin()
	_loft(st, [[-0.016, 0, 0.002, 0.002], [-0.009, 0, 0.007, 0.007], [-0.002, 0, 0.008, 0.008]], Color(0.75, 0.42, 0.03, 0))
	_loft(st, [[-0.002, 0, 0.008, 0.008], [0.004, 0, 0.007, 0.007], [0.013, 0, 0.004, 0.004]], Color(0.07, 0.04, 0.02, 0))
	for s: float in [-1.0, 1.0]:
		_tri(st, Vector3(s * 0.003, 0.007, 0.002), Vector3(s * 0.022, 0.007, 0.004), Vector3(s * 0.016, 0.007, -0.01), Color(0.7, 0.72, 0.75, 1))
	st.generate_normals()
	return st.commit()


static func butterfly() -> ArrayMesh:
	var st := _begin()
	_loft(st, [[-0.02, 0, 0.002, 0.002], [0.0, 0, 0.003, 0.003], [0.02, 0, 0.002, 0.002]], DARK)
	var pale := Color(0.92, 0.86, 0.62, 1)
	for s: float in [-1.0, 1.0]:
		_quad(st, [Vector3(s * 0.002, 0, 0.012), Vector3(s * 0.036, 0, 0.03), Vector3(s * 0.04, 0, 0.008), Vector3(s * 0.002, 0, -0.002)], [pale, Color(0.12, 0.09, 0.07, 1), pale, pale])
		_quad(st, [Vector3(s * 0.002, 0, 0.0), Vector3(s * 0.032, 0, 0.002), Vector3(s * 0.028, 0, -0.024), Vector3(s * 0.002, 0, -0.014)], [pale, pale, Color(0.75, 0.4, 0.12, 1), pale])
	st.generate_normals()
	return st.commit()


static func drip() -> ArrayMesh:
	var st := _begin()
	_loft(st, [[-0.006, 0, 0.006, 0.02], [0.006, 0, 0.006, 0.02]], Color(0.6, 0.72, 0.78, 0))
	st.generate_normals()
	return st.commit()


static func card() -> QuadMesh:
	return QuadMesh.new()


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _wing(c: Color, out: float) -> Color:
	return Color(c.r, c.g, c.b, out)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for p: Vector3 in [a, b, c]:
		st.set_color(col)
		st.add_vertex(p)


static func _quad(st: SurfaceTool, p: Array, c: Array) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(c[i])
		st.add_vertex(p[i])


## Six sided skin over rings of [z, y, half width, half height].
static func _loft(st: SurfaceTool, rings: Array, col: Color, off := Vector3.ZERO) -> void:
	st.set_smooth_group(0)
	var at := func(r: Array, k: int) -> Vector3:
		var a := TAU * k / 6.0
		return Vector3(cos(a) * r[2], r[1] + sin(a) * r[3], r[0]) + off
	for i in rings.size() - 1:
		for k in 6:
			_quad(st, [at.call(rings[i], k), at.call(rings[i + 1], k), at.call(rings[i + 1], k + 1), at.call(rings[i], k + 1)], [col, col, col, col])
