class_name Bucket
extends Node3D
## A bucketful of water in the air. Crowd steps it; on a hit the coat washes out.

const GRAVITY := 9.8
const HIT_RADIUS := 0.85
const LIFE := 4.0

var crowd: Crowd
var vel := Vector3.ZERO
var age := 0.0
var sure := false ## the bucket after a catch never misses


## Speed needed to land on `to` after `time` seconds.
static func aim(from: Vector3, to: Vector3, time: float) -> Vector3:
	return (to - from) / time + Vector3.UP * GRAVITY * 0.5 * time


func launch(from: Vector3, to: Vector3, time: float) -> void:
	position = from
	vel = aim(from, to, time)
	var sheet := SphereMesh.new()
	sheet.radius = 0.2
	sheet.height = 0.4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.86, 0.95, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	for i in 4:
		## a stretched tongue with trailing gouts, not a ball
		var m := MeshInstance3D.new()
		m.mesh = sheet
		m.material_override = mat
		m.position = Vector3(sin(i * 2.4) * 0.09 * i, cos(i * 1.7) * 0.06 * i, 0.22 * i)
		m.scale = Vector3(1.0 - i * 0.2, 0.7 - i * 0.13, 2.0 - i * 0.3)
		add_child(m)
	_aim_mesh()


## Returns true when it is spent.
func step(dt: float) -> bool:
	age += dt
	var from := position
	vel.y -= GRAVITY * dt
	position += vel * dt
	_aim_mesh()
	if crowd.player:
		var chest := crowd.player_pos + Vector3.UP
		if Geometry3D.get_closest_point_to_segment(chest, from, position).distance_to(chest) < HIT_RADIUS:
			crowd.splash(position, true)
			return true
	if sure:
		return false
	if not crowd.ray(from, position, Npc.MASK_SOLID).is_empty() or age > LIFE:
		crowd.splash(position, false)
		return true
	return false


func _aim_mesh() -> void:
	if vel.length_squared() > 0.01 and absf(vel.normalized().y) < 0.98:
		basis = Basis.looking_at(vel)
