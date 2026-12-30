extends RefCounted
## The market. Low roofs, awnings over every shop front, a covered hall and a
## square full of stalls. x 4..92, z 4..92; dots.

const Y := Dye.YELLOW
const R := Dye.RED
const B := Dye.BLUE
const O := LayoutKit.S
const E := LayoutKit.E
const N := LayoutKit.N
const W := LayoutKit.W
const DAILY := [0, 1, 2]


static func data() -> Dictionary:
	var k := LayoutKit.new(Quarter.YELLOW)
	_houses(k)
	_overhead(k)
	_cloth(k)
	_street_level(k)
	_people(k)
	_landmarks(k)
	_days(k)
	return k.d


static func _houses(k: LayoutKit) -> void:
	# north-west block, between the dome square and the market
	k.house("y1", 27, 4, 36, 14, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": O, "at": -1.5}, {"side": N, "at": 1.0}]})
	k.house("y2", 36, 4, 46, 15, 3, "gable_x", {"doors": [{"side": E, "at": 0.0, "kind": "b"}, {"side": N, "at": 0.0}]})
	k.house("y3", 27, 18, 37, 28, 2, "gable_x", {"doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("y4", 37, 18.5, 46, 28, 2, "flat", {"doors": [{"side": E, "at": 1.0}]})
	k.house("y5", 4, 32, 14, 46, 3, "gable_z", {"doors": [{"side": N, "at": 0.0}, {"side": E, "at": -2.0}]})
	k.house("y6", 14, 32, 24, 44, 2, "flat", {"deck": "screed", "carpet": true, "doors": [{"side": N, "at": 1.0, "kind": "b"}]})
	k.house("y7", 28, 32, 38, 46, 2, "gable_z", {"doors": [{"side": W, "at": 1.0}, {"side": O, "at": 0.0}]})
	k.house("y8", 38, 31.5, 46, 38, 4, "flat", {"parapet": 0.9, "tint": "efd9ae", "win": "c", "doors": [{"side": E, "at": 0.0}], "chimneys": []})
	# north-east block
	k.house("y10", 54, 4, 64, 14, 2, "gable_x", {"doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("y11", 64, 4, 73, 15, 2, "flat", {"doors": [{"side": O, "at": 0.0}]})
	k.house("y12", 77, 4, 92, 14, 3, "gable_x", {"doors": [{"side": O, "at": -3.0}, {"side": N, "at": 3.0, "kind": "b"}]})
	k.house("y13", 54, 18.5, 66, 27, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": W, "at": 0.0}]})
	k.house("y14", 70, 19, 80, 27, 3, "gable_x", {"doors": [{"side": O, "at": 0.0}]})
	k.house("y15", 84, 18, 92, 28, 2, "flat", {"doors": [{"side": W, "at": 0.0}]})
	k.house("hall", 62, 31, 78, 45, 2, "gable_x", {"hollow": 2, "inner": "f0cc90", "tint": "f0dcae", "win": "c", "shutters": false, "chimneys": [],
		"doors": [{"side": W, "at": 3.7, "kind": "b", "open": true}, {"side": O, "at": -4.0, "kind": "b", "open": true}, {"side": E, "at": 2.0, "kind": "a", "open": true}]})
	k.house("y16", 54, 31, 62, 38, 2, "flat", {"doors": [{"side": W, "at": 0.0}]})
	k.house("y17", 82, 32, 92, 46, 3, "gable_z", {"doors": [{"side": W, "at": 2.0}]})
	# south-west block
	k.house("y18", 4, 54, 15, 64, 2, "gable_x", {"doors": [{"side": N, "at": 0.0, "kind": "b"}]})
	k.house("y19", 19, 54, 29, 64, 3, "flat", {"parapet": 0.7, "doors": [{"side": N, "at": 0.0}]})
	k.house("y20", 29, 54, 38, 62, 2, "gable_x", {"doors": [{"side": N, "at": 1.0}, {"side": E, "at": 0.0, "kind": "b"}]})
	k.house("y21", 4, 68, 15, 80, 2, "flat", {"carpet": true, "doors": [{"side": E, "at": 0.0}]})
	k.house("y22", 19, 68, 30, 78, 2, "gable_x", {"doors": [{"side": N, "at": 0.0}]})
	k.house("y23", 34, 66, 46, 76, 2, "flat", {"deck": "screed", "doors": [{"side": E, "at": 0.0, "kind": "b"}]})
	k.house("y24", 4, 84, 16, 92, 3, "gable_x", {"doors": [{"side": N, "at": 0.0}]})
	k.house("y25", 20, 82, 32, 92, 2, "flat", {"doors": [{"side": N, "at": 2.0}]})
	k.house("y26", 36, 80, 46, 92, 3, "gable_z", {"doors": [{"side": E, "at": 0.0}]})
	# south-east block
	k.house("y27", 62, 54, 72, 64, 3, "gable_z", {"doors": [{"side": W, "at": 0.0}, {"side": N, "at": 0.0, "kind": "b"}]})
	k.house("y28", 76, 54, 92, 64, 2, "flat", {"carpet": true, "deck": "screed", "doors": [{"side": N, "at": -2.0, "kind": "b"}]})
	k.house("y29", 54, 66, 64, 76, 2, "flat", {"doors": [{"side": W, "at": 0.0, "kind": "b"}]})
	k.house("y30", 68, 68, 78, 78, 4, "flat", {"parapet": 0.9, "tint": "ecd09a", "win": "c", "doors": [{"side": N, "at": 0.0}], "chimneys": []})
	k.house("y31", 82, 68, 92, 80, 2, "gable_z", {"doors": [{"side": W, "at": 0.0}]})
	k.house("y32", 54, 80, 66, 92, 2, "gable_x", {"doors": [{"side": W, "at": 0.0}]})
	k.house("y33", 70, 82, 80, 92, 2, "flat", {"doors": [{"side": N, "at": 0.0}]})
	k.house("y34", 84, 84, 92, 92, 3, "gable_x", {"doors": [{"side": W, "at": 0.0}]})
	k.d.interiors.append({"kind": "market_house", "building": "hall"})


static func _overhead(k: LayoutKit) -> void:
	# ways up: at least two per block
	k.climb("y1", O, 34, "trellis", 1.8, {"green": "ivy_a"})
	k.climb("y4", E, 26.5, "ladder", 0.8)
	k.climb("y2", E, 4.7, "ladder", 0.8, {"base": 6.66}) # from the top of the gate
	k.climb("y6", E, 41, "trellis", 1.8, {"green": "vine_a"})
	k.climb("y7", W, 35, "ladder", 0.8)
	k.climb("y8", E, 35.0, "ladder", 0.8, {"base": 6.95}) # the noon tower, from the beam across the street
	k.climb("y11", O, 71.5, "trellis", 1.8, {"green": "ivy_a"})
	k.climb("y13", W, 25.8, "ladder", 0.8)
	k.climb("y15", W, 26.5, "trellis", 1.6, {"green": "vine_a"})
	k.climb("y16", W, 32.2, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("y19", E, 61.2, "ladder", 0.8, {"base": 6.9}) # from the tiles of y20
	k.climb("y21", E, 78.5, "trellis", 1.8, {"green": "ivy_a"})
	k.climb("y23", W, 74, "ladder", 0.8)
	k.climb("y25", N, 21.5, "trellis", 1.6, {"green": "vine_a"})
	k.climb("y28", W, 62.5, "trellis", 1.6, {"green": "ivy_a"})
	k.climb("y29", E, 74.5, "ladder", 0.8)
	k.climb("y33", E, 90, "trellis", 1.6, {"green": "ivy_a"})
	# up the two lookout towers from the roofs beside them
	k.climb("y30", N, 76.5, "ladder", 0.8)
	# beams across the wide streets
	k.beam("y4", "y13", 23.0)
	# a second way on for every roof
	k.climb("y5", N, 5.8, "trellis", 1.6, {"green": "vine_a"})
	k.beam("y15", "y14", 21.0, {"y": 6.75})
	k.climb("y14", E, 21.0, "ladder", 0.8, {"base": 6.4})
	k.beam("y23", "y26", 43.4, {"y": 6.75})
	k.climb("y26", N, 43.4, "ladder", 0.8, {"base": 6.4})
	k.beam("y8", "y16", 35.0, {"y": 7.3})
	k.beam("y23", "y29", 71.5)
	k.beam("y7", "y20", 34.0, {"y": 6.75})
	k.beam("y6", "y19", 21.5, {"y": 7.2, "over": 0.35})
	k.beam("y30", "y31", 74.0, {"y": 6.8})
	# timbers over the street: steps, perches, somewhere to land
	for e: Array in [["y2", E, 7.0, 6.5], ["y2", E, 12.0, 3.4], ["y10", W, 11.0, 3.5], ["y13", W, 20.0, 5.0], ["y7", O, 30.0, 3.5], ["y20", E, 60.5, 3.5],
			["y27", W, 56.0, 6.5], ["y27", W, 62.0, 3.5], ["y23", E, 68.0, 3.6], ["y26", E, 83.0, 6.5], ["y5", E, 45.0, 3.5]]:
		k.stub(e[0], e[1], e[2], e[3])


static func _cloth(k: LayoutKit) -> void:
	# gold over the market street, wet on yellow days
	k.cross("y2", "y10", 8.0, "mid", [[Y], [Y]], {"h": 2.0, "y": 5.9})
	k.cross("y2", "y10", 12.5, "mid", [[Y, DAILY]], {"h": 2.2, "y": 6.2})
	k.cross("y4", "y13", 20.5, "mid", [[Y], [B, [1]]], {"h": 2.2})
	k.cross("y8", "y16", 33.0, "mid", [[Y], [Y]], {"y": 5.7})
	k.cross("y23", "y29", 69.0, "mid", [[Y], [R, [2]]])
	k.cross("y26", "y32", 85.0, "mid", [[Y], [Y]])
	k.cross("y26", "y32", 90.0, "mid", [[Y]])
	k.cross("y7", "y20", 36.0, "mid", [[Y], [Y]])
	k.cross("y6", "y19", 22.5, "mid", [[Y], [Y]], {"y": 5.5})
	k.cross("y5", "y18", 9.0, "mid", [[Y], [Y, DAILY]])
	k.cross("y17", "y28", 86.0, "mid", [[Y], [Y]])
	# lanes: cloth low enough to walk through
	k.cross("y1", "y3", 31.0, "low", [[Y]])
	k.cross("y11", "y12", 9.0, "low", [[Y, DAILY]])
	k.cross("y13", "y14", 22.0, "low", [[B, [0, 1]]])
	k.cross("y14", "y15", 24.0, "low", [[Y]])
	k.cross("y6", "y7", 38.0, "low", [[R, [1, 2]]])
	k.cross("y18", "y19", 59.0, "low", [[Y]])
	k.cross("y21", "y22", 73.0, "low", [[Y, DAILY]])
	k.cross("y22", "y23", 71.0, "low", [[Y]])
	k.cross("y29", "y30", 72.0, "low", [[Y]])
	k.cross("y27", "y28", 58.0, "low", [[R, [0, 2]]])
	k.cross("y32", "y33", 87.0, "low", [[Y]])
	# drying yards on the flat roofs, run straight through them
	k.roof_line("y1", "z", 31.0, [[Y], [Y]])
	k.roof_line("y4", "z", 41.0, [[Y], [Y, DAILY]])
	k.roof_line("y6", "x", 37.5, [[Y], [Y], [Y]])
	k.roof_line("y11", "x", 9.0, [[Y], [R, [1]]])
	k.roof_line("y13", "z", 60.0, [[Y], [Y]])
	k.roof_line("y19", "x", 58.5, [[Y], [B, [2]]])
	k.roof_line("y21", "x", 74.0, [[Y], [Y, DAILY]])
	k.roof_line("y23", "z", 40.0, [[Y], [Y]])
	k.roof_line("y28", "z", 82.0, [[Y], [Y]])
	k.roof_line("y28", "z", 88.0, [[Y], [Y, DAILY]])
	k.roof_line("y29", "x", 71.0, [[Y], [Y]])
	k.roof_line("y33", "x", 87.0, [[Y], [Y]])
	k.roof_line("y25", "z", 26.0, [[Y], [Y]])
	k.swing("y4", "y13", 20.6, 3.8)
	k.swing("y23", "y29", 68.6, 4.4)
	k.swing("y13", "y4", 25.3, 3.0)
	k.swing("y29", "y23", 74.3, 2.8)
	# long banners from roof to street
	k.banner("y8", O, 42.0, 2.6)
	k.banner("y5", O, 9.0, 2.4)
	k.banner("y27", W, 59.0, 2.6, Y, DAILY)
	k.banner("y30", N, 72.0, 2.6)
	k.banner("y12", O, 84.0, 2.4)
	k.banner("y17", W, 36.0, 2.4)
	k.banner("y26", E, 88.0, 2.4)
	k.banner("y14", O, 77.0, 2.2)
	k.banner("hall", O, 66.0, 2.4, Y, DAILY, {"low": 3.4, "out": 0.9})


static func _street_level(k: LayoutKit) -> void:
	# shop awnings down both sides of the market street and round the square
	for e: Array in [["y2", E, 9.5, 4.0], ["y4", E, 21.5, 3.6], ["y8", E, 34.7, 3.0], ["y10", W, 7.0, 3.6], ["y13", W, 22.5, 3.2], ["y16", W, 35.5, 3.0],
			["hall", W, 41.7, 2.4], ["y7", O, 34.0, 3.4], ["y20", E, 57.0, 3.4], ["y20", N, 32.5, 3.4], ["y19", N, 25.5, 3.2], ["y27", W, 58.6, 0.0], ["y23", E, 73.0, 3.8],
			["y29", W, 71.0, 4.0], ["y32", W, 85.0, 3.6], ["y26", E, 86.0, 0.0], ["y18", N, 9.5, 3.8], ["y28", N, 81.0, 4.0], ["y28", N, 87.0, 3.6], ["y6", N, 18.5, 3.8],
			["y3", W, 23.0, 3.6], ["y12", N, 87.0, 3.6], ["y1", N, 32.0, 3.2], ["y22", N, 24.5, 3.4], ["y25", N, 28.0, 3.2], ["y30", N, 70.0, 0.0], ["y5", O, 12.4, 2.8], ["y10", W, 12.1, 3.0], ["y17", O, 86.0, 3.2]]:
		if e[3] > 0.0:
			k.awning(e[0], e[1], e[2], e[3], {"striped": int(e[2]) % 3 != 0})
	# stalls round the well
	k.prop("well", 50, 50)
	for e: Array in [["a", 42.5, 42.5, 0.0], ["b", 46.5, 42.3, 0.0], ["c", 54.5, 42.4, 0.0], ["b", 42.4, 47.0, 90.0], ["cloth", 57.6, 46.8, -90.0], ["a", 57.6, 53.8, -90.0],
			["c", 42.4, 54.4, 90.0], ["cloth", 45.5, 57.7, 180.0], ["b", 54.6, 57.7, 180.0]]:
		k.stall(e[0], e[1], e[2], e[3])
	# and along the walls of the market street, under the shop awnings
	for e: Array in [["b", 53.2, 6.4, -90.0], ["b", 46.8, 13.0, 90.0], ["a", 53.2, 12.1, -90.0], ["b", 46.8, 19.9, 90.0], ["b", 53.2, 20.2, -90.0], ["cloth", 46.8, 24.4, 90.0],
			["b", 46.8, 36.8, 90.0], ["c", 53.2, 36.7, -90.0], ["b", 53.2, 74.4, -90.0], ["a", 46.8, 82.2, 90.0], ["cloth", 12.4, 46.8, 0.0],
			["a", 27.3, 53.2, 180.0], ["b", 69.6, 53.2, 180.0], ["c", 63.6, 45.8, 0.0], ["a", 82.2, 53.2, 180.0], ["c", 86.0, 46.8, 0.0]]:
		k.stall(e[0], e[1], e[2], e[3], {"awning": false})
	for e: Array in [["cart", 47.6, 29.5, 20], ["cart", 60.0, 60.0, 35], ["barrel", 46.7, 6.0, 0], ["barrel", 46.8, 6.9, 0],
			["crate", 53.4, 14.6, 12], ["crate", 53.3, 15.6, -8], ["crate", 53.4, 16.5, 20], ["crate", 46.9, 30.4, 30], ["barrel", 39.0, 47.0, 0], ["barrel", 39.8, 47.1, 0], ["sack", 40.6, 41.2, 0],
			["sack", 41.0, 40.4, 60], ["basket_fruit", 44.6, 43.6, 0], ["basket_lemon", 56.6, 43.5, 0], ["basket_cloth", 56.2, 48.4, 0], ["basket_fruit", 48.2, 57.0, 0], ["basket", 44.0, 47.6, 0],
			["bench", 47.6, 50.0, 90], ["bench", 52.4, 50.0, 90], ["bench", 9.0, 65.5, 0], ["bench", 74.6, 45.4, 0], ["lamp_post", 45.2, 45.2, 0], ["lamp_post", 54.8, 54.8, 0],
			["lamp_post", 54.8, 45.2, 0], ["lamp_post", 45.2, 54.8, 0], ["lamp_post", 47.0, 16.8, 0], ["lamp_post", 53.0, 64.8, 0], ["lamp_post", 20.0, 47.0, 0], ["lamp_post", 74.0, 53.0, 0],
			["lamp_post", 3.2, 50.0, 0], ["lamp_post", 26.0, 30.0, 0], ["pot_lemon", 38.6, 53.2, 0], ["pot_lemon", 53.2, 38.8, 0], ["pot_herb", 53.0, 28.2, 0], ["pot_ivy", 46.8, 17.6, 0],
			["pot_herb", 15.8, 66.0, 0], ["pot_lemon", 61.4, 46.0, 0], ["pot_lemon", 61.4, 40.3, 0], ["crate", 16.4, 82.0, 10], ["crate", 17.3, 82.2, -12], ["crate", 16.7, 82.0, 25, 0.8],
			["crate", 80.8, 47.4, 5], ["crate", 81.6, 47.0, 40], ["barrel", 68.0, 65.6, 0], ["barrel", 68.8, 66.2, 0], ["cart", 80.2, 66.0, 10], ["crate", 31.6, 66.0, 15], ["sack", 32.6, 79.6, 0],
			["barrel", 67.8, 89.0, 0], ["barrel", 67.8, 88.2, 0], ["crate", 78.8, 29.6, 8], ["crate", 79.7, 29.4, 30], ["tree_olive", 57.4, 62.4, 0], ["tree_lemon", 2.2, 30.0, 0], ["tree_lemon", 26.0, 48.2, 0],
			["basket_fruit", 47.8, 14.6, 0], ["basket_fruit", 52.4, 8.2, 0], ["basket_fruit", 52.5, 10.3, 0], ["basket_fruit", 47.7, 21.6, 0], ["basket_fruit", 52.3, 21.9, 0],
			["crate", 53.4, 24.4, 6], ["crate", 46.6, 33.0, -10], ["basket_fruit", 47.9, 38.4, 0], ["crate", 53.4, 38.4, 15],
			["basket_fruit", 52.2, 75.9, 0], ["barrel", 53.4, 77.2, 0], ["crate", 53.4, 88.4, 10],
			["basket_fruit", 13.9, 47.6, 0], ["basket_fruit", 28.8, 52.6, 0], ["crate", 30.8, 46.7, 12], ["barrel", 36.6, 46.6, 0], ["crate", 71.4, 53.4, -8], ["basket_fruit", 65.2, 46.4, 0],
			["crate", 83.8, 53.4, 10], ["crate", 88.0, 46.6, 14], ["basket_fruit", 84.5, 47.6, 0],
			["crate", 15.5, 57.0, 9], ["barrel", 15.4, 62.4, 0], ["pot_lemon", 18.6, 56.0, 0], ["crate", 18.6, 61.6, 25], ["pot_lemon", 15.5, 70.6, 0], ["crate", 18.5, 75.4, -12],
			["crate", 80.4, 21.6, 10], ["pot_lemon", 83.5, 24.6, 0], ["crate", 78.6, 34.0, -8], ["pot_lemon", 75.5, 57.4, 0], ["crate", 75.5, 60.6, 15], ["pot_lemon", 81.5, 75.4, 0], ["crate", 78.5, 71.2, 12]]:
		k.prop(e[0], e[1], e[2], e[4] if e.size() > 4 else 0.0, e[3])
	# the dyers' roof beside the lookout, with vats
	for e: Array in [["y4", "vat", -2.6, 2.6, 0, Y], ["y4", "vat", -2.6, -2.4, 0, R], ["y6", "vat", 3.4, -4.0, 0, Y], ["y23", "vat", 3.6, 3.0, 0, Y], ["y28", "vat", -5.6, 2.8, 0, B], ["y28", "vat", -5.6, -2.6, 0, Y]]:
		k.on_roof(e[0], e[1], e[2], e[3], e[4], {"dye": e[5]})
	for e: Array in [["y1", "crate", 3.2, 3.4, 10], ["y1", "barrel", 3.6, -3.8, 0], ["y1", "pot_ivy", -3.6, 3.8, 0], ["y6", "crate", -3.6, 4.4, 20], ["y6", "basket_cloth", 2.0, 2.0, 0], ["y11", "barrel", 3.4, 3.8, 0],
			["y11", "crate", -3.0, -4.0, 14], ["y13", "crate", 4.6, 2.6, 0], ["y13", "basket_cloth", 1.0, 1.4, 0], ["y16", "pot_lemon", 2.8, 2.2, 0], ["y16", "barrel", -2.9, -2.4, 0], ["y19", "crate", 3.8, 3.6, 12],
			["y19", "basket_cloth", 0.0, 1.5, 0], ["y21", "crate", -4.0, 4.6, 0], ["y21", "barrel", 4.2, -4.6, 0], ["y23", "crate", -4.8, -3.6, 18], ["y25", "crate", -4.6, 3.4, 0], ["y29", "barrel", 3.6, 3.8, 0], ["y29", "crate", -3.6, -3.8, 22],
			["y33", "crate", 3.8, 3.4, 8], ["y15", "pot_herb", 2.6, 3.4, 0], ["y15", "crate", -2.4, -3.6, 0], ["y7", "pot_broken", 3.4, -2.0, 0], ["y3", "pot_herb", 2.0, 0.0, 0], ["y20", "pot_ivy", -2.0, 0.2, 0], ["y2", "pot_broken", 1.0, 3.4, 0]]:
		k.on_roof(e[0], e[1], e[2], e[3], e[4])
	for e: Array in [["y2", E, 5.0], ["y10", W, 13.2], ["y4", E, 19.4], ["y20", N, 37.0], ["y5", O, 5.4], ["y18", N, 14.0], ["y27", N, 70.5], ["y29", W, 75.0], ["y26", E, 81.0], ["y12", N, 91.0], ["y3", W, 27.0]]:
		var p := k.on_wall(e[0], e[1], e[2], 2.9)
		k.prop("lantern", p.x, p.z, p.y, e[1] * 90.0)
	k.ground(38, 38, 62, 62, "flags")
	k.ground(62, 31, 78, 45, "flags")


static func _people(k: LayoutKit) -> void:
	k.street([Vector2(50, 0), Vector2(50, 40), Vector2(44.5, 45), Vector2(44.5, 55), Vector2(50, 60.5), Vector2(50, 94)], 6.5)
	k.street([Vector2(50, 40), Vector2(55.5, 45), Vector2(55.5, 55), Vector2(50, 60.5)], 5.0)
	k.street([Vector2(0, 50), Vector2(38, 50), Vector2(44.5, 50)], 6.0)
	k.street([Vector2(55.5, 50), Vector2(94, 50)], 6.0)
	k.street([Vector2(0, 30), Vector2(50, 30)], 3.2)
	k.street([Vector2(25.5, 16.3), Vector2(50, 16.6), Vector2(75, 16.6), Vector2(94, 16.2)], 3.0)
	k.street([Vector2(25.5, 0), Vector2(25.5, 30)], 2.6)
	k.street([Vector2(50, 29), Vector2(80, 29), Vector2(94, 30)], 2.4)
	k.street([Vector2(80, 29), Vector2(80, 50)], 3.0)
	k.street([Vector2(26, 30), Vector2(26, 50)], 3.0)
	k.street([Vector2(75, 0), Vector2(75, 16.6)], 3.0)
	k.street([Vector2(68, 16.6), Vector2(68, 29)], 3.0)
	k.street([Vector2(82, 16.4), Vector2(82, 29)], 3.0)
	k.street([Vector2(0, 66), Vector2(32, 66), Vector2(32, 64), Vector2(50, 64)], 3.0)
	k.street([Vector2(17, 50), Vector2(17, 82), Vector2(18, 94)], 3.0)
	k.street([Vector2(0, 82), Vector2(17, 82)], 3.0)
	k.street([Vector2(17, 80), Vector2(32, 80), Vector2(34, 78), Vector2(50, 78)], 2.6)
	k.street([Vector2(32, 66), Vector2(32, 80)], 3.0)
	k.street([Vector2(34, 78), Vector2(34, 94)], 3.0)
	k.street([Vector2(50, 64), Vector2(60, 65), Vector2(66, 66), Vector2(94, 66)], 3.0)
	k.street([Vector2(74, 50), Vector2(74, 66)], 3.0)
	k.street([Vector2(66, 66), Vector2(66, 78), Vector2(50, 78)], 3.0)
	k.street([Vector2(66, 79), Vector2(94, 81.6)], 2.8)
	k.street([Vector2(68, 79.2), Vector2(68, 94)], 3.0)
	k.street([Vector2(80, 66), Vector2(80, 80.3), Vector2(82, 82), Vector2(82, 94)], 3.0)
	k.street([Vector2(55.5, 45), Vector2(59.5, 42), Vector2(64, 41.7), Vector2(70, 41)], 1.6)
	for e: Array in [[48.6, 46.5, 4], [52.0, 38.8, 3], [40.6, 50.6, 3], [58.6, 49.0, 4], [50.4, 73.0, 3], [12.0, 51.0, 3], [51.0, 22.0, 3], [80.0, 51.0, 4], [26.0, 47.0, 3], [67.0, 38.0, 3]]:
		k.spot("group", Vector3(e[0], 0, e[1]), 0.0, {"count": e[2]})
	for e: Array in [[47.6, 50.0, PI * 0.5], [52.4, 50.0, -PI * 0.5], [9.0, 65.5, 0.0], [74.6, 45.4, 0.0]]:
		k.spot("sit", Vector3(e[0], 0, e[1]), e[2])
	for e: Array in [[51.8, 16.8], [52.4, 71.0], [18.0, 47.2], [79.0, 53.0]]:
		k.spot("sweep", Vector3(e[0], 0, e[1]))
	k.patrol([Vector2(50, 10), Vector2(50, 36), Vector2(44.5, 50), Vector2(50, 62), Vector2(55.5, 50)])
	k.flow(Vector2(50, 2), Vector2(50, 92), 3.0)
	k.flow(Vector2(2, 50), Vector2(92, 50), 3.0)
	k.flow(Vector2(25.5, 2), Vector2(82, 92))
	k.perch("yellow_tower", "y8", 0, 0)
	k.perch("yellow_tower_south", "y30", 0, 0)
	k.perch("yellow_roof", "y12", 0, 0)
	k.marker("yellow_start", Vector3(50, 0, 34), PI)
	k.marker("yellow_well", Vector3(50, 0, 47.4), PI)
	k.marker("yellow_edge", Vector3(90, 0, 50), PI * 0.5)
	k.marker("home_yellow", Vector3(31.5, 6.4, 9), 0.0)
	k.marker("yellow_dyers", Vector3(41.5, 6.4, 23.2), 0.0)


static func _mark(k: LayoutKit, building: String, make: String, opt := {}) -> void:
	var e := {"kind": "landmark", "building": building, "make": make}
	e.merge(opt)
	k.d.interiors.append(e)


static func _landmarks(k: LayoutKit) -> void:
	_mark(k, "y8", "noon_tower")
	_mark(k, "y30", "scarecrow")
	_mark(k, "y23", "well_canopy", {"at": Vector3(50, 0, 50)})
	_mark(k, "y23", "drying_screen", {"at": Vector3(57.4, 0, 59.4), "yaw": 45.0})
	_mark(k, "y2", "gate", {"at": Vector3(50, 0, 4.6), "yaw": 0.0, "w": 8.0})
	_mark(k, "y28", "gate", {"at": Vector3(91.2, 0, 50), "yaw": 90.0, "w": 8.0})
	_mark(k, "hall", "loggia", {"at": Vector3(73.0, 0, 45), "bays": 4, "step": 2.4, "out": 2.2})
	for e: Array in [["y2", E, 11.7, "loaf", "7a3a22"], ["y10", W, 15.0 - 1.4, "fish", "24427a"], ["y4", E, 25.6, "shears", "7a2430"], ["y13", W, 18.9, "pear", "24564a"], ["y16", W, 37.4, "boot", "e2c890"],
			["y8", E, 32.2, "jug", "24427a"], ["y23", E, 74.8, "dyers", "efe4c8"], ["y29", W, 67.0, "pear", "24427a"], ["y20", N, 30.2, "loaf", "24564a"], ["y27", N, 63.2, "jug", "24427a"], ["y28", N, 84.4, "shears", "7a2430"], ["y7", O, 37.2, "fish", "24427a"]]:
		_mark(k, e[0], "sign", {"side": e[1], "at": e[2], "sign": e[3], "tint": e[4]})
	for e: Array in [["y7", W, 37.3, "mended"], ["hall", E, 40.7, "chalk"], ["y3", O, 30.6, "blocked"], ["y3", N, 35.0, "chalk"], ["y3", W, 26.1, "heights"],
			["y4", E, 20.0, "notices"], ["y16", W, 36.7, "shrine", Dye.YELLOW], ["y10", O, 62.0, "blocked"], ["y10", W, 5.9, "pegs"], ["y2", O, 41.3, "chalk"],
			["y8", N, 40.4, "mended"], ["y22", N, 27.6, "shrine", Dye.GREEN], ["y23", O, 38.3, "blocked"], ["y28", W, 59.0, "pegs"], ["y29", E, 67.9, "notices"],
			["y29", N, 62.0, "mended"], ["y27", O, 70.1, "chalk"], ["y30", N, 72.0, "pegs"], ["y31", N, 89.8, "blocked"], ["y33", N, 77.9, "mended"],
			["y18", E, 59.0, "chalk"], ["y19", O, 27.1, "heights"], ["y14", N, 77.9, "notices"], ["y13", E, 24.0, "dye_run", Dye.BLUE], ["y32", W, 84.0, "dye_run", Dye.YELLOW],
			["y6", N, 18.0, "dye_run", Dye.YELLOW], ["y19", E, 68.0, "dye_run", Dye.GREEN]]:
		_mark(k, e[0], "tale", {"side": e[1], "at": e[2], "tale": e[3], "dye": e[4] if e.size() > 4 else Dye.NONE})


## Three washing days. What hangs in `_cloth` hangs always; this is on top of it.
static func _days(k: LayoutKit) -> void:
	DayKit.on(k, 0, _wash_day.bind(k))
	DayKit.on(k, 1, _windy_day.bind(k))
	DayKit.on(k, 2, _market_day.bind(k))


## The first wash of the week: yellow in every lane, few people about. The
## porters' store has a line to swing on over the west street.
static func _wash_day(k: LayoutKit) -> void:
	var d := [0]
	k.cross("y4", "y8", 42.0, "low", [[Y, d]])
	k.cross("y30", "y33", 73.0, "low", [[Y, d]])
	k.cross("y13", "y16", 58.0, "low", [[Y, d]])
	k.cross("y24", "y21", 10.0, "low", [[Y, d]])
	k.cross("y20", "y23", 36.0, "low", [[R, d]])
	k.cross("y14", "hall", 76.0, "mid", [[Y, d]])
	k.roof_line("y15", "x", 23.0, [[Y, d], [Y, d]])
	k.swing("y19", "y6", 20.9, 2.8)
	k.stall("cloth", 12.0, 49.6, 0.0)
	k.stall("cloth", 24.0, 50.4, 180.0)
	for e: Array in [["cart", 33.5, 48.3, 95], ["cart", 88.0, 50.8, 80], ["basket_cloth", 39.6, 29.0, 0], ["basket_cloth", 71.4, 79.0, 0], ["basket_cloth", 60.0, 28.0, 0]]:
		k.prop(e[0], e[1], e[2], 0.0, e[3])
	k.spot("group", Vector3(17.0, 0, 49.0), 0.0, {"count": 3})
	k.spot("group", Vector3(74.0, 0, 62.0), 0.0, {"count": 3})
	k.spot("sweep", Vector3(34.6, 0, 80.6))
	k.patrol([Vector2(10, 50), Vector2(34, 50), Vector2(44.5, 50)])
	k.patrol([Vector2(66, 50), Vector2(90, 50), Vector2(80, 40), Vector2(80, 30)])
	k.patrol([Vector2(50, 70), Vector2(50, 90), Vector2(34, 78), Vector2(32, 66)])


## Wind from the harbour: the dyers rent out blue and red, and a plank joins the
## market house to the roofs south of it.
static func _windy_day(k: LayoutKit) -> void:
	var d := [1]
	k.cross("y2", "y4", 41.0, "low", [[B, d]])
	k.cross("y15", "y17", 88.0, "low", [[Y, d]])
	k.cross("y25", "y26", 88.0, "low", [[Y, d]])
	k.cross("y31", "y34", 88.0, "low", [[R, d]])
	k.cross("y20", "y23", 36.0, "low", [[Y, d]])
	k.cross("hall", "y28", 77.4, "mid", [[Y, d], [Y, d]])
	k.roof_line("y16", "z", 58.0, [[Y, d], [B, d]])
	k.beam("hall", "y28", 76.6, {"y": 7.0, "over": 0.4})
	k.stall("cloth", 24.0, 50.4, 180.0)
	k.stall("cloth", 84.0, 49.6, 0.0)
	k.stall("cloth", 49.6, 79.0, 90.0)
	for e: Array in [["cart", 33.5, 51.0, 85], ["crate", 40.0, 29.3, 25], ["basket_cloth", 87.0, 29.0, 0], ["basket_cloth", 33.4, 86.4, 0]]:
		k.prop(e[0], e[1], e[2], 0.0, e[3])
	k.spot("group", Vector3(22.0, 0, 48.4), 0.0, {"count": 3})
	k.spot("group", Vector3(86.0, 0, 51.6), 0.0, {"count": 3})
	k.spot("sweep", Vector3(56.0, 0, 62.4))
	k.patrol([Vector2(50, 70), Vector2(50, 90), Vector2(34, 78), Vector2(32, 66)])
	k.patrol([Vector2(68, 16.6), Vector2(68, 29), Vector2(80, 29), Vector2(80, 50), Vector2(66, 50)])
	k.patrol([Vector2(10, 50), Vector2(17, 50), Vector2(17, 82)])


## Market day: stalls down the middle of every street, twice the talk, three
## rounds of wardens, and one long leap from the clock tower over all of it.
static func _market_day(k: LayoutKit) -> void:
	var d := [2]
	k.cross("y4", "y8", 40.0, "low", [[B, d]])
	k.cross("y14", "hall", 74.0, "low", [[Y, d]])
	k.cross("y30", "y33", 76.0, "low", [[Y, d]])
	k.cross("y7", "y20", 31.5, "mid", [[Y, d], [Y, d]])
	k.cross("y13", "y16", 58.0, "mid", [[Y, d]])
	k.roof_line("y25", "x", 85.0, [[Y, d], [B, d]])
	k.swing("y8", "y16", 34.7, 4.2)
	for e: Array in [["a", 49.8, 16.8, 90.0], ["b", 49.6, 79.0, 90.0], ["cloth", 12.0, 50.2, 0.0], ["a", 24.0, 50.4, 180.0], ["b", 66.0, 50.4, 180.0], ["a", 84.0, 49.6, 0.0]]:
		k.stall(e[0], e[1], e[2], e[3])
	for e: Array in [["cart", 34.0, 48.4, 95], ["basket_fruit", 48.6, 18.0, 0], ["basket_lemon", 64.6, 51.4, 0], ["basket_fruit", 82.6, 48.6, 0], ["basket", 51.0, 80.0, 0], ["sack", 22.4, 51.0, 0], ["sack", 13.6, 51.0, 30]]:
		k.prop(e[0], e[1], e[2], 0.0, e[3])
	for e: Array in [[50.6, 27.0, 4], [50.4, 69.6, 4], [18.4, 51.8, 4], [30.6, 50.6, 3], [70.4, 49.4, 4], [74.0, 58.0, 3]]:
		k.spot("group", Vector3(e[0], 0, e[1]), 0.0, {"count": e[2]})
	k.patrol([Vector2(50, 8), Vector2(50, 36), Vector2(26, 30), Vector2(26, 50), Vector2(44.5, 50)])
	k.patrol([Vector2(55.5, 50), Vector2(90, 50), Vector2(74, 50), Vector2(74, 66), Vector2(60, 65)])
	k.patrol([Vector2(50, 62), Vector2(50, 90), Vector2(34, 78), Vector2(32, 66)])
