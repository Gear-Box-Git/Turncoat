extends TestCase
## Gutters, weeds, dirt and hollows lie on the street, outside every house, and cost few draws.


func _city() -> City:
	var c := City.build({"backdrop": false})
	add_child(c)
	return c


func _named(c: City, start: String) -> Array:
	return c.get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with(start))


func test_walls_meet_the_street_with_dirt_and_weeds() -> void:
	var c := _city()
	var grime := _named(c, "grime_")
	var weeds := _named(c, "weeds_")
	check(grime.size() > 4 and grime.size() <= 25, "one thin mesh a chunk, %d" % grime.size())
	var count := 0
	var inside := 0
	for w: MultiMeshInstance3D in weeds:
		for i in w.multimesh.instance_count:
			var at := w.multimesh.get_instance_transform(i).origin
			count += 1
			inside += int(c.occupied(at + Vector3(0, 0.3, 0)))
	check(count > 300, "weeds %d" % count)
	eq(inside, 0, "none grow indoors")
	for g: GeometryInstance3D in grime + weeds:
		eq(g.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow pass for %s" % g.name)
	c.free()


func test_the_foot_stays_low_and_off_the_water() -> void:
	var c := _city()
	var top := 0.0
	var wet := 0
	var foot := CityFoot.new()
	for l: Dictionary in c.layouts:
		foot.grounds.append_array(l.grounds)
	for g: MeshInstance3D in _named(c, "grime_"):
		var a := g.mesh.surface_get_arrays(0)
		var kind: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			if kind[i].x != 1.0: # on the ground
				top = maxf(top, v[i].y)
		for i in range(0, v.size(), 4):
			if kind[i].x == 2.0 and foot.ground((v[i] + v[i + 2]) * 0.5) == "water":
				wet += 1
	check(top < 0.08, "feet do not sink in it: %.3f" % top)
	eq(wet, 0, "no puddles on the harbour")
	c.free()
