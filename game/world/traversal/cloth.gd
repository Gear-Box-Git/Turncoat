class_name Cloth
extends Area3D
## A hanging sheet. The origin is the middle of the top edge; the cloth spans
## `size.x` along local X and `size.y` down local -Y, with local Z as its normal.
## Rotate the node for canopies. Wet cloth dyes whoever passes through.

signal fell(cloth: Cloth)

const THICKNESS := 0.5
const FALL_GRAVITY := 11.0 ## cloth falls slower than people
const BURY_TIME := 4.0
const BURY_MARGIN := 0.7
const VISUAL_SCRIPT := "res://world/cloth_visual.gd"

static var _next_uid := 1

var dye: int = Dye.NONE
var wet := false:
	set(v):
		if wet == v:
			return
		wet = v
		_refresh_look()
		if line != null and is_instance_valid(line):
			line.refresh_load()
var kind := "sheet"
var line: SwingLine
var size := Vector2(3.0, 2.6)
var uid := 0
var gone := false
var marked := false
var visual: Node3D

var _inside: Array[Node3D] = []
var _fall_from := 0.0
var _fall_to := 0.0
var _fall_t := -1.0
var _mesh: MeshInstance3D
var _drawn: Array[GeometryInstance3D] = []


func _init() -> void:
	uid = _next_uid
	_next_uid += 1


static func make(p_dye: int, p_wet: bool, p_size := Vector2(3.0, 2.6)) -> Cloth:
	var c := Cloth.new()
	c.dye = p_dye
	c.wet = p_wet
	c.size = p_size
	return c


func _ready() -> void:
	add_to_group(&"cloth")
	collision_layer = 1 << 3
	collision_mask = 1 << 1
	set_meta(&"surface", &"cloth")
	_build_shape()
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	set_physics_process(false) # only while somebody is in it, or it falls
	if ResourceLoader.exists(VISUAL_SCRIPT):
		visual = (load(VISUAL_SCRIPT) as GDScript).new() as Node3D
		add_child(visual)
		if visual.has_method(&"setup"):
			visual.call(&"setup", self)
	else:
		_build_default_look()


func _build_shape() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, THICKNESS)
	var cs := CollisionShape3D.new()
	cs.shape = box
	cs.position.y = -size.y * 0.5
	add_child(cs)


func _build_default_look() -> void:
	var quad := QuadMesh.new()
	quad.size = size
	_mesh = MeshInstance3D.new()
	_mesh.mesh = quad
	_mesh.position.y = -size.y * 0.5
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.material_override = m
	add_child(_mesh)
	_refresh_look()


## Thins the cloth while it hangs between the view and the runner. 0 is solid.
func thin(amount: float) -> void:
	if _drawn.is_empty():
		for n in find_children("*", "GeometryInstance3D", true, false):
			_drawn.append(n as GeometryInstance3D)
	for g in _drawn:
		if is_instance_valid(g):
			g.transparency = amount


func _refresh_look() -> void:
	if _mesh == null:
		return
	var m := _mesh.material_override as StandardMaterial3D
	m.albedo_color = Dye.color(dye) if wet else Dye.color(dye).lerp(Color.WHITE, 0.25)
	m.roughness = 0.18 if wet else 0.95


## World-space normal of the sheet.
func face() -> Vector3:
	return global_basis.z.normalized()


func centre() -> Vector3:
	return global_transform * Vector3(0, -size.y * 0.5, 0)


## The line gives way: the sheet drops, buries whoever is under it, and is gone
## for the rest of the mission.
func cut() -> void:
	if gone:
		return
	gone = true
	remove_from_group(&"cloth")
	remove_from_group(&"banner")
	set_deferred(&"monitoring", false)
	set_deferred(&"collision_layer", 0)
	_inside.clear()
	if line != null and is_instance_valid(line):
		line.refresh_load()
	_fall_from = centre().y
	_fall_to = _ground_below()
	_fall_t = 0.0
	set_physics_process(true)
	if visual != null and visual.has_method(&"drop"):
		visual.call(&"drop")
	Events.line_cut.emit(self)


func _ground_below() -> float:
	var from := centre()
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else from.y - size.y * 0.5


func _physics_process(dt: float) -> void:
	if _fall_t >= 0.0:
		_tick_fall(dt)
		return
	if visual != null and not _inside.is_empty() and visual.has_method(&"push"):
		for b in _inside:
			if is_instance_valid(b):
				visual.call(&"push", b.global_position + Vector3.UP * 0.9, b.get(&"velocity"))


func _tick_fall(dt: float) -> void:
	_fall_t += dt
	var drop := minf(0.5 * FALL_GRAVITY * _fall_t * _fall_t, _fall_from - _fall_to)
	if _mesh != null:
		_mesh.global_position.y = _fall_from - drop
		_mesh.rotation.x = lerpf(0.0, -PI * 0.5, clampf(drop / maxf(0.1, _fall_from - _fall_to), 0.0, 1.0))
	if drop < _fall_from - _fall_to:
		return
	_fall_t = -1.0
	set_physics_process(false)
	bury_below()
	fell.emit(self)
	# The heap covers people for as long as they are buried, then clears.
	get_tree().create_timer(BURY_TIME + 2.0, false, true).timeout.connect(queue_free)


## Buries every npc inside the footprint. Returns how many.
func bury_below() -> int:
	var n := 0
	var c := centre()
	var side := global_basis.x.normalized()
	side = Vector3(side.x, 0, side.z).normalized()
	var across := side.cross(Vector3.UP)
	for npc in get_tree().get_nodes_in_group(&"npc"):
		var body := npc as Node3D
		if body == null or not npc.has_method(&"bury"):
			continue
		var d := body.global_position - c
		if d.y > 0.5 or body.global_position.y < _fall_to - 1.0:
			continue
		if absf(d.dot(side)) <= size.x * 0.5 + BURY_MARGIN and absf(d.dot(across)) <= maxf(size.y * 0.5, 1.0) + BURY_MARGIN:
			npc.call(&"bury", BURY_TIME)
			n += 1
	return n


func _on_enter(body: Node3D) -> void:
	if gone or not body.has_method(&"touch_cloth"):
		return
	_inside.append(body)
	set_physics_process(true)
	body.call(&"touch_cloth", self)


func _on_exit(body: Node3D) -> void:
	_inside.erase(body)
	if _inside.is_empty() and _fall_t < 0.0:
		set_physics_process(false)
