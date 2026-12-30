class_name CityGround
extends RefCounted
## Paving, quay walls, garden walls and water.

const CELL := 4.0
const LIMIT := 96.0
const LAYERS := {"cobble": [CityShell.COBBLE, "ffffff"], "flags": [CityShell.FLAGS, "f4ead8"], "quay": [CityShell.FLAGS, "d8d6d0"], "earth": [CityShell.SOIL, "e8d8c4"],
	"grass": [CityShell.SOIL, "a4b46a"], "gravel": [CityShell.COBBLE, "fff0d8"], "slate": [CityShell.SLATE, "ece4d8"]}
const WATER_Y := -1.5


static func build(layouts: Array, city: City, shell: CityShell, solids: CitySolids) -> void:
	var rects: Array = []
	var water: Array = []
	for l: Dictionary in layouts:
		for g: Dictionary in l.grounds:
			(water if g.layer == "water" else rects).append(g)
	var n := int(LIMIT * 2 / CELL)
	for iz in n:
		for ix in n:
			var x := -LIMIT + ix * CELL
			var z := -LIMIT + iz * CELL
			var mid := Vector2(x + CELL * 0.5, z + CELL * 0.5)
			var wet := false
			for g: Dictionary in water:
				wet = wet or (g.rect as Rect2).has_point(mid)
			if wet:
				continue
			var kind := "cobble"
			for g: Dictionary in rects:
				if (g.rect as Rect2).has_point(mid):
					kind = g.layer
			var e: Array = LAYERS[kind]
			shell.aim(Vector3(mid.x, 0, mid.y), false)
			shell.ink(e[0], Color.html(e[1]), 0.0, 1 if kind == "grass" else 0)
			var p: Array[Vector3] = [Vector3(x, 0, z + CELL), Vector3(x + CELL, 0, z + CELL), Vector3(x + CELL, 0, z), Vector3(x, 0, z)]
			var k := shell.part.v.size()
			shell.quad(p[0], p[1], p[2], p[3], Vector2(p[0].x, -p[0].z), Vector2(p[1].x, -p[1].z), Vector2(p[2].x, -p[2].z), Vector2(p[3].x, -p[3].z))
			for i in 4:
				shell.part.c[k + i].a = 0.8 if city.occupied(p[i] + Vector3(0, 0.5, 0), 0.9) else 0.15
	_beyond(city, shell)
	# Solid ground is one slab with the harbour cut out of it.
	var slabs: Array[Rect2] = [Rect2(-LIMIT - 20, -LIMIT - 20, LIMIT * 2 + 40, LIMIT * 2 + 40)]
	for g: Dictionary in water:
		var cut: Rect2 = g.rect
		var next: Array[Rect2] = []
		for s in slabs:
			next.append_array(_minus(s, cut))
		slabs = next
		_water(cut, city, shell)
	for s in slabs:
		if s.size.x > 0.01 and s.size.y > 0.01:
			var c := s.get_center()
			solids.box(Transform3D(Basis(), Vector3(c.x, -1.5, c.y)), Vector3(s.size.x, 3.0, s.size.y), &"stone")
	for l: Dictionary in layouts:
		for w: Dictionary in l.walls:
			_wall(w, shell, solids)
	# Nobody walks off the edge of the map.
	for side in 4:
		var bs := Basis(Vector3.UP, side * PI * 0.5)
		solids.box(Transform3D(bs, bs * Vector3(0, 20, LIMIT + 0.5)), Vector3(LIMIT * 2 + 4, 60, 1.0), &"stone")


