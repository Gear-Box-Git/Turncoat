class_name SmallLife
extends Node3D
## Gulls that lift off when somebody runs past, bees and butterflies over the beds, drips from
## the nets, galley smoke and loads that swing on their hoists. Layouts list them under `life`.
## Each kind is one MultiMesh, and only gulls in the air and near hoists cost any script time.
## With camera shake turned off, the setting for reduced motion, everything here keeps still.

const SHY := 5.5 ## metres at which a gull leaves
const FREE := 22.0 ## how far it goes, at least
const SPEED := 9.0
const LOOK := 0.12 ## seconds between looks round
const NEAR := 70.0

class Gull:
	var at: Vector3
	var yaw := 0.0
	var spot := 0
	var from: Vector3
	var t := -1.0 ## seconds in the air; below zero it sits
	var time := 0.0

var gulls: Array[Gull] = []
var spots: PackedVector3Array = []
var still := false
var _taken := {} ## spot -> true
var _flock: MultiMesh
var _hoists: MultiMesh
var _hooks: PackedVector3Array = []
var _look := 0.0
var _time := 0.0
var _rng := RandomNumberGenerator.new()


static func add(city: City, layouts: Array) -> void:
	var by := {}
	for l: Dictionary in layouts:
		for e: Dictionary in l.get("life", []):
			if not by.has(e.kind):
				by[e.kind] = []
			by[e.kind].append(e)
	if by.is_empty():
		return
	var n := SmallLife.new()
	n.name = "SmallLife"
	n._make(by)
	city.add_child(n)


func _make(by: Dictionary) -> void:
	_rng.seed = 5
	var sure: Array[bool] = []
	for e: Dictionary in by.get("gull", []):
		spots.append(e.at)
		sure.append(e.get("sit", false))
	for i in spots.size():
		if sure[i] or i % 5 < 3: # the rest stay free to fly to
			var g := Gull.new()
			g.spot = i
			g.at = spots[i]
			g.yaw = _rng.randf() * TAU
			gulls.append(g)
			_taken[i] = true
	if not gulls.is_empty():
		_flock = _many(LifeMesh.gull(), gulls.size(), &"life", 130.0)
		for i in gulls.size():
			_put(i)
	var small: Array[Array] = [] ## [Transform3D, custom], one kind at a time
	for kind: String in ["bee", "butterfly", "moth"]:
		small.clear()
		for e: Dictionary in by.get(kind, []):
			for i in int(e.n):
				var o := Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.1, 0.3), _rng.randf_range(-0.4, 0.4))
				small.append([Transform3D(Basis.from_scale(Vector3.ONE * float(e.wide)), e.at + o), Color(_rng.randf(), {"bee": 1, "butterfly": 2, "moth": 4}[kind], 0)])
		_fill(LifeMesh.bee() if kind == "bee" else LifeMesh.butterfly(), small, &"life", 0.0)
	small.clear()
	for e: Dictionary in by.get("drip", []):
		small.append([Transform3D(Basis(), e.at), Color(_rng.randf(), 3, e.fall)])
	_fill(LifeMesh.drip(), small, &"life", 26.0)
	small.clear()
	for e: Dictionary in by.get("smoke", []):
		for i in 16:
			small.append([Transform3D(Basis(), e.at), Color((i + _rng.randf() * 0.5) / 16.0, 0, 0)])
	_fill(LifeMesh.card(), small, &"smoke", 0.0)
	for e: Dictionary in by.get("hoist", []):
		_hooks.append(e.at)
	if not _hooks.is_empty():
		_hoists = _many(CityKit.mesh(&"hoist"), _hooks.size(), &"", NEAR + 20.0, true)
		for i in _hooks.size():
			_hoists.set_instance_custom_data(i, Color(1, 1, 1, 0.5))
		_swing()


func _fill(mesh: Mesh, list: Array[Array], mat: StringName, far: float) -> void:
	if list.is_empty():
		return
	var mm := _many(mesh, list.size(), mat, far)
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_custom_data(i, list[i][1])


