extends TestCase
## A warden's helmet sits on the head, never above or beside it: in every clip, on
## the full figure and on both models the crowd is drawn with, and after it was lost.

const OFF := 0.012 ## metres it may shift on the head


func _visual() -> CharacterVisual:
	var v := CharacterVisual.create("warden", true)
	add_child(v)
	v.set_process(false)
	return v


## Points of a mesh's surfaces: [place, bones, shares, uv, colour] each.
func _points(mesh: Mesh, baked: bool) -> Array:
	var out: Array = []
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var bones: Variant = a[Mesh.ARRAY_CUSTOM0 if baked else Mesh.ARRAY_BONES]
		var share: Variant = a[Mesh.ARRAY_CUSTOM1 if baked else Mesh.ARRAY_WEIGHTS]
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var per := bones.size() / at.size() as int
		for i in at.size():
			out.append([at[i], Array(bones.slice(i * per, i * per + per)), Array(share.slice(i * per, i * per + per)), a[Mesh.ARRAY_TEX_UV][i], a[Mesh.ARRAY_COLOR][i], s])
	return out


func _top(pts: Array) -> Array:
	return pts.reduce(func(a: Array, b: Array) -> Array: return a if (a[0] as Vector3).y >= (b[0] as Vector3).y else b)


func _moved(p: Array, m: Array[Transform3D]) -> Vector3:
	var at := Vector3.ZERO
	var all := 0.0
	for k in p[1].size():
		if p[2][k] > 0.0:
			at += (m[int(p[1][k])] * (p[0] as Vector3)) * p[2][k]
			all += p[2][k]
	return at / all