## Land past the edge of the map, and hills to close the view.
static func _beyond(city: City, shell: CityShell) -> void:
	shell.ink(CityShell.SOIL, Color("a8ab78"), 0.0, 1)
	for r: Rect2 in [Rect2(-58, -700, 800, 604), Rect2(LIMIT, -LIMIT, 646, LIMIT * 2), Rect2(-700, LIMIT, 1446, 604), Rect2(-700, 0, 604, LIMIT)]:
		var n := 6
		for i in n:
			for j in n:
				var a := r.position + r.size * Vector2(i, j) / n
				var b := r.position + r.size * Vector2(i + 1, j + 1) / n
				shell.aim(Vector3(a.x, 0, a.y), false)
				shell.quad(Vector3(a.x, -0.03, b.y), Vector3(b.x, -0.03, b.y), Vector3(b.x, -0.03, a.y), Vector3(a.x, -0.03, a.y), Vector2(a.x, -b.y), Vector2(b.x, -b.y), Vector2(b.x, -a.y), Vector2(a.x, -a.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fn := FastNoiseLite.new()
	fn.frequency = 0.011
	var seg := 90
	for k in 3:
		var rad := 300.0 + k * 110.0
		for i in seg:
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var a := TAU * (i + e.x) / seg
				var p := Vector3(cos(a), 0, sin(a)) * rad
				var sea := smoothstep(0.1, 0.45, -p.x / rad) * smoothstep(0.05, 0.3, -p.z / rad)
				var top := (14.0 + k * 17.0 + 26.0 * fn.get_noise_2d(p.x + k * 700.0, p.z)) * (1.0 - sea)
				st.set_smooth_group(0)
				st.add_vertex(Vector3(p.x, top * e.y - 3.0, p.z) * Vector3(1.0 + 0.12 * e.y, 1, 1.0 + 0.12 * e.y))
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("6f7a55")
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.name = "Hills"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(mi)


static func _minus(a: Rect2, b: Rect2) -> Array[Rect2]:
	var c := a.intersection(b)
	if not c.has_area():
		return [a]
	return [Rect2(a.position, Vector2(a.size.x, c.position.y - a.position.y)), Rect2(a.position.x, c.end.y, a.size.x, a.end.y - c.end.y),
		Rect2(a.position.x, c.position.y, c.position.x - a.position.x, c.size.y), Rect2(c.end.x, c.position.y, a.end.x - c.end.x, c.size.y)]


static func _water(r: Rect2, city: City, shell: CityShell) -> void:
	# quay wall with a stone lip, on the sides that border land inside the map
	for side in 4:
		var bs := Basis(Vector3.UP, side * PI * 0.5)
		var out := r.size.y * 0.5 if side % 2 == 0 else r.size.x * 0.5
		var half := r.size.x * 0.5 if side % 2 == 0 else r.size.y * 0.5
		var mid := Vector3(r.get_center().x, 0, r.get_center().y) + bs * Vector3(0, 0, out)
		if maxf(absf(mid.x), absf(mid.z)) > LIMIT - 1.0:
			continue
		var f := Transform3D(bs, mid)
		var n := maxi(1, int(half * 2.0 / 12.0))
		for i in n:
			var x0 := -half + half * 2.0 * i / n
			var x1 := -half + half * 2.0 * (i + 1) / n
			shell.aim(f * Vector3(x0, 0, 0), false)
			shell.ink(CityShell.FLAGS, Color(0.62, 0.62, 0.58))
			shell.quad(f * Vector3(x1, -3.5, 0), f * Vector3(x0, -3.5, 0), f * Vector3(x0, 0, 0), f * Vector3(x1, 0, 0), Vector2(x1, -3.5), Vector2(x0, -3.5), Vector2(x0, 0), Vector2(x1, 0))
			shell.ink(CityShell.STONE, Color(0.9, 0.9, 0.86))
			shell.box(f, Vector3(x0, -0.35, -0.12), Vector3(x1, 0.06, 0.55), true)
	var far := r
	if r.position.x < -LIMIT + 1.0: # open sea beyond the harbour
		far = Rect2(r.position.x - 700, r.position.y - 700, r.size.x + 700, r.size.y + 704)
	var pm := PlaneMesh.new()
	pm.size = far.size
	pm.subdivide_width = 90
	pm.subdivide_depth = 90
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = pm
	mi.position = Vector3(far.get_center().x, WATER_Y, far.get_center().y)
	mi.material_override = CityMaterials.get_mat(&"water")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(mi)
	var a := Area3D.new()
	a.name = "DeepWater"
	a.collision_layer = 1 << 6
	a.collision_mask = 1 << 1
	a.set_meta(&"surface", &"water")
	a.add_to_group(&"water_kill")
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(r.size.x, 4.0, r.size.y)
	cs.shape = b
	a.add_child(cs)
	a.position = Vector3(r.get_center().x, WATER_Y - 2.0, r.get_center().y)
	city.add_child(a)


static func _wall(w: Dictionary, shell: CityShell, solids: CitySolids) -> void:
	var a: Vector3 = w.a
	var b: Vector3 = w.b
	var len := a.distance_to(b)
	var x := (b - a).normalized()
	var xf := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), (a + b) * 0.5)
	var h: float = w.h
	shell.aim(xf.origin)
	shell.seed_v = fposmod(a.x * 0.13 + a.z * 0.37, 1.0)
	shell.ink(CityShell.PLASTER, Color.html(w.get("tint", "e4dabd")), 0.62)
	shell.box(xf, Vector3(-len * 0.5, -0.2, -0.22), Vector3(len * 0.5, h - 0.1, 0.22))
	shell.ink(CityShell.STONE, Color(0.95, 0.93, 0.86))
	shell.box(xf, Vector3(-len * 0.5 - 0.05, h - 0.1, -0.3), Vector3(len * 0.5 + 0.05, h, 0.3), true)
	solids.box(xf * Transform3D(Basis(), Vector3(0, h * 0.5, 0)), Vector3(len + 0.1, h, 0.6), &"stone")
