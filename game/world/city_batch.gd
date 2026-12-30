class_name CityBatch
extends RefCounted
## Collects kit pieces and turns them into one MultiMesh per piece and chunk.

const SHADE_CHUNK := 48.0
const CONTACT := 0.32 ## metres a contact shadow fades over
const SHADE_TRIS := 900 ## heavier pieces keep their own shadow, with its levels of detail
const ROUGH_TRIS := 300 ## above this a piece casts a rougher shape than it shows
const ROUGH := 0.05 ## metres the corners of its big parts are drawn together by
const CRUMB := 0.2 ## a loose part no longer than this, such as an apple, casts as a small pyramid

const PANES := [16, 22] ## layers of a window: glass outside, its glow inside

var chunk := 24.0

class Rows:
	var f := PackedFloat32Array() ## in an object, so appending never copies the array

var _lists := {} ## Vector3i(cx, cz, piece index) -> Rows
var _names: Array[StringName] = []
var _index := {}
var _bounds := {} ## Vector2i -> AABB
var instances := 0
var _contacts := {} ## Vector2i -> Rows of 7: position, place in the patch, half extents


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


## A soft dark patch where something stands on the ground: half extents, centre at xf.
func ground(xf: Transform3D, half: Vector2) -> void:
	var c := Vector2i((Vector2(xf.origin.x, xf.origin.z) / SHADE_CHUNK).floor())
	if not _contacts.has(c):
		_contacts[c] = Rows.new()
	var out := Vector2(half.x + CONTACT, half.y + CONTACT)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := xf * Vector3(q.x * out.x, 0.014, q.y * out.y)
		(_contacts[c] as Rows).f.append_array([p.x, p.y, p.z, q.x * out.x, q.y * out.y, half.x, half.y])


func _build_contacts(parent: Node3D) -> void:
	for c: Vector2i in _contacts:
		var f := (_contacts[c] as Rows).f
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in f.size() / 7:
			var k := i * 7
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(f[k + 3], f[k + 4]))
			st.set_uv2(Vector2(f[k + 5], f[k + 6]))
			st.add_vertex(Vector3(f[k], f[k + 1], f[k + 2]))
		for i in f.size() / 28:
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.add_index(i * 4 + v)
		st.set_material(CityMaterials.get_mat(&"contact"))
		var mi := MeshInstance3D.new()
		mi.name = "contact_%d_%d" % [c.x, c.y]
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
		parent.add_child(mi)


