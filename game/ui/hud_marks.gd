class_name HudMarks
extends Control
## The look-closer lens, and the marked cloths joined by a dashed route.

const MOST := 6

var marked: Array[Node3D] = []
var callouts: HudCallouts
var _lens := 0.0
var _name: PanelContainer
var _name_text: Label
var _swatch: DyeSwatch


func _ready() -> void:
	_name = PanelContainer.new()
	_name.mouse_filter = MOUSE_FILTER_IGNORE
	_name.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY, 10, Vector2(18, 10)))
	var h := UiKit.hbox(12)
	_swatch = DyeSwatch.new(0, Vector2(36, 36))
	_swatch.radius = 9.0
	h.add_child(_swatch)
	_name_text = UiKit.label("", "Strong", false)
	h.add_child(_name_text)
	_name.add_child(h)
	_name.visible = false
	add_child(_name)


func mark(cloth: Node3D, on: bool) -> void:
	if not is_instance_valid(cloth):
		return
	if marked.has(cloth):
		marked.erase(cloth)
		if callouts != null:
			callouts.add(cloth, "")
	if on:
		if marked.size() >= MOST:
			mark(marked[0], false)
		marked.append(cloth)
	_label()


func _label() -> void:
	if callouts == null:
		return
	for i in marked.size():
		callouts.add(marked[i], "%d. %s" % [i + 1, UiKit.cap(words(marked[i]))], "info", 0.0)


static func words(cloth: Node3D) -> String:
	var d: Variant = cloth.get("dye")
	var k: Variant = cloth.get("kind")
	var thing := str(k) if k is String and k in ["banner", "awning"] else "cloth"
	return "%s %s" % [Dye.label(clampi(int(d), 0, 6)) if d is int else "", thing]


static func looking() -> bool:
	var v: Variant = Game.player.get("looking_closer") if is_instance_valid(Game.player) else null
	return v is bool and v


func _process(dt: float) -> void:
	if get_tree().paused:
		return
	var before := marked.size()
	marked = marked.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.is_inside_tree())
	if marked.size() != before:
		_label()
	_lens = move_toward(_lens, 1.0 if looking() else 0.0, dt * 5.0)
	_name.visible = false
	var cam := get_viewport().get_camera_3d()
	if _lens > 0.5 and cam != null:
		_aim(cam)
	queue_redraw()


## Name the cloth nearest the middle of the lens.
func _aim(cam: Camera3D) -> void:
	var mid := size * 0.5
	var best := 130.0
	var hit: Node3D
	for c: Node in get_tree().get_nodes_in_group("cloth"):
		var n := c as Node3D
		if n == null or not n.is_visible_in_tree() or cam.is_position_behind(Hud.anchor(n)):
			continue
		var d := cam.unproject_position(Hud.anchor(n)).distance_to(mid)
		if d < best:
			best = d
			hit = n
	if hit == null:
		return
	var d: Variant = hit.get("dye")
	if d is int and _swatch.dye != d:
		_swatch.set_dye(d)
	_name_text.text = "%s, %s" % [UiKit.cap(words(hit)), "wet" if hit.get("wet") else "dry"]
	_name.visible = true
	_name.reset_size()
	_name.position = Vector2(mid.x - _name.size.x * 0.5, mid.y + 60.0)


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and not marked.is_empty():
		_route(cam)
	if _lens > 0.01:
		_draw_lens()


func _route(cam: Camera3D) -> void:
	var pts: Array[Vector3] = []
	if is_instance_valid(Game.player):
		pts.append(Game.player.global_position + Vector3.UP * 0.6)
	var from_player := pts.size()
	for m in marked:
		pts.append(Hud.anchor(m))
	for i in range(1, pts.size()):
		var seg := clip_front(cam, pts[i - 1], pts[i])
		if seg.is_empty():
			continue
		var a := cam.unproject_position(seg[0])
		var b := cam.unproject_position(seg[1])
		if a.distance_to(b) > 4.0 and Rect2(-size, size * 3.0).has_point(a) and Rect2(-size, size * 3.0).has_point(b):
			draw_line(a, b, UiKit.NAVY, 15.0, true)
			draw_dashed_line(a, b, UiKit.CREAM, 6.5, 24.0, false, true)
	for i in range(from_player, pts.size()):
		if cam.is_position_behind(pts[i]):
			continue
		var p := cam.unproject_position(pts[i])
		draw_circle(p, 18.0, UiKit.CREAM, true, -1, true)
		draw_circle(p, 13.0, UiKit.YELLOW, true, -1, true)


## The part of a segment in front of the camera, or [].
static func clip_front(cam: Camera3D, a: Vector3, b: Vector3) -> Array:
	var inv := cam.global_transform.affine_inverse()
	var near := -(cam.near + 0.3)
	var za := (inv * a).z - near
	var zb := (inv * b).z - near
	if za >= 0.0 and zb >= 0.0:
		return []
	if za > 0.0:
		a = a.lerp(b, za / (za - zb))
	elif zb > 0.0:
		b = b.lerp(a, zb / (zb - za))
	return [a, b]


## A soft round lens: darker outside, a thin ring, a small cross.
func _draw_lens() -> void:
	var mid := size * 0.5
	var r := size.y * lerpf(0.62, 0.45, _lens)
	var out := size.length()
	draw_arc(mid, (r + out) * 0.5, 0.0, TAU, 96, Color(UiKit.NAVY_DEEP, 0.55 * _lens), out - r, true)
	draw_arc(mid, r, 0.0, TAU, 128, Color(UiKit.CREAM, 0.85 * _lens), 4.0, true)
	for i in 4:
		var d := Vector2.RIGHT.rotated(i * PI * 0.5)
		draw_line(mid + d * 10.0, mid + d * 26.0, Color(UiKit.NAVY, _lens), 7.0, true)
		draw_line(mid + d * 11.0, mid + d * 25.0, Color(UiKit.CREAM, _lens), 3.0, true)
		draw_line(mid + d * (r - 22.0), mid + d * r, Color(UiKit.CREAM, 0.85 * _lens), 4.0, true)
