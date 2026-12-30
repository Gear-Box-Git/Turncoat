class_name WaterSplash
extends Node3D
## A bucketful landing: a torn crown, a burst of streaking drops, and a dark
## wet patch that dries. Three draws, then one; everything moves in shaders by
## `age`, and all splashes share their meshes. Frees itself.

const DRY_AFTER := 20.0
const BURST := 1.3 ## seconds until crown and drops are gone
const MOST := 10 ## wet patches kept at once
const DROPS := 120
const PATCH := 2.3
const SOLID := 1

static var _all: Array[WaterSplash] = []
static var _crown_mesh: Mesh
static var _patch_mesh: Mesh
static var _drops: MultiMesh
static var _mats: Dictionary = {}

var age := 0.0
var _crown: MeshInstance3D
var _spray: MultiMeshInstance3D
var _patch: MeshInstance3D
var _patch_from := 0.0 ## the patch waits for water that still has to fall


## `normal` off whatever was hit, `dir` the way the water was going. When that is
## a person the patch comes on the ground below.
static func at(host: Node3D, pos: Vector3, normal: Vector3, dir: Vector3) -> WaterSplash:
	var s := WaterSplash.new()
	s.name = "WaterSplash"
	s.top_level = true
	host.add_child(s)
	s._build(pos, normal.normalized() if normal.length_squared() > 0.01 else Vector3.UP, dir)
	_all.append(s)
	if _all.size() > MOST:
		(_all.pop_front() as WaterSplash).queue_free()
	return s


func _exit_tree() -> void:
	_all.erase(self)


func _process(dt: float) -> void:
	age += dt
	if _crown:
		_crown.set_instance_shader_parameter(&"age", age)
		_spray.set_instance_shader_parameter(&"age", age)
		if age > BURST:
			_crown.queue_free()
			_spray.queue_free()
			_crown = null
			_spray = null
	if _patch:
		_patch.visible = age > _patch_from
		_patch.set_instance_shader_parameter(&"age", age - _patch_from)
	if age > (DRY_AFTER + _patch_from if _patch else BURST):
		queue_free()


func _build(pos: Vector3, n: Vector3, dir: Vector3) -> void:
	var b := _facing(n, dir)
	global_transform = Transform3D(b, pos + n * 0.01)
	var pull := Vector3.DOWN * 9.8 * b
	var drift := (dir.limit_length(9.0) * b) * Vector3(0.16, 0, 0.16)
	var tag := fposmod(pos.x * 3.7 + pos.z * 5.3 + pos.y, 50.0)
	_crown = MeshInstance3D.new()
	_crown.mesh = _crown_shape()
	_add(_crown, &"crown", AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4)))
	_crown.set_instance_shader_parameter(&"pull", pull)
	_crown.set_instance_shader_parameter(&"drift", drift)
	_crown.set_instance_shader_parameter(&"seed", tag)
	_spray = MultiMeshInstance3D.new()
	_spray.multimesh = _spray_drops()
	_add(_spray, &"drops", AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8)))
	_spray.set_instance_shader_parameter(&"pull", pull)
	_spray.set_instance_shader_parameter(&"flow", b * drift)
	_spray.set_instance_shader_parameter(&"ground", 1.0 if n.y > 0.7 else 0.0)
	_lay_patch(pos, n, dir, tag)


## On the surface itself, or failing that on the ground under it.
func _lay_patch(pos: Vector3, n: Vector3, dir: Vector3, tag: float) -> void:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space == null:
		return
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos + n * 0.12, pos - n * 0.25, SOLID))
	if hit.is_empty():
		var from := pos + Vector3(dir.x, 0, dir.z).limit_length(0.3)
		hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 5.0, SOLID))
		if hit.is_empty():
			return
		_patch_from = sqrt(maxf(0.0, from.y - hit.position.y) / 4.9) * 0.8
	var up: Vector3 = hit.normal
	var wall := up.y < 0.6
	_patch = MeshInstance3D.new()
	_patch.mesh = _patch_shape()
	_add(_patch, &"patch", AABB())
	_patch.top_level = true
	_patch.visible = _patch_from <= 0.0
	_patch.global_transform = Transform3D(_facing(up, Vector3.DOWN if wall else dir), hit.position + up * (0.011 + 0.0006 * (_all.size() % MOST)))
	_patch.set_instance_shader_parameter(&"seed", tag)
	_patch.set_instance_shader_parameter(&"runs", 1.0 if wall else 0.0)


func _add(g: GeometryInstance3D, kind: StringName, box: AABB) -> void:
	g.material_override = material(kind)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if box.has_volume():
		g.custom_aabb = box
	add_child(g)


## +Y along the normal, +X as near `dir` as the surface allows.
static func _facing(n: Vector3, dir: Vector3) -> Basis:
	var x := dir - n * dir.dot(n)
	if x.length_squared() < 0.0001:
		x = n.cross(Vector3(0.31, 0.2, 0.93))
	x = x.normalized()
	return Basis(x, n, x.cross(n))


static func material(kind: StringName) -> ShaderMaterial:
	if not _mats.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://npc/water_%s.gdshader" % kind)
		if kind == &"patch":
			m.set_shader_parameter(&"life", DRY_AFTER)
			m.render_priority = -1
		_mats[kind] = m
	return _mats[kind]


## Makes what the first splash would have to wait for.
static func warm() -> void:
	_crown_shape()
	_patch_shape()
	_spray_drops()
	for kind: StringName in [&"crown", &"patch", &"throw", &"drops"]:
		material(kind)


## A flat grid whose UV the shaders bend into shape.
static func grid(nx: int, ny: int) -> ArrayMesh:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in ny + 1:
		for i in nx + 1:
			uv.append(Vector2(float(i) / nx, float(j) / ny))
			p.append(Vector3(uv[-1].x, uv[-1].y, 0))
			n.append(Vector3.BACK)
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			idx.append_array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Room for `count` drops; the shader reads velocity and birth from each.
static func drop_field(count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	return mm


static func set_drop(mm: MultiMesh, i: int, from: Vector3, vel: Vector3, size: float, birth: float) -> void:
	mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), from))
	mm.set_instance_custom_data(i, Color(vel.x, vel.y, vel.z, birth))


static func _crown_shape() -> Mesh:
	if _crown_mesh == null:
		_crown_mesh = grid(85, 5)
	return _crown_mesh


static func _patch_shape() -> Mesh:
	if _patch_mesh == null:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * PATCH
		q.orientation = PlaneMesh.FACE_Y
		_patch_mesh = q
	return _patch_mesh


static func _spray_drops() -> MultiMesh:
	if _drops:
		return _drops
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_drops = drop_field(DROPS)
	for i in DROPS:
		var a := rng.randf() * TAU
		var fine := pow(rng.randf(), 2.0)
		var out := Vector3(cos(a), 0, sin(a))
		var v := out * rng.randf_range(0.5, 2.6) + Vector3.UP * rng.randf_range(0.9, 3.7) * (0.6 + 0.4 * fine)
		set_drop(_drops, i, out * rng.randf_range(0.05, 0.22), v, lerpf(0.011, 0.034, fine), rng.randf() * 0.09)
	return _drops
