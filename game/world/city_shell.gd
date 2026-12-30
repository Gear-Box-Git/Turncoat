class_name CityShell
extends RefCounted
## Raw geometry for walls, mouldings, roof decks and ground, merged per chunk
## into one surface. Vertex layout is described in shaders/city.gdshader.

const CHUNK := 48.0
const PLAIN_SHADE := 42.0 ## metres to a chunk's middle, from where its shadow leaves out mouldings and window openings
enum { PLASTER, BRICK, STONE, COBBLE, CLAY, SLATE, PLANK, PAINT, LINEN, ROPE, BRASS, IRON, SOIL, SCREED, FLAGS, WICKER,
	GLASS, LIQUID, PANE, FRIEZE, TILEFAR, PLAIN, LAMP }

class Part:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var cast := PackedVector3Array() ## triangles of the simpler shadow

var parts := {} ## Vector3i(x, z, shadow) -> Part
var part: Part
var tint := Color.WHITE
var layer := 0
var seed_v := 0.0
var fine := false ## what is drawn next is too small to be missed in a shadow from far off


## Everything drawn next goes to the chunk holding p.
func aim(p: Vector3, shadow := true) -> void:
	var size := CHUNK if shadow else CHUNK * 2.0 # ground is cheap: fewer, larger pieces
	var k := Vector3i(floori(p.x / size), floori(p.z / size), int(shadow))
	if not parts.has(k):
		parts[k] = Part.new()
	part = parts[k]


func ink(p_layer: int, p_tint := Color.WHITE, p_wear := 0.0, p_pattern := 0) -> void:
	layer = p_layer + 32 * p_pattern
	tint = Color(p_tint.r, p_tint.g, p_tint.b, p_wear)


## Corners anticlockwise from outside; uv corners in metres.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	var k := part.v.size()
	var nn := (b - a).cross(c - a).normalized()
	part.v.append_array(PackedVector3Array([a, b, c, d]))
	part.n.append_array(PackedVector3Array([nn, nn, nn, nn]))
	part.uv.append_array(PackedVector2Array([ua, ub, uc, ud]))
	var l := Vector2(layer, seed_v)
	part.uv2.append_array(PackedVector2Array([l, l, l, l]))
	part.c.append_array(PackedColorArray([tint, tint, tint, tint]))
	# Godot front faces wind clockwise
	part.i.append_array(PackedInt32Array([k, k + 2, k + 1, k, k + 3, k + 2]))
	if not fine:
		cast(a, b, c, d)


## Throws a shadow from far off and is never seen.
func cast(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	part.cast.append_array(PackedVector3Array([a, c, b, a, d, c]))


func tri(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var k := part.v.size()
	var nn := (b - a).cross(c - a).normalized()
	part.v.append_array(PackedVector3Array([a, b, c]))
	part.n.append_array(PackedVector3Array([nn, nn, nn]))
	part.uv.append_array(PackedVector2Array([ua, ub, uc]))
	var l := Vector2(layer, seed_v)
	part.uv2.append_array(PackedVector2Array([l, l, l]))
	part.c.append_array(PackedColorArray([tint, tint, tint]))
	part.i.append_array(PackedInt32Array([k, k + 2, k + 1]))
	if not fine:
		part.cast.append_array(PackedVector3Array([a, c, b]))


## Quad with u along a-b and v along a-d.
func plane(a: Vector3, b: Vector3, c: Vector3, d: Vector3, off := Vector2.ZERO) -> void:
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	quad(a, b, c, d, off, off + Vector2(w, 0), off + Vector2(w, h), off + Vector2(0, h))


func box(xf: Transform3D, lo: Vector3, hi: Vector3, bottom := false) -> void:
	var p: Array[Vector3] = []
	for k in 8:
		p.append(xf * Vector3(hi.x if k & 1 else lo.x, hi.y if k & 2 else lo.y, hi.z if k & 4 else lo.z))
	var o := Vector2(lo.x + lo.z, lo.y)
	plane(p[4], p[5], p[7], p[6], o)
	plane(p[1], p[0], p[2], p[3], o)
	plane(p[5], p[1], p[3], p[7], o)
	plane(p[0], p[4], p[6], p[2], o)
	plane(p[6], p[7], p[3], p[2], o)
	if bottom:
		plane(p[0], p[1], p[5], p[4], o)


## A moulding run round a rectangle with mitred corners. prof: (out, up) from bottom to top.
func moulding(xf: Transform3D, hw: float, hd: float, y: float, prof: PackedVector2Array) -> void:
	for s in 4:
		var u0 := 0.0
		for k in prof.size() - 1:
			var p := prof[k]
			var q := prof[k + 1]
			var a := _corner(s, hw + p.x, hd + p.x, y + p.y)
			var b := _corner(s + 1, hw + p.x, hd + p.x, y + p.y)
			var c := _corner(s + 1, hw + q.x, hd + q.x, y + q.y)
			var d := _corner(s, hw + q.x, hd + q.x, y + q.y)
			var h := p.distance_to(q)
			quad(xf * a, xf * b, xf * c, xf * d, Vector2(_run(s, a), u0), Vector2(_run(s, b), u0), Vector2(_run(s, c), u0 + h), Vector2(_run(s, d), u0 + h))
			u0 += h


## Distance along wall s, so mitred ends do not shear the texture.
static func _run(s: int, p: Vector3) -> float:
	return [p.x, -p.z, -p.x, p.z][s % 4]


## Corners run south-west, south-east, north-east, north-west.
static func _corner(s: int, hw: float, hd: float, y: float) -> Vector3:
	match s % 4:
		0: return Vector3(-hw, y, hd)
		1: return Vector3(hw, y, hd)
		2: return Vector3(hw, y, -hd)
	return Vector3(-hw, y, -hd)


func build(parent: Node3D) -> void:
	for k: Vector3i in parts:
		var p: Part = parts[k]
		if p.v.is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p.v
		a[Mesh.ARRAY_NORMAL] = p.n
		a[Mesh.ARRAY_TEX_UV] = p.uv
		a[Mesh.ARRAY_TEX_UV2] = p.uv2
		a[Mesh.ARRAY_COLOR] = p.c
		a[Mesh.ARRAY_INDEX] = p.i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, CityMaterials.get_mat(&"city"))
		var mi := MeshInstance3D.new()
		mi.name = "shell_%d_%d_%d" % [k.x, k.y, k.z]
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		if k.z == 0:
			continue
		_shade(mi, m, mi.get_aabb()).visibility_range_end = PLAIN_SHADE
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = p.cast
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		plain.surface_set_material(0, CityBatch._shade_mat(false))
		_shade(mi, plain, mi.get_aabb()).visibility_range_begin = PLAIN_SHADE


## Both shadows get the same bounds, so they swap at the same moment.
static func _shade(of: MeshInstance3D, m: Mesh, box: AABB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.custom_aabb = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	of.add_child(mi)
	return mi
