class_name FootShadows
extends MultiMeshInstance3D
## A soft dark patch under everybody near the camera, in one draw call, so that
## people stand on the street also in shade, rain and without SSAO. City owns one.

const MOST := 48
const REACH := 32.0
const WIDE := Vector2(0.95, 0.75) ## across the shoulders, along the step
const DARK := 0.62

var _buf := PackedFloat32Array()


func _ready() -> void:
	name = "FootShadows"
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	multimesh.mesh = q
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = CityMaterials.get_mat(&"foot")
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-140, -5, -140), Vector3(280, 60, 280))
	_buf.resize(MOST * 16)


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var n := 0
	for p: Node3D in get_tree().get_nodes_in_group(&"npc"):
		if n < MOST:
			n += _put(n, p, eye)
	var me := Game.player as CharacterBody3D
	if me != null and n < MOST and me.is_on_floor():
		n += _put(n, me, eye)
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _buf


func _put(i: int, p: Node3D, eye: Vector3) -> int:
	var at := p.get_global_transform_interpolated()
	var far := at.origin.distance_to(eye)
	if far > REACH or not p.is_visible_in_tree():
		return 0
	var x := at.basis.x * WIDE.x
	var z := at.basis.z * WIDE.y
	var k := i * 16
	_buf[k] = x.x
	_buf[k + 1] = 0.0
	_buf[k + 2] = z.x
	_buf[k + 3] = at.origin.x
	_buf[k + 4] = 0.0
	_buf[k + 5] = 1.0
	_buf[k + 6] = 0.0
	_buf[k + 7] = at.origin.y + 0.018
	_buf[k + 8] = x.z
	_buf[k + 9] = 0.0
	_buf[k + 10] = z.z
	_buf[k + 11] = at.origin.z
	_buf[k + 12] = DARK * smoothstep(REACH, REACH * 0.7, far)
	return 1
