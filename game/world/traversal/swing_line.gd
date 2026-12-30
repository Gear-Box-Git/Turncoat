class_name SwingLine
extends Node3D
## A washing line between two world points. The chord a-b carries a sag that
## grows with `load`; swinging hands circle the chord at that radius.

const REST_SAG := 0.22
const LOAD_SAG := 0.35

var a := Vector3.ZERO ## world space
var b := Vector3.RIGHT * 5.0
var load := 0.0 ## 0 bare or dry .. 1 heavy with wet cloth
var is_cut := false
var _mesh: MeshInstance3D
var _held_t := -1.0 ## where hands pull it out of shape
var _held_at := Vector3.ZERO


static func make(p_a: Vector3, p_b: Vector3) -> SwingLine:
	var l := SwingLine.new()
	l.a = p_a
	l.b = p_b
	return l


func _ready() -> void:
	add_to_group(&"swing_line")
	top_level = true
	global_transform = Transform3D(Basis(), Vector3.ZERO)
	_mesh = MeshInstance3D.new()
	add_child(_mesh)
	_redraw()
	refresh_load.call_deferred()


## Hangs a sheet with its middle at fraction t. Sheets keep level tops, as if
## the pegs took up the sag.
func hang(cloth: Cloth, t := 0.5) -> Cloth:
	cloth.line = self
	var axis := dir()
	var flat := Vector3(axis.x, 0, axis.z).normalized()
	add_child(cloth)
	cloth.global_transform = Transform3D(Basis(flat, Vector3.UP, flat.cross(Vector3.UP)), point(t))
	refresh_load()
	return cloth


func cloths() -> Array[Cloth]:
	var out: Array[Cloth] = []
	if not is_inside_tree():
		return out
	for c in get_tree().get_nodes_in_group(&"cloth"):
		if c is Cloth and (c as Cloth).line == self and not (c as Cloth).gone:
			out.append(c)
	return out


func refresh_load() -> void:
	var w := 0.0
	for c in cloths():
		w += 1.0 if c.wet else 0.15
	load = clampf(w, 0.0, 1.0)
	_redraw()


func dir() -> Vector3:
	return (b - a).normalized()


func length() -> float:
	return a.distance_to(b)


func sag(t: float) -> float:
	return (REST_SAG + LOAD_SAG * load) * 4.0 * t * (1.0 - t)


func chord(t: float) -> Vector3:
	return a.lerp(b, t)


func point(t: float) -> Vector3:
	return chord(t) + Vector3.DOWN * sag(t)


## Fraction along the line nearest to p (horizontal distance).
func nearest(p: Vector3) -> float:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var ap := Vector2(p.x - a.x, p.z - a.z)
	return clampf(ap.dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)


## Someone's weight: the line runs straight to the hands. Looks only.
func pull(t: float, hands: Vector3) -> void:
	_held_t = clampf(t, 0.02, 0.98)
	_held_at = hands
	_redraw()


func release() -> void:
	_held_t = -1.0
	_redraw()


func _drawn(t: float) -> Vector3:
	if _held_t < 0.0:
		return point(t)
	return a.lerp(_held_at, t / _held_t) if t < _held_t else _held_at.lerp(b, (t - _held_t) / (1.0 - _held_t))


## Drops every sheet on it. The line itself is gone too.
func cut() -> void:
	if is_cut:
		return
	is_cut = true
	remove_from_group(&"swing_line")
	for c in cloths():
		c.cut()
	_mesh.visible = false


func _redraw() -> void:
	if _mesh == null or is_cut:
		return
	var im := _mesh.mesh as ImmediateMesh
	if im == null:
		im = ImmediateMesh.new()
		_mesh.mesh = im
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.62, 0.42)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mesh.material_override = m
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	# two crossed ribbons would be tidier; one tilted ribbon reads from any side
	var w := (Vector3.UP + dir().cross(Vector3.UP)).normalized() * 0.018
	var stops: Array[float] = []
	for i in 17:
		stops.append(i / 16.0)
	if _held_t >= 0.0:
		stops.append(_held_t) # the kink sits exactly in the hands
		stops.sort()
	for t in stops:
		var q := _drawn(t)
		im.surface_set_normal(Vector3.UP)
		im.surface_add_vertex(q + w)
		im.surface_set_normal(Vector3.UP)
		im.surface_add_vertex(q - w)
	im.surface_end()
