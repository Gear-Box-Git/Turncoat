class_name HudStares
extends Control
## Quiet cues for attention: an arrow on a ring round the middle towards
## somebody staring from out of view, a small eye over somebody in view, and
## three dots where a whisper is passing.

const WHISPER := 2.2
const RING := 0.34
const KNOT := 120.0 ## people whispering closer than this on screen share one set of dots

var _whispers := {} ## Node3D -> seconds left


func whisper(npc: Node3D) -> void:
	if is_instance_valid(npc):
		_whispers[npc] = WHISPER


func _process(dt: float) -> void:
	if get_tree().paused:
		return
	for n: Variant in _whispers.keys():
		if not is_instance_valid(n) or _whispers[n] <= dt:
			_whispers.erase(n)
		else:
			_whispers[n] -= dt
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var inside := Rect2(Vector2.ZERO, size).grow(-60.0)
	for n: Node in get_tree().get_nodes_in_group("npc"):
		var v: Variant = n.get("attention")
		if n is Node3D and v is float and v > 0.05:
			var r := Hud.project(cam, Hud.anchor(n) + Vector3.UP * 0.25, inside)
			if r[1]:
				_eye(r[0], clampf(v, 0.0, 1.0), cam.global_position.distance_to(n.global_position))
			else:
				_arrow(r[0], clampf(v, 0.0, 1.0))
	var at: Array[Vector2] = []
	var alpha: Array[float] = []
	for n: Node3D in _whispers:
		var r := Hud.project(cam, Hud.anchor(n) + Vector3.UP * 0.3, inside)
		at.append(r[0] if r[1] else _on_ring(r[0], 34.0))
		alpha.append(clampf(_whispers[n], 0.0, 1.0) * 0.9)
	for i in apart(at, KNOT):
		for k in 3:
			var q := at[i] + Vector2((k - 1) * 13.0, 0)
			draw_circle(q, 6.0, Color(UiKit.NAVY, alpha[i]), true, -1, true)
			draw_circle(q, 3.8, Color(UiKit.CREAM, alpha[i]), true, -1, true)


## One for each knot of people: the points, earliest first, that are not close
## to one already taken. Dots over every head would run together.
static func apart(at: Array[Vector2], least: float) -> Array[int]:
	var out: Array[int] = []
	for i in at.size():
		if out.all(func(k: int) -> bool: return at[k].distance_to(at[i]) >= least):
			out.append(i)
	return out


func _on_ring(p: Vector2, further := 0.0) -> Vector2:
	var mid := size * 0.5
	return mid + (p - mid).normalized() * (size.y * RING + further)


static func _heat(v: float) -> Color:
	return UiKit.CREAM.lerp(UiKit.YELLOW, minf(1.0, v * 2.0)).lerp(UiKit.RED, clampf(v * 2.0 - 1.0, 0.0, 1.0))


func _arrow(p: Vector2, v: float) -> void:
	var at := _on_ring(p)
	var d := (at - size * 0.5).normalized()
	var n := d.orthogonal()
	var s := lerpf(12.0, 20.0, v)
	var pts := PackedVector2Array([at + n * s - d * s * 0.6, at + d * s * 0.5, at - n * s - d * s * 0.6])
	draw_polyline(pts, Color(UiKit.NAVY, 0.8), 11.0, true)
	draw_polyline(pts, Color(_heat(v), 0.9), 5.5, true)


func _eye(p: Vector2, v: float, away: float) -> void:
	var k := clampf(12.0 / maxf(away, 1.0), 0.55, 1.1)
	var w := 17.0 * k
	draw_set_transform(p, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, w + 3.0, Color(UiKit.NAVY, 0.8), true, -1, true)
	draw_arc(Vector2.ZERO, w, 0, TAU, 32, _heat(v), 3.5, true)
	draw_set_transform(p)
	draw_circle(Vector2.ZERO, w * lerpf(0.2, 0.5, v), _heat(v), true, -1, true)
	draw_set_transform(Vector2.ZERO)
