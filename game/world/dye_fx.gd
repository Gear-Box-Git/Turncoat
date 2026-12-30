class_name DyeFx
extends Node3D
## Liquid dye: droplets thrown off wet cloth, stains they leave, and the trail
## a wet coat drips. City owns one; others call splash() and drip().

const MAX_STAINS := 420
const STAIN_LIFE := 45.0
const BURSTS := 6 ## splashes in the air at once that each fly their own way

static var _drop_mesh: Mesh
static var _drop_mats := {}
## How the drops fly. Kept, because Godot builds the shader of a ParticleProcessMaterial
## again, 3 ms in the middle of a jump, each time the last one like it has gone.
static var _hems := {} ## by width in quarter metres
static var _bursts: Array[ParticleProcessMaterial] = []
static var _burst := 0

var _mm: MultiMesh
var _next := 0
var _born := PackedFloat32Array()
var _clock := 0.0
var _mat: ShaderMaterial
var _last_drip := Vector3.INF


func _ready() -> void:
	name = "DyeFx"
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	_mm.mesh = quad
	_mm.instance_count = MAX_STAINS
	for i in MAX_STAINS:
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://world/shaders/stain.gdshader")
	_mat.set_shader_parameter(&"t_noise", CityMaterials.noise())
	_mat.set_shader_parameter(&"life", STAIN_LIFE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = _mat
	mi.custom_aabb = AABB(Vector3(-140, -5, -140), Vector3(280, 60, 280))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)


func _process(dt: float) -> void:
	_clock += dt
	_mat.set_shader_parameter(&"clock", _clock)
	_mat.set_shader_parameter(&"rain", CityMaterials.env("rain"))


## One stain on a surface. dir stretches it along the way it was thrown.
func stain(pos: Vector3, normal: Vector3, dye: int, size := 0.3, dir := Vector3.ZERO) -> void:
	var y := normal.normalized()
	var x := dir - y * dir.dot(y)
	var stretch := clampf(x.length() * 0.18, 0.0, 1.4)
	if x.length() < 0.05:
		x = y.cross(Vector3(0.3, 0.2, 0.9)).rotated(y, randf() * TAU)
	x = x.normalized()
	var b := Basis(x * size * (1.0 + stretch), y, x.cross(y) * size)
	_mm.set_instance_transform(_next, Transform3D(b, pos + y * (0.012 + 0.0004 * (_next % 20))))
	_mm.set_instance_custom_data(_next, Color(dye, randf(), _clock, stretch))
	_next = (_next + 1) % MAX_STAINS


## The trail of a wet coat: call as often as you like, it spaces itself.
func drip(pos: Vector3, dye: int, velocity := Vector3.ZERO, normal := Vector3.UP) -> void:
	var gap := 0.55 + 0.1 * velocity.length()
	if _last_drip.distance_to(pos) < gap:
		return
	_last_drip = pos
	var side := Vector3(velocity.z, 0, -velocity.x).normalized() * randf_range(-0.16, 0.16)
	stain(pos + side, normal, dye, randf_range(0.16, 0.34), velocity)
	for i in randi() % 3:
		stain(pos + side + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), normal, dye, randf_range(0.05, 0.1), velocity)


## Burst off a sheet, plus stains where the ground is.
func splash(pos: Vector3, velocity: Vector3, dye: int, amount := 1.0) -> void:
	if _bursts.size() < BURSTS:
		_bursts.append(_flight(Vector3(0.35, 0.7, 0.35), 48.0, 0.8, 0.0))
	_burst = (_burst + 1) % _bursts.size()
	var m := _bursts[_burst]
	m.direction = (velocity.normalized() + Vector3(0, 0.35, 0)).normalized()
	m.initial_velocity_max = 2.2 + velocity.length() * 0.6
	var p := _drops(dye, int(46 * amount), 0.9, m)
	p.one_shot = true
	p.explosiveness = 0.86
	add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
	var space := get_world_3d().direct_space_state
	for i in int(9 * amount):
		var at := pos + velocity * randf_range(0.02, 0.3) + Vector3(randf_range(-0.9, 0.9), 0.2, randf_range(-0.9, 0.9))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 5.0, 1))
		if hit:
			stain(hit.position, hit.normal, dye, randf_range(0.08, 0.42) * amount, velocity * randf())


## Slow drips along the lower edge of a wet sheet.
static func hem_drips(parent: Node3D, c: Cloth) -> GPUParticles3D:
	var wide := maxi(1, roundi(c.size.x * 4.0))
	if not _hems.has(wide):
		_hems[wide] = _flight(Vector3(wide * 0.25 * 0.46, 0.02, 0.05), 2.0, 0.0, 0.15)
	var p := _drops(c.dye, maxi(3, int(c.size.x * 2.0)), 1.0, _hems[wide])
	p.position.y = -c.size.y
	p.visibility_range_end = 26.0
	p.randomness = 1.0
	parent.add_child(p)
	return p


static func _flight(box: Vector3, spread: float, slow: float, fast: float) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = 0.25
	m.scale_max = 1.0
	m.damping_min = 0.0
	m.damping_max = 0.4
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.direction = Vector3.DOWN
	m.spread = spread
	m.initial_velocity_min = slow
	m.initial_velocity_max = fast
	return m


static func _drops(dye: int, n: int, life: float, flight: ParticleProcessMaterial) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(1, n)
	p.lifetime = life
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	p.process_material = flight
	if _drop_mesh == null:
		_drop_mesh = _tear()
	p.draw_pass_1 = _drop_mesh
	if not _drop_mats.has(dye):
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Dye.color(dye).darkened(0.12)
		sm.roughness = 0.06
		sm.metallic_specular = 0.7
		sm.rim_enabled = true
		sm.rim = 0.4
		_drop_mats[dye] = sm
	p.material_override = _drop_mats[dye]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -5, -4), Vector3(8, 8, 8))
	return p


## A falling drop is a streak with a heavy head, never a ball.
static func _tear() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [Vector2(0, 0.022), Vector2(0.008, 0.016), Vector2(0.0095, 0.004), Vector2(0.006, -0.018), Vector2(0.0025, -0.05), Vector2(0, -0.085)]
	for k in prof.size() - 1:
		for i in 6:
			var a := TAU * i / 6.0
			var b := TAU * (i + 1) / 6.0
			var q := [Vector3(cos(a) * prof[k].x, prof[k].y, sin(a) * prof[k].x), Vector3(cos(b) * prof[k].x, prof[k].y, sin(b) * prof[k].x),
				Vector3(cos(b) * prof[k + 1].x, prof[k + 1].y, sin(b) * prof[k + 1].x), Vector3(cos(a) * prof[k + 1].x, prof[k + 1].y, sin(a) * prof[k + 1].x)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_smooth_group(0)
				st.add_vertex(q[j])
	st.generate_normals()
	return st.commit()
