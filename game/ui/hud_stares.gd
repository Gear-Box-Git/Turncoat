class_name HudStares
extends Control
## Quiet cues for attention: an arrow on a ring round the middle towards
## somebody staring from out of view, a small eye over somebody in view, and
## three dots where a whisper is passing. A pail where a bucket is about to be
## thrown, and footprints on the ring for a warden running up from behind.

const WHISPER := 2.2
const RING := 0.34
const KNOT := 120.0 ## people whispering closer than this on screen share one set of dots

const PAIL := 0.8 ## seconds the pail stays: the throw itself takes half of that
const BOOTS := 20.0 ## m

var _pails := {} ## warden -> seconds left
var _whispers := {} ## Node3D -> seconds left
var _shown := {} ## those with something over their heads or on the ring
var _turn := 0
var _drawn := false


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
	for n: Variant in _pails.keys():
		if not is_instance_valid(n) or _pails[n] <= -10.0:
			_pails.erase(n)
		else:
			_pails[n] -= dt
	_look_round()
	var something := not _shown.is_empty() or not _whispers.is_empty()
	if something or _drawn: # once more after the last one, to wipe it away
		queue_redraw()
	_drawn = something


## Nearly all of the two hundred in the street have nothing to show, and a
## stare lasts: in a crowd a part of them is asked each frame, all within four.
func _look_round() -> void:
	for who: Variant in _shown.keys():
		if not is_instance_valid(who):
			_shown.erase(who)
	var all := get_tree().get_nodes_in_group(&"npc")
	var parts := clampi(all.size() / 50, 1, 4)
	_turn = (_turn + 1) % parts
	for i in range(_turn, all.size(), parts):
		var n := all[i]
		var p := n as Npc
		if (p == null or p.sees or p is Warden) and _to_show(n):
			_shown[n] = true
		else:
			_shown.erase(n)


## Only wardens throw, and only they run after anybody.
func _to_show(n: Node) -> bool:
	if n.get("gesture") == &"throw":
		if not _pails.has(n):
			_pails[n] = PAIL
	elif _pails.has(n) and _pails[n] <= 0.0:
		_pails.erase(n) # ready for the next one
	if not n is Node3D:
		return false
	if raising(n) or (is_instance_valid(Game.player) and behind(n, Game.player.global_position)):
		return true
	var v: Variant = n.get("attention")
	return v is float and v > 0.05


func raising(n: Node3D) -> bool:
	return _pails.get(n, 0.0) > 0.0


## Running after Ilo, close, and out of the picture without seeing: the ear has
## the boots, and this is the same for the eye.
static func behind(n: Node3D, to: Vector3) -> bool:
	return n is Warden and n.state == Warden.State.CHASE and not n.sees and n.global_position.distance_to(to) < BOOTS


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var inside := Rect2(Vector2.ZERO, size).grow(-60.0)
	for who: Variant in _shown:
		if not is_instance_valid(who) or not who.is_inside_tree():
			continue
		var n: Node3D = who
		var v: Variant = n.get("attention")
		if raising(n):
			var b := Hud.project(cam, Hud.anchor(n) + Vector3.UP * 0.45, inside)
			_pail(b[0] if b[1] else _on_ring(b[0]))
			continue
		if is_instance_valid(Game.player) and behind(n, Game.player.global_position):
			var f := Hud.project(cam, Hud.anchor(n), inside)
			if not f[1]:
				_boots(f[0])
				continue
		if v is float and v > 0.05:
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


func _pail(p: Vector2) -> void:
	var rim := PackedVector2Array([p + Vector2(-19, -13), p + Vector2(19, -13), p + Vector2(13, 17), p + Vector2(-13, 17), p + Vector2(-19, -13)])
	draw_arc(p + Vector2(0, -13), 17.0, PI, TAU, 20, Color(UiKit.NAVY, 0.9), 9.0, true)
	draw_polyline(rim, Color(UiKit.NAVY, 0.9), 11.0, true)
	draw_colored_polygon(rim.slice(0, 4), UiKit.RED)
	draw_polyline(rim, UiKit.CREAM, 4.0, true)
	draw_arc(p + Vector2(0, -13), 17.0, PI, TAU, 20, UiKit.CREAM, 4.0, true)


## Two footprints, one after the other, pointing at the middle.
func _boots(p: Vector2) -> void:
	var at := _on_ring(p)
	var d := (size * 0.5 - at).normalized()
	var n := d.orthogonal() * 8.0
	for k: float in [-1.0, 1.0]:
		var a := at + n * k + d * k * 9.0
		for w: Array in [[18.0, Color(UiKit.NAVY, 0.85)], [10.0, UiKit.CREAM]]:
			draw_line(a - d * 7.0, a + d * 7.0, w[1], w[0], true)
			draw_circle(a - d * 7.0, w[0] * 0.5, w[1], true, -1, true)
			draw_circle(a + d * 7.0, w[0] * 0.5, w[1], true, -1, true)