func _bones(image: Image, binds: int, row: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for b in binds:
		var x := image.get_pixel(b * 3, row)
		var y := image.get_pixel(b * 3 + 1, row)
		var z := image.get_pixel(b * 3 + 2, row)
		out.append(Transform3D(Basis(Vector3(x.r, y.r, z.r), Vector3(x.g, y.g, z.g), Vector3(x.b, y.b, z.b)), Vector3(x.a, y.a, z.a)))
	return out


## [helmet points, the rest of the head's points] of a model.
func _split(pts: Array, box: Rect2, brow: float) -> Array:
	var hat: Array = []
	var head: Array = []
	for p: Array in pts:
		if (p[0] as Vector3).y < brow - 0.05:
			continue
		if box.has_point(p[3]) and roundi(p[4].g8) == 0:
			hat.append(p)
		else:
			head.append(p)
	return [hat, head]


func test_the_helmet_sits_on_the_head_in_every_pose() -> void:
	var v := _visual()
	var bake := PoseBake.of("warden", self)
	var scene: Node = (load(CharacterVisual.DIR + "warden.glb") as PackedScene).instantiate()
	var helmet := _points((scene.find_child("Helmet", true, false) as MeshInstance3D).mesh, false)
	scene.free()
	var box := Rect2(helmet[0][3], Vector2.ZERO)
	var low := INF
	for p: Array in helmet:
		box = box.expand(p[3])
		low = minf(low, (p[0] as Vector3).y)
	box = box.grow(0.001)
	var dome := _top(helmet)
	var brow: float = (dome[0] as Vector3).y - 0.14
	var image := bake.poses.get_image()
	var binds: int = (image.get_width() - PoseBake.LEGS.size()) / 3
	var near_head := _top(_points((v.find_child("LOD0", true, false) as MeshInstance3D).mesh, false))
	var marks: Array = []
	for m: Mesh in [bake.mid, bake.far]:
		var s := _split(_points(m, true), box, brow)
		check(s[0].size() > 20 and s[1].size() > 5, "%d helmet points, %d head points" % [s[0].size(), s[1].size()])
		marks.append([_top(s[0]), _top(s[1])])
	marks.append([dome, near_head])
	for k in 3:
		var gap: float = (marks[k][0][0] as Vector3).y - (marks[k][1][0] as Vector3).y
		check(gap > -0.002 and gap < 0.05, "%s: the dome is %.1f cm above the crown" % [["mid", "far", "near"][k], gap * 100])
	var skin := (v.find_child("LOD0", true, false) as MeshInstance3D).skin
	for clip: StringName in v.player.get_animation_list():
		if clip == &"RESET":
			continue
		if bake.has(clip):
			var rows := roundi(bake.length[clip] * bake.rate[clip]) + 1
			for i in 4:
				var bones := _bones(image, binds, int(bake.first[clip]) + (rows - 1) * i / 3)
				for k in 2:
					var was: float = (marks[k][0][0] as Vector3).distance_to(marks[k][1][0])
					var now := _moved(marks[k][0], bones).distance_to(_moved(marks[k][1], bones))
					near(now, was, OFF, "%s %s" % [clip, ["mid", "far"][k]])
		v.play(clip, 0.0)
		for i in 4:
			v.player.seek(v.player.get_animation(clip).length * i / 3.01, true)
			var bones: Array[Transform3D] = []
			for b in skin.get_bind_count():
				var at := skin.get_bind_bone(b)
				bones.append(v.skeleton.get_bone_global_pose(at if at >= 0 else v.skeleton.find_bone(skin.get_bind_name(b))) * skin.get_bind_pose(b))
			var hook := v.helmet.get_parent() as BoneAttachment3D
			var top := v.skeleton.get_bone_global_pose(v.skeleton.find_bone(hook.bone_name)) * v.helmet.transform * ((dome[0] as Vector3) - _middle(helmet))
			var was: float = (dome[0] as Vector3).distance_to(near_head[0])
			near(top.distance_to(_moved(near_head, bones)), was, OFF, clip + " near")
	v.free()


func _middle(pts: Array) -> Vector3:
	var b := AABB(pts[0][0], Vector3.ZERO)
	for p: Array in pts:
		b = b.expand(p[0])
	return b.get_center()


func test_a_lost_helmet_goes_back_where_it_was() -> void:
	var v := _visual()
	var home := v.helmet.transform
	var r := HelmetRoll.start(v.helmet, Vector3(1.2, 1.5, 0.4))
	for i in 90:
		r.step(1.0 / 60.0, Callable())
	check(v.helmet.global_position.y < 0.4, "it lies on the ground")
	r.pick_up(v.skeleton)
	for i in 120:
		r.step(1.0 / 60.0, Callable())
	check(r.done(), "back on")
	check(v.helmet.transform.is_equal_approx(home), "just as it was")
	v.free()


static func _height(kind: String, x: float) -> float:
	match kind:
		"slope": return -0.6 * x
		"stairs": return -0.17 * floorf(maxf(x, 0.0) / 0.3 + 0.5)
		"quay": return 0.0 if x < 0.6 else -30.0
		"roof": return 0.0 if x < 0.6 else -6.0
	return 0.0


## What a ray meets on ground that changes only along x; deep water is not met at all.
static func _ray(a: Vector3, b: Vector3, kind: String) -> Dictionary:
	var was := a
	for i in 61:
		var p := a.lerp(b, i / 60.0)
		var g := _height(kind, p.x)
		if p.y <= g and g > -20.0:
			if g - _height(kind, was.x) > 0.05:
				return {"position": p, "normal": Vector3(signf(was.x - p.x), 0, 0)}
			return {"position": Vector3(p.x, g, p.z), "normal": Vector3(0.6 if kind == "slope" else 0.0, 1, 0).normalized()}
		was = p
	return {}


func test_a_lost_helmet_stays_in_reach_on_any_ground() -> void:
	var v := _visual()
	await get_tree().process_frame
	for kind: String in ["flat", "slope", "stairs", "quay", "roof"]:
		for speed: float in [0.8, 1.6, 2.4]:
			var r := HelmetRoll.start(v.helmet, Vector3(speed, 1.5, 0.3))
			var t := 0.0
			while t < 6.0 and not r.asleep:
				r.step(1.0 / 60.0, _ray.bind(kind))
				t += 1.0 / 60.0
			var low := INF
			for p in r._points:
				var at := r.pos + Basis(r.turn) * p
				# 15 mm sideways into a riser is not seen
				var floor_ := minf(_height(kind, at.x), _height(kind, at.x + 0.015)) if kind == "stairs" else _height(kind, minf(at.x, 0.5) if kind in ["quay", "roof"] else at.x)
				low = minf(low, at.y - floor_)
			check(r.asleep, "%s, %.1f m/s: the helmet never comes to rest" % [kind, speed])
			check(absf(low) < 0.02, "%s, %.1f m/s: the helmet rests %.0f mm off the ground" % [kind, speed, low * 1000.0])
			r.cancel()
	v.queue_free()


## Hair and scalp are separate surfaces: thinned out each on its own, one comes through the other.
func test_nothing_thins_the_people_out_but_their_own_models() -> void:
	for who: String in ["warden", "ilo", "oda", "judge", "mordant", "folk_a", "folk_b", "folk_c", "folk_d", "folk_e", "folk_f"]:
		var v := CharacterVisual.create(who, true)
		add_child(v)
		for m: MeshInstance3D in v._meshes:
			for s in m.mesh.get_surface_count():
				var lods: Array = RenderingServer.mesh_get_surface(m.mesh.get_rid(), s).get("lods", [])
				check(lods.is_empty(), "%s %s: generate_lods is on in its import file" % [who, m.name])
		v.queue_free()


func test_no_second_helmet_from_afar() -> void:
	var v := _visual()
	v.bareheaded(true)
	for m: MeshInstance3D in v._meshes:
		if m.name == &"LOD2":
			check(not m.visible, "the far model wears a helmet while the real one lies in the street")
		elif m.name == &"LOD1":
			check(m.visibility_range_end == 0.0, "nothing is drawn of a bareheaded warden far off")
	v.bareheaded(false)
	check(v._meshes.all(func(m: MeshInstance3D) -> bool: return m.visible), "the far model comes back")
	v.queue_free()
