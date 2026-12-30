class_name ClimbSurface
extends Node3D
## Trellis, net or ladder. The origin is the bottom middle of the climbable
## face, local +Z is the face normal, and `size` is width by height.

var kind := "trellis" ## trellis, net, ladder
var size := Vector2(1.6, 4.0)
var surface := &"wood"


static func make(p_kind: String, p_size: Vector2, at: Vector3, normal: Vector3) -> ClimbSurface:
	var c := ClimbSurface.new()
	c.kind = p_kind
	c.size = p_size
	c.transform = Transform3D(Basis.looking_at(-normal, Vector3.UP), at)
	return c


func _ready() -> void:
	add_to_group(&"climb")
	var area := Area3D.new()
	area.collision_layer = 1 << 4
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta(&"climb", self)
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, 0.3)
	var cs := CollisionShape3D.new()
	cs.shape = box
	cs.position.y = size.y * 0.5
	area.add_child(cs)
	add_child(area)
	_build_default_look()


func normal() -> Vector3:
	return global_basis.z.normalized()


func side() -> Vector3:
	return global_basis.x.normalized()


## Point in the plane as (sideways from middle, height above the bottom, out).
func local(p: Vector3) -> Vector3:
	return global_transform.affine_inverse() * p


func _build_default_look() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.32, 0.2) if kind != "net" else Color(0.7, 0.63, 0.48)
	var root := Node3D.new()
	root.name = "Mesh"
	add_child(root)
	var gap := 0.32 if kind != "net" else 0.24
	for i in int(size.y / gap) + 1:
		_bar(root, mat, Vector3(size.x, 0.04, 0.04), Vector3(0, minf(i * gap, size.y), 0.04))
	var cols := 1 if kind == "ladder" else maxi(1, int(size.x / gap))
	for i in cols + 1:
		_bar(root, mat, Vector3(0.04, size.y, 0.04), Vector3(-size.x * 0.5 + size.x * i / cols, size.y * 0.5, 0.02))


func _bar(root: Node3D, mat: Material, dims: Vector3, at: Vector3) -> void:
	var m := BoxMesh.new()
	m.size = dims
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = at
	root.add_child(mi)
