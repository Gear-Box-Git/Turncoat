extends TestCase
## The simulated sheet on its own: no scene, no ground but the one given.

const AREA := Rect2(-2, -2, 4, 4)


func _land(ground: PackedFloat32Array, lumps := PackedVector3Array()) -> ClothSim:
	var sim := ClothSim.new(Vector2(3.0, 2.6), 0.4)
	sim.release(ground, AREA, lumps)
	for i in 300:
		sim.step(1.0 / 60.0, true, 0.3)
	return sim


func _level(y: float) -> PackedFloat32Array:
	var g := PackedFloat32Array()
	g.resize(ClothSim.GROUND.x * ClothSim.GROUND.y)
	g.fill(y)
	return g


func _box(sim: ClothSim) -> AABB:
	var b := AABB(sim.p[0], Vector3.ZERO)
	for q in sim.p:
		b = b.expand(q)
	return b


func test_a_cut_sheet_lands_spread_out_and_folded() -> void:
	var sim := _land(_level(-5.0))
	check(sim.done(), "comes to rest")
	var b := _box(sim)
	check(b.position.y > -5.01 and b.end.y < -4.6, "lies on the ground, %s" % b)
	check(b.size.x > 1.8 and b.size.z > 1.4, "spread out, %s" % b.size)
	check(b.size.y > 0.06, "in folds, not like a board, %.2f" % b.size.y)


func test_it_rises_over_a_crate() -> void:
	var g := _level(-5.0)
	for j in range(3, 6):
		for i in range(3, 6):
			g[j * ClothSim.GROUND.x + i] = -4.2
	var b := _box(_land(g))
	check(b.end.y > -4.25 and b.position.y < -4.8, "over the crate and down beside it, %s" % b)


func test_it_covers_whoever_stands_under_its_edge() -> void:
	var who := Vector3(1.3, -5.0, 0.2)
	var sim := _land(_level(-5.0), PackedVector3Array([who + Vector3.UP * 0.35, who + Vector3.UP * 0.8]))
	var b := _box(sim)
	check(b.position.x < who.x and b.end.x > who.x + 0.3 and b.end.y > -4.0, "%s over %s" % [b, who])


func test_it_falls_in_step_with_the_burying() -> void:
	var sim := ClothSim.new(Vector2(3.0, 2.6), 0.4)
	sim.release(_level(-5.0), AREA, PackedVector3Array())
	for i in 50: # Cloth buries people sqrt(2 h / g) = 0.82 s after the cut, from 3.7 m up
		sim.step(1.0 / 60.0, true, 0.3)
	var mid := 0.0
	for q in sim.p:
		mid += q.y / sim.p.size()
	check(mid < -3.6, "mean height %.2f" % mid)


func test_an_awning_canvas_lies_on_what_holds_the_runner() -> void:
	for yaw: float in [0.0, 90.0]:
		var a := Awning.make_awning(3.0, 2.0, Dye.RED, false)
		a.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(4, 3, -2))
		add_child(a)
		var skin: MeshInstance3D = a.visual.get_child(0)
		var body: StaticBody3D = a.find_children("*", "StaticBody3D", true, false)[0]
		var half: Vector3 = (body.get_child(0).shape as BoxShape3D).size * 0.5
		var len: float = skin.get_instance_shader_parameter(&"size").y
		var to_box := body.global_transform.affine_inverse() * skin.global_transform
		for c: Vector3 in [Vector3(-1.5, 0, 0), Vector3(1.5, 0, 0), Vector3(-1.5, -len, 0), Vector3(1.5, -len, 0)]:
			var q := to_box * c
			check(absf(absf(q.x) - half.x) < 0.02 and absf(absf(q.z) - half.z) < 0.02 and absf(q.y - half.y) < 0.02, "corner on the collider's top, %s in %s" % [q, half])
		check((skin.global_basis * Vector3.BACK).y > 0.8, "the sag side is up")
		a.free()


func test_an_awning_gives_under_a_landing_and_springs_back() -> void:
	var a := Awning.make_awning(3.0, 2.0, Dye.RED, false)
	add_child(a)
	a.visual.set_process(false)
	a.bounce()
	a.visual.call(&"push", a.centre(), Vector3.UP * 7.0) # the runner on the way up, still touching
	var low := 0.0
	var high := 0.0
	for i in 90:
		a.visual.call(&"_process", 1.0 / 60.0)
		var dent: float = (a.visual.get_child(0).get_instance_shader_parameter(&"swing") as Vector2).x
		low = minf(low, dent)
		high = maxf(high, dent)
	check(low < -0.1 and low > -0.35, "dips a hand's breadth or two, %.2f m" % low)
	check(high < 0.12, "and does not leap, %.2f m" % high)
	near((a.visual.get_child(0).get_instance_shader_parameter(&"swing") as Vector2).x, 0.0, 0.01, "taut again")
	a.free()
