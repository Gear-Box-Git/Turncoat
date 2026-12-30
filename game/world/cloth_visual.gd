class_name ClothVisual
extends Node3D
## Look of one hanging sheet, banner or awning. The shader hangs folds from the
## pegs and moves them in the wind; a small spring says how far the whole sheet
## swings; the few sheets somebody is touching run a real cloth simulation whose
## result is blended in through a texture, so nothing pops.

const GRID := Vector2i(24, 20)
const GRID_CLOSE := Vector2i(66, 14) ## fine enough for every pleat to show in the hem
const CLOSE := 22.0
const LEVEL_EDGE := [0.02, 0.06] ## metres that must shrink to a pixel: about 13 and 40 m at 1080p
const MAX_SIMS := 3
const SIM_RANGE := 26.0
const SHADOW_RANGE := 45.0
const ROUND := 0.5 ## seconds in which every cloth is looked at once

static var _mesh: ArrayMesh
static var _mesh_far: ArrayMesh
static var _mesh_close: ArrayMesh
static var _sims := 0
static var _all: Array[ClothVisual] = [] ## in the scene; the first one goes round the others, see _process
static var _turn := 0
static var _due := 0.0

var cloth: Cloth
var _mi: MeshInstance3D
var _swing := Vector2.ZERO ## metres at the hem: across the face, along it
var _swing_v := Vector2.ZERO
var _part := 0.0 ## how far the sheet is pushed open, and where
var _part_at := Vector2(0.5, 0.5)
var _wet := 0.0
var _sim: ClothSim
var _blend := 0.0
var _calm := 0.0
var _seed := 0.0
var _drip: GPUParticles3D
var _down := false
var _floor := 0.0
var _looked := false
var _rope := Vector3.ZERO


func setup(c: Cloth) -> void:
	cloth = c
	_seed = fposmod(c.uid * 0.618034, 1.0)
	if _mesh == null:
		_mesh = _grid_mesh(GRID)
		_mesh_far = _grid_mesh(Vector2i(14, 5))
		_mesh_close = _grid_mesh(GRID_CLOSE)
	_mi = MeshInstance3D.new()
	_mi.mesh = _mesh
	_mi.material_override = CityMaterials.get_mat(&"cloth")
	add_child(_mi)
	_put(&"seed", _seed)
	var len := c.size.y
	var mode := 0
	if c.kind == "awning":
		mode = 2
		len = Vector2(c.size.y, (c as Awning).sink).length()
		_mi.transform = (c as Awning).canvas() * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.06, -len * 0.5)) # local -Y runs out over the street, +Z is up
		_put(&"striped", (c as Awning).striped)
	elif c.kind == "banner":
		mode = 1
	_put(&"size", Vector2(c.size.x, len))
	_put(&"mode", mode)
	_put(&"dye", c.dye)
	_mi.custom_aabb = AABB(Vector3(-c.size.x * 0.6, -len - 0.5, -1.3), Vector3(c.size.x * 1.2, len + 0.8, 2.6))
	_wet = 1.0 if c.wet else 0.0
	_put(&"wet", _wet)
	set_process(true)


static func _grid_mesh(grid: Vector2i) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in grid.y + 1:
		for i in grid.x + 1:
			var u := float(i) / grid.x
			var v := float(j) / grid.y
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(u - 0.5, -v, 0))
	var w := grid.x + 1
	for j in grid.y:
		for i in grid.x:
			var a := j * w + i
			for k: int in [a, a + 1, a + w + 1, a, a + w + 1, a + w]:
				st.add_index(k)
	st.index()
	var out := st.commit()
	if grid != GRID:
		return out
	# coarser weaves over the same points, picked by size on screen, in the shadow too
	var lods := {}
	for step: int in [2, 4]:
		var index := PackedInt32Array()
		for j in range(0, grid.y, step):
			for i in range(0, grid.x, step):
				var a := j * w + i
				index.append_array([a, a + step, a + step * w + step, a, a + step * w + step, a + step * w])
		lods[LEVEL_EDGE[step / 4]] = index
	var levels := ArrayMesh.new()
	levels.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out.surface_get_arrays(0), [], lods)
	return levels