func _many(mesh: Mesh, n: int, mat: StringName, far: float, shadow := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-110, -4, -110), Vector3(220, 50, 220))
	if mat != &"":
		mi.material_override = CityMaterials.get_mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	return mm


func _enter_tree() -> void:
	Settings.changed.connect(_on_setting)
	_on_setting("shake")


func _exit_tree() -> void:
	Settings.changed.disconnect(_on_setting)


func _on_setting(key: String) -> void:
	if key == "shake":
		still = float(Settings.get_v("shake")) < 0.05
		for n: StringName in [&"life", &"smoke"]:
			CityMaterials.get_mat(n).set_shader_parameter(&"move", 0.0 if still else 1.0)


func _process(dt: float) -> void:
	if still:
		return
	_time += dt
	_look -= dt
	if _look <= 0.0:
		_look = LOOK
		if Game.player != null:
			startle(Game.player.global_position)
	for i in gulls.size():
		if gulls[i].t >= 0.0:
			_fly(i, dt)
	var cam := get_viewport().get_camera_3d()
	if cam != null and _hoists != null:
		for p in _hooks:
			if p.distance_squared_to(cam.global_position) < NEAR * NEAR:
				_swing()
				break


## Every gull near p that is sitting leaves for a free place further off.
func startle(p: Vector3) -> int:
	var n := 0
	for g in gulls:
		if g.t >= 0.0 or g.at.distance_squared_to(p) > SHY * SHY:
			continue
		var to := _elsewhere(p)
		if to < 0:
			continue
		_taken.erase(g.spot)
		_taken[to] = true
		g.spot = to
		g.from = g.at
		g.t = -0.0
		g.time = maxf(2.5, g.from.distance_to(spots[to]) / SPEED)
		n += 1
	if n > 0 and is_inside_tree():
		Audio.play("wings", p + Vector3.UP * 2.0, -4.0)
		if _rng.randf() < 0.5:
			Audio.play("gull", p + Vector3.UP * 4.0, -4.0)
	return n


func _elsewhere(p: Vector3) -> int:
	var first := _rng.randi() % spots.size()
	for i in spots.size():
		var k := (first + i * 7) % spots.size()
		if not _taken.has(k) and spots[k].distance_to(p) > FREE:
			return k
	return -1


func _fly(i: int, dt: float) -> void:
	var g := gulls[i]
	g.t += dt
	var k := clampf(g.t / g.time, 0.0, 1.0)
	var to := spots[g.spot]
	var side := (to - g.from).cross(Vector3.UP).normalized() * (6.0 if g.spot % 2 == 0 else -6.0)
	var before := g.at
	g.at = g.from.lerp(to, smoothstep(0.0, 1.0, k)) + (Vector3.UP * 7.0 + side) * sin(k * PI)
	var way := g.at - before
	if Vector2(way.x, way.z).length() > 0.001:
		g.yaw = lerp_angle(g.yaw, atan2(way.x, way.z), minf(1.0, dt * 6.0))
	if k >= 1.0:
		g.t = -1.0
		g.at = to
	_put(i)


func _put(i: int) -> void:
	var g := gulls[i]
	var up := 0.0
	if g.t >= 0.0:
		up = minf(smoothstep(0.0, 0.25, g.t), 1.0 - smoothstep(g.time - 0.4, g.time, g.t))
	_flock.set_instance_transform(i, Transform3D(Basis(Vector3.UP, g.yaw), g.at))
	_flock.set_instance_custom_data(i, Color(float(i) / gulls.size(), 0, up))


func _swing() -> void:
	var w := 0.03 + 0.09 * CityMaterials.env("wind")
	for i in _hooks.size():
		var b := Basis(Vector3.UP, i * 1.3 + 0.35 * sin(_time * 0.31 + i))
		b = Basis(Vector3.RIGHT, w * sin(_time * 1.9 + i * 2.1)) * Basis(Vector3.BACK, w * 0.6 * sin(_time * 1.7 + i)) * b
		_hoists.set_instance_transform(i, Transform3D(b, _hooks[i]))
