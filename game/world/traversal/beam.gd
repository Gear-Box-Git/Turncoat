class_name Beam
extends Node3D
## A walkable timber, 0.3 m wide. `a` and `b` are world points on its top face.

const WIDTH := 0.3
const DEPTH := 0.24

var a := Vector3.ZERO
var b := Vector3.FORWARD * 4.0


static func make(p_a: Vector3, p_b: Vector3) -> Beam:
	var m := Beam.new()
	m.a = p_a
	m.b = p_b
	return m


func _ready() -> void:
	add_to_group(&"beam")
	var axis := dir()
	var x := axis.cross(Vector3.UP).normalized()
	global_transform = Transform3D(Basis(x, x.cross(axis).normalized(), -axis), (a + b) * 0.5)
	var dims := Vector3(WIDTH, DEPTH, a.distance_to(b))
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 1 << 4
	body.collision_mask = 0
	body.set_meta(&"surface", &"wood")
	body.set_meta(&"beam", self)
	var shape := BoxShape3D.new()
	shape.size = dims
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = -DEPTH * 0.5
	body.add_child(cs)
	add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = dims
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.position.y = -DEPTH * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.22, 0.13)
	mi.material_override = mat
	add_child(mi)


func dir() -> Vector3:
	return (b - a).normalized()


func nearest(p: Vector3) -> Vector3:
	return Geometry3D.get_closest_point_to_segment(p, a, b)
