class_name StandIn
extends Node3D
## A jointed dummy for testing without the character model. Limbs are posed by
## two-bone reach from pose_info, so contacts can be judged by eye.

const SKIN := Color(0.42, 0.26, 0.17)
const LEGS := Color(0.12, 0.15, 0.25)

var _coat := StandardMaterial3D.new()
var _parts := {}
var _phase := 0.0
var _torso: Node3D


func _ready() -> void:
	_coat.albedo_color = Dye.color(Dye.NONE)
	_torso = Node3D.new()
	add_child(_torso)
	_mesh(_torso, "chest", _capsule(0.17, 0.62), _coat).position.y = 0.32
	var tail := BoxMesh.new()
	tail.size = Vector3(0.36, 0.5, 0.05)
	_mesh(_torso, "tail", tail, _coat)
	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.26
	_mesh(_torso, "head", head, _flat(SKIN)).position.y = 0.8
	var nose := BoxMesh.new()
	nose.size = Vector3(0.05, 0.05, 0.1)
	_mesh(_torso, "nose", nose, _flat(SKIN)).position = Vector3(0, 0.79, -0.13)
	for s: String in ["l", "r"]:
		_mesh(self, "arm1" + s, _capsule(0.055, 0.32), _coat)
		_mesh(self, "arm2" + s, _capsule(0.045, 0.32), _flat(SKIN))
		_mesh(self, "leg1" + s, _capsule(0.08, 0.46), _flat(LEGS))
		_mesh(self, "leg2" + s, _capsule(0.06, 0.46), _flat(LEGS))


func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	return m


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func _mesh(at: Node3D, n: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	at.add_child(mi)
	_parts[n] = mi
	return mi


func set_color(c: Color, wet: float) -> void:
	_coat.albedo_color = c
	_coat.roughness = lerpf(0.9, 0.25, wet)


func pose(i: Dictionary, dt: float) -> void:
	var st: StringName = i.state
	var v: float = i.speed
	var hip := 0.9
	var pitch := clampf(v * 0.028, 0.0, 0.24)
	var stride := clampf(v * 0.085, 0.0, 0.55)
	_phase += dt * (2.2 + v * 0.95) * (1.0 if v > 0.2 else 0.0)
	var feet := [Vector3(-0.1, 0.05, 0), Vector3(0.1, 0.05, 0)]
	var hands := [Vector3(-0.26, 0.85, -0.05), Vector3(0.26, 0.85, -0.05)]
	for k in 2:
		var a := _phase * TAU * 0.5 + k * PI
		feet[k] += Vector3(0, maxf(0.0, cos(a)) * stride * 0.6, -sin(a) * stride)
		hands[k] += Vector3(0, absf(sin(a)) * stride * 0.4, sin(a) * stride * 0.8)
	match st:
		&"air", &"vault", &"mantle":
			var up := clampf(float(i.vy) * 0.05, -0.2, 0.25)
			feet = [Vector3(-0.1, 0.3, 0.3 - up), Vector3(0.1, 0.42, -0.35)]
			hands = [Vector3(-0.42, 1.35 + up, -0.25), Vector3(0.42, 1.25 - up, 0.1)]
			pitch = 0.18
		&"slide", &"roll":
			hip = 0.32
			pitch = -0.7 if st == &"slide" else 1.1
			feet = [Vector3(-0.1, 0.1, -0.6), Vector3(0.12, 0.25, -0.45)]
			hands = [Vector3(-0.35, 0.15, 0.4), Vector3(0.3, 0.6, 0.0)]
		&"swing", &"hang", &"climb", &"banner", &"wallrun":
			hip = 0.88
			pitch = 0.0
			feet = [Vector3(-0.12, 0.12, -0.1), Vector3(0.12, 0.3, -0.15)]
			hands = [Vector3(-0.2, 1.85, -0.25), Vector3(0.2, 1.85, -0.25)]
		&"bow":
			pitch = 0.9
		&"balance":
			hands = [Vector3(-0.6, 1.25, 0), Vector3(0.6, 1.25, 0)]
		&"stumble":
			hip = 0.6
			pitch = 0.6
	_torso.position = _torso.position.lerp(Vector3(0, hip, 0), 0.35)
	_torso.rotation = _torso.rotation.lerp(Vector3(-pitch, 0, 0), 0.3)
	var swish := Basis(Vector3.RIGHT, -0.12 - clampf(v * 0.1, 0.0, 0.9))
	(_parts.tail as Node3D).transform = Transform3D(swish, Vector3(0, 0.08, 0.13) + swish * Vector3(0, -0.25, 0))
	for k in 2:
		var s := "l" if k == 0 else "r"
		var side := -1.0 if k == 0 else 1.0
		var shoulder := _torso.transform * Vector3(0.2 * side, 0.55, 0)
		var target: Variant = i["hand_" + s]
		var hand: Vector3 = hands[k]
		if target is Vector3 and is_inside_tree():
			hand = to_local(target)
		_limb("arm1" + s, "arm2" + s, shoulder, hand, 0.3, 0.3, Vector3(0.4 * side, -0.4, 1))
		_limb("leg1" + s, "leg2" + s, _torso.transform * Vector3(0.09 * side, 0, 0), feet[k], 0.44, 0.44, Vector3(0, 0, -1))


func _limb(a: String, b: String, root: Vector3, tip: Vector3, l1: float, l2: float, pole: Vector3) -> void:
	var d := tip - root
	var n := clampf(d.length(), 0.05, l1 + l2 - 0.005)
	d = d.normalized() if d.length() > 0.001 else Vector3.DOWN
	var c := (n * n + l1 * l1 - l2 * l2) / (2.0 * n)
	var h := sqrt(maxf(0.0, l1 * l1 - c * c))
	var bend := (pole - d * pole.dot(d)).normalized()
	var mid := root + d * c + bend * h
	_bone(_parts[a], root, mid)
	_bone(_parts[b], mid, root + d * n)


func _bone(m: Node3D, from: Vector3, to: Vector3) -> void:
	var y := (to - from).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)), (from + to) * 0.5)