## Somebody at world_pos is moving through with velocity.
func push(world_pos: Vector3, velocity: Vector3) -> void:
	if cloth == null or _down:
		return
	set_process(true)
	var l := _mi.global_transform.affine_inverse() * world_pos
	var v := _mi.global_basis.inverse() * velocity
	_part_at = Vector2(clampf(l.x / cloth.size.x + 0.5, 0.05, 0.95), clampf(-l.y / cloth.size.y, 0.15, 1.0))
	var k := 0.055 if cloth.kind == "sheet" else 0.015
	if cloth.kind == "awning": # a drum skin: it gives under feet and springs back
		_swing_v.x = minf(_swing_v.x, clampf(v.z * 0.6, -4.0, 0.0)) # feet leaving again don't lift it
		return
	_swing_v.x = clampf(_swing_v.x + v.z * k * 4.0, -5.0, 5.0)
	_swing_v.y = clampf(_swing_v.y + v.x * k, -2.0, 2.0)
	_part = clampf(maxf(_part, absf(v.z) * 0.12 + absf(v.x) * 0.05), 0.0, 1.0)
	if cloth.kind == "sheet" and _wake_sim():
		_sim.poke(l, v, 0.42)


## The line sags more once wet sheets load it, so the top edge follows the drawn rope.
func _follow_rope() -> void:
	if _down or cloth.kind != "sheet" or not is_instance_valid(cloth.line):
		return
	var line := cloth.line
	var at := cloth.global_position
	var half := cloth.size.x * 0.5 / maxf(0.5, line.length())
	if line.dir().dot(cloth.global_basis.x) < 0.0:
		half = -half
	var t := line.nearest(at)
	var y := Vector3(line.point(t - half).y, line.point(t).y, line.point(t + half).y) - Vector3.ONE * at.y
	if not y.is_equal_approx(_rope):
		_rope = y
		_put(&"rope", y)


func _wake_sim() -> bool:
	_calm = 0.0
	if _sim != null:
		return true
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if _sims >= MAX_SIMS or cam == null or cam.global_position.distance_to(global_position) > SIM_RANGE:
		return false
	_sim = ClothSim.new(cloth.size, _seed)
	_sims += 1
	_own_material()
	return true


## Simulated from the start, whatever the camera sees: for CityWarmUp.
func warm() -> void:
	set_process(true)
	if _sim == null:
		_sim = ClothSim.new(cloth.size, _seed)
		_sims += 1
		_own_material()


func _put(key: StringName, v: Variant) -> void:
	_mi.set_instance_shader_parameter(key, v)


## A sheet with a simulation reads its own texture, so it leaves the shared draw.
func _own_material() -> void:
	var m := CityMaterials.get_mat(&"cloth").duplicate() as ShaderMaterial
	m.set_shader_parameter(&"sim_tex", _sim.texture)
	_mi.material_override = m


func _end_sim() -> void:
	if _sim != null:
		_sim = null
		_sims -= 1
	_blend = 0.0
	_put(&"sim_mix", 0.0)
	_mi.material_override = CityMaterials.get_mat(&"cloth")


func _enter_tree() -> void:
	_all.append(self)
	set_process(true)


func _exit_tree() -> void:
	_all.erase(self)
	if not _all.is_empty():
		_all[0].set_process(true) # it may have to go round now
	if _sim != null:
		_sim = null
		_sims -= 1


## The line went: fall, crumple on whatever is below.
func drop() -> void:
	if _down or cloth == null:
		return
	_down = true
	set_process(true)
	if cloth.kind != "awning":
		var area := Rect2(-cloth.size.x * 0.65, -cloth.size.y * 0.65, cloth.size.x * 1.3, cloth.size.y * 1.3)
		var ground := _ground_grid(area)
		_floor = Array(ground).min()
		if _sim == null:
			_sim = ClothSim.new(cloth.size, _seed)
			_sims += 1
			_own_material()
		var lumps := PackedVector3Array()
		for n in get_tree().get_nodes_in_group(&"npc"):
			var l := to_local((n as Node3D).global_position)
			if absf(l.x) < cloth.size.x * 0.5 + 0.6 and absf(l.z) < 1.6 and l.y < 0.0:
				lumps.append(l + Vector3.UP * 0.35)
				lumps.append(l + Vector3.UP * 0.8)
		_sim.release(ground, area, lumps)
		create_tween().tween_method(func(v: Vector3) -> void: _put(&"rope", v), _rope, Vector3.ZERO, 0.4)
		_mi.custom_aabb = AABB(Vector3(-cloth.size.x, _floor - 0.5, -cloth.size.y - 1.0), Vector3(cloth.size.x * 2, -_floor + 1.0, cloth.size.y * 2 + 2.0))
	else:
		var tw := create_tween() # the front edge lets go and the canvas swings down against the wall
		tw.tween_property(_mi, ^"rotation:x", -0.12, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## What lies under the sheet, in its own space: street, crates, awnings.
func _ground_grid(area: Rect2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var space := get_world_3d().direct_space_state
	var n := ClothSim.GROUND
	var base := to_local(Vector3(global_position.x, cloth._ground_below(), global_position.z)).y
	for j in n.y:
		for i in n.x:
			var l := area.position + area.size * Vector2(i, j) / Vector2(n - Vector2i.ONE)
			var from := to_global(Vector3(l.x, -cloth.size.y * 0.6, l.y))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, 1))
			var h := to_local(hit.position).y if hit else base # no hit: the ray began inside a wall
			out.append(h if h < base + 1.3 else base) # it slips off beams and awnings, and settles on crates
	return out


