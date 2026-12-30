class_name KitNode
extends RefCounted
## A single kit piece as a node of its own, for things that move or vanish.
## The kit shader takes its paint from instance data, so one piece is still a
## MultiMesh.


static func make(piece: String, color := Color.WHITE, scale := 1.0) -> Node3D:
	if piece == "brick": # not in the kit
		var b := bar(0.14, Color(0.66, 0.4, 0.3))
		(b.mesh as BoxMesh).size = Vector3(0.24, 0.1, 0.16) * scale
		return b
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = CityKit.mesh(StringName(piece))
	m.instance_count = 1
	m.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3.ZERO))
	m.set_instance_custom_data(0, CityPalette.custom(color, 0.4))
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	return n


## A plain timber or rope between two points of its parent.
static func bar(thick: float, color: Color) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = Vector3(thick, 1.0, thick)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	b.material = mat
	var n := MeshInstance3D.new()
	n.mesh = b
	return n


static func span(n: Node3D, a: Vector3, b: Vector3) -> void:
	var up := b - a
	if up.length() < 0.01:
		return
	var y := up.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	n.transform = Transform3D(Basis(x, up, x.cross(y)), (a + b) * 0.5)
