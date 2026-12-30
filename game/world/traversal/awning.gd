class_name Awning
extends Cloth
## A sloped canopy fixed to a wall. The origin is the middle of the wall edge,
## local +Z points out over the street, and the front edge hangs `sink` lower.
## Solid to stand on. Landing hard bounces; a striped one gives way afterwards.

signal collapsed(awning: Awning)

const LIFT := 7.0
const LIFT_HELD := 8.3

var striped := false
var sink := 0.55 ## how much lower the front edge is
var spent := false
var _body: StaticBody3D
var _sagging := 0.0


static func make_awning(width: float, depth: float, p_dye: int, p_striped: bool, p_wet := false) -> Awning:
	var c := Awning.new()
	c.size = Vector2(width, depth)
	c.dye = p_dye
	c.striped = p_striped
	c.wet = p_wet
	return c


func _init() -> void:
	super()
	kind = "awning"


func _ready() -> void:
	super()
	add_to_group(&"awning")


## The canvas: a thin slab tilted about X.
func canvas() -> Transform3D:
	var tilt := atan2(sink, size.y)
	return Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, -sink * 0.5, size.y * 0.5))


func _build_shape() -> void:
	var len_z := Vector2(size.y, sink).length()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 0.12, len_z)
	_body = StaticBody3D.new()
	_body.collision_layer = 1 | 1 << 4
	_body.collision_mask = 0
	_body.set_meta(&"surface", &"cloth")
	_body.set_meta(&"awning", self)
	var cs := CollisionShape3D.new()
	cs.shape = box
	_body.add_child(cs)
	_body.transform = canvas()
	add_child(_body)
	# The touch volume sits just over the canvas.
	var area := BoxShape3D.new()
	area.size = Vector3(size.x, 0.4, len_z)
	var ca := CollisionShape3D.new()
	ca.shape = area
	ca.transform = canvas()
	ca.position.y += 0.12
	add_child(ca)


func _build_default_look() -> void:
	var len_z := Vector2(size.y, sink).length()
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x, 0.05, len_z)
	_mesh.mesh = box
	_mesh.transform = canvas()
	_mesh.material_override = StandardMaterial3D.new()
	add_child(_mesh)
	if striped:
		var n := maxi(2, int(size.x / 0.5))
		var w := size.x / n
		for i in range(0, n, 2):
			var s := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(w, 0.06, len_z + 0.01)
			s.mesh = sb
			var m := StandardMaterial3D.new()
			m.albedo_color = Dye.color(Dye.NONE)
			s.material_override = m
			s.position.x = -size.x * 0.5 + w * (i + 0.5)
			_mesh.add_child(s)
	_refresh_look()


func centre() -> Vector3:
	return global_transform * canvas().origin


## Returns the upward speed given to whoever landed on it. Zero when spent.
func bounce(held := false) -> float:
	if spent or gone:
		return 0.0
	if striped:
		spent = true
		# Still solid for this tick, so the bounce itself is clean.
		_collapse.call_deferred()
	if visual != null and visual.has_method(&"push"):
		visual.call(&"push", centre(), Vector3.DOWN * 6.0)
	return LIFT_HELD if held else LIFT


func _collapse() -> void:
	_body.collision_layer = 0
	remove_from_group(&"awning")
	set_deferred(&"monitoring", false)
	collapsed.emit(self)
	if _mesh != null:
		var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_property(_mesh, ^"rotation:x", PI * 0.47, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	elif visual != null and visual.has_method(&"drop"):
		visual.call(&"drop")


func cut() -> void:
	if gone:
		return
	remove_from_group(&"awning")
	_body.collision_layer = 0
	super()
