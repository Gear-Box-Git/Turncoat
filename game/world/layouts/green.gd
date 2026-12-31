extends RefCounted
## The gardens. Low houses with walled plots between them, glasshouses,
## trellises on most walls, hedges and old trees. x 4..92, z -92..-4; stripes.

const Y := Dye.YELLOW
const R := Dye.RED
const B := Dye.BLUE
const G := Dye.GREEN
const O := LayoutKit.S
const E := LayoutKit.E
const N := LayoutKit.N
const W := LayoutKit.W
const DAILY := [0, 1, 2]


static func data() -> Dictionary:
	var k := LayoutKit.new(Quarter.GREEN)
	_houses(k)
	k.d.boxes = []
	_gardens(k)
	_glass(k)
	_goose(k)
	_wild(k)
	_overhead(k)
	_cloth(k)
	_street_level(k)
	_people(k)
	_bee_roof(k)
	RoofLife.fill(k, [
		[["pot_lemon", 0.1, 0.1, 0], ["pot_herb", -0.7, 0.25, 0], ["basket_lemon", 0.2, -0.75, 20]],
		[["chair", 0.0, 0.0, 215], ["pot_ivy", -0.85, 0.2, 0], ["basket", 0.15, -0.85, 0]],
		[["planter", -0.5, 0.45, 0], ["sack", 0.35, -0.6, 15]],
		[["crate", 0.0, 0.0, -6], ["pot_herb", 0.0, 0.0, 0, 0.8], ["pot_ivy", -0.9, 0.2, 0]],
	], 43)
	_flowers(k)
	StreetLife.green(k)
	_day(k, 0, _watering_day)
	_day(k, 1, _pruning_day)
	_day(k, 2, _feast_day)
	return k.d


static func _box(k: LayoutKit, at: Vector3, size: Vector3, layer: int, tint: String, surface: StringName = &"wood", yaw := 0.0) -> void:
	k.d.boxes.append({"at": at, "size": size, "layer": layer, "tint": Color(tint), "surface": surface, "basis": Basis(Vector3.UP, deg_to_rad(yaw))})


## What one washing day adds: the lists `fill` writes into a kit that knows the same houses.
static func _day(k: LayoutKit, index: int, fill: Callable) -> void:
	var v := LayoutKit.new(k.q)
	v.by_id = k.by_id
	v.d.boxes = []
	fill.call(v)
	var out := {}
	for key: String in v.d:
		if v.d[key] is Array and not (v.d[key] as Array).is_empty():
			out[key] = v.d[key]
	k.d.variants[index] = out