## Hundreds of cloths hang still, moved by the shader alone. They rest, and only the first
## one in the scene stays up to look at a few of the others each frame.
func _process(dt: float) -> void:
	if cloth == null or not is_inside_tree():
		return
	if _all[0] == self:
		_go_round(dt)
	if not _looked:
		_look()
	dt = minf(dt, 0.04)
	if not _move(dt) and _all[0] != self:
		set_process(false)


static func _go_round(dt: float) -> void:
	_due = minf(_due + _all.size() * dt / ROUND, _all.size())
	while _due >= 1.0:
		_due -= 1.0
		_turn = (_turn + 1) % _all.size()
		var v := _all[_turn]
		if v.cloth != null:
			v._look()


## What changes slowly: how near the camera is, how the line sags, and wet or dry.
func _look() -> void:
	_looked = true
	var cam := get_viewport().get_camera_3d()
	var away := cam.global_position.distance_to(global_position) if cam != null else INF
	var near := away < SHADOW_RANGE
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi.mesh = _mesh_far if not near else (_mesh_close if away < CLOSE and cloth.kind != "awning" else _mesh)
	# washing low in an alley is hidden by roofs from afar; the high sheets carry the quarter's colour
	_mi.visibility_range_end = 170.0 if cloth.global_position.y > 5.0 else 85.0
	_follow_rope()
	if _wet != (1.0 if cloth.wet else 0.0) and not (_down and _sim == null):
		set_process(true)


## False when nothing moves any more.
func _move(dt: float) -> bool:
	var busy := false
	var w := 1.0 if cloth.wet else 0.0
	if _wet != w:
		_wet = move_toward(_wet, w, dt * 0.5)
		_put(&"wet", _wet)
		busy = true
	if cloth.wet and _drip == null and cloth.kind != "awning":
		_drip = DyeFx.hem_drips(self, cloth)
	if _drip != null:
		_drip.emitting = cloth.wet and not _down
	if _swing.length_squared() + _swing_v.length_squared() > 0.00001 or _part > 0.001:
		busy = true
		var stiff := 9.0 if cloth.wet else 13.0
		var damp := 1.1 if cloth.wet else 1.7
		if cloth.kind == "awning":
			stiff = 170.0
			damp = 7.0
		_swing_v += (-_swing * stiff - _swing_v * damp) * dt
		_swing += _swing_v * dt
		_swing = _swing.clampf(-cloth.size.y * 0.6, cloth.size.y * 0.6)
		_part = move_toward(_part, 0.0, dt * 0.9)
		_put(&"swing", _swing)
		_put(&"part", Vector3(_part_at.x, _part_at.y, 0.0) if cloth.kind == "awning" else Vector3(_part_at.x, _part_at.y, _part * signf(_swing_v.x + _swing.x + 0.0001)))
	if _sim == null:
		return busy
	_calm += dt
	var awake := _down or _calm < 2.6
	_blend = move_toward(_blend, 1.0 if awake else 0.0, dt * (14.0 if awake else 1.4))
	if _blend <= 0.0:
		_end_sim()
		return true
	_sim.step(dt, cloth.wet, CityMaterials.env("wind"))
	_put(&"sim_mix", smoothstep(0.0, 1.0, _blend))
	if _down and _sim.done():
		_sim = null
		_sims -= 1
		return false
	return true
