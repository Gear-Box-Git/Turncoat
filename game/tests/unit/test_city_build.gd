extends TestCase
## The whole city built once per test, headless, with its colliders.

const SOLID := 1


func _city(day := {}) -> City:
	var c := City.build(day)
	add_child(c)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return c


func test_builds_in_time_with_its_markers() -> void:
	var c := await _city({"wash": [Dye.RED], "index": 1})
	check(c.build_ms < 5000, "took %d ms" % c.build_ms)
	eq(Game.city, c)
	eq(c.streets.islands() >= 1, true)
	for id: String in ["market_house", "purple_room", "purple_letter", "dome_door", "dome_balcony", "jail", "cell_0", "glasshouse", "home_yellow", "crow_nest"]:
		check(c.has_marker(id), "marker " + id)
	c.queue_free()


func test_markers_have_floor_and_room() -> void:
	var c := await _city()
	var space := c.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.6
	for id: String in c.markers():
		var p := c.marker(id).origin
		var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p + Vector3.DOWN * 0.8, SOLID)
		check(not space.intersect_ray(down).is_empty(), "%s floats at %s" % [id, p])
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.collision_mask = SOLID
		q.transform = Transform3D(Basis(), p + Vector3.UP * 0.95)
		var hits := space.intersect_shape(q, 4)
		check(hits.is_empty(), "%s is inside something at %s" % [id, p])
	c.queue_free()


func test_roofs_are_solid_and_streets_clear() -> void:
	var c := await _city()
	var space := c.get_world_3d().direct_space_state
	for b: Dictionary in c.buildings():
		if b.get("open", false):
			continue
		var top := CityBuilding.ridge_height(b)
		var hits := 0
		for k: Vector2 in [Vector2(-0.3, -0.3), Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(0.0, 0.2)]:
			var at := Vector3(b.pos.x + k.x * b.size.x, top + 4.0, b.pos.z + k.y * b.size.y)
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 8.0, SOLID))
			if not h.is_empty() and h.position.y > CityBuilding.height(b) - 0.6:
				hits += 1
		check(hits >= 4, "%s: roof catches %d of 5" % [b.id, hits])
	var body := SphereShape3D.new()
	body.radius = 0.3
	for i in c.streets.node_count():
		if c.streets.roof[i]:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.collision_mask = SOLID
		q.transform = Transform3D(Basis(), c.streets.pos[i] + Vector3.UP * 0.9)
		check(space.intersect_shape(q, 1).is_empty(), "street node blocked at %s" % c.streets.pos[i])
	c.queue_free()


func test_wash_days_wet_the_right_cloth() -> void:
	var c := await _city({"wash": [Dye.RED], "index": 1, "backdrop": false})
	var wet := 0
	for s in c.cloths():
		if s.wet and s.kind == "sheet":
			wet += 1
	check(wet > 10, "wet sheets %d" % wet)
	check(c.is_wet({"dye": Dye.RED}) and not c.is_wet({"dye": Dye.BLUE}))
	check(c.is_wet({"dye": Dye.BLUE, "days": [1]}) and not c.is_wet({"dye": Dye.RED, "days": [2]}), "a sheet's own days win")
	c.queue_free()


func test_swing_lines_match_the_movement_metrics() -> void:
	var c := await _city({"backdrop": false})
	for n in range(1, c.layouts.size()):
		var swings: Array = c.layouts[n].lines.filter(func(e: Dictionary) -> bool: return e.has("swing"))
		if n < City.LAYOUTS.size(): # the jobs' own additions come after the quarters
			check(swings.size() >= 3, "%s: %d swing lines" % [City.LAYOUTS[n], swings.size()])
		for e: Dictionary in swings:
			var mid: Vector3 = (e.a + e.b) * 0.5
			var from := c._building(e.swing[0])
			var rise := mid.y - CityBuilding.rim(from)
			var out := _off(CityGraph.rect_of(from), Vector2(mid.x, mid.z))
			check(rise > 2.5 and rise < 3.1 and out > 1.5 and out < 3.6, "%s: %.2f up, %.2f out" % [e.swing, rise, out])
	c.queue_free()


func _off(r: Rect2, p: Vector2) -> float:
	return Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)).length()


func test_weather_changes() -> void:
	var c := await _city({"backdrop": false, "only": ["square"]})
	check(not c.weather.is_raining())
	c.weather.change("rain", 0.1)
	for i in 30:
		c.weather._process(0.02)
	check(c.weather.is_raining() and Game.raining, "rains")
	c.queue_free()
	Game.raining = false


