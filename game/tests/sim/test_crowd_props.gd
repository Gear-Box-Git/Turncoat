extends TestCase
## The helmet that rolls off, the water that is thrown, the things in hand.

const DT := 1.0 / 60.0


## A hook at head height with something the size of a helmet on it.
func _helmet() -> MeshInstance3D:
	var hook := Node3D.new()
	add_child(hook)
	hook.position = Vector3(0, 1.7, 0)
	hook.rotation.y = 0.7
	var h := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.14
	dome.height = 0.15
	dome.is_hemisphere = true
	h.mesh = dome
	h.position = Vector3(0.01, 0.05, -0.02)
	hook.add_child(h)
	return h


func _lowest(h: MeshInstance3D, plane := Plane(Vector3.UP, 0.0)) -> float:
	var low := INF
	var at := h.global_transform
	for p: Vector3 in h.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		low = minf(low, plane.distance_to(at * p))
	return low


func test_helmet_comes_to_rest_on_the_ground() -> void:
	for k in 8:
		var h := _helmet()
		var from := h.global_position
		var a := TAU * k / 8.0
		var roll := HelmetRoll.start(h, Vector3(cos(a) * 1.9, 1.0 + k * 0.2, sin(a) * 1.9))
		roll.floor_y = 0.0
		check(h.top_level, "off the head")
		var t := 0.0
		var low := INF
		var far := 0.0
		while t < 6.0 and not roll.asleep:
			roll.step(DT, Callable())
			t += DT
			low = minf(low, _lowest(h))
			far = maxf(far, Vector2(h.global_position.x - from.x, h.global_position.z - from.z).length())
		check(roll.asleep, "winds down, throw %d after %.1f s" % [k, t])
		check(low > -0.006, "never in the ground: %.4f" % low)
		check(_lowest(h) < 0.02, "lies on it: %.3f" % _lowest(h))
		check(far > 0.3 and far <= 3.6, "rolls %.2f m" % far)
		check(roll.clanks >= 1 and roll.clanks < 12, "%d clanks" % roll.clanks)


func test_helmet_kicked_hard_stays_near() -> void:
	var h := _helmet()
	var roll := HelmetRoll.start(h, Vector3(9, 2, 0))
	roll.floor_y = 0.0
	var far := 0.0
	for i in 400:
		roll.step(DT, Callable())
		far = maxf(far, h.global_position.x)
	check(far < 3.7, "%.2f m" % far)


func test_helmet_bounces_off_a_wall() -> void:
	var r := CrowdRig.make(self, false)
	r.box(Vector3(0, -0.5, 0), Vector3(20, 1, 20))
	r.box(Vector3(1.5, 1.5, 0), Vector3(1, 3, 20)) ## its face is at x = 1
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := r.get_world_3d().direct_space_state
	var ray := func(a: Vector3, b: Vector3) -> Dictionary:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	var h := _helmet()
	var roll := HelmetRoll.start(h, Vector3(3.2, 1.0, 0.2))
	var most := -INF
	var back := false
	for i in 300:
		roll.step(DT, ray)
		most = maxf(most, h.global_position.x)
		back = back or roll.vel.x < -0.3
	check(back, "comes back off it")
	check(most < 1.0, "stays this side: %.2f" % most)
	check(most > 0.6, "but gets there: %.2f" % most)
	check(_lowest(h) > -0.006, "above ground")


func test_helmet_keeps_to_a_slope() -> void:
	var n := Vector3(0.25, 1, 0).normalized()
	var slope := Plane(n, 0.0)
	var ray := func(a: Vector3, b: Vector3) -> Dictionary:
		var hit: Variant = slope.intersects_segment(a, b)
		return {} if hit == null else {position = hit, normal = n}
	var h := _helmet()
	var roll := HelmetRoll.start(h, Vector3(1.0, 1.0, 0.5))
	var low := INF
	for i in 420:
		roll.step(DT, ray)
		low = minf(low, _lowest(h, slope))
	check(low > -0.008, "on the slope, not in it: %.4f" % low)
	check(_lowest(h, slope) < 0.06, "and not above it: %.4f" % _lowest(h, slope))
	check(h.global_position.x > 0.3, "gone downhill")


func test_helmet_goes_back_exactly() -> void:
	var sk := Skeleton3D.new()
	sk.add_bone("RightHand")
	add_child(sk)
	for cut_short: bool in [false, true]:
		var h := _helmet()
		var was := h.transform
		var hook := h.get_parent() as Node3D
		var roll := HelmetRoll.start(h, Vector3(1.5, 1.2, -0.7))
		roll.floor_y = 0.0
		for i in 90:
			roll.step(DT, Callable())
		if cut_short:
			roll.cancel()
		else:
			roll.pick_up(sk)
			check(not roll.done(), "picked up, not back at once")
			var t := 0.0
			while not roll.done() and t < 2.0:
				hook.position.x += DT ## the head is moving meanwhile
				roll.step(DT, Callable())
				t += DT
			near(t, HelmetRoll.ON, 0.05, "seconds")
		check(roll.done(), "done")
		check(not h.top_level, "on the head again")
		eq(h.transform, was, "where it was")


