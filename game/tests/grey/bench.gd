class_name MoveBench
extends Node3D
## A small physics stage for movement tests: boxes, a player, and a driver
## that is either a function or a bot.

class Script_ extends RefCounted:
	var f: Callable
	func fill(i: PlayerIntent, p: Node3D, dt: float) -> void:
		i.dir = Vector3.ZERO
		i.run = false
		i.jump_held = false
		i.slide = false
		f.call(i, p, dt)

const COLORS := {&"stone": Color(0.78, 0.74, 0.66), &"tile": Color(0.72, 0.36, 0.24), &"wood": Color(0.45, 0.3, 0.18)}

var player: Player
var visuals := true


## Solid box from its smallest corner.
func box(from: Vector3, size: Vector3, surface: StringName = &"stone") -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	b.set_meta(&"surface", surface)
	var s := BoxShape3D.new()
	s.size = size
	var c := CollisionShape3D.new()
	c.shape = s
	b.add_child(c)
	if visuals:
		var m := BoxMesh.new()
		m.size = size
		var mi := MeshInstance3D.new()
		mi.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = COLORS.get(surface, COLORS[&"stone"])
		mat.roughness = 0.95
		mi.material_override = mat
		b.add_child(mi)
	b.position = from + size * 0.5
	add_child(b)
	return b


## A box rotated about X or Z, for roofs and ramps.
func slope(centre: Vector3, size: Vector3, degrees: Vector3, surface: StringName = &"tile") -> StaticBody3D:
	var b := box(centre - size * 0.5, size, surface)
	b.rotation_degrees = degrees
	return b


func floor_at(y := 0.0, half := 60.0) -> void:
	box(Vector3(-half, y - 1.0, -half), Vector3(half * 2, 1.0, half * 2))


func water(from: Vector3, size: Vector3) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 1 << 6
	var s := BoxShape3D.new()
	s.size = size
	var c := CollisionShape3D.new()
	c.shape = s
	a.add_child(c)
	a.position = from + size * 0.5
	add_child(a)
	return a


func spawn(at: Vector3, facing := Vector3.FORWARD) -> Player:
	player = Player.new()
	player.transform = Transform3D(Basis.looking_at(facing), at)
	add_child(player)
	return player


func drive(f: Callable) -> void:
	var s := Script_.new()
	s.f = f
	player.driver = s


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Runs until `f` is true; returns ticks taken or -1.
func until(f: Callable, limit := 600) -> int:
	for i in limit:
		await get_tree().physics_frame
		if f.call():
			return i + 1
	return -1
