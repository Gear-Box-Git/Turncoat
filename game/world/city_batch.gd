class_name CityBatch
extends RefCounted
## Collects kit pieces and turns them into one MultiMesh per piece and chunk.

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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if r.shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(mi)
