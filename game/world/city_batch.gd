class_name CityBatch
extends RefCounted
## Collects kit pieces and turns them into one MultiMesh per piece and chunk.

const SHADE_CHUNK := 48.0
const SHADE_TRIS := 900 ## heavier pieces keep their own shadow, with its levels of detail

var chunk := 24.0

class Rows:
	var f := PackedFloat32Array() ## in an object, so appending never copies the array

var _lists := {} ## Vector3i(cx, cz, piece index) -> Rows
var _names: Array[StringName] = []
var _index := {}
var _bounds := {} ## Vector2i -> AABB
var instances := 0


## custom: linear paint colour in rgb and a seed in a, unless the piece says otherwise.
func put(piece: StringName, xf: Transform3D, custom := Color(1, 1, 1, 0.5)) -> void:
	var id: int = _index.get(piece, -1)
	if id < 0:
		id = _names.size()
		_index[piece] = id
		_names.append(piece)
	var o := xf.origin
	var c := Vector2i(floori(o.x / chunk), floori(o.z / chunk))
	var key := Vector3i(c.x, c.y, id)
	var b := xf.basis
	var row := PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z,
		custom.r, custom.g, custom.b, custom.a])
	var list: Rows = _lists.get(key)
	if list == null:
		list = Rows.new()
		_lists[key] = list
	list.f.append_array(row)
	var box: AABB = _bounds.get(c, AABB(o, Vector3.ZERO))
	_bounds[c] = box.expand(o)
	instances += 1


## Places a piece and its distant stand-in; `fit` stretches the stand-in to the opening.
func put_lod(piece: StringName, xf: Transform3D, custom: Color, fit := Vector3.ONE) -> void:
	put(piece, xf, custom)
	var far: StringName = CityKit.rule(piece).get("far", &"")
	if far != &"":
		put(far, xf * Transform3D(Basis.from_scale(fit), Vector3.ZERO), custom)


func build(parent: Node3D) -> void:
	var shades := {} ## Vector2i -> SurfaceTool: the shadows of small things, one mesh for each large chunk
	for key: Vector3i in _lists:
		var n := _names[key.z]
		var mesh := CityKit.mesh(n)
		if mesh == null:
			continue
		var buf: PackedFloat32Array = (_lists[key] as Rows).f
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = buf.size() / 16
		mm.buffer = buf
		var r := CityKit.rule(n)
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d_%d" % [n, key.x, key.y]
		mi.multimesh = mm
		# Near and far twins must share a centre or they would swap at different distances.
		var c := Vector2i(key.x, key.y)
		var twin := r.has("far") or n in [&"tiles_far", &"ridge_far", &"win_far_shut", &"win_far_bare"]
		if twin:
			mi.custom_aabb = (_bounds[c] as AABB).grow(1.6)
		if r.end > 0.0:
			mi.visibility_range_end = r.end
		elif n in [&"tiles_far", &"ridge_far", &"win_far_shut", &"win_far_bare"]:
			mi.visibility_range_begin = CityKit.NEAR if chunk < 30.0 else 0.0
		var shade: bool = r.shadow
		# leaves of a potted plant may cast as whole cards; a tree or a vine keeps its own cut-out shadow
		if shade and r.end > 0.0 and (mesh.get_surface_count() == 1 or r.end <= 55.0) and mesh.surface_get_array_index_len(0) <= SHADE_TRIS * 3:
			shade = false
			_shade(shades, Vector2i((Vector2(c) * chunk / SHADE_CHUNK).floor()), mesh, buf)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(mi)
	for c: Vector2i in shades:
		var st: SurfaceTool = shades[c]
		var mi := MeshInstance3D.new()
		mi.name = "shade_%d_%d" % [c.x, c.y]
		mi.mesh = st.commit()
		mi.material_override = _shade_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.visibility_range_end = 110.0
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(mi)


static func _shade(shades: Dictionary, c: Vector2i, mesh: Mesh, f: PackedFloat32Array) -> void:
	if not shades.has(c):
		shades[c] = SurfaceTool.new()
		(shades[c] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var bare: ArrayMesh = _bare(mesh)
	for i in range(0, f.size(), 16):
		var at := Transform3D(Vector3(f[i], f[i + 4], f[i + 8]), Vector3(f[i + 1], f[i + 5], f[i + 9]),
			Vector3(f[i + 2], f[i + 6], f[i + 10]), Vector3(f[i + 3], f[i + 7], f[i + 11]))
		for k in bare.get_surface_count():
			(shades[c] as SurfaceTool).append_from(bare, k, at)


static var _bares := {} ## Mesh -> ArrayMesh with nothing but positions
static var _black: StandardMaterial3D


static func _bare(mesh: Mesh) -> ArrayMesh:
	if not _bares.has(mesh):
		var m := ArrayMesh.new()
		for k in mesh.get_surface_count():
			var from := mesh.surface_get_arrays(k)
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = from[Mesh.ARRAY_VERTEX]
			a[Mesh.ARRAY_INDEX] = from[Mesh.ARRAY_INDEX]
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_bares[mesh] = m
	return _bares[mesh]


static func _shade_mat() -> StandardMaterial3D:
	if _black == null:
		_black = StandardMaterial3D.new()
		_black.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _black
