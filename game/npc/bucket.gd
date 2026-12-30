class_name Bucket
extends Node3D
## A bucketful of water in the air. Crowd steps it; on a hit the coat washes out.
## Drawn as one tearing tongue and one field of drops, moved by their shaders.

const GRAVITY := 9.8
const HIT_RADIUS := 0.85
const LIFE := 4.0
const DROPS := 120

static var _mesh: Mesh
static var _drops: MultiMesh

var crowd: Crowd
var vel := Vector3.ZERO
var age := 0.0
var sure := false ## the bucket after a catch never misses
var _tongue: MeshInstance3D
var _spray: MultiMeshInstance3D


## Speed needed to land on `to` after `time` seconds.
static func aim(from: Vector3, to: Vector3, time: float) -> Vector3:
	return (to - from) / time + Vector3.UP * GRAVITY * 0.5 * time


func launch(from: Vector3, to: Vector3, time: float) -> void:
	position = from
	vel = aim(from, to, time)
	## fixed for the whole flight: the shaders carry each part of the water on
	## its own path from here
	if vel.length_squared() > 0.01 and absf(vel.normalized().y) < 0.98:
		basis = Basis.looking_at(vel)
	_tongue = MeshInstance3D.new()
	_tongue.mesh = _tongue_shape()
	_spray = MultiMeshInstance3D.new()
	_spray.multimesh = _spray_drops()
	for g: GeometryInstance3D in [_tongue, _spray]:
		g.material_override = WaterSplash.material(&"throw" if g == _tongue else &"drops")
		g.custom_aabb = AABB(Vector3(-1.5, -1.5, -1.5), Vector3(3, 3, 6))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
	_tongue.set_instance_shader_parameter(&"seed", fposmod(from.x * 3.1 + from.z * 1.7, 40.0))
	_show()


## Returns true when it is spent.
func step(dt: float) -> bool:
	age += dt
	var from := position
	vel.y -= GRAVITY * dt
	position += vel * dt
	_show()
	if crowd.player:
		var chest := crowd.player_pos + Vector3.UP
		if Geometry3D.get_closest_point_to_segment(chest, from, position).distance_to(chest) < HIT_RADIUS:
			WaterSplash.at(crowd, position, -vel, vel)
			crowd.splash(position, true)
			return true
	if sure:
		return false
	var hit := crowd.ray(from, position, Npc.MASK_SOLID)
	if not hit.is_empty() or age > LIFE:
		if not hit.is_empty():
			WaterSplash.at(crowd, hit.position, hit.normal, vel)
		crowd.splash(position, false)
		return true
	return false


func _show() -> void:
	_tongue.set_instance_shader_parameter(&"age", age)
	_spray.set_instance_shader_parameter(&"age", age)
	_spray.set_instance_shader_parameter(&"flow", vel)


## Makes what the first throw would have to wait for.
static func warm() -> void:
	_tongue_shape()
	_spray_drops()


static func _tongue_shape() -> Mesh:
	if _mesh == null:
		_mesh = WaterSplash.grid(30, 20)
	return _mesh


## Flung off the sides and the tail; all fall alike, so only what they do
## relative to the middle of the mass is told here.
static func _spray_drops() -> MultiMesh:
	if _drops:
		return _drops
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_drops = WaterSplash.drop_field(DROPS)
	for i in DROPS:
		var u := rng.randf()
		var a := rng.randf() * TAU
		var fine := pow(rng.randf(), 2.5)
		var side := Vector3(cos(a) * 1.3, sin(a), 0)
		var birth := rng.randf() * 0.28
		## where that part of the tongue is by then, and how fast it is going
		var lag := (u - 0.3) * 3.0 * (0.6 + 0.4 * u)
		var from := side * rng.randf_range(0.04, 0.15) + Vector3(0, 0, (u - 0.3) * 0.3 + lag * birth)
		var v := side * rng.randf_range(0.0, 0.85) + Vector3(0, 0, lag + rng.randf_range(-0.7, 0.9))
		WaterSplash.set_drop(_drops, i, from, v, lerpf(0.010, 0.042, fine), birth)
	return _drops
