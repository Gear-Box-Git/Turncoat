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
