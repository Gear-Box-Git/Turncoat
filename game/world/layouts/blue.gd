extends RefCounted
## The harbour. Warehouses and net lofts stepping down to the quay, ships and a
## dyers' barge alongside the piers, cranes and masts to climb, the light and its mole. x -92..-4, z -92..-4; waves.

const Y := Dye.YELLOW
const R := Dye.RED
const B := Dye.BLUE
const O := LayoutKit.S
const E := LayoutKit.E
const N := LayoutKit.N
const W := LayoutKit.W
const DAILY := [0, 1, 2]


static func data() -> Dictionary:
	var k := LayoutKit.new(Quarter.BLUE)
	_houses(k)
	k.d.boxes = []
	k.d.ramps = []
	_harbour(k)
	_light(k)
	_mole(k)
	_boats(k)
	_quay_gear(k)
	StreetLife.blue(k)
	_overhead(k)
	_cloth(k)
	_street_level(k)
	_people(k)
	_gull_nest(k)
	RoofLife.fill(k, [
		[["crate", 0.0, 0.0, 8], ["sack", -0.9, 0.15, 30], ["rope_coil", 0.0, 0.0, 0, 0.8]],
		[["barrel", 0.1, 0.1, 0], ["fish_crate", -0.9, 0.2, 5], ["fish_crate", -0.85, 0.2, 14, 0.22]],
		[["chair", 0.0, -0.1, 200], ["basket_cloth", -0.75, 0.2, 0], ["pot_herb", 0.25, -0.95, 0]],
		[["rope_coil", 0.0, 0.0, 0], ["rope_coil", 0.05, 0.05, 40, 0.18], ["sack", 0.1, -0.85, 0], ["sack", -0.7, 0.2, 70]],
	], 41)
	_day(k, 0, _fish_day)
	_day(k, 1, _net_day)
	_day(k, 2, _cargo_day)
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
	# quay front
	k.house("b1", -58, -14, -47, -4, 3, "gable_x", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0}]})
	k.house("b2", -58, -29, -46, -18, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("b3", -58, -43, -47, -33, 3, "gable_z", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": N, "at": 0.0}]})
	k.house("b4", -58, -62, -46, -51, 2, "gable_z", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0, "kind": "b"}], "shutters": false})
	k.house("b5", -58, -77, -47, -66, 3, "flat", {"parapet": 0.7, "doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("b6", -58, -92, -46, -81, 2, "gable_x", {"doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	# middle row
	k.house("b7", -43, -15, -32, -4, 2, "flat", {"bare": [[O, -36, -32]], "doors": [{"side": E, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0}]})
	k.house("b8", -42, -28, -32, -19, 3, "gable_z", {"doors": [{"side": E, "at": 0.0}]})
	k.house("b9", -43, -43, -32, -32, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": E, "at": 0.0}, {"side": N, "at": 0.0, "kind": "b"}]})
	k.house("b10", -42, -61, -32, -51, 3, "gable_x", {"doors": [{"side": E, "at": 0.0}, {"side": O, "at": 0.0}]})
	k.house("b11", -43, -76, -32, -65, 2, "flat", {"doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("b12", -42, -92, -32, -80, 3, "gable_z", {"doors": [{"side": E, "at": 0.0}]})
	# towards the gardens
	k.house("b13", -25, -40, -15, -29, 3, "gable_z", {"doors": [{"side": W, "at": 0.0}, {"side": O, "at": 0.0}]})
	k.house("b14", -11, -41, -4, -29, 2, "flat", {"doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("b15", -25, -61, -14, -51, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": O, "at": 0.0, "kind": "b"}]})
	k.house("b16", -10.5, -62, -4, -51, 3, "gable_z", {"doors": [{"side": E, "at": 0.0}]})
	k.house("b17", -25, -76, -15, -65, 3, "gable_x", {"doors": [{"side": W, "at": 0.0}]})
	k.house("b18", -11, -76, -4, -66, 2, "flat", {"doors": [{"side": E, "at": 0.0}]})
	k.house("b19", -25, -92, -14, -80, 2, "gable_x", {"doors": [{"side": N, "at": 0.0}, {"side": O, "at": 0.0}]})
	k.house("b20", -10, -92, -4, -80, 3, "flat", {"doors": [{"side": E, "at": 0.0}]})
	# harbour light at the end of the quay
	k.house("light", -65.4, -91.4, -60.4, -86.4, 5, "flat", {"parapet": 0.9, "win": "c", "tint": "eceae0", "shutters": false, "chimneys": [], "doors": [{"side": O, "at": 0.0}]})


static func _harbour(k: LayoutKit) -> void:
	k.ground(-97, -97, -68, -4, "water")
	k.ground(-68, -96, -58, -4, "quay")
	k.ground(-96, -4, -68, 0, "quay")
	# piers run west; yaw 90 points a unit's -z at -x
	k.prop("pier", -68, -20, 0.02, 90.0, {"n": 10})
	k.prop("pier", -68, -47, 0.02, 90.0, {"n": 11})
	k.prop("pier", -68, -74, 0.02, 90.0, {"n": 9})
	k.prop("ship", -79.5, -24.2, -0.4, 90.0)
	k.prop("ship", -80.5, -51.2, -0.4, -90.0)
	k.prop("ship", -78.5, -69.8, -0.4, 90.0)
	for e: Array in [[-71, -31.5, 80], [-73, -35.4, 95], [-71.2, -58, 170], [-74.5, -80, 70], [-72.0, -84.5, 100], [-71.5, -12.0, 90]]:
		k.prop("rowboat", e[0], e[1], -1.15, e[2])
	k.prop("crane", -65.2, -33.0, 0.0, -90.0)
	k.prop("crane", -65.2, -61.0, 0.0, -90.0)
	k.prop("mast", -64.8, -11.0)
	k.prop("mast", -64.8, -47.5)
	k.prop("mast", -64.8, -80.0)
	for z: float in [-8.0, -16.5, -23.5, -40.0, -52.5, -56.5, -67.0, -78.5]:
		k.prop("bollard", -67.2, z)


## The lantern room of the harbour light: an open gallery on four posts, the
## lamp above it under a stepped blue cap. The middle stays free to stand in.
static func _light(k: LayoutKit) -> void:
	var c := Vector3(-62.9, CityBuilding.height(k.by_id["light"]), -88.9)
	for x: float in [-1.75, 1.75]:
		for z: float in [-1.75, 1.75]:
			_box(k, c + Vector3(x, 1.3, z), Vector3(0.36, 2.6, 0.36), CityShell.STONE, "e8e4d8", &"stone")
	_box(k, c + Vector3(0, 2.72, 0), Vector3(4.5, 0.24, 4.5), CityShell.STONE, "e8e4d8", &"stone")
	_box(k, c + Vector3(0, 3.0, 0), Vector3(2.7, 0.32, 2.7), CityShell.STONE, "d8d6cc", &"stone")
	_box(k, c + Vector3(0, 4.0, 0), Vector3(1.3, 1.5, 1.3), CityShell.LAMP, "fff0c8", &"metal")
	for x: float in [-1.05, 1.05]:
		for z: float in [-1.05, 1.05]:
			_box(k, c + Vector3(x, 4.0, z), Vector3(0.12, 1.7, 0.12), CityShell.IRON, "50606c", &"metal")
	for e: Array in [[4.97, 3.0, 0.24], [5.24, 2.3, 0.3], [5.56, 1.5, 0.34], [5.88, 0.7, 0.3]]:
		_box(k, c + Vector3(0, e[0], 0), Vector3(e[1], e[2], e[1]), CityShell.PAINT, "2c5fa6", &"metal")
	k.prop("vane_fish", c.x, c.z, c.y + 6.02)
	for i in 4: # glazing bars of the lamp room
		var out := LayoutKit.normal(i) * 0.67
		var along := Vector3(out.z, 0, out.x) / 0.67
		_box(k, c + Vector3(0, 4.0, 0) + out, Vector3(0.05, 1.5, 0.05), CityShell.IRON, "50606c", &"metal")
		for y: float in [3.62, 4.38]:
			_box(k, c + Vector3(0, y, 0) + out, Vector3(0.05, 0.05, 0.05) + along.abs() * 1.3, CityShell.IRON, "50606c", &"metal")


## The mole that shelters the harbour, with a beacon at its end.
static func _mole(k: LayoutKit) -> void:
	_box(k, Vector3(-79.0, -1.6, -91.4), Vector3(22.4, 3.7, 2.8), CityShell.FLAGS, "c4c4ba", &"stone")
	_box(k, Vector3(-79.0, 0.5, -92.6), Vector3(22.4, 0.7, 0.45), CityShell.STONE, "dcd8cc", &"stone")
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 26: # loose rock along the foot
		var side := 1.0 if i % 3 != 0 else -1.0
		_box(k, Vector3(-69.6 - i * 0.82, -1.5 + r.randf_range(-0.15, 0.2), -91.4 + side * r.randf_range(1.7, 2.3)), Vector3(r.randf_range(0.8, 1.5), 0.9, r.randf_range(0.8, 1.3)),
			CityShell.STONE, ["b4b2a8", "a4a49c", "c2beb0"][i % 3], &"stone", r.randf() * 90.0)
	# the quay runs on north past the edge of the map
	_box(k, Vector3(-63.0, -1.55, -396.0), Vector3(10.0, 3.0, 600.0), CityShell.FLAGS, "d8d6d0", &"stone")
	var b := Vector3(-88.8, 0.25, -91.6)
	_box(k, b + Vector3(0, 0.4, 0), Vector3(1.9, 0.8, 1.9), CityShell.STONE, "e0dccf", &"stone")
	_box(k, b + Vector3(0, 1.9, 0), Vector3(1.1, 2.2, 1.1), CityShell.PLASTER, "e8e4d8", &"stone")
	_box(k, b + Vector3(0, 3.1, 0), Vector3(1.5, 0.2, 1.5), CityShell.STONE, "e0dccf", &"stone")
	_box(k, b + Vector3(0, 3.55, 0), Vector3(0.6, 0.7, 0.6), CityShell.LAMP, "fff0c8", &"metal")
	_box(k, b + Vector3(0, 4.0, 0), Vector3(1.0, 0.2, 1.0), CityShell.PAINT, "2c5fa6", &"metal")
	k.marker("mole_end", Vector3(-86.6, 0.25, -91.0), PI * 0.5)
	for x: float in [-72.0, -80.0]:
		k.prop("bollard", x, -90.4, 0.25)


## The dyers' barge, a sailors' wash line on the near ship, and ships at anchor.
static func _boats(k: LayoutKit) -> void:
	var m := Vector3(-75.0, -0.6, -40.6) # middle of the deck
	_box(k, m + Vector3(0, -0.7, 0), Vector3(11.0, 1.4, 4.4), CityShell.PLANK, "8a7460")
	for z: float in [-2.16, 2.16]:
		_box(k, m + Vector3(0, 0.02, z), Vector3(11.3, 0.34, 0.16), CityShell.PAINT, "2c5fa6")
	_box(k, m + Vector3(-5.6, 0.02, 0), Vector3(0.16, 0.34, 4.4), CityShell.PAINT, "2c5fa6")
	k.d.ramps.append({"a": Vector3(-67.7, 0.08, -40.6), "b": Vector3(-70.4, -0.58, -40.6), "w": 1.3})
	for x: float in [-79.4, -72.2]:
		k.prop("pole", x, -39.6, m.y, 0.0, {"h": 3.1, "solid": true})
	k.line(Vector3(-79.4, 2.25, -39.6), Vector3(-72.2, 2.25, -39.6), [[B, DAILY], [B], [Y, [1]]], {"w": 2.1, "h": 2.1})
	k.prop("vat", -78.6, -41.7, m.y, 0.0, {"dye": B})
	k.prop("vat", -76.4, -41.7, m.y, 0.0, {"dye": B})
	k.prop("basket_cloth", -74.8, -41.8, m.y)
	k.prop("rope_coil", -71.0, -42.0, m.y)
	k.marker("barge", Vector3(-73.4, -0.6, -41.0), PI * 0.5)
	# washing between the masts of the ship nearest the square
	for x: float in [-81.9, -76.7]:
		k.d.spars.append({"a": Vector3(x, 2.3, -25.0), "b": Vector3(x, 2.3, -23.4)})
	k.line(Vector3(-81.9, 2.3, -24.2), Vector3(-76.7, 2.3, -24.2), [[B], [R, [0, 2]]], {"w": 1.9, "h": 1.9})
	k.prop("ship_out", -128.0, -58.0, -0.6, 30.0)
	k.prop("ship_out", -152.0, -22.0, -0.6, 65.0)
	k.prop("ship_out", -120.0, -104.0, -0.6, 140.0)
	for e: Array in [[-86.0, -34.5, 20], [-90.0, -61.0, 130], [-83.0, -82.5, 60], [-90.5, -11.0, 100], [-78.0, -8.5, 75]]:
		k.prop("rowboat", e[0], e[1], -1.15, e[2])
	for e: Array in [[-84.0, -40.0], [-91.0, -26.0], [-86.0, -64.0], [-91.0, -83.0]]: # mooring buoys
		_box(k, Vector3(e[0], -1.35, e[1]), Vector3(0.7, 0.6, 0.7), CityShell.PAINT, "c8402c", &"wood", 20.0)
		_box(k, Vector3(e[0], -0.85, e[1]), Vector3(0.12, 0.6, 0.12), CityShell.IRON, "50606c", &"metal")


## Nets drying on racks whose top rail can be walked, and loads on the loft hoists.
static func _quay_gear(k: LayoutKit) -> void:
	for e: Array in [[-30.4, -25.4], [-71.6, -66.4]]:
		var a: float = e[0]
		var b: float = e[1]
		for z: float in [a, b]:
			k.prop("pole", -66.0, z, 0.0, 0.0, {"h": 2.9, "solid": true})
		k.d.beams.append({"a": Vector3(-66.0, 2.95, a - 0.4), "b": Vector3(-66.0, 2.95, b + 0.4)})
		k.d.climbs.append({"kind": "net", "pos": Vector3(-65.85, 0.55, (a + b) * 0.5), "side": E, "size": Vector2(b - a - 0.5, 2.3), "green": ""})
	for e: Array in [[-59.6, -7.0, 6.45], [-59.6, -73.0, 6.45]]:
		k.d.life.append({"kind": "hoist", "at": Vector3(e[0], e[2], e[1])})
		k.d.life.append({"kind": "gull", "at": Vector3(e[0] + 0.3, e[2] + 0.35, e[1])})
	# a galley fire on the ship nearest the square, and one far out
	_box(k, Vector3(-73.4, 1.9, -24.2), Vector3(0.18, 0.7, 0.18), CityShell.IRON, "3a3a3c", &"stone")
	k.d.life.append({"kind": "smoke", "at": Vector3(-73.4, 2.3, -24.2)})
	for e: Array in [[-66.0, -28.0], [-66.0, -69.0]]:
		for i in 7:
			k.d.life.append({"kind": "drip", "at": Vector3(e[0] + 0.16, 0.56, e[1] - 1.8 + i * 0.6), "fall": 0.55})
	# gulls wait wherever there is a view of the fish
	for z: float in [-8.0, -16.5, -40.0, -52.5, -67.0, -78.5]:
		k.d.life.append({"kind": "gull", "at": Vector3(-67.2, 0.64, z)})
	for e: Array in [[-73.0, -20.0], [-81.0, -20.0], [-77.0, -47.0], [-87.0, -47.0], [-75.0, -74.0], [-83.0, -74.0]]:
		for s: float in [-1.12, 1.12]:
			k.d.life.append({"kind": "gull", "at": Vector3(e[0], 0.48, e[1] + s)})
	for e: Array in [["b1", -5.2, 0.0], ["b1", 5.0, 0.0], ["b3", 0.0, -4.6], ["b4", 0.0, 5.0], ["b6", -5.0, 0.0], ["b8", 0.0, -4.0], ["b10", 4.6, 0.0], ["b12", 0.0, 5.4], ["b13", 0.0, 5.0], ["b17", -4.6, 0.0]]:
		var b: Dictionary = k.by_id[e[0]]
		k.d.life.append({"kind": "gull", "at": b.pos + Vector3(e[1], CityBuilding.ridge_height(b) + 0.1, e[2])})


## A small thing no job points to: up the seaward mast of the southern ship, a gull has
## collected one egg of every quarter's colour.
static func _gull_nest(k: LayoutKit) -> void:
	k.d.climbs.append({"kind": "net", "pos": Vector3(-83.22, -0.4, -24.2), "side": W, "size": Vector2(1.5, 10.0), "green": ""})
	k.prop("nest", -81.72, -23.8, 9.6, 0.0, {"scale": 1.35})
	k.d.life.append({"kind": "gull", "at": Vector3(-82.1, 10.1, -23.42)})
	k.d.secrets.append("gull_nest")
	k.marker("gull_nest", Vector3(-82.5, 9.6, -24.4), PI * 0.5)
	k.d.perches.append(Vector3(-82.5, 9.6, -24.4))


static func _overhead(k: LayoutKit) -> void:
	k.climb("b2", W, -27.6, "net", 2.2)
	k.climb("b2", E, -20.0, "ladder", 0.8)
	k.climb("b4", W, -60.2, "net", 2.2)
	k.climb("b5", W, -67.8, "net", 2.2)
	k.climb("b7", E, -13.8, "ladder", 0.8)
	k.climb("b9", E, -41.8, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("b10", O, -41.0, "ladder", 0.8)
	k.climb("b11", W, -66.4, "ladder", 0.8)
	k.climb("b14", W, -39.8, "ladder", 0.8)
	k.climb("b15", W, -59.6, "net", 2.2)
	k.climb("b18", O, -9.8, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("b19", W, -90.6, "ladder", 0.8)
	k.climb("light", E, -88.9, "ladder", 0.8)
	k.climb("b3", W, -34.2, "ladder", 0.8)
	k.climb("b20", W, -81.4, "ladder", 0.8)
	# over the wide streets
	k.beam("b3", "b4", -56.8, {"y": 6.85})
	k.beam("b9", "b10", -37.0, {"y": 7.2, "over": 0.35})
	k.beam("b13", "b15", -20.0, {"y": 7.2, "over": 0.35})
	k.beam("b7", "b1", -9.0, {"y": 7.2, "over": 0.35})
	k.beam("b10", "b15", -56.0, {"y": 7.2, "over": 0.35})
	k.beam("b11", "b17", -70.0, {"y": 7.2, "over": 0.35})
	# rope and ladders at the far end of a beam, so that no low roof is a dead end
	k.way_up("b4", "b3", -56.8, "net", 1.6, {"beam": false, "y": 6.85})
	k.way_up("b15", "b13", -20.0, "net", 1.6, {"beam": false, "y": 7.2})
	k.way_up("b7", "b1", -9.0, "ladder", 0.8, {"beam": false, "y": 7.2})
	k.way_up("b15", "b10", -56.0, "net", 1.6, {"beam": false, "y": 7.2})
	k.way_up("b11", "b17", -70.0, "net", 1.6, {"beam": false, "y": 7.2})
	k.way_up("b14", "b13", -31.5, "net")
	k.way_up("b18", "b17", -73.4, "ladder", 0.8)
	# spars between the masts, cranes and roofs
	k.d.beams.append({"a": Vector3(-57.6, 7.2, -23), "b": Vector3(-65.2, 7.1, -32.6)})
	k.d.beams.append({"a": Vector3(-57.8, 6.9, -56), "b": Vector3(-65.0, 7.1, -60.6)})
	for e: Array in [["b1", W, -7.0, 6.6], ["b3", W, -40.0, 6.6], ["b5", W, -73.0, 6.6], ["b8", E, -21.0, 6.6], ["b13", W, -31.0, 6.6], ["b17", W, -67.0, 6.6], ["b6", W, -84.0, 3.6], ["b16", E, -54.0, 6.6], ["b4", O, -47.4, 3.6]]:
		k.stub(e[0], e[1], e[2], e[3], 2.0)


static func _cloth(k: LayoutKit) -> void:
	k.cross("b3", "b4", -55.0, "mid", [[B], [B]], {"y": 5.6})
	k.cross("b9", "b10", -34.5, "mid", [[B], [B, DAILY]], {"y": 5.6})
	k.cross("b13", "b15", -22.5, "mid", [[B], [B]], {"y": 5.6})
	k.cross("b13", "b15", -17.5, "mid", [[B]], {"y": 5.8})
	k.cross("b14", "b16", -7.0, "mid", [[B], [Y, [1]]], {"y": 5.6})
	k.cross("b7", "b8", -37.0, "low", [[B]])
	k.cross("b1", "b2", -52.0, "low", [[B, DAILY]])
	k.cross("b2", "b3", -52.0, "low", [[B]])
	k.cross("b8", "b9", -37.0, "low", [[R, [2]]])
	k.cross("b2", "b8", -24.0, "low", [[B]])
	k.cross("b4", "b10", -56.0, "low", [[B]])
	k.cross("b5", "b11", -71.0, "low", [[B, DAILY]])
	k.cross("b13", "b14", -35.0, "low", [[B]])
	k.cross("b15", "b16", -56.0, "low", [[R, [0, 1]]])
	k.cross("b17", "b18", -71.0, "low", [[B]])
	k.cross("b19", "b20", -86.0, "low", [[B]])
	k.cross("b10", "b15", -53.5, "mid", [[B], [B]])
	k.cross("b11", "b17", -73.5, "mid", [[B], [B]])
	k.cross("b12", "b19", -86.0, "mid", [[B], [B]])
	# bare ropes, as good to swing on as the others
	for e: Array in [["b10", "b15", -52.0, 4.6], ["b11", "b17", -66.0, 5.2], ["b12", "b19", -88.2, 4.9], ["b3", "b4", -49.6, 5.0]]:
		k.cross(e[0], e[1], e[2], "mid", [], {"y": e[3]})
	k.cross("b9", "b13", -36.5, "mid", [[B], [B, DAILY]])
	# out over the quay to the masts
	k.line(Vector3(-57.6, 9.2, -10.0), Vector3(-64.6, 8.8, -11.0), [[B], [B]])
	k.line(Vector3(-57.6, 9.0, -42.0), Vector3(-64.6, 8.8, -47.5), [[B], [B, DAILY]])
	k.line(Vector3(-57.6, 9.0, -76.0), Vector3(-64.6, 8.8, -80.0), [[B], [B]])
	k.roof_line("b2", "x", -24.0, [[B], [B], [B, DAILY]])
	k.roof_line("b5", "x", -72.0, [[B], [B]])
	k.roof_line("b7", "z", -37.5, [[B], [B]])
	k.roof_line("b9", "x", -38.0, [[B], [Y, [0, 2]]])
	k.roof_line("b11", "z", -37.5, [[B], [B]])
	k.roof_line("b14", "z", -7.5, [[B], [B]])
	k.roof_line("b15", "x", -56.0, [[B], [R, [1]]])
	k.roof_line("b18", "z", -7.5, [[B], [B]])
	k.swing("b10", "b9", -40.0, 3.6)
	k.swing("b13", "b9", -35.0, 4.4)
	k.swing("b10", "b9", -34.2, 3.2)
	k.banner("b1", W, -11.0, 2.4)
	k.banner("b3", W, -37.0, 2.4)
	k.banner("b5", W, -71.0, 2.6, B, DAILY)
	k.banner("light", O, -62.9, 2.4)
	k.banner("b8", E, -25.0, 2.4)
	k.banner("b10", E, -58.0, 2.4)
	k.banner("b13", W, -37.0, 2.4)
	k.banner("b16", E, -58.0, 2.4)
	k.banner("b12", E, -83.0, 2.4)
	k.banner("b20", E, -88.0, 2.4)
	k.banner("b17", E, -68.0, 2.2)


static func _street_level(k: LayoutKit) -> void:
	for e: Array in [["b1", W, -5.8, 0.0], ["b2", W, -20.6, 3.4], ["b4", W, -54.0, 3.4], ["b5", W, -75.0, 3.0], ["b7", E, -6.4, 3.0], ["b9", N, -40.6, 3.2], ["b10", O, -34.6, 3.0], ["b15", O, -22.6, 3.0], ["b14", E, -32.0, 3.2],
			["b17", W, -74.0, 3.0], ["b13", O, -22.6, 2.8]]:
		if e[3] > 0.0:
			k.awning(e[0], e[1], e[2], e[3], {"striped": int(-e[2]) % 3 != 0})
	k.stall("b", -45.0, -46.6, 0.0)
	k.stall("cloth", -20.0, -46.2, 0.0)
	k.stall("a", -28.6, -34.0, 90.0)
	k.stall("cloth", -60.8, -48.5, -90.0)
	for e: Array in [["fish_crate", -63.0, -19.0, 0], ["fish_crate", -63.0, -19.9, 8], ["fish_crate", -62.2, -19.4, 90], ["fish_crate", -61.6, -52.0, 0], ["fish_crate", -61.4, -53.0, 14], ["fish_crate", -60.4, -31.2, 80],
			["rope_coil", -66.0, -18.0, 0], ["rope_coil", -66.2, -45.0, 0], ["rope_coil", -66.0, -72.0, 0], ["rope_coil", -63.4, -36.0, 0], ["rope_coil", -61.2, -64.0, 0], ["barrel", -59.0, -30.6, 0], ["barrel", -59.0, -31.5, 0], ["barrel", -60.0, -31.0, 0],
			["barrel", -59.2, -64.6, 0], ["barrel", -60.0, -64.0, 0], ["crate", -59.4, -16.0, 6], ["crate", -60.4, -16.2, -14], ["crate", -59.8, -16.0, 20, 0.8], ["crate", -59.2, -45.2, 12], ["crate", -59.4, -46.2, 0], ["crate", -59.3, -79.0, 0], ["crate", -60.2, -79.2, 28],
			["crate", -59.6, -79.0, 14, 0.8], ["sack", -59.0, -47.4, 0], ["sack", -62.0, -57.0, 40], ["sack", -62.6, -57.4, 0], ["cart", -62.0, -26.0, 10], ["cart", -30.2, -48.6, 75], ["cart", -28.0, -78.0, 20], ["lamp_post", -61.0, -8.0, 0], ["lamp_post", -61.0, -30.0, 0],
			["lamp_post", -61.0, -50.4, 0], ["lamp_post", -61.0, -78.0, 0], ["lamp_post", -31.0, -45.0, 0], ["lamp_post", -13.0, -45.0, 0], ["lamp_post", -26.4, -63.0, 0], ["lamp_post", -30.8, -17.0, 0], ["lamp_post", -30.8, -78.0, 0], ["bench", -30.6, -24.0, 90], ["bench", -12.6, -63.6, 0],
			["pot_ivy", -31.0, -33.4, 0], ["pot_herb", -31.2, -20.4, 0], ["pot_lemon", -26.0, -52.6, 0], ["tree_olive", -28.4, -63.2, 0], ["tree_olive", -28.0, -13.0, 0], ["barrel", -13.0, -78.0, 0], ["crate", -12.4, -64.0, 10]]:
		k.prop(e[0], e[1], e[2], e[4] if e.size() > 4 else 0.0, e[3])
	for e: Array in [["b2", "vat", 3.6, 3.2, 0, B], ["b9", "vat", -3.4, -3.4, 0, B], ["b15", "vat", 3.4, -3.0, 0, B], ["b2", "vat", -3.8, 3.2, 0, B]]:
		k.on_roof(e[0], e[1], e[2], e[3], e[4], {"dye": e[5]})
	for e: Array in [["b5", "crate", 3.8, 3.8, 0], ["b5", "rope_coil", -3.0, 3.4, 0], ["b5", "barrel", -4.4, -4.0, 0], ["b7", "crate", 4.0, 3.8, 14], ["b7", "barrel", -4.2, -4.2, 0], ["b9", "crate", 4.2, 4.0, 0], ["b9", "basket_cloth", 0.4, 1.4, 0],
			["b11", "crate", -4.0, 4.0, 20], ["b11", "rope_coil", 3.0, -3.0, 0], ["b14", "crate", 2.2, 4.4, 0], ["b14", "pot_lemon", -2.4, -4.8, 0], ["b15", "crate", -4.2, 3.4, 8], ["b18", "barrel", 2.2, 3.6, 0], ["b20", "crate", -1.8, 4.4, 0],
			["b8", "pot_broken", 2.4, 1.0, 0], ["b1", "pot_herb", 0.0, 0.2, 0]]:
		k.on_roof(e[0], e[1], e[2], e[3], e[4])
	for e: Array in [["b1", W, -13.0], ["b3", W, -42.4], ["b4", O, -55.0], ["b9", N, -33.4], ["b10", O, -38.8], ["b15", O, -15.4], ["b12", E, -88.6], ["b5", W, -76.6]]:
		var p := k.on_wall(e[0], e[1], e[2], 2.9)
		k.prop("lantern", p.x, p.z, p.y, e[1] * 90.0)


static func _people(k: LayoutKit) -> void:
	k.street([Vector2(-63, 0), Vector2(-62.6, -30), Vector2(-61.6, -33), Vector2(-61.6, -61), Vector2(-62.4, -66), Vector2(-62.4, -84)], 4.0)
	k.street([Vector2(-62.4, -84), Vector2(-59.2, -87), Vector2(-59.2, -94)], 1.8)
	k.street([Vector2(-61.6, -47), Vector2(0, -47)], 6.5)
	k.street([Vector2(-28.6, 0), Vector2(-28.6, -94)], 5.5)
	k.street([Vector2(-45, 0), Vector2(-45, -16.6), Vector2(-44.2, -30.6), Vector2(-45, -47)], 2.4)
	k.street([Vector2(-62.8, -16), Vector2(-45, -16.4), Vector2(-28.6, -17)], 2.6)
	k.street([Vector2(-61.9, -31), Vector2(-44.2, -30.6), Vector2(-28.6, -30)], 2.6)
	k.street([Vector2(-44, -47), Vector2(-44, -63.5), Vector2(-45, -78.6), Vector2(-44, -94)], 2.6)
	k.street([Vector2(-62, -64), Vector2(-44, -63.4), Vector2(-28.6, -63), Vector2(0, -63.8)], 2.6)
	k.street([Vector2(-62.4, -79), Vector2(-45, -78.6), Vector2(-28.6, -78), Vector2(0, -78)], 2.6)
	k.street([Vector2(-13, -26), Vector2(-13, -63.6), Vector2(-13, -78)], 2.4)
	k.street([Vector2(-12, -78), Vector2(-12, -94)], 2.4)
	k.street([Vector2(-28.6, -26.4), Vector2(0, -26.4)], 3.0)
	k.street([Vector2(-62.8, -20), Vector2(-86, -20)], 1.8)
	k.street([Vector2(-61.6, -47), Vector2(-88, -47)], 1.8)
	k.street([Vector2(-62.4, -74), Vector2(-84, -74)], 1.8)
	for e: Array in [[-62.0, -21.6, 3], [-60.6, -54.0, 4], [-61.0, -70.0, 3], [-38.0, -47.4, 4], [-18.0, -48.4, 3], [-29.0, -21.0, 3], [-28.0, -68.0, 3], [-7.0, -46.0, 3]]:
		k.spot("group", Vector3(e[0], 0, e[1]), 0.0, {"count": e[2]})
	k.spot("sit", Vector3(-30.6, 0, -24.0), -PI * 0.5)
	k.spot("sit", Vector3(-12.6, 0, -63.6), 0.0)
	k.spot("sweep", Vector3(-60.0, 0, -12.0))
	k.spot("sweep", Vector3(-30.0, 0, -56.0))
	k.patrol([Vector2(-62.6, -8), Vector2(-62.6, -28), Vector2(-61.6, -45)])
	k.patrol([Vector2(-61.6, -50), Vector2(-61.6, -61), Vector2(-62.4, -78)])
	k.patrol([Vector2(-58, -47), Vector2(-30, -47), Vector2(-8, -47)])
	k.patrol([Vector2(-28.6, -10), Vector2(-28.6, -40), Vector2(-28.6, -76)])
	k.flow(Vector2(-63, -2), Vector2(-62.4, -80), 2.0)
	k.flow(Vector2(-60, -47), Vector2(-2, -47), 3.0)
	k.flow(Vector2(-28.6, -2), Vector2(-28.6, -92), 2.0)
	k.perch("harbour_light", "light")
	k.perch("blue_loft", "b5", 0, -2.0)
	k.marker("crow_nest", Vector3(-64.8, 9.65, -47.5), 0.0)
	k.d.perches.append(Vector3(-64.8, 9.65, -47.5))
	k.marker("ship_deck", Vector3(-81.1, -0.4, -24.2), 0.0)
	k.marker("ship_far", Vector3(-78.9, -0.4, -51.2), 0.0)
	k.marker("pier_end", Vector3(-88.5, 0.05, -47), PI * 0.5)
	k.marker("blue_start", Vector3(-28.6, 0, -6), 0.0)
	k.marker("blue_quay", Vector3(-61.6, 0, -47), PI * 0.5)
	k.marker("blue_edge", Vector3(-28.6, 0, -90), 0.0)
	k.marker("home_blue", Vector3(-37, 6.4, -40.5), 0.0)


# --- washing days

## Day 1, low tide: the catch is in, crates by the piers and a stall on the quay.
static func _fish_day(k: LayoutKit) -> void:
	for e: Array in [[-66.2, -22.6, 0], [-66.2, -23.4, 10], [-65.2, -22.9, 85], [-66.0, -76.6, 0], [-65.1, -76.8, 80], [-66.1, -50.6, 5], [-65.2, -50.9, 95]]:
		k.prop("fish_crate", e[0], e[1], 0.0, e[2])
		if int(e[2]) % 10 == 0:
			k.prop("fish_crate", e[0], e[1], 0.22, e[2] + 7.0)
	k.stall("cloth", -59.6, -21.0 - 4.0, -90.0)
	k.prop("basket", -59.2, -22.6)
	k.cross("b12", "b19", -83.0, "mid", [[B], [Y, [0]]])


## Day 2, fog lifting: nets and yellow traders' cloth, ropes laid out on the quay.
static func _net_day(k: LayoutKit) -> void:
	for z: float in [-23.0, -50.8, -65.0, -77.0]:
		k.prop("rope_coil", -65.8, z)
		k.prop("basket", -65.0, z + 0.6)
	k.d.climbs.append({"kind": "net", "pos": Vector3(-57.64, 0.6, -70.6), "side": W, "size": Vector2(2.2, 2.6), "green": ""})
	k.cross("b11", "b17", -67.0, "mid", [[Y, [1]], [B]])
	k.prop("rowboat", -60.0, -70.2, 0.2, 8.0)


## Day 3, evening shift: cargo stacked to climb on, red cloth from upriver, lamps on the piers.
static func _cargo_day(k: LayoutKit) -> void:
	for e: Array in [[-59.2, -22.4, 0.0, 0], [-59.2, -23.3, 0.0, 6], [-59.2, -22.8, 0.8, 12], [-60.1, -22.6, 0.0, -8], [-59.2, -70.4, 0.0, 0], [-59.2, -71.3, 0.0, 9], [-59.2, -70.8, 0.8, -10], [-60.1, -70.9, 0.0, 4]]:
		k.prop("crate", e[0], e[1], e[2], e[3])
	for z: float in [-51.0, -51.8, -76.8, -77.6]:
		k.prop("barrel", -66.0, z)
	k.prop("cart", -65.6, -23.2, 0.0, 84.0)
	k.cross("b9", "b13", -33.4, "mid", [[R, [2]], [B]])
	for e: Array in [[-87.2, -48.0], [-85.0, -21.0], [-83.0, -73.0]]:
		k.prop("lamp_post", e[0], e[1])
