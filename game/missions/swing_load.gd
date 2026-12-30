class_name SwingLoad
extends AnimatableBody3D
## A crate on a hook that travels between stops for ever: swings, stops,
## swings on. Each stop is {at, seconds}, `at` where the middle of the crate
## hangs. The rope runs up to a bar that turns on the crane.

const SIZE := Vector3(1.5, 1.4, 1.5)
const TRAVEL := 6.5 ## seconds from stop to stop
const TWITCH := 1.3 ## seconds of trembling before it moves off

var stops: Array = []
var top := Vector3.ZERO ## where the bar turns
var stop := 0 ## the one it hangs at, or is on its way to
var still := true
var _t := 0.0
var _from := Vector3.ZERO
var _rope: MeshInstance3D
var _bar: MeshInstance3D
var _sway := 0.0


func setup(p_stops: Array, p_top: Vector3) -> void:
	stops = p_stops
	top = p_top
	sync_to_physics = false
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = SIZE
	c.shape = b
	add_child(c)
	var crate := KitNode.make("crate", Color.WHITE, 1.0)
	add_child(crate)
	var box := _box_of(crate)
	if box.size.y > 0.01:
		crate.scale = SIZE / box.size
		crate.position = -(box.get_center() * crate.scale)
	_rope = KitNode.bar(0.05, Color(0.5, 0.42, 0.3))
	_bar = KitNode.bar(0.24, Color(0.46, 0.34, 0.24))
	var post := KitNode.bar(0.3, Color(0.46, 0.34, 0.24))
	for n: MeshInstance3D in [_rope, _bar, post]:
		n.top_level = true
		add_child(n)
	KitNode.span(post, top - Vector3.UP * 3.4, top + Vector3.UP * 0.2)
	position = stops[0].at
	_from = position


static func _box_of(n: Node3D) -> AABB:
	var out := AABB()
	for m in n.find_children("*", "GeometryInstance3D", true, false) + [n]:
		if m is GeometryInstance3D:
			var b := (m as GeometryInstance3D).get_aabb()
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


func _physics_process(dt: float) -> void:
	_t += dt
	_sway += dt
	var s: Dictionary = stops[stop]
	if still:
		if _t > float(s.seconds):
			_t = 0.0
			still = false
			_from = s.at
			stop = (stop + 1) % stops.size()
			rotation.z = 0.0
		elif _t > float(s.seconds) - TWITCH: # seen as well as heard
			rotation.z = sin(_sway * 24.0) * 0.035 * (_t - float(s.seconds) + TWITCH) / TWITCH
	else:
		var k := minf(_t / TRAVEL, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		position = _between(_from, s.at, k)
		rotation.y = sin(_sway * 0.7) * 0.12
		if _t >= TRAVEL:
			_t = 0.0
			still = true
	var head := Vector3(global_position.x, top.y, global_position.z)
	KitNode.span(_rope, global_position + Vector3.UP * SIZE.y * 0.5, head)
	KitNode.span(_bar, top, head + (head - top).normalized() * 0.5)


## Round the crane, lifted over what is in between.
func _between(a: Vector3, b: Vector3, k: float) -> Vector3:
	var p := Vector2(a.x - top.x, a.z - top.z)
	var q := Vector2(b.x - top.x, b.z - top.z)
	var r := lerpf(p.length(), q.length(), k)
	var ang := p.angle() + wrapf(q.angle() - p.angle(), -PI, PI) * k
	var y := lerpf(a.y, b.y, k) + sin(k * PI) * 1.2
	return Vector3(top.x + cos(ang) * r, y, top.z + sin(ang) * r)
