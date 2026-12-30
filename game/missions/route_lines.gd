class_name RouteLines
extends Node3D
## Help for planning, off unless asked for in the settings: whoever stands still
## up high for a moment sees a dotted line for each way into the job.

const STILL := 1.2 ## seconds of looking before the lines appear
const HIGH := 6.0
const GAP := 0.9 ## metres between dots
const MOST := 420
const TINTS := [Color(1.0, 0.72, 0.12), Color(1.0, 1.0, 1.0), Color(0.45, 0.75, 1.0)]

var runner: MissionRunner
var player: Player
var shown := 0
var _planner: RoutePlanner
var _still := 0.0
var _at := Vector3.INF


func setup(r: MissionRunner, p: Player) -> void:
	runner = r
	player = p


func _physics_process(dt: float) -> void:
	if runner == null or runner.finished or not bool(Settings.get_v("route_lines")):
		_clear()
		return
	var here := player.global_position
	if _at.is_finite() and here.distance_to(_at) > 3.0:
		_clear()
	_still = _still + dt if player.speed() < 0.4 and here.y > HIGH else 0.0
	var ways: Array = runner.def.routes
	if _still < STILL or shown >= ways.size() or not runner.stage().get("main", false):
		return
	_still = STILL - 0.25 # one line at a time: planning takes a moment
	_at = here
	if _planner == null:
		_planner = RoutePlanner.new(runner.city)
	_draw_way(points(ways[shown], here), TINTS[shown % TINTS.size()], ways[shown])
	shown += 1


## The whole way as points, from the goals the definition gives for it.
func points(route: Dictionary, from: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	var at := from
	var by := "roof" if route.plain else ""
	var goals: Array = (route.bot.get(runner.stage().id, []) as Array).duplicate()
	if not goals.any(func(g: Dictionary) -> bool: return g.get("use", "") == "*"):
		goals.append({"use": "*"})
	for g: Dictionary in goals:
		var plan := {}
		if g.has("dye"):
			plan = _planner.to_dye(at, g.dye)
		elif g.has("to") or g.has("cut"):
			plan = _planner.to_point(at, runner.place(g.get("to", g.get("cut"))), {"by": by})
		elif g.has("follow"):
			var p: MissionCast.Party = runner.cast.parties[g.follow]
			out.append_array(p.path)
			at = p.path[-1]
		elif g.has("use"):
			var t := runner.thing(runner.goal_thing() if g.use == "*" else g.use)
			plan = _planner.to_point(at, runner.place(g.get("stand", t.data.get("stand", t.global_position))), {"by": by, "dy": 2.0})
			if t.data.has("passage"):
				plan["end"] = runner.place(t.data.passage)
		if plan.get("ok", false):
			for s: Dictionary in plan.steps:
				if s.has("to"):
					out.append(s.to)
			at = plan.end
	return out


func _draw_way(way: PackedVector3Array, tint: Color, route: Dictionary) -> void:
	var dots := PackedVector3Array()
	for i in way.size() - 1:
		var n := maxi(1, roundi(way[i].distance_to(way[i + 1]) / GAP))
		for k in n:
			dots.append(way[i].lerp(way[i + 1], float(k) / n) + Vector3.UP * 0.35)
	var mesh := SphereMesh.new()
	mesh.radius = 0.11
	mesh.height = 0.22
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = mini(dots.size(), MOST)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), dots[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	if way.size() > 1:
		var sign_at := Node3D.new()
		add_child(sign_at)
		sign_at.global_position = dots[mini(14, dots.size() - 1)] + Vector3.UP * 0.8
		Events.callout.emit(sign_at, str(route.name), "info", 5.0)


func _clear() -> void:
	if shown == 0:
		return
	shown = 0
	_at = Vector3.INF
	for c in get_children():
		c.queue_free()