static func _houses(k: LayoutKit) -> void:
	k.house("g1", 28, -14, 37, -4, 2, "gable_x", {"doors": [{"side": O, "at": 0.0}, {"side": W, "at": 0.0}]})
	k.house("g2", 37, -15, 46, -4, 3, "flat", {"parapet": 0.7, "doors": [{"side": E, "at": 0.0, "kind": "b"}, {"side": N, "at": 0.0}]})
	k.house("g3", 28, -43, 37, -33, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": W, "at": 0.0}, {"side": N, "at": 0.0}]})
	k.house("g4", 37, -43, 46, -32, 2, "gable_z", {"doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("g5", 53, -14, 63, -4, 2, "flat", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0}]})
	k.house("g6", 67, -15, 77, -4, 3, "gable_z", {"doors": [{"side": O, "at": 0.0}, {"side": N, "at": 0.0}]})
	k.house("g7", 81, -14, 92, -4, 2, "gable_x", {"doors": [{"side": O, "at": 0.0, "kind": "b"}]})
	k.house("g8", 53, -30, 62, -18, 3, "gable_z", {"doors": [{"side": W, "at": 0.0}, {"side": E, "at": 0.0}]})
	k.house("g9", 53, -43, 64, -34, 2, "flat", {"carpet": true, "doors": [{"side": W, "at": 0.0}, {"side": N, "at": 0.0, "kind": "b"}]})
	k.house("g10", 81, -43, 92, -34, 2, "gable_x", {"doors": [{"side": N, "at": 0.0}]})
	k.house("g11", 4, -42, 13, -29, 2, "gable_z", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": E, "at": 0.0}]})
	k.house("g12", 17, -42, 24, -30, 3, "flat", {"parapet": 0.8, "win": "b", "doors": [{"side": O, "at": 0.0, "kind": "b"}]})
	k.house("g13", 4, -61, 15, -50, 2, "flat", {"doors": [{"side": W, "at": 0.0}, {"side": O, "at": 0.0}]})
	k.house("g14", 19, -60, 30, -50, 3, "gable_x", {"doors": [{"side": O, "at": 0.0, "kind": "b"}]})
	k.house("g15", 34, -61, 46, -50, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": O, "at": 0.0}, {"side": E, "at": 0.0, "kind": "b"}]})
	k.house("g16", 35, -78, 46, -66, 3, "gable_z", {"doors": [{"side": E, "at": 0.0}, {"side": W, "at": 0.0}]})
	k.house("g17", 4, -92, 16, -83, 2, "gable_x", {"doors": [{"side": W, "at": 0.0}]})
	k.house("g18", 20, -92, 31, -82, 2, "flat", {"doors": [{"side": O, "at": 0.0, "kind": "b"}]})
	k.house("g19", 35, -92, 46, -82, 4, "flat", {"parapet": 0.9, "win": "c", "tint": "e8e2c6", "chimneys": [], "doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("g20", 53, -60, 64, -50, 2, "gable_x", {"doors": [{"side": O, "at": 0.0}, {"side": W, "at": 0.0}]})
	k.house("g21", 82, -62, 92, -50, 3, "flat", {"parapet": 0.8, "doors": [{"side": O, "at": 0.0}]})
	k.house("g22", 53, -77, 63, -66, 2, "flat", {"doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("g23", 84, -78, 92, -67, 2, "gable_z", {"doors": [{"side": W, "at": 0.0}]})
	k.house("g24", 53, -92, 65, -82, 3, "gable_x", {"doors": [{"side": W, "at": 0.0}]})
	k.house("g25", 69, -92, 79, -83, 2, "flat", {"carpet": true, "doors": [{"side": O, "at": 0.0, "kind": "b"}]})
	k.house("g26", 83, -92, 92, -82, 2, "gable_x", {"doors": [{"side": W, "at": 0.0}]})


static func _gardens(k: LayoutKit) -> void:
	for r: Array in [[28, -31, 46, -17], [66, -46 + 13, 90, -18], [4, -80, 32, -64], [67, -80, 81, -50]]:
		k.ground(r[0], r[1], r[2], r[3], "grass")
	# first garden, behind g1..g4
	k.wall(28, -18, 36, -18)
	k.wall(39, -18, 46, -18)
	k.wall(28, -30, 28, -18)
	k.wall(28, -30, 46, -30)
	k.wall(46, -30, 46, -26)
	k.wall(46, -23, 46, -18)
	for x: float in [30.0, 33.0]:
		k.prop("pergola", x, -24)
	k.prop("tree_oak", 42.0, -26.4)
	k.prop("tree_lemon", 30.0, -20.0)
	k.prop("tree_lemon", 30.0, -28.2)
	k.prop("hedge", 38.6, -21.0, 0.0, 0.0, {"n": 6})
	k.prop("planter", 40.0, -28.6)
	# the long garden with its nursery glasshouse
	k.wall(66, -18, 78, -18)
	k.wall(81, -18, 90, -18)
	k.wall(90, -32, 90, -18)
	k.wall(66, -32, 90, -32)
	k.wall(66, -22, 66, -18)
	k.wall(66, -32, 66, -26)
	k.prop("glasshouse", 76, -25.5, 0.0, 90.0, {"n": 5})
	k.prop("tree_oak", 87.0, -27.0)
	k.prop("cypress", 88.6, -19.6)
	k.prop("cypress", 85.4, -19.6)
	k.prop("planter", 72.0, -20.2)
	k.prop("planter", 76.0, -20.2)
	k.prop("planter", 86.0, -30.4)
	# the wild garden in the west
	k.wall(4, -64, 13, -64)
	k.wall(16, -64, 32, -64)
	k.wall(4, -80, 16, -80)
	k.wall(19.5, -80, 32, -80)
	k.wall(4, -80, 4, -73)
	k.wall(4, -70, 4, -64)
	k.wall(32, -80, 32, -74)
	k.wall(32, -71, 32, -64)
	k.prop("tree_oak", 9.0, -75.5)
	k.prop("tree_oak", 18.8, -74.6, 0.0, 70.0)
	k.prop("tree_olive", 8.0, -67.0)
	k.prop("tree_olive", 29.4, -77.4)
	k.prop("pergola", 20.0, -70.0)
	k.prop("hedge", 11.0, -71.0, 0.0, 0.0, {"n": 5})
	k.prop("hedge", 23.5, -72.6, 0.0, 0.0, {"n": 6})
	k.prop("well", 15.0, -75.0)
	# the great glasshouse
	k.prop("glasshouse", 74, -65, 0.0, 0.0, {"n": 11, "main": true})
	k.wall(67, -80, 67, -72)
	k.wall(67, -69, 67, -50)
	k.wall(81, -80, 81, -50)
	k.wall(67, -80, 73, -80)
	k.wall(75.5, -80, 81, -80)
	for i in 4:
		k.prop("planter", 71.9, -73.0 + i * 4.4, 0.0, 90.0)
		k.prop("planter", 76.1, -73.0 + i * 4.4, 0.0, 90.0)
	for i in 4:
		k.prop("tree_lemon" if i % 2 == 0 else "pot_lemon", 72.0, -70.8 + i * 4.4)
		k.prop("pot_lemon" if i % 2 == 0 else "tree_lemon", 76.0, -70.8 + i * 4.4)
	k.marker("glasshouse", Vector3(74, 0, -65), 0.0)
	k.marker("glasshouse_door", Vector3(74, 0, -52.4), 0.0)
	k.marker("glasshouse_back", Vector3(74, 0, -77.6), PI)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for a: Array in [[28.6, -29.4, 45.4, -18.6, 34], [66.6, -31.4, 89.4, -29.0, 26], [66.6, -21.5, 89.4, -18.6, 20], [4.6, -79.4, 31.4, -64.6, 72], [67.6, -79.4, 70.4, -50.6, 22], [77.8, -79.4, 80.4, -50.6, 22]]:
		for i in int(a[4]):
			k.prop(["grass", "grass", "fern", "lavender"][r.randi() % 4], r.randf_range(a[0], a[2]), r.randf_range(a[1], a[3]), 0.0, r.randf() * 360.0, {"scale": r.randf_range(0.7, 1.25)})


## Inside the glasshouses: a stone path, beds, pots, and vanes on the ridge.
static func _glass(k: LayoutKit) -> void:
	_box(k, Vector3(74, -0.02, -65), Vector3(1.7, 0.1, 25.6), CityShell.FLAGS, "e8e0cc", &"stone")
	for z: float in [-53.95, -76.05]:
		k.prop("vane_goose", 74, z, 4.98)
	for i in 5:
		k.prop(["pot_ivy", "pot_herb"][i % 2], 71.6, -75.2 + i * 4.4)
		k.prop(["pot_herb", "pot_ivy"][i % 2], 76.4, -75.2 + i * 4.4)
	# the nursery in the long garden
	_box(k, Vector3(76, -0.02, -25.5), Vector3(11.4, 0.1, 1.5), CityShell.FLAGS, "e8e0cc", &"stone")
	for i in 4:
		k.prop("planter", 72.4 + i * 2.4, -27.7)
		k.prop("planter", 72.4 + i * 2.4, -23.3)
	for i in 3:
		k.prop("pot_lemon", 73.6 + i * 2.4, -26.9)
	# an old one in the wild garden, half given back to the ferns
	k.prop("glasshouse", 27.2, -68.2, 0.0, 0.0, {"n": 3})
	k.prop("planter", 25.0, -69.0, 0.0, 90.0)
	k.prop("planter", 29.4, -67.4, 0.0, 90.0)
	for e: Array in [[25.0, -66.6], [26.0, -70.4], [29.3, -69.6], [28.6, -66.0], [25.4, -67.4], [29.0, -70.6]]:
		k.prop("fern", e[0], e[1], 0.0, e[0] * 57.0, {"scale": 1.3})
	# cold frames along the south wall of the first garden
	for x: float in [33.2, 35.2, 37.2]:
		_box(k, Vector3(x, 0.2, -29.2), Vector3(1.7, 0.4, 0.95), CityShell.PLANK, "a08466")
		_box(k, Vector3(x, 0.43, -29.2), Vector3(1.6, 0.06, 0.85), CityShell.PANE, "7d9c8c", &"metal")
	# a fountain at the end of the long garden
	k.prop("fountain", 84.4, -24.0)
	# climbers on the garden walls
	for e: Array in [[31.0, -18.26, 180], [43.6, -18.26, 180], [28.26, -25.8, 90], [41.0, -29.74, 0], [70.0, -18.26, 180], [84.0, -18.26, 180], [89.74, -29.4, -90], [80.0, -31.74, 0], [7.6, -64.26, 180], [20.6, -64.26, 180], [9.0, -79.74, 0], [24.0, -79.74, 0],
			[31.74, -66.4, -90], [31.74, -77.0, -90], [4.26, -76.6, 90], [67.26, -61.0, 90], [80.74, -57.0, -90], [80.74, -72.6, -90]]:
		k.prop(["ivy_a", "vine_a"][int(absf(e[0])) & 1], e[0], e[1], 0.0, e[2], {"scale": 0.74})


## The hedge that somebody cut into a goose. It can be seen from the tower.
static func _goose(k: LayoutKit) -> void:
	var at := Vector3(22.9, 0, -77.5)
	for e: Array in [[-0.7, 1.15, 2.1], [0.4, 1.2, 2.3], [-1.75, 1.65, 1.3], [-2.2, 1.95, 0.8], [1.35, 1.95, 1.2], [1.65, 2.5, 0.95], [1.75, 3.0, 0.85], [1.95, 3.5, 1.0]]:
		k.prop("topiary", at.x + e[0], at.z, e[1] - 1.15 * e[2], e[0] * 40.0, {"scale": e[2]})
	_box(k, at + Vector3(2.62, 3.44, 0), Vector3(0.6, 0.16, 0.26), CityShell.PAINT, "d9782a")
	for z: float in [-0.44, 0.44]:
		_box(k, at + Vector3(2.2, 3.66, z), Vector3(0.12, 0.12, 0.08), CityShell.BRASS, "f0d080", &"metal")


## What grows where nobody mows: tall grass along the walls, clover in the open,
## fallen leaves under the trees.
static func _wild(k: LayoutKit) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	for w: Dictionary in k.d.walls:
		var a: Vector3 = w.a
		var b: Vector3 = w.b
		var way := (b - a).normalized()
		for side: float in [-1.0, 1.0]:
			var out := way.cross(Vector3.UP) * side
			var yaw := rad_to_deg(atan2(out.x, out.z))
			var t := r.randf_range(0.4, 1.2)
			while t < a.distance_to(b) - 0.4:
				var p := a + way * t + out * 0.36
				if _on_grass(k, p + out * 0.4):
					k.prop("tall_grass", p.x, p.z, 0.0, yaw, {"scale": r.randf_range(0.7, 1.15)})
				t += r.randf_range(0.8, 1.9)
	for e: Array in [[36.5, -26.6], [33.0, -21.0], [44.0, -21.0], [86.0, -28.6], [69.0, -30.0], [88.6, -21.6], [7.0, -71.0], [13.5, -78.0], [28.0, -73.8], [22.0, -66.4], [12.0, -66.6], [69.6, -57.0], [79.4, -66.0], [78.6, -77.0]]:
		for i in 3:
			k.prop("clover", e[0] + r.randf_range(-1.1, 1.1), e[1] + r.randf_range(-1.1, 1.1), 0.0, r.randf() * 360.0, {"scale": r.randf_range(0.8, 1.3)})
	for p: Dictionary in k.d.props.duplicate():
		if p.kind in ["tree_oak", "tree_olive"]:
			k.prop("litter", p.pos.x + 0.4, p.pos.z - 0.3, 0.0, r.randf() * 360.0, {"scale": 1.3 if p.kind == "tree_oak" else 0.9})


static func _on_grass(k: LayoutKit, p: Vector3) -> bool:
	for g: Dictionary in k.d.grounds:
		if g.layer == "grass" and (g.rect as Rect2).has_point(Vector2(p.x, p.z)):
			return true
	return false


static func _overhead(k: LayoutKit) -> void:
	for e: Array in [["g1", W, -12.6], ["g2", N, 38.4], ["g4", E, -33.6], ["g3", W, -42.0], ["g5", W, -12.4], ["g6", E, -13.4], ["g8", E, -28.4], ["g9", O, 62.6], ["g10", O, 82.4], ["g11", O, 5.4], ["g12", W, -40.4], ["g13", E, -59.4],
			["g15", E, -59.4], ["g16", O, 36.4], ["g18", O, 21.4], ["g20", E, -51.6], ["g21", O, 83.2], ["g22", O, 54.4], ["g24", O, 63.4], ["g25", O, 77.4], ["g17", E, -90.4]]:
		k.climb(e[0], e[1], e[2], "trellis", 1.8, {"green": ["ivy_a", "vine_a"][int(e[2]) & 1]})
	k.climb("g19", W, -83.4, "ladder", 0.8)
	k.climb("g14", N, 20.4, "ladder", 0.8)
	k.beam("g2", "g5", -9.5, {"y": 7.2, "over": 0.35})
	k.beam("g4", "g9", -38.0, {"y": 6.95})
	k.beam("g3", "g14", 29.2, {"y": 7.2, "over": 0.35})
	k.beam("g4", "g15", 41.5, {"y": 6.9})
	k.beam("g9", "g20", 58.0, {"y": 7.2, "over": 0.35})
	k.beam("g15", "g20", -55.0, {"y": 7.2, "over": 0.35})
	k.beam("g16", "g22", -71.0, {"y": 7.2, "over": 0.35})
	k.beam("g19", "g24", -83.2, {"y": 9.95, "over": 0.35})
	k.beam("g10", "g21", 87.0, {"y": 6.9, "over": 0.35})
	# a trellis or a ladder at the far end of a beam, so that no low roof is a dead end
	k.way_up("g10", "g21", 87.0, "trellis", 1.6, {"beam": false, "y": 6.9, "green": "ivy_a"})
	k.way_up("g24", "g19", -83.2, "trellis", 1.6, {"beam": false, "y": 9.95, "green": "vine_a"})
	k.way_up("g11", "g12", -33.0, "trellis", 1.6, {"green": "vine_a"})
	k.way_up("g13", "g14", -52.4, "trellis", 1.6, {"green": "ivy_a"})
	k.way_up("g18", "g19", -89.4, "ladder", 0.8)
	k.way_up("g25", "g24", -84.6, "trellis", 1.6, {"green": "vine_a"})
	k.way_up("g7", "g6", -4.9, "ladder", 0.8)
	for e: Array in [["g8", W, -20.0, 6.6], ["g2", E, -6.0, 6.6], ["g14", O, 28.0, 6.6], ["g16", E, -76.0, 6.6], ["g24", W, -90.0, 6.6], ["g20", W, -52.0, 3.6]]:
		k.stub(e[0], e[1], e[2], e[3])


static func _cloth(k: LayoutKit) -> void:
	k.cross("g2", "g5", -6.5, "mid", [[G], [G]], {"y": 5.6})
	k.cross("g2", "g5", -12.5, "mid", [[G], [G, DAILY]], {"y": 5.8})
	k.cross("g4", "g9", -35.5, "mid", [[G], [Y, [1]]], {"y": 5.5})
	k.cross("g4", "g9", -41.5, "high", [[G], [G]])
	k.cross("g3", "g14", 32.0 - 3.0, "mid", [[G], [G]], {"y": 5.2})
	k.cross("g4", "g15", 39.0, "mid", [[G], [B, [2]]], {"y": 5.5})
	k.cross("g9", "g20", 55.0, "mid", [[G], [G]], {"y": 5.5})
	k.cross("g10", "g21", 90.0, "mid", [[G], [G]], {"y": 5.5})
	k.cross("g12", "g14", 21.5, "mid", [[G], [G]])
	k.cross("g15", "g20", -52.0, "mid", [[G], [G]], {"y": 5.5})
	k.cross("g16", "g22", -68.0, "mid", [[G], [G, DAILY]], {"y": 5.5})
	k.cross("g19", "g24", -84.0, "mid", [[G], [G]])
	# bare ropes, as good to swing on as the others
	for e: Array in [["g2", "g5", -4.6, 5.2], ["g4", "g9", -37.4, 4.6], ["g15", "g20", -54.2, 4.8], ["g16", "g22", -72.6, 5.0], ["g19", "g24", -86.6, 4.9]]:
		k.cross(e[0], e[1], e[2], "mid", [], {"y": e[3]})
	k.cross("g11", "g12", -36.0, "low", [[G]])
	k.cross("g12", "g3", -38.0, "low", [[B, [0, 1]]])
	k.cross("g13", "g14", -55.0, "low", [[G]])
	k.cross("g14", "g15", -55.0, "low", [[G, DAILY]])
	k.cross("g5", "g6", -9.0, "low", [[G]])
	k.cross("g6", "g7", -9.0, "low", [[Y, [1, 2]]])
	k.cross("g17", "g18", -87.0, "low", [[G]])
	k.cross("g18", "g19", -87.0, "low", [[G]])
	k.cross("g24", "g25", -87.0, "low", [[G]])
	k.roof_line("g2", "z", 41.5, [[G], [G]])
	k.roof_line("g3", "x", -38.0, [[G], [G]])
	k.roof_line("g5", "z", 58.0, [[G], [B, [1]]])
	k.roof_line("g9", "x", -38.5, [[G], [G, DAILY]])
	k.roof_line("g12", "z", 20.5, [[G], [G]])
	k.roof_line("g13", "x", -55.5, [[G], [G]])
	k.roof_line("g15", "z", 40.0, [[G], [Y, [0]]])
	k.roof_line("g18", "x", -87.0, [[G], [G]])
	k.roof_line("g21", "x", -56.0, [[G], [G]])
	k.roof_line("g22", "z", 58.0, [[G], [G]])
	k.roof_line("g25", "x", -87.0, [[G], [G, DAILY]])
	k.swing("g9", "g4", -36.0, 3.0)
	k.swing("g9", "g20", 55.4, 3.8)
	k.swing("g15", "g20", -57.8, 3.8)
	k.swing("g22", "g20", 58.0, 4.4)
	for e: Array in [["g2", E, -13.0], ["g8", W, -26.0], ["g12", O, 22.4], ["g14", O, 22.0], ["g16", E, -69.0], ["g19", E, -90.0], ["g24", W, -84.6], ["g21", O, 85.7], ["g6", O, 69.4], ["g19", O, 38.0]]:
		k.banner(e[0], e[1], e[2], 2.4)


static func _street_level(k: LayoutKit) -> void:
	for e: Array in [["g5", O, 60.4, 3.0], ["g2", E, -9.6, 0.0], ["g4", E, -39.5, 3.0], ["g9", W, -41.0, 2.8], ["g15", O, 43.4, 3.0], ["g14", O, 26.4, 0.0], ["g22", W, -68.0, 3.0], ["g7", O, 89.0, 3.0], ["g13", W, -53.4, 3.0], ["g25", O, 72.0, 3.0]]:
		if e[3] > 0.0:
			k.awning(e[0], e[1], e[2], e[3], {"striped": int(-e[2]) % 3 != 0})
	k.stall("b", 44.0, -47.2, 0.0)
	k.stall("cloth", 60.0, -46.0, 180.0)
	k.stall("c", 10.0, -46.8, 0.0)
	for e: Array in [["tree_oak", 74.0, -46.0, 0], ["bench", 71.4, -46.0, 90], ["bench", 76.6, -46.0, 90], ["lamp_post", 47.2, -45.0, 0], ["lamp_post", 52.0, -48.6, 0], ["lamp_post", 26.2, -45.0, 0], ["lamp_post", 47.2, -17.0, 0], ["lamp_post", 52.0, -64.0, 0], ["lamp_post", 47.2, -80.0, 0],
			["lamp_post", 79.4, -48.0, 0], ["lamp_post", 65.0, -16.8, 0], ["cypress", 26.6, -5.2, 0], ["cypress", 26.6, -9.4, 0], ["cypress", 80.0, -34.6, 0], ["cypress", 67.6, -35.4, 0], ["topiary", 52.2, -7.0, 0], ["topiary", 52.2, -11.0, 0], ["topiary", 46.8, -35.8, 0], ["topiary", 46.8, -39.0, 0],
			["pot_lemon", 47.0, -8.0, 0], ["pot_lemon", 47.0, -11.2, 0], ["pot_ivy", 52.0, -53.4, 0], ["pot_herb", 52.0, -57.0, 0], ["pot_lemon", 18.6, -29.2, 0], ["pot_lemon", 22.4, -29.2, 0], ["cart", 48.6, -63.6, 20], ["cart", 28.4, -47.6, 80], ["crate", 65.2, -45.0, 10], ["crate", 65.0, -44.0, -8],
			["basket", 64.6, -46.6, 0], ["barrel", 32.4, -52.0, 0], ["barrel", 32.4, -52.9, 0], ["crate", 17.4, -52.0, 0], ["crate", 17.2, -53.0, 24], ["bench", 33.0, -62.6, 0], ["tree_olive", 49.8, -80.2, 0], ["planter", 17.0, -47.8, 0], ["planter", 86.0, -47.8, 0]]:
		k.prop(e[0], e[1], e[2], e[4] if e.size() > 4 else 0.0, e[3])
	for e: Array in [["g3", "vat", 2.8, 3.0, 0, G], ["g9", "vat", 3.6, 2.6, 0, Y], ["g9", "vat", -3.6, 2.6, 0, B], ["g15", "vat", -4.0, 3.4, 0, G], ["g25", "vat", 3.0, 2.6, 0, G]]:
		k.on_roof(e[0], e[1], e[2], e[3], e[4], {"dye": e[5]})
	for e: Array in [["g2", "planter", 1.6, -4.4, 0], ["g2", "pot_lemon", -3.4, 4.2, 0], ["g3", "pot_herb", -3.4, 3.6, 0], ["g5", "planter", -3.2, 3.8, 0], ["g5", "crate", 4.0, -3.8, 0], ["g12", "pot_lemon", 2.4, 4.6, 0], ["g12", "pot_ivy", -2.4, 4.6, 0], ["g13", "planter", 3.0, 4.2, 0],
			["g13", "crate", -4.0, -4.2, 0], ["g15", "crate", 4.4, 4.0, 14], ["g18", "planter", 3.0, 3.6, 0], ["g19", "pot_lemon", 4.4, 3.8, 0], ["g19", "pot_lemon", -4.4, 3.8, 0], ["g21", "planter", 2.0, 4.6, 0], ["g21", "crate", -3.6, -4.6, 0], ["g22", "pot_ivy", -3.8, 4.2, 0], ["g22", "crate", 3.6, -4.2, 0],
			["g25", "crate", -3.8, -3.2, 0], ["g1", "pot_broken", 1.0, -2.6, 0], ["g4", "pot_herb", 0.1, -2.0, 0], ["g8", "pot_broken", 2.0, 1.0, 0]]:
		k.on_roof(e[0], e[1], e[2], e[3], e[4])
	for e: Array in [["g2", E, -7.6], ["g8", W, -23.0], ["g14", O, 25.8], ["g15", O, 38.6], ["g16", E, -74.0], ["g24", W, -88.4], ["g12", O, 19.0], ["g9", N, 61.6]]:
		var p := k.on_wall(e[0], e[1], e[2], 2.9)
		k.prop("lantern", p.x, p.z, p.y, e[1] * 90.0)
	k.ground(66, -50, 82, -42, "gravel")
	for e: Array in [[67.4, -43.0], [80.4, -43.0], [80.6, -49.8]]:
		k.prop("topiary", e[0], e[1], 0.0, 0.0, {"scale": 1.2})
	for e: Array in [["pergola", 3.2, -2.6], ["planter", -2.4, 4.2], ["planter", 1.6, 4.2], ["bench", 3.2, -2.6], ["pot_ivy", 4.6, 0.6]]:
		k.on_roof("g19", e[0], e[1], e[2])


## A small thing no job points to: a beekeeper's roof with one hive for each quarter.
static func _bee_roof(k: LayoutKit) -> void:
	var dyes := [Dye.YELLOW, Dye.RED, Dye.BLUE, Dye.GREEN]
	for i in 4:
		k.on_roof("g21", "hive", -3.0 + i * 1.5, -5.0, 0.0, {"dye": dyes[i]})
		k.d.life.append({"kind": "bee", "at": Vector3(84.0 + i * 1.5, 10.4, -60.5), "n": 7, "wide": 0.8})
	for e: Array in [["planter", 3.9, -2.2, 90], ["planter", 3.9, 0.4, 90], ["pot_lemon", 3.9, -4.4, 0], ["bench", -3.9, -1.6, 90], ["basket", -3.8, 0.0, 0]]:
		k.on_roof("g21", e[0], e[1], e[2], e[3])
	k.d.secrets.append("bee_roof")
	k.marker("bee_roof", Vector3(86.0, 9.6, -57.0), PI)
	k.d.perches.append(Vector3(86.0, 9.6, -57.0))


## Bees and butterflies over whatever is in flower.
static func _flowers(k: LayoutKit) -> void:
	var n := 0
	for p: Dictionary in k.d.props:
		if p.kind in ["planter", "lavender", "clover", "tree_lemon", "pot_lemon"]:
			n += 1
			if p.kind != "planter" and n % 3 != 0:
				continue
			k.d.life.append({"kind": "butterfly" if n % 2 == 0 else "bee", "at": p.pos + Vector3(0, 0.75, 0), "n": 2, "wide": 1.1})


static func _people(k: LayoutKit) -> void:
	k.street([Vector2(49.5, 0), Vector2(49.5, -94)], 5.5)
	k.street([Vector2(0, -46.4), Vector2(72, -46.4), Vector2(94, -46.4)], 5.0)
	k.street([Vector2(26, 0), Vector2(26, -46.4)], 2.8)
	k.street([Vector2(26, -16), Vector2(49.5, -16.6)], 2.0)
	k.street([Vector2(0, -26.6), Vector2(26, -26.6)], 3.0)
	k.street([Vector2(37.5, -16.4), Vector2(37.5, -20), Vector2(37.5, -24.5), Vector2(49.5, -24.5)], 1.8)
	k.street([Vector2(49.5, -16.2), Vector2(65, -16.4), Vector2(94, -16.2)], 2.4)
	k.street([Vector2(65, 0), Vector2(65, -16.4), Vector2(64.2, -32.8), Vector2(66, -46.4)], 2.4)
	k.street([Vector2(79, 0), Vector2(79.4, -16.2), Vector2(79.4, -19.8), Vector2(68, -20.8), Vector2(68, -24), Vector2(64.4, -24)], 1.8)
	k.street([Vector2(49.5, -32), Vector2(64.2, -32.4)], 2.0)
	k.street([Vector2(79, -33.6), Vector2(66, -34), Vector2(66, -46)], 1.8)
	k.street([Vector2(79, -33.6), Vector2(79, -46.4)], 2.2)
	k.street([Vector2(15, -26.6), Vector2(15, -46.4)], 2.6)
	k.street([Vector2(17, -46.4), Vector2(17, -62.4)], 2.6)
	k.street([Vector2(32, -46.4), Vector2(32, -62.4)], 2.6)
	k.street([Vector2(0, -62.5), Vector2(49.5, -63)], 2.0)
	k.street([Vector2(14.5, -62.5), Vector2(14.5, -69), Vector2(17.6, -73.6), Vector2(18, -81.4)], 1.8)
	k.street([Vector2(0, -71.5), Vector2(9.0, -72.6), Vector2(17.6, -73.6), Vector2(33.4, -72.6)], 1.6)
	k.street([Vector2(33.4, -63), Vector2(33.4, -80.2)], 2.0)
	k.street([Vector2(0, -81.6), Vector2(18, -81.4), Vector2(33.4, -80.4), Vector2(49.5, -80)], 2.0)
	k.street([Vector2(18, -81.4), Vector2(18, -94)], 2.4)
	k.street([Vector2(33.2, -80.4), Vector2(33, -94)], 2.4)
	k.street([Vector2(49.5, -63), Vector2(65.0, -63), Vector2(65.0, -52), Vector2(65.4, -46.4)], 1.7)
	k.street([Vector2(49.5, -79.8), Vector2(65.4, -80.6), Vector2(65.4, -63)], 2.0)
	k.street([Vector2(74, -46.4), Vector2(74, -81.4)], 1.8)
	k.street([Vector2(65.4, -70.5), Vector2(69, -70.5), Vector2(69, -78), Vector2(74, -78)], 1.6)
	k.street([Vector2(65.4, -80.6), Vector2(67, -81.4), Vector2(82, -81), Vector2(82.4, -64.4), Vector2(94, -64.4)], 1.8)
	k.street([Vector2(67, -81.4), Vector2(67, -94)], 2.2)
	k.street([Vector2(81, -81), Vector2(81, -94)], 2.2)
	for e: Array in [[49.0, -20.0, 3], [56.0, -47.6, 3], [36.0, -47.0, 3], [70.0, -48.6, 4], [49.8, -72.0, 3], [8.0, -27.4, 3], [35.0, -26.4, 3], [26.0, -75.6, 3], [70.4, -16.6, 3]]:
		k.spot("group", Vector3(e[0], 0, e[1]), 0.0, {"count": e[2]})
	for e: Array in [[71.4, -46.0, PI * 0.5], [76.6, -46.0, -PI * 0.5], [33.0, -62.6, 0.0]]:
		k.spot("sit", Vector3(e[0], 0, e[1]), e[2])
	for e: Array in [[48.0, -13.0], [31.0, -47.0], [51.0, -86.0], [74.0, -60.0]]:
		k.spot("sweep", Vector3(e[0], 0, e[1]))
	k.patrol([Vector2(49.5, -6), Vector2(49.5, -30), Vector2(49.5, -46)])
	k.patrol([Vector2(6, -46.4), Vector2(32, -46.4), Vector2(32, -60)])
	k.patrol([Vector2(74, -50), Vector2(74, -62), Vector2(74, -78), Vector2(69, -78), Vector2(65.4, -70.5)])
	k.patrol([Vector2(49.5, -64), Vector2(49.5, -90), Vector2(33.4, -80.4)])
	k.flow(Vector2(49.5, -2), Vector2(49.5, -92), 3.0)
	k.flow(Vector2(2, -46.4), Vector2(92, -46.4), 3.0)
	k.flow(Vector2(26, -2), Vector2(18, -92))
	k.perch("green_tower", "g19")
	k.perch("green_roof", "g2", 0, -2.6)
	k.perch("green_lookout", "g21")
	k.marker("green_start", Vector3(49.5, 0, -6), 0.0)
	k.marker("green_garden", Vector3(36.0, 0, -23.4), 0.0)
	k.marker("green_wild", Vector3(16.8, 0, -72.6), 0.0)
	k.marker("green_edge", Vector3(49.5, 0, -90), 0.0)
	k.marker("home_green", Vector3(32.5, 6.4, -40.6), 0.0)


# --- washing days

## Day 1, watering day: barrels and cans at every gate.
static func _watering_day(k: LayoutKit) -> void:
	for e: Array in [[66.4, -48.8], [66.4, -49.6], [47.0, -20.4], [47.0, -21.2], [82.2, -76.4], [51.9, -78.4]]:
		k.prop("barrel", e[0], e[1])
	k.prop("cart", 51.6, -66.2, 0.0, 4.0)
	k.cross("g19", "g24", -89.0, "mid", [[G], [Y, [0]]])


## Day 2, pruning day: carts and baskets of cuttings, a gardener's blue washing.
static func _pruning_day(k: LayoutKit) -> void:
	k.prop("cart", 47.6, -21.0, 0.0, 3.0)
	k.prop("cart", 51.6, -78.0, 0.0, -5.0)
	for e: Array in [[66.4, -49.2], [47.2, -23.0], [51.8, -66.0], [30.6, -74.0]]:
		k.prop("basket", e[0], e[1])
		k.prop("sack", e[0] + 0.1, e[1] - 0.9)
	k.cross("g16", "g22", -74.0, "mid", [[B, [1]], [G]], {"y": 5.5})


## Day 3, the lamp feast: benches out in the wide lane, lanterns up, bright cloth across.
static func _feast_day(k: LayoutKit) -> void:
	for z: float in [-20.6, -66.4, -78.0]:
		k.prop("bench", 52.0, z, 0.0, 90.0)
		k.prop("pot_lemon", 52.0, z - 1.4)
	for e: Array in [["g5", W, -8.0], ["g8", W, -28.6], ["g22", W, -74.6], ["g9", W, -36.0]]:
		var p := k.on_wall(e[0], e[1], e[2], 2.9)
		k.prop("lantern", p.x, p.z, p.y, e[1] * 90.0)
	k.cross("g16", "g22", -74.0, "mid", [[Y, [2]], [R, [2]]], {"y": 5.5})
