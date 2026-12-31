extends RefCounted
## The courts. Tall houses round paved courtyards, long banners, a campanile,
## the jail. x -92..-4, z 4..92; diamonds.

const Y := Dye.YELLOW
const R := Dye.RED
const B := Dye.BLUE
const O := LayoutKit.S
const E := LayoutKit.E
const N := LayoutKit.N
const W := LayoutKit.W
const DAILY := [0, 1, 2]


static func data() -> Dictionary:
	var k := LayoutKit.new(Quarter.RED)
	_houses(k)
	_overhead(k)
	_cloth(k)
	_street_level(k)
	_people(k)
	_landmarks(k)
	for day in 3:
		DayKit.on(k, day, _on_day.bind(k, day))
	return k.d


static func _houses(k: LayoutKit) -> void:
	# beside the dome square
	k.house("r1", -36, 4, -29, 14, 3, "flat", {"parapet": 0.6, "doors": [{"side": E, "at": 0.0}, {"side": N, "at": 0.0}]})
	k.house("r2", -46, 4, -36, 15, 4, "gable_x", {"doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": N, "at": 1.0}]})
	k.house("r3", -36, 18, -29, 29, 3, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("r4", -46, 19, -36, 30, 4, "gable_z", {"doors": [{"side": W, "at": 0.0}]})
	k.house("r5", -46, 34, -35, 46, 4, "flat", {"parapet": 0.8, "win": "b", "doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0}]})
	k.house("r6", -31, 33, -20, 45, 3, "gable_x", {"doors": [{"side": N, "at": 0.0}, {"side": O, "at": 2.0}]})
	k.house("r7", -16, 33, -4, 46, 3, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": N, "at": 1.0, "kind": "b"}, {"side": O, "at": 0.0}]})
	# great court, north-west
	k.house("r8", -92, 4, -80, 16, 4, "gable_x", {"doors": [{"side": O, "at": 3.0}]})
	k.house("r9", -76, 4, -66, 14, 3, "flat", {"doors": [{"side": O, "at": 0.0, "kind": "b"}, {"side": N, "at": 0.0}]})
	k.house("r10", -62, 4, -54, 16, 4, "gable_z", {"doors": [{"side": E, "at": 0.0}]})
	k.house("r11", -92, 20, -82, 32, 3, "flat", {"carpet": true, "doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("r12", -64, 20, -54, 31, 5, "flat", {"chimneys": [Vector2(3.9, -4.2)], "parapet": 0.8, "win": "b", "doors": [{"side": W, "at": 0.0, "kind": "b"}, {"side": E, "at": 2.0}]})
	k.house("r13", -92, 36, -82, 46, 4, "gable_z", {"doors": [{"side": E, "at": 0.0}]})
	k.house("r14", -78, 36, -66, 46, 3, "gable_x", {"doors": [{"side": N, "at": 0.0, "kind": "b"}, {"side": O, "at": 0.0}]})
	k.house("r15", -62, 35, -54, 46, 4, "flat", {"doors": [{"side": O, "at": 0.0}]})
	k.house("campanile", -77, 22, -71, 28, 7, "flat", {"parapet": 0.9, "win": "c", "tint": "efe0c8", "shutters": false, "chimneys": [], "doors": [{"side": O, "at": 0.0}]})
	# south-west, round the jail yard
	k.house("r16", -92, 54, -82, 66, 4, "gable_z", {"doors": [{"side": N, "at": 0.0}]})
	k.house("jail", -78, 54, -64, 66, 3, "flat", {"parapet": 0.8, "hollow": 1, "tint": "b9a592", "inner": "b3a48e", "paint": "4a4e55", "win": "a", "shutters": false, "wear": 0.4, "chimneys": [],
		"doors": [{"side": O, "at": 0.0, "kind": "b", "open": true}, {"side": N, "at": 4.0}]})
	k.house("r17", -60, 54, -54, 64, 5, "flat", {"parapet": 0.9, "win": "c", "chimneys": [], "doors": [{"side": E, "at": 0.0}]})
	k.house("r18", -92, 70, -82, 80, 3, "flat", {"doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("r19", -92, 84, -80, 92, 4, "gable_x", {"doors": [{"side": N, "at": 2.0}]})
	k.house("r20", -76, 82, -66, 92, 4, "flat", {"carpet": true, "doors": [{"side": N, "at": 0.0, "kind": "b"}]})
	k.house("r21", -62, 80, -54, 92, 3, "gable_z", {"doors": [{"side": E, "at": 0.0}]})
	k.house("r22", -62, 68, -54, 76, 4, "gable_x", {"doors": [{"side": W, "at": 0.0}, {"side": E, "at": 0.0}]})
	# south-east
	k.house("r23", -46, 54, -36, 65, 4, "gable_z", {"doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("r24", -32, 54, -21, 64, 3, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": N, "at": 0.0, "kind": "b"}]})
	k.house("r25", -17, 54, -4, 66, 4, "gable_x", {"doors": [{"side": N, "at": 0.0}, {"side": E, "at": 0.0}]})
	k.house("r26", -46, 69, -36, 79, 3, "flat", {"doors": [{"side": W, "at": 0.0}]})
	k.house("r27", -32, 68, -22, 78, 5, "flat", {"chimneys": [Vector2(3.9, -0.8)], "parapet": 0.9, "win": "b", "doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("r28", -18, 70, -4, 80, 3, "gable_x", {"doors": [{"side": E, "at": 0.0}]})
	k.house("r29", -46, 83, -35, 92, 4, "gable_x", {"doors": [{"side": N, "at": 0.0}]})
	k.house("r30", -31, 82, -20, 92, 3, "flat", {"doors": [{"side": N, "at": 0.0}]})
	k.house("r31", -16, 84, -4, 92, 4, "gable_x", {"doors": [{"side": E, "at": 0.0}]})
	k.d.interiors.append({"kind": "jail", "building": "jail"})


static func _overhead(k: LayoutKit) -> void:
	k.climb("r1", O, -34.8, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("r3", N, -30.5, "ladder", 0.8)
	k.climb("r5", N, -45.0, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("r6", W, 43.5, "ladder", 0.8)
	k.climb("r6", N, -29.6, "trellis", 1.6, {"green": "ivy_a"}) # for whoever misses the jump from r3
	k.climb("r7", N, -14.6, "trellis", 1.8, {"green": "vine_a"})
	k.climb("r9", W, 12.2, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("r11", E, 30.8, "ladder", 0.8)
	k.climb("r14", N, -67.0, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("campanile", N, -73, "ladder", 0.8, {"base": 9.6})
	k.climb("jail", W, 64.5, "ladder", 0.8)
	k.climb("r18", O, -83.2, "trellis", 1.6, {"green": "vine_a"})
	k.climb("r20", W, 90.5, "ladder", 0.8)
	k.climb("r24", O, -30.8, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("r26", E, 77.6, "ladder", 0.8)
	k.climb("r27", O, -30.8, "ladder", 0.8)
	k.climb("r30", W, 83.4, "trellis", 1.6, {"green": "ivy_a"})
	# a second way on for every roof: a beam to a ladder on the next house, or something green up a gable end
	k.beam("r18", "r16", -88.0, {"y": 10.0})
	k.climb("r16", O, -88.0, "ladder", 0.8, {"base": 9.65})
	# a gable end one floor up cannot be climbed from a jump, so each has a beam and a ladder too
	for e: Array in [["r24", "r25", W, 62.2], ["r30", "r29", E, 90.0], ["r11", "r13", N, -89.4], ["r26", "r23", O, -43.0]]:
		k.beam(e[0], e[1], e[3], {"y": 10.0})
		k.climb(e[1], e[2], e[3], "ladder", 0.8, {"base": 9.65})
	k.beam("r21", "r20", 88.6, {"y": 9.95})
	k.climb("r20", E, 88.6, "ladder", 0.8, {"base": 9.6})
	k.climb("r21", N, -59.8, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("r28", E, 77.8, "trellis", 1.6, {"green": "vine_a"})
	k.climb("r29", W, 89.6, "trellis", 1.6, {"green": "ivy_a"})
	k.beam("r9", "campanile", -73.0, {"y": 10.35})
	k.beam("campanile", "r14", -74.0, {"y": 9.95})
	k.beam("r4", "r12", 25.0, {"y": 13.0, "over": 0.3})
	k.beam("r5", "r15", 40.0)
	k.beam("r15", "r17", -58.0, {"y": 13.6, "over": 0.35})
	k.beam("r7", "r25", -10.0, {"y": 10.4})
	k.beam("r6", "r24", -26.0, {"y": 9.95})
	k.beam("r22", "r26", 72.0, {"y": 10.4})
	k.beam("r11", "campanile", 25.0, {"y": 10.4, "over": 0.3})
	for e: Array in [["r2", W, 7.4, 6.6], ["r10", E, 13.4, 6.6], ["r12", E, 28.0, 9.8], ["r4", W, 21.0, 3.6], ["r4", W, 20.3, 6.4], ["r4", W, 21.2, 9.3], ["r5", W, 45.0, 6.6], ["r6", N, -28.0, 6.5], ["r23", W, 63.0, 3.6], ["r23", W, 64.0, 6.5], ["r23", W, 62.8, 9.7],
			["r17", E, 55.4, 9.8], ["r25", N, -8.6, 6.5], ["r14", O, -76.0, 6.5], ["r22", W, 70.0, 6.5], ["r3", E, 27.0, 6.5], ["r1", E, 6.0, 6.5]]:
		k.stub(e[0], e[1], e[2], e[3])


static func _cloth(k: LayoutKit) -> void:
	k.cross("r10", "r2", 9.0, "mid", [[R], [R]])
	k.cross("r10", "r2", 13.0, "mid", [[R], [R, DAILY]], {"y": 8.6})
	k.cross("r12", "r4", 27.5, "mid", [[R], [R]], {"y": 9.0})
	k.cross("r15", "r5", 37.0, "mid", [[R], [R]])
	k.cross("r7", "r25", -13.5, "mid", [[R], [R]])
	k.cross("r7", "r25", -6.5, "mid", [[R, DAILY], [R]], {"y": 8.0})
	k.cross("r1", "r3", -33.0, "low", [[R, DAILY]])
	k.cross("r2", "r4", -41.0, "low", [[R]])
	k.cross("r4", "r5", -40.0, "low", [[R]])
	k.cross("r5", "r6", 39.0, "low", [[R]])
	k.cross("r8", "r9", 9.0, "low", [[R]])
	k.cross("r9", "r10", 9.0, "low", [[R, DAILY]])
	k.cross("r14", "r15", 41.0, "low", [[R]])
	k.cross("r24", "r25", 59.0, "low", [[R]])
	k.cross("r26", "r27", 72.0, "low", [[R]])
	k.cross("r27", "r28", 74.0, "low", [[R]])
	k.cross("r29", "r30", 87.0, "low", [[R]])
	k.roof_line("r1", "z", -33.0, [[R], [R]])
	k.roof_line("r3", "z", -33.0, [[R], [R, DAILY]])
	k.roof_line("r5", "x", 41.7, [[R], [R]]) # between the beam and the swing from r15
	k.roof_line("r7", "x", 38.5, [[R], [R], [R]])
	k.roof_line("r11", "x", 27.0, [[R], [R]])
	k.roof_line("r15", "z", -58.0, [[R], [R]])
	k.roof_line("r18", "x", 75.0, [[R], [R]])
	k.roof_line("r20", "z", -71.0, [[R], [R, DAILY]])
	k.roof_line("r24", "x", 61.6, [[R], [R]])
	k.roof_line("r30", "z", -25.5, [[R], [R]])
	k.swing("r5", "r15", 38.0, 4.4)
	k.swing("r5", "r23", -42.0, 4.6)
	k.swing("r15", "r5", 43.4, 3.6)
	k.swing("r24", "r6", -28.9, 3.6)
	# the banners the quarter is known for
	k.banner("campanile", O, -74.0, 2.6, R, [], {"low": 3.0, "out": 0.8})
	k.banner("campanile", E, 25.0, 2.6)
	k.banner("r2", W, 9.5, 2.6, R, DAILY)
	k.banner("r4", W, 25.0, 2.6)
	k.banner("r5", W, 36.4, 2.6)
	k.banner("r10", E, 10.0, 2.4)
	k.banner("r12", E, 25.5, 2.8)
	k.banner("r12", W, 22.0, 2.6, R, DAILY)
	k.banner("r15", E, 40.5, 2.4)
	k.banner("r17", E, 62.4, 2.6)
	k.banner("r23", W, 57.0, 2.4)
	k.banner("r27", N, -27.0, 2.6)
	k.banner("r27", E, 71.0, 2.6)
	k.banner("r3", E, 23.5, 2.6)
	k.banner("r7", N, -10.0, 2.6)
	k.banner("r25", N, -13.0, 2.6)
	k.banner("r20", N, -71.0, 2.6)
	k.banner("jail", N, -72.0, 2.6)


static func _street_level(k: LayoutKit) -> void:
	# few awnings: this is a place of doorways and banners
	for e: Array in [["r4", W, 28.2, 3.2], ["r5", W, 44.0, 3.0], ["r15", E, 44.0, 2.8], ["r7", O, -13.0, 3.4], ["r24", N, -29.0, 3.2], ["r14", O, -68.5, 3.4], ["r6", N, -22.4, 3.2], ["r27", E, 76.0, 3.0]]:
		k.awning(e[0], e[1], e[2], e[3], {"striped": int(-e[2]) % 3 != 0})
	k.prop("fountain", -72, 74)
	k.stall("cloth", -12.0, 49.4, 0.0)
	for e: Array in [["tree_oak", -68, 30.5, 0], ["tree_oak", -79.5, 18.5, 40], ["topiary", -80.9, 35.0, 0], ["topiary", -80.9, 20.6, 0], ["tree_oak", -78, 77, 0], ["tree_oak", -66, 71, 90], ["bench", -69.4, 33, 90], ["bench", -77.6, 29.6, 0],
			["bench", -72, 70.4, 0], ["bench", -76.2, 74, 90], ["lamp_post", -47.0, 17.0, 0], ["lamp_post", -53.0, 33.0, 0], ["lamp_post", -47.0, 47.0, 0], ["lamp_post", -53.0, 53.0, 0], ["lamp_post", -79.0, 21.0, 0],
			["lamp_post", -67.0, 33.8, 0], ["lamp_post", -33.6, 47.0, 0], ["lamp_post", -18.6, 53.0, 0], ["lamp_post", -78.6, 71.5, 0], ["lamp_post", -52.8, 78.0, 0], ["lamp_post", -26.8, 31.0, 0],
			["barrel", -47.0, 31.4, 0], ["barrel", -47.0, 32.3, 0], ["crate", -32.6, 69.0, 12], ["crate", -32.55, 70.0, -8],
			["crate", -32.6, 69.4, 30, 0.8], ["barrel", -20.0, 65.4, 0], ["sack", -20.8, 66.0, 0], ["crate", -80.6, 68.0, 0], ["crate", -80.8, 81.6, 22], ["barrel", -64.6, 67.4, 0], ["pot_lemon", -81.2, 24.4, 0], ["pot_lemon", -81.2, 27.8, 0],
			["pot_ivy", -65.0, 23.6, 0], ["pot_ivy", -65.0, 27.4, 0], ["pot_herb", -28.2, 11.5, 0], ["pot_lemon", -28.2, 6.5, 0], ["pot_lemon", -8.0, 32.2, 0], ["pot_lemon", -12.2, 32.2, 0], ["pot_ivy", -47.0, 60.8, 0], ["topiary", -69.0, 35.0, 0], ["topiary", -28.1, 14.0 - 0.3, 0], ["topiary", -28.1, 18.4, 0], ["topiary", -46.9, 9.0, 0], ["topiary", -53.1, 9.0, 0], ["topiary", -35.6, 46.9, 0], ["topiary", -45.2, 46.9, 0]]:
		k.prop(e[0], e[1], e[2], e[4] if e.size() > 4 else 0.0, e[3])
	for e: Array in [["r3", "vat", -2.4, 3.6, 0, R], ["r7", "vat", -3.8, 3.6, 0, R], ["r7", "vat", 3.6, 3.6, 0, Y], ["r24", "vat", 3.6, 3.0, 0, R], ["r11", "vat", -3.0, -3.8, 0, R], ["r20", "vat", 3.0, 3.0, 0, R]]:
		k.on_roof(e[0], e[1], e[2], e[3], e[4], {"dye": e[5]})
	for e: Array in [["r1", "crate", 2.2, 3.6, 12], ["r1", "barrel", -2.4, -3.6, 0], ["r5", "crate", -4.2, 4.6, 0], ["r5", "crate", 4.0, -4.6, 25], ["r5", "basket_cloth", 1.0, 1.6, 0], ["r9", "crate", 3.6, -3.6, 0], ["r12", "barrel", 3.6, 4.2, 0],
			["r12", "crate", -3.6, 4.0, 10], ["r12", "pot_ivy", -3.8, -4.4, 0], ["r15", "crate", -2.6, 4.2, 0], ["r15", "barrel", 2.8, -4.4, 0], ["jail", "crate", 5.6, 4.4, 14], ["jail", "barrel", -5.8, -4.6, 0], ["r17", "crate", 1.6, 3.4, 0],
			["r18", "crate", -3.6, -3.4, 0], ["r26", "barrel", 3.8, 3.6, 0], ["r27", "crate", 3.6, 3.6, 8], ["r27", "pot_lemon", 3.8, -3.8, 0], ["r30", "crate", 4.2, 3.4, 0], ["r2", "pot_broken", 1.0, 3.6, 0], ["r6", "pot_herb", -2.0, 0.2, 0], ["r14", "pot_broken", 2.0, -2.4, 0]]:
		k.on_roof(e[0], e[1], e[2], e[3], e[4])
	for e: Array in [["r2", W, 7.6], ["r12", W, 27.5], ["r14", N, -74.2], ["r9", O, -72.2], ["r9", O, -69.8], ["jail", O, -73.4], ["jail", O, -68.6], ["r5", O, -38.4], ["r24", N, -24.4], ["r23", W, 61.8], ["r3", E, 25.8], ["r27", E, 73.4], ["r7", N, -6.6]]:
		var p := k.on_wall(e[0], e[1], e[2], 2.9)
		k.prop("lantern", p.x, p.z, p.y, e[1] * 90.0)
	k.ground(-80, 16, -64, 36, "flags")
	k.ground(-80, 68, -64, 80, "flags")
	k.ground(-78, 54, -64, 66, "flags")


static func _people(k: LayoutKit) -> void:
	k.street([Vector2(-50, 0), Vector2(-50, 94)], 6.5)
	k.street([Vector2(-94, 50), Vector2(0, 50)], 6.5)
	k.street([Vector2(-50, 17), Vector2(-26, 16.5)], 2.8)
	k.street([Vector2(-50, 32), Vector2(-33.3, 31.5), Vector2(-24, 31), Vector2(0, 30)], 3.0)
	k.street([Vector2(-33, 31.5), Vector2(-33, 50)], 3.0)
	k.street([Vector2(-18, 30.7), Vector2(-18, 50)], 3.0)
	k.street([Vector2(-24, 24), Vector2(-24, 31)], 4.0)
	k.street([Vector2(-78, 0), Vector2(-78, 18), Vector2(-69, 18.4), Vector2(-50, 18)], 3.0)
	k.street([Vector2(-64, 0), Vector2(-64, 18)], 3.0)
	k.street([Vector2(-69, 18.4), Vector2(-68, 25), Vector2(-70.5, 31), Vector2(-76, 31), Vector2(-79.5, 25), Vector2(-78, 18)], 3.5)
	k.street([Vector2(-94, 18), Vector2(-78, 18)], 2.8)
	k.street([Vector2(-76, 31), Vector2(-80, 34), Vector2(-94, 34)], 2.8)
	k.street([Vector2(-80, 34), Vector2(-80, 50)], 2.8)
	k.street([Vector2(-70.5, 31), Vector2(-64, 33.4), Vector2(-50, 33)], 2.8)
	k.street([Vector2(-64, 33.4), Vector2(-64, 50)], 2.8)
	k.street([Vector2(-80, 50), Vector2(-80, 68), Vector2(-79, 72), Vector2(-79, 79), Vector2(-65, 78.6), Vector2(-65, 68.4), Vector2(-79, 68.4)], 3.0)
	k.street([Vector2(-71, 68.4), Vector2(-71, 62)], 1.8)
	k.street([Vector2(-62, 50), Vector2(-62, 66), Vector2(-65, 68.4)], 2.8)
	k.street([Vector2(-62, 66), Vector2(-50, 66)], 2.6)
	k.street([Vector2(-65, 78.6), Vector2(-50, 78)], 2.6)
	k.street([Vector2(-94, 68), Vector2(-80, 68)], 2.8)
	k.street([Vector2(-94, 82), Vector2(-79, 81.6), Vector2(-79, 79)], 2.4)
	k.street([Vector2(-79, 81.6), Vector2(-78, 94)], 2.6)
	k.street([Vector2(-64, 78.6), Vector2(-64, 94)], 2.6)
	k.street([Vector2(-34, 50), Vector2(-34, 67), Vector2(-50, 67)], 3.0)
	k.street([Vector2(-19, 50), Vector2(-19, 66), Vector2(-34, 66)], 2.8)
	k.street([Vector2(-19, 66), Vector2(-18.8, 68), Vector2(0, 68)], 2.8)
	k.street([Vector2(-34, 66), Vector2(-34, 81), Vector2(-50, 81)], 2.8)
	k.street([Vector2(-34, 80.5), Vector2(-20, 80.5), Vector2(-18, 82), Vector2(0, 82)], 2.6)
	k.street([Vector2(-20, 66), Vector2(-20, 80.5)], 2.6)
	k.street([Vector2(-33, 80.5), Vector2(-33, 94)], 2.6)
	k.street([Vector2(-18, 82), Vector2(-18, 94)], 2.6)
	for e: Array in [[-70, 20.0, 4], [-67.5, 27.5, 3], [-50.6, 24.0, 3], [-40, 51.0, 3], [-24, 49.0, 3], [-76.4, 71.0, 4], [-68.0, 77.0, 3], [-51.0, 72.0, 3], [-22.0, 31.0, 3]]:
		k.spot("group", Vector3(e[0], 0, e[1]), 0.0, {"count": e[2]})
	for e: Array in [[-69.4, 33.0, PI * 0.5], [-77.6, 29.6, 0.0], [-72.0, 70.4, 0.0]]:
		k.spot("sit", Vector3(e[0], 0, e[1]), e[2])
	k.spot("sweep", Vector3(-52.4, 0, 48.0))
	k.spot("sweep", Vector3(-27.0, 0, 26.0))
	k.patrol([Vector2(-50, 6), Vector2(-50, 30), Vector2(-50, 48)])
	k.patrol([Vector2(-78, 18), Vector2(-68, 25), Vector2(-70.5, 31), Vector2(-79.5, 25)])
	k.flow(Vector2(-50, 2), Vector2(-50, 92), 3.0)
	k.flow(Vector2(-92, 50), Vector2(-2, 50), 3.0)
	k.flow(Vector2(-78, 2), Vector2(-24, 28))
	k.perch("campanile", "campanile")
	k.perch("red_tower", "r12", 0, 2.0)
	k.perch("red_tower_south", "r27")
	k.perch("red_lookout", "r17")
	k.marker("red_start", Vector3(-50, 0, 6), PI)
	k.marker("red_court", Vector3(-74, 0, 31.0), 0.0)
	k.marker("red_yard", Vector3(-72, 0, 78.6), 0.0)
	k.marker("jail_door", Vector3(-71, 0, 68.0), 0.0)
	k.marker("red_edge", Vector3(-90, 0, 50), PI * 0.5)
	k.marker("home_red", Vector3(-32.5, 9.6, 26), 0.0)


## Built once, there on every day. Shapes are in red_landmarks.gd.
static func _landmarks(k: LayoutKit) -> void:
	for e: Array in [["campanile", "belfry", {}], ["r12", "recess", {}], ["r17", "knitting", {}], ["r27", "draughts", {}], ["r9", "court_front", {}], ["campanile", "scales", {"at": Vector3(-75.4, 0, 33.8), "yaw": 0.0}],
			["r2", "gate", {"at": Vector3(-50, 0, 4.9), "w": 8.0, "span": 5.6, "spring": 3.0, "h": 7.4}],
			["r7", "gate", {"at": Vector3(-4.7, 0, 50), "yaw": 90.0, "w": 8.0, "span": 5.6, "spring": 3.0, "h": 7.4}],
			["r9", "gate", {"at": Vector3(-78, 0, 4.9), "w": 4.0, "span": 2.9, "spring": 2.3, "h": 5.2, "t": 0.9}],
			["r3", "gate", {"at": Vector3(-29.5, 0, 16), "yaw": 90.0, "w": 4.0, "span": 2.9, "spring": 2.3, "h": 5.2, "t": 0.9}],
			["r12", "portal", {"side": W, "at": 25.5}], ["r5", "portal", {"side": W, "at": 40.0}], ["r17", "portal", {"side": E, "at": 59.0}],
			["jail", "jail_front", {}], ["jail", "jail_inside", {}],
			["r14", "notices", {"side": N, "at": -75.6}], ["r10", "notices", {"side": E, "at": 13.2}], ["r24", "notices", {"side": N, "at": -22.6}],
			["r2", "posts", {"posts": [[-53.2, 2.9], [-46.8, 2.9], [-53.2, 17.6], [-46.8, 33.0], [-53.2, 47.2], [-46.8, 53.0], [-3.8, 46.5], [-3.8, 53.5]]}],
			["jail", "posts", {"posts": [[-74.4, 67.6], [-67.6, 67.6]]}]]:
		var d := {"kind": "landmark", "building": e[0], "make": e[1]}
		d.merge(e[2])
		k.d.interiors.append(d)
	for e: Array in [["r3", E, 26.8, "blocked"], ["r2", O, -41.0, "mended"], ["r6", E, 37.5, "pegs"], ["r7", W, 34.9, "chalk"], ["r5", E, 38.5, "shrine", Dye.RED],
			["r11", N, -87.1, "pegs"], ["r13", N, -83.9, "chalk"], ["r15", W, 41.9, "mended"], ["r17", N, -55.7, "shrine", Dye.YELLOW], ["r22", O, -59.2, "blocked"],
			["r21", W, 81.7, "chalk"], ["r20", E, 86.7, "mended"], ["r23", E, 58.1, "heights"], ["r25", N, -8.2, "heights"], ["r25", W, 55.7, "pegs"],
			["r27", E, 69.9, "chalk"], ["r27", W, 76.1, "blocked"], ["r29", E, 87.8, "chalk"], ["r30", E, 88.2, "mended"], ["r31", N, -11.9, "pegs"],
			["r12", E, 24.0, "dye_run", Dye.RED], ["r4", W, 25.0, "dye_run", Dye.RED], ["r24", N, -28.0, "dye_run", Dye.BLUE], ["r26", E, 73.0, "dye_run", Dye.RED]]:
		k.d.interiors.append({"kind": "landmark", "building": e[0], "make": "tale", "side": e[1], "at": e[2], "tale": e[3], "dye": e[4] if e.size() > 4 else Dye.NONE})


static func _queue(k: LayoutKit, at: Vector2, step: Vector2, n: int) -> void:
	for i in n:
		k.spot("group", Vector3(at.x + step.x * i, 0, at.y + step.y * i), 0.0, {"count": 2})


## 0 filing and visiting, 1 hearings and inspection, 2 taxes and a long evening.
static func _on_day(k: LayoutKit, day: int) -> void:
	match day:
		0: # papers by the cartload; bread for the jail; a plank from the court roof to it
			k.beam("r14", "jail", -75.4, {"y": 10.44, "over": 0.35})
			k.cross("r12", "r4", 22.0, "mid", [[R], [R, [0]]])
			k.cross("r17", "r23", 58.0, "mid", [[R], [R]])
			k.cross("r6", "r24", -23.5, "mid", [[R], [R, [0]]])
			k.cross("r13", "r16", -87.0, "mid", [[R], [B, [0]]])
			k.cross("r23", "r24", 60.0, "low", [[Y, [0]]])
			k.cross("campanile", "r12", 24.0, "mid", [[R], [R], [R]], {"y": 15.2})
			k.roof_line("r9", "x", 9.0, [[R], [Y, [0]]])
			k.banner("r1", E, 9.0, 2.4)
			k.stall("cloth", -50.4, 17.6, 90.0)
			k.stall("b", -72.0, 50.6, 180.0)
			k.prop("cart", -61.0, 47.2, 0.0, 88.0)
			k.prop("cart", -52.6, 63.6, 0.0, 4.0)
			k.prop("crate", -65.0, 28.4, 0.0, 10.0)
			k.prop("basket_cloth", -68.0, 70.4)
			_queue(k, Vector2(-69.4, 69.4), Vector2(1.7, 0.5), 2)
			k.spot("sweep", Vector3(-69.0, 0, 17.6))
			k.patrol([Vector2(-71, 68.4), Vector2(-79, 72), Vector2(-79, 79), Vector2(-65, 78.6)])
			k.patrol([Vector2(-46, 50), Vector2(-20, 50), Vector2(-19, 64), Vector2(-34, 66)])
			k.patrol([Vector2(-24, 28), Vector2(-24, 10), Vector2(-26, 16.5)])
		1: # every banner out for the judges; the plank has gone to the main street
			k.beam("r5", "r23", -38.0, {"y": 13.75, "over": 0.35})
			k.cross("r12", "r4", 22.0, "mid", [[R], [B, [1]]])
			k.cross("r21", "r29", 87.0, "mid", [[R], [R]])
			k.cross("r14", "jail", -72.0, "mid", [[R, [1]], [R]])
			k.cross("r6", "r7", 38.0, "low", [[B, [1]]])
			k.cross("r11", "campanile", 23.0, "mid", [[R], [R]], {"y": 9.0})
			k.cross("r23", "r24", 57.0, "low", [[R, [1]]])
			k.roof_line("r9", "x", 9.0, [[R], [Y, [1]]])
			k.roof_line("r26", "z", -41.0, [[R], [R]])
			k.banner("r13", E, 41.0, 2.4)
			k.banner("r1", E, 9.0, 2.4)
			k.banner("r22", W, 74.0, 2.4, R, [1])
			k.stall("a", -49.4, 32.0, -90.0)
			k.stall("cloth", -27.0, 50.6, 180.0)
			k.prop("cart", -52.8, 76.0, 0.0, 5.0)
			k.prop("bench", -65.2, 20.4, 0.0, 90.0)
			_queue(k, Vector2(-77.0, 17.9), Vector2(1.8, 0.2), 3)
			k.spot("sweep", Vector3(-73.0, 0, 70.0))
			k.patrol([Vector2(-71, 68.4), Vector2(-62, 66), Vector2(-62, 50), Vector2(-80, 50), Vector2(-80, 66)])
			k.patrol([Vector2(-34, 50), Vector2(-34, 80), Vector2(-20, 80.5), Vector2(-19, 52)])
			k.patrol([Vector2(-78, 18), Vector2(-68, 22), Vector2(-68, 34), Vector2(-79, 26)]) # not through the lane where orange is mixed
		2: # tax money, long queues, washing left out late over the south streets
			k.swing("r17", "r23", 60.2, 4.0)
			k.cross("r12", "r4", 22.0, "mid", [[B, [2]], [R]])
			k.cross("r22", "r26", 74.5, "high", [[R], [R, [2]]])
			k.cross("r6", "r24", -23.5, "mid", [[R], [Y, [2]]])
			k.cross("r5", "r23", -41.0, "mid", [[R], [R, [2]]])
			k.cross("r6", "r7", 38.0, "low", [[B, [2]]])
			k.cross("campanile", "r12", 24.0, "mid", [[R], [R]], {"y": 15.2})
			k.roof_line("r9", "x", 9.0, [[R], [R]])
			k.roof_line("r26", "z", -41.0, [[R], [B, [2]]])
			k.banner("r22", W, 74.0, 2.4)
			k.stall("c", -50.4, 34.0, 90.0)
			k.stall("b", -30.0, 49.4, 0.0)
			k.prop("cart", -80.0, 52.6, 0.0, 88.0)
			k.prop("cart", -84.0, 47.2, 0.0, 92.0)
			k.prop("barrel", -65.0, 28.8)
			k.prop("sack", -65.0, 29.7)
			_queue(k, Vector2(-66.0, 27.2), Vector2(-0.6, 1.7), 3)
			_queue(k, Vector2(-74.6, 17.9), Vector2(1.8, 0.0), 2)
			k.spot("sweep", Vector3(-52.6, 0, 20.0))
			k.patrol([Vector2(-79, 72), Vector2(-65, 78.6), Vector2(-52, 78), Vector2(-50, 66)])
			k.patrol([Vector2(-50, 50), Vector2(-19, 50), Vector2(-18, 32), Vector2(-33, 31.5)])
			k.patrol([Vector2(-70.5, 31), Vector2(-64, 33.4), Vector2(-64, 48)])
