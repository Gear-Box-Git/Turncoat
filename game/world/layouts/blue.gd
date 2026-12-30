extends RefCounted
## The harbour. Warehouses and net lofts stepping down to the quay, two ships
## alongside the piers, cranes and masts to climb. x -92..-4, z -92..-4; waves.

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
	_harbour(k)
	_overhead(k)
	_cloth(k)
	_street_level(k)
	_people(k)
	return k.d


static func _houses(k: LayoutKit) -> void:
	# quay front
	k.house("b1", -58, -14, -47, -4, 3, "gable_x", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0}]})
	k.house("b2", -58, -29, -46, -18, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("b3", -58, -43, -47, -33, 3, "gable_z", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": N, "at": 0.0}]})
	k.house("b4", -58, -62, -46, -51, 2, "gable_z", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0, "kind": "b"}], "shutters": false})
	k.house("b5", -58, -77, -47, -66, 3, "flat", {"parapet": 0.7, "doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("b6", -58, -92, -46, -81, 2, "gable_x", {"doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	# middle row
	k.house("b7", -43, -15, -32, -4, 2, "flat", {"doors": [{"side": E, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0}]})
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
	for e: Array in [[-71, -31.5, 80], [-73, -37.0, 95], [-71.2, -58, 170], [-74.5, -80, 70], [-72.0, -84.5, 100], [-71.5, -12.0, 90]]:
		k.prop("rowboat", e[0], e[1], -1.15, e[2])
	k.prop("crane", -65.2, -33.0, 0.0, -90.0)
	k.prop("crane", -65.2, -61.0, 0.0, -90.0)
	k.prop("mast", -64.8, -11.0)
	k.prop("mast", -64.8, -47.5)
	k.prop("mast", -64.8, -80.0)
	for z: float in [-8.0, -16.5, -23.5, -40.0, -52.5, -56.5, -67.0, -78.5]:
		k.prop("bollard", -67.2, z)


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
	k.beam("b3", "b4", -52.0, {"y": 6.85})
	k.beam("b9", "b10", -37.0, {"y": 7.2, "over": 0.35})
	k.beam("b13", "b15", -20.0, {"y": 7.2, "over": 0.35})
	k.beam("b7", "b1", -9.0, {"y": 7.2, "over": 0.35})
	k.beam("b10", "b15", -56.0, {"y": 7.2, "over": 0.35})
	k.beam("b11", "b17", -70.0, {"y": 7.2, "over": 0.35})
	# spars between the masts, cranes and roofs
	k.d.beams.append({"a": Vector3(-57.6, 7.2, -23), "b": Vector3(-65.2, 7.1, -32.6)})
	k.d.beams.append({"a": Vector3(-57.8, 6.9, -56), "b": Vector3(-65.0, 7.1, -60.6)})
	for e: Array in [["b1", W, -7.0, 6.6], ["b3", W, -40.0, 6.6], ["b5", W, -73.0, 6.6], ["b8", E, -21.0, 6.6], ["b13", W, -31.0, 6.6], ["b17", W, -67.0, 6.6], ["b6", W, -84.0, 3.6], ["b16", E, -54.0, 6.6], ["b4", O, -49.0, 3.6]]:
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
