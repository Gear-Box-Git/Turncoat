class_name CitySolids
extends RefCounted
## Static colliders, one body per surface and chunk, with shared box shapes.

const CHUNK := 32.0

var root: Node3D
var count := 0
var low := {} ## 4 m cells -> [inverse transform, half size] of what stands in the way at street level
var _bodies := {}
var _boxes := {}


func _init(p_root: Node3D) -> void:
	root = p_root


func body(p: Vector3, surface: StringName, layer := 1) -> StaticBody3D:
	var k := [floori(p.x / CHUNK), floori(p.z / CHUNK), surface, layer]
	if _bodies.has(k):
		return _bodies[k]
	var b := StaticBody3D.new()
	b.name = "solid_%s_%d_%d_%d" % [surface, k[0], k[1], layer]
	b.collision_layer = layer
	b.collision_mask = 0
	b.set_meta(&"surface", surface)
	_bodies[k] = b
	return b


func add(xf: Transform3D, shape: Shape3D, surface: StringName, layer := 1) -> void:
	var b := body(xf.origin, surface, layer)
	var o := b.create_shape_owner(b)
	b.shape_owner_set_transform(o, xf)
	b.shape_owner_add_shape(o, shape)
	count += 1


func box(xf: Transform3D, size: Vector3, surface: StringName, layer := 1) -> void:
	var k := size.snappedf(0.001)
	var s: BoxShape3D = _boxes.get(k)
	if s == null:
		s = BoxShape3D.new()
		s.size = size
		_boxes[k] = s
	add(xf, s, surface, layer)
	if layer == 1:
		_note_low(xf, size * 0.5)


func _note_low(xf: Transform3D, half: Vector3) -> void:
	var b := xf.basis
	var e := Vector3(absf(b.x.x) * half.x + absf(b.y.x) * half.y + absf(b.z.x) * half.z, absf(b.x.y) * half.x + absf(b.y.y) * half.y + absf(b.z.y) * half.z,
		absf(b.x.z) * half.x + absf(b.y.z) * half.y + absf(b.z.z) * half.z)
	if xf.origin.y + e.y < 0.5 or xf.origin.y - e.y > 1.6 or maxf(e.x, e.z) > 60.0:
		return
	var it := [xf.affine_inverse(), half]
	for x in range(floori((xf.origin.x - e.x - 0.6) / 4.0), floori((xf.origin.x + e.x + 0.6) / 4.0) + 1):
		for z in range(floori((xf.origin.z - e.z - 0.6) / 4.0), floori((xf.origin.z + e.z + 0.6) / 4.0) + 1):
			var k := Vector2i(x, z)
			if not low.has(k):
				low[k] = []
			low[k].append(it)


## True when somebody can stand in the street here.
func clear(p: Vector2, grow := 0.45) -> bool:
	for it: Array in low.get(Vector2i(floori(p.x / 4.0), floori(p.y / 4.0)), []):
		var h: Vector3 = it[1]
		var l: Vector3 = (it[0] as Transform3D) * Vector3(p.x, 0.9, p.y)
		if absf(l.x) < h.x + grow and absf(l.z) < h.z + grow and absf(l.y) < h.y + 0.7:
			return false
	return true


func hull(xf: Transform3D, pts: PackedVector3Array, surface: StringName) -> void:
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	add(xf, s, surface)


func finish() -> void:
	for k: Array in _bodies:
		root.add_child(_bodies[k])