func test_cloth_visual_wakes_and_drops() -> void:
	var c := await _city({"backdrop": false, "only": ["yellow"]})
	var s: Cloth = c.cloths().filter(func(x: Cloth) -> bool: return x.kind == "sheet")[0]
	var v: ClothVisual = s.visual
	v.push(s.global_position + Vector3.DOWN, s.global_basis.z * 6.0)
	for i in 10:
		v._process(1.0 / 60.0)
	check(absf(v._swing.x) > 0.05, "a push swings the sheet")
	for i in 900:
		v._process(1.0 / 60.0)
	check(absf(v._swing.x) < 0.05, "and it settles, %f" % v._swing.x)
	s.line.cut()
	for i in 30:
		v._process(1.0 / 60.0)
	check(v._down, "a cut line lets it fall")
	c.queue_free()


func _wait(s: float) -> void:
	for i in ceili(s * 60.0):
		await get_tree().process_frame


func test_calm_cloths_rest_and_wake() -> void:
	var c := await _city({"backdrop": false, "only": ["yellow"]})
	var all: Array = c.cloths().map(func(x: Cloth) -> ClothVisual: return x.visual)
	await _wait(0.5)
	var up := all.filter(func(x: ClothVisual) -> bool: return x.is_processing())
	check(all.size() > 10 and up.size() <= 1, "%d of %d are up" % [up.size(), all.size()])
	var dry: Array = c.cloths().filter(func(x: Cloth) -> bool: return x.kind == "sheet" and not x.wet)
	var s: Cloth = dry[-1]
	s.wet = true
	await _wait(ClothVisual.ROUND + 0.2)
	check(s.visual._wet > 0.0 and s.visual._drip != null and s.visual._drip.emitting, "a dry sheet that is dyed drips")
	await _wait(2.5)
	check(s.visual._wet == 1.0 and not s.visual.is_processing(), "then rests again")
	s.visual.push(s.centre(), s.face() * 6.0)
	await _wait(0.2)
	check(absf(s.visual._swing.x) > 0.05, "a push wakes it")
	var first: ClothVisual = ClothVisual._all[0]
	first.cloth.free()
	s.wet = false
	await _wait(ClothVisual.ROUND + 0.2)
	check(s.visual._wet < 1.0 and not s.visual._drip.emitting, "another goes round when the first is gone")
	c.queue_free()


func test_splashes_share_what_is_slow_to_make() -> void:
	var fx := DyeFx.new()
	add_child(fx)
	var used := {}
	for i in DyeFx.BURSTS * 3:
		fx.splash(Vector3.ZERO, Vector3(i, 0, 0), Dye.RED)
	for p in fx.find_children("*", "GPUParticles3D", true, false):
		used[(p as GPUParticles3D).process_material] = true
	eq(used.size(), DyeFx.BURSTS, "materials")
	fx.queue_free()


func test_every_thing_in_a_job_can_be_seen() -> void:
	var known := CityKit.names()
	var seen := 0
	for d: Dictionary in MissionDef.all():
		for t: Dictionary in d.get("things", []):
			var look := str(t.get("look", ""))
			if look == "" or look == "brick": # nothing to show, or made by KitNode itself
				continue
			seen += 1
			check(StringName(look) in known, "%s: '%s' looks like '%s', which is not in the kit" % [d.id, t.id, look])
	check(seen > 10, "found only %d things" % seen)
	for piece: String in ["basket", "crate"]: # what the runner's hands and the crane hold when a job names nothing
		check(StringName(piece) in known, piece)


func test_rough_shadows_keep_their_outline() -> void:
	var n := 0
	for piece: StringName in [&"stall_far_a", &"stall_far_b", &"stall_far_c", &"stall_far_cloth", &"basket_fruit", &"barrel", &"cart", &"chimney_1", &"ladder"]:
		var mesh := CityKit.mesh(piece)
		var rough := CityBatch._bare(mesh)
		var a := mesh.get_aabb()
		var b := rough.get_aabb()
		check((a.position - b.position).abs()[(a.position - b.position).abs().max_axis_index()] < 0.08 and (a.end - b.end).abs()[(a.end - b.end).abs().max_axis_index()] < 0.08,
			"%s casts %s but is %s" % [piece, b, a])
		n += CityBatch._triangles(rough)
	check(n < 6000, "%d triangles for the shadows of nine small things" % n)


func test_a_piece_with_levels_casts_a_coarse_one() -> void:
	var fine := SphereMesh.new()
	fine.radial_segments = 64
	fine.rings = 32
	var coarse := SphereMesh.new()
	coarse.radial_segments = 12
	coarse.rings = 6
	var parts: Array[ArrayMesh] = []
	for s: SphereMesh in [fine, coarse]:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.get_mesh_arrays())
		parts.append(m)
	var both := CityKit._fold(parts[0], [parts[1]])
	check(CityBatch._triangles(both) > CityBatch.SHADE_TRIS)
	check(CityBatch._triangles(CityBatch._bare(both)) <= CityBatch._triangles(parts[1]), "the fine outline casts")