func build(parent: Node3D) -> void:
	_build_contacts(parent)
	var shades := {} ## Vector3i(x, z, leaves) -> SurfaceTool: the shadows of small things, merged by large chunk
	for key: Vector3i in _lists:
		var n := _names[key.z]
		var mesh := CityKit.mesh(n)
		if mesh == null:
			continue
		var buf: PackedFloat32Array = (_lists[key] as Rows).f
		if CityKit.rule(n).has("alone"):
			_build_alone(parent, n, mesh, buf)
			if CityKit.rule(n).shadow:
				_shade(shades, Vector2i((Vector2(key.x, key.y) * chunk / SHADE_CHUNK).floor()), mesh, buf)
			continue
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
		if shade and _triangles(mesh if CityKit.has_levels(mesh) else _bare(mesh)) <= SHADE_TRIS:
			shade = false
			_shade(shades, Vector2i((Vector2(c) * chunk / SHADE_CHUNK).floor()), mesh, buf)
		if n == &"drum":
			shade = false
			var hollow := MeshInstance3D.new()
			hollow.name = "shade_drum"
			hollow.mesh = _unglazed(mesh)
			hollow.transform = mm.get_instance_transform(0)
			hollow.material_override = _shade_mat(false)
			hollow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			parent.add_child(hollow)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(mi)
	for c: Vector3i in shades:
		var st: SurfaceTool = shades[c]
		var mi := MeshInstance3D.new()
		mi.name = "shade_%d_%d_%d" % [c.x, c.y, c.z]
		mi.mesh = st.commit()
		mi.material_override = _shade_mat(c.z == 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.visibility_range_end = 90.0 # from the middle: small things themselves are gone by 55 to 75
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(mi)


## Pieces with a heavy near version swap by their own distance, not their chunk's.
static func _build_alone(parent: Node3D, n: StringName, mesh: Mesh, buf: PackedFloat32Array) -> void:
	var r := CityKit.rule(n)
	for i in buf.size() / 16:
		var row := buf.slice(i * 16, i * 16 + 16)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = 1
		mm.buffer = row
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d_%d" % [n, roundi(row[3] * 10.0), roundi(row[11] * 10.0)]
		mi.multimesh = mm
		mi.custom_aabb = AABB(Vector3(row[3], row[7] + 0.6, row[11]), Vector3.ZERO).grow(1.5) # the same for both, so they swap together
		mi.visibility_range_begin = r.get("begin", 0.0)
		mi.visibility_range_end = r.end
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(mi)


static func _shade(shades: Dictionary, c: Vector2i, mesh: Mesh, f: PackedFloat32Array) -> void:
	var bare: ArrayMesh = _bare(mesh)
	for k in bare.get_surface_count():
		var leaves := bare.surface_get_material(k) == CityMaterials.get_mat(&"foliage")
		var key := Vector3i(c.x, c.y, int(leaves))
		if not shades.has(key):
			shades[key] = SurfaceTool.new()
			(shades[key] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, f.size(), 16):
			(shades[key] as SurfaceTool).append_from(bare, k, Transform3D(Vector3(f[i], f[i + 4], f[i + 8]), Vector3(f[i + 1], f[i + 5], f[i + 9]),
				Vector3(f[i + 2], f[i + 6], f[i + 10]), Vector3(f[i + 3], f[i + 7], f[i + 11])))


static var _bares := {} ## Mesh -> ArrayMesh with nothing but positions, and uvs for leaves
static var _black: Array[StandardMaterial3D] = []


static func _bare(mesh: Mesh) -> ArrayMesh:
	if not _bares.has(mesh):
		var m := ArrayMesh.new()
		var from_mesh := CityKit.outline(mesh, SHADE_TRIS)
		var rough := _triangles(from_mesh) > ROUGH_TRIS
		for k in from_mesh.get_surface_count():
			var from := from_mesh.surface_get_arrays(k)
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			if from_mesh.surface_get_material(k) == CityMaterials.get_mat(&"foliage"):
				a[Mesh.ARRAY_VERTEX] = from[Mesh.ARRAY_VERTEX]
				a[Mesh.ARRAY_INDEX] = from[Mesh.ARRAY_INDEX]
				a[Mesh.ARRAY_TEX_UV] = from[Mesh.ARRAY_TEX_UV]
			else: # corners at one place become one: there are no normals here to keep apart
				_join(a, from[Mesh.ARRAY_VERTEX], from[Mesh.ARRAY_INDEX], 0.001)
				if rough:
					_roughen(a)
			if not (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				m.surface_set_material(m.get_surface_count() - 1, from_mesh.surface_get_material(k))
		_bares[mesh] = m
	return _bares[mesh]


static func _triangles(mesh: Mesh) -> int:
	var n := 0
	for k in mesh.get_surface_count():
		n += mesh.surface_get_array_index_len(k) / 3
	return n


## Draws together all corners within one cell, and leaves out the triangles that vanish.
static func _join(out: Array, old: PackedVector3Array, index: PackedInt32Array, cell: float) -> void:
	var at := {} ## Vector3i -> index
	var v := PackedVector3Array()
	var to := PackedInt32Array()
	to.resize(old.size())
	for i in old.size():
		var c := Vector3i((old[i] / cell).round())
		if not at.has(c):
			at[c] = v.size()
			v.append(old[i])
		to[i] = at[c]
	var keep := PackedInt32Array()
	var seen := {}
	for i in range(0, index.size(), 3):
		var t := [to[index[i]], to[index[i + 1]], to[index[i + 2]]]
		if t[0] == t[1] or t[1] == t[2] or t[2] == t[0]:
			continue
		var same := t.duplicate()
		same.sort()
		if seen.has(same): # two faces of one leaf: the shadow is drawn from both sides anyway
			continue
		seen[same] = true
		keep.append_array(t)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_INDEX] = keep


## Fewer triangles for nearly the same shadow. Thin parts, such as a leg or a rung, stay whole.
static func _roughen(a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var root := PackedInt32Array(range(v.size())) # which loose part a corner belongs to
	for i in index.size():
		var p := _root(root, index[i])
		var q := _root(root, index[i - i % 3])
		root[maxi(p, q)] = mini(p, q)
	var parts := {} ## root -> [AABB, triangles]
	for i in range(0, index.size(), 3):
		var r := _root(root, index[i])
		var e: Array = parts.get_or_add(r, [AABB(v[index[i]], Vector3.ZERO), []])
		for k in 3:
			e[0] = (e[0] as AABB).expand(v[index[i + k]])
			e[1].append(index[i + k])
	var out_v := PackedVector3Array()
	var out_i := PackedInt32Array()
	for r: int in parts:
		var box: AABB = parts[r][0]
		var part := PackedInt32Array(parts[r][1])
		var size := [box.size.x, box.size.y, box.size.z]
		size.sort()
		var base := out_v.size()
		if size[2] < CRUMB and part.size() > 12:
			var c := box.get_center()
			var h := box.size * 0.5
			out_v.append_array([c + Vector3(h.x, 0, 0), c + Vector3(0, 0, h.z), c - Vector3(h.x, 0, 0), c - Vector3(0, 0, h.z), c + Vector3(0, h.y, 0)])
			for i: int in [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4]:
				out_i.append(base + i)
			continue
		var one := []
		one.resize(Mesh.ARRAY_MAX)
		_join(one, v, part, ROUGH if size[1] > CRUMB else 0.001)
		var used := {}
		for i: int in one[Mesh.ARRAY_INDEX]:
			if not used.has(i):
				used[i] = out_v.size()
				out_v.append(one[Mesh.ARRAY_VERTEX][i])
			out_i.append(used[i])
	a[Mesh.ARRAY_VERTEX] = out_v
	a[Mesh.ARRAY_INDEX] = out_i


static func _root(of: PackedInt32Array, i: int) -> int:
	while of[i] != i:
		i = of[i]
	return i


## What casts for the drum: all of it but the panes, so the sun falls through its windows.
static func _unglazed(mesh: Mesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	for k in mesh.get_surface_count():
		var from := mesh.surface_get_arrays(k)
		var layer: PackedVector2Array = from[Mesh.ARRAY_TEX_UV2]
		var index: PackedInt32Array = from[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if roundi(layer[index[i]].x) not in PANES:
				keep.append_array(index.slice(i, i + 3))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = from[Mesh.ARRAY_VERTEX]
		a[Mesh.ARRAY_INDEX] = keep
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _shade_mat(leaves: bool) -> StandardMaterial3D:
	if _black.is_empty():
		for i in 2:
			var m := StandardMaterial3D.new()
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if i == 1:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.42
				m.albedo_texture = load(CityMaterials.TEX + "foliage.png")
			_black.append(m)
	return _black[int(leaves)]
