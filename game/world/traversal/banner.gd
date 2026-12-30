class_name Banner
extends Cloth
## A long cloth down a wall. `top`, `bottom` and `normal` are world space and
## define the slide; the cloth node is placed from them.

var top := Vector3.ZERO
var bottom := Vector3.ZERO
var normal := Vector3.BACK


static func make_banner(p_top: Vector3, p_bottom: Vector3, p_normal: Vector3, width: float, p_dye: int, p_wet: bool) -> Banner:
	var c := Banner.new()
	c.top = p_top
	c.bottom = p_bottom
	c.normal = p_normal.normalized()
	c.dye = p_dye
	c.wet = p_wet
	c.size = Vector2(width, p_top.distance_to(p_bottom))
	return c


func _init() -> void:
	super()
	kind = "banner"


func _ready() -> void:
	size.y = top.distance_to(bottom)
	var up := (top - bottom).normalized()
	var x := up.cross(normal).normalized()
	global_transform = Transform3D(Basis(x, up, x.cross(up)), top)
	super()
	add_to_group(&"banner")


func axis() -> Vector3:
	return (bottom - top).normalized()


## Metres below the top, along the cloth, for a world point.
func along(p: Vector3) -> float:
	return (p - top).dot(axis())


## Sideways metres from the middle.
func across(p: Vector3) -> float:
	return (p - top).dot(global_basis.x)