func test_the_real_helmet() -> void:
	var v := CharacterVisual.create("warden", true)
	add_child(v)
	v.set_process(false)
	var was := v.helmet.transform
	var roll := HelmetRoll.start(v.helmet, Vector3(1.0, 1.3, -1.2))
	roll.floor_y = 0.0
	for i in 300:
		roll.step(DT, Callable())
	check(roll.asleep, "at rest")
	check(v.helmet.global_position.y < 0.2, "down on the ground")
	var skeleton := v.skeleton
	v.play(&"don", 0.0)
	roll.pick_up(skeleton)
	var most := 0.0
	var t := 0.0
	while not roll.done() and t < 3.0:
		t += DT
		v.player.seek(t, true)
		await get_tree().process_frame # the bones, then what hangs from them
		roll.step(DT, Callable())
		if t > HelmetRoll.GRAB and not roll.done():
			var hand := v.skeleton.global_transform * v.skeleton.get_bone_global_pose(v.skeleton.find_bone("RightHand")).origin
			most = maxf(most, hand.distance_to(v.helmet.global_position))
	check(most < 0.3, "never out of the hand: %.2f m" % most)
	eq(v.helmet.transform, was)


func test_a_bucket_soaks_and_leaves_water() -> void:
	var r := CrowdRig.make(self)
	r.street(40)
	await r.ready_up()
	var w := r.warden(Vector3(9, 0, 0), Vector3.ZERO, true)
	r.player.position = Vector3(4, 0, 0)
	r.player.coat.set_dry(Dye.RED)
	r.step()
	var hits: Array[bool] = []
	r.crowd.splashed.connect(func(_p: Vector3, hit: bool) -> void: hits.append(hit))
	r.crowd.throw_bucket(w, false)
	var flying := r.crowd.find_children("*", "GeometryInstance3D", true, false).filter(func(n: Node) -> bool: return n.get_parent() is Bucket)
	check(flying.size() in [1, 2, 3], "%d draws in the air" % flying.size())
	await r.run(2.0, func() -> bool: return not hits.is_empty())
	eq(hits, [true] as Array[bool])
	var wet := _splashes(r.crowd)
	eq(wet.size(), 1, "one splash")
	check(wet[0].find_children("*", "GeometryInstance3D", true, false).size() <= 3, "three draws at most")


func test_a_splash_dries_up() -> void:
	var r := CrowdRig.make(self, false)
	r.street(20)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var s := WaterSplash.at(r, Vector3(5, 0, 0), Vector3.UP, Vector3(4, -3, 0))
	s.set_process(false)
	s._process(WaterSplash.BURST + 0.1)
	await get_tree().process_frame
	eq(s.get_child_count(), 1, "only the wet patch is left")
	s._process(WaterSplash.DRY_AFTER)
	check(s.is_queued_for_deletion(), "dried up")
	for i in WaterSplash.MOST + 4:
		WaterSplash.at(r, Vector3(5, 0, i * 0.1), Vector3.UP, Vector3.ZERO)
	await get_tree().process_frame
	check(_splashes(r).size() <= WaterSplash.MOST, "old ones make room")


func _splashes(under: Node) -> Array[WaterSplash]:
	var out: Array[WaterSplash] = []
	for n in under.get_children():
		if n is WaterSplash and not n.is_queued_for_deletion():
			out.append(n)
	return out


## Every thing is small, and the fists are where it is held.
func test_things_fit_the_hands() -> void:
	for kind in NpcProps.KINDS:
		var m := NpcProps.mesh(kind)
		eq(m.get_surface_count(), 1, kind)
		check(m.get_faces().size() / 3 < 700, "%s has %d triangles" % [kind, m.get_faces().size() / 3])
		check(m == NpcProps.mesh(kind), "made once")
		check(m.surface_get_material(0) == NpcProps.material(), "one material")
	_fits(&"basket", "folk_a", &"carry_walk", 0.03, 12.0)
	_fits(&"basket", "folk_d", &"carry_idle", 0.03, 12.0)
	_fits(&"broom", "folk_a", &"sweep", 0.14, 20.0)
	_fits(&"bucket", "warden", &"walk", 0.03, 65.0)


## How far one bone alone strays from where both hands want the thing.
func _fits(kind: StringName, who: String, clip: StringName, off: float, turned: float) -> void:
	var v := CharacterVisual.create(who, true)
	add_child(v)
	v.set_process(false)
	v.play(clip, 0.0)
	var g := NpcProps.grip(kind)
	var bone := v.skeleton.find_bone(g.bone)
	check(bone >= 0, "bone %s" % g.bone)
	var worst := 0.0
	var worst_turn := 0.0
	for i in 12:
		var t := v.clip_length(clip) * i / 12.0
		v.player.seek(t, true)
		var best := NpcProps.place(kind, v.skeleton, clip, t)
		var one: Transform3D = v.skeleton.get_bone_global_pose(bone) * (g.at as Transform3D)
		worst = maxf(worst, best.origin.distance_to(one.origin))
		worst_turn = maxf(worst_turn, rad_to_deg(best.basis.get_rotation_quaternion().angle_to(one.basis.get_rotation_quaternion())))
	check(worst < off, "%s in %s strays %.3f m" % [kind, clip, worst])
	check(worst_turn < turned, "%s in %s turns %.0f degrees" % [kind, clip, worst_turn])
	v.free()
