extends RefCounted
## The square round the Red Dome. Everyone's ground: undyed awnings, a fountain,
## and the avenues that divide the quarters. x -28..24, z -24..28.

const DOME := Vector3(-8, 0, 8)


static func data() -> Dictionary:
	var k := LayoutKit.new(Quarter.RED)
	k.dye = Dye.NONE
	k.d.interiors.append({"kind": "dome", "pos": DOME})
	k.ground(-28, -24, 24, 28, "flags")
	k.prop("fountain", 12, -12)
	for e: Array in [["lamp_post", 4.5, -4.5, 0], ["lamp_post", 20, -20, 0], ["lamp_post", 20, -4, 0], ["lamp_post", 4, -20, 0], ["lamp_post", 20, 22, 0], ["lamp_post", 6, 24, 0], ["lamp_post", -24, -8, 0], ["lamp_post", -24, 25, 0],
			["lamp_post", -11, -8, 0], ["bench", 12, -16.6, 0], ["bench", 12, -7.4, 0], ["bench", 7.4, -12, 90], ["bench", 16.6, -12, 90], ["tree_olive", 19, -9, 0], ["tree_olive", 19, -15, 0], ["tree_olive", 6, -19, 0],
			["tree_oak", 17, 11, 0], ["tree_oak", -20, -16, 0], ["pot_lemon", -5.0, 21.2, 0], ["pot_lemon", -11.0, 21.2, 0], ["pot_lemon", 14, 20, 0], ["cart", 18, 4, 30], ["cart", -14, -18, 100],
			["crate", 21.4, 14, 12], ["crate", 21.5, 15, -4], ["barrel", 21.6, 16, 0], ["bench", -20, -12.4, 0]]:
		k.prop(e[0], e[1], e[2], 0.0, e[3])
	for e: Array in [["b", 11, 7, 90.0, Dye.YELLOW], ["a", 11, 13, 90.0, Dye.RED], ["cloth", 15, 17.6, 180.0, Dye.GREEN], ["c", -8, -13, 0.0, Dye.BLUE], ["cloth", -3.4, -13, 0.0, Dye.RED]]:
		k.stall(e[0], e[1], e[2], e[3], {"dye": e[4]})
	# the avenues between quarters
	k.street([Vector2(0, -94), Vector2(0, -26), Vector2(5, -6), Vector2(7, 4), Vector2(8, 20), Vector2(0, 26), Vector2(0, 94)], 6.0)
	k.street([Vector2(-66, 0), Vector2(-26, 0), Vector2(-22, -4), Vector2(-8, -8), Vector2(5, -6), Vector2(24, 0), Vector2(94, 0)], 6.0)
	k.street([Vector2(-22, -4), Vector2(-24, 8), Vector2(-24, 24), Vector2(-8, 24), Vector2(0, 26)], 4.0)
	k.street([Vector2(-8, 24), Vector2(-8, 18.8)], 3.0)
	k.street([Vector2(8, 20), Vector2(25.5, 16.3)], 4.0)
	k.street([Vector2(5, -6), Vector2(12, -18), Vector2(0, -26)], 4.0)
	for e: Array in [[12, -8.4, 4], [16, -5, 3], [15, 3, 4], [-17, -9, 3], [4, 23, 3]]:
		k.spot("group", Vector3(e[0], 0, e[1]), 0.0, {"count": e[2]})
	for e: Array in [[12, -16.6, 0.0], [12, -7.4, PI], [7.4, -12, -PI * 0.5]]:
		k.spot("sit", Vector3(e[0], 0, e[1]), e[2])
	k.patrol([Vector2(-8, 21), Vector2(8, 20), Vector2(6, -4), Vector2(-22, -4), Vector2(-24, 20)])
	k.patrol([Vector2(5, -6), Vector2(14, -18), Vector2(12, -9)]) # not by the ways out: whoever is caught there comes back to be caught again
	k.flow(Vector2(0, -90), Vector2(0, 90), 2.0)
	k.flow(Vector2(-60, 0), Vector2(90, 0), 2.0)
	k.wall(21.8, 0.9, 21.8, 6.4, 2.4) # out of sight of the square by the way into the market
	k.marker("square", Vector3(12, 0, -5.5), PI)
	k.marker("square_dome_front", Vector3(-8, 0, 23), 0.0)
	k.marker("edge_yellow", Vector3(24, 0, 2), -PI * 0.5)
	k.marker("edge_red", Vector3(-26, 0, 2), PI * 0.5)
	k.marker("edge_blue", Vector3(-26, 0, -4), PI * 0.5)
	k.marker("edge_green", Vector3(4, 0, -24), 0.0)
	_days(k)
	return k.d


## White sheets dry on the square: no dye in them, but a coat can change behind one.
static func _washing(k: LayoutKit, a: Vector3, b: Vector3) -> void:
	for p: Vector3 in [a, b]:
		k.prop("pole", p.x, p.z, 0.0, 0.0, {"h": 3.0, "solid": true})
	k.line(a + Vector3.UP * 2.85, b + Vector3.UP * 2.85, [[Dye.NONE], [Dye.NONE]], {"h": 2.2, "w": 2.5})


static func _days(k: LayoutKit) -> void:
	DayKit.on(k, 0, func() -> void: # quiet: sheets by the green side, a stall by the trees
		_washing(k, Vector3(-19.5, 0, -20.5), Vector3(-13.5, 0, -20.5))
		k.stall("c", 17.4, 24.6, 180.0, {"dye": Dye.YELLOW})
		k.spot("group", Vector3(-17.5, 0, 25.6), 0.0, {"count": 3})
		k.spot("sweep", Vector3(10.0, 0, -20.6))
		k.patrol([Vector2(-22, -4), Vector2(-8, -8), Vector2(5, -6)]))
	DayKit.on(k, 1, func() -> void: # windy: washing on the market side, goods under cover
		_washing(k, Vector3(15.6, 0, 7.4), Vector3(21.4, 0, 7.4))
		k.stall("cloth", -14.6, -21.6, 0.0, {"dye": Dye.BLUE})
		k.prop("crate", -11.6, -21.8, 0.0, 14.0)
		k.prop("crate", -11.5, -21.7, 0.8, -8.0, {"scale": 0.8})
		k.spot("group", Vector3(19.0, 0, -11.8), 0.0, {"count": 4})
		k.patrol([Vector2(-8, -8), Vector2(0, -26), Vector2(0, -50)]))
	DayKit.on(k, 2, func() -> void: # busy: stalls from every quarter
		_washing(k, Vector3(-19.5, 0, -20.5), Vector3(-13.5, 0, -20.5))
		k.stall("b", 17.4, 24.6, 180.0, {"dye": Dye.YELLOW})
		k.stall("a", 12.0, -21.8, 0.0, {"dye": Dye.GREEN})
		k.stall("cloth", -10.4, -21.8, 0.0, {"dye": Dye.BLUE})
		k.spot("group", Vector3(-17.5, 0, 25.6), 0.0, {"count": 4})
		k.spot("group", Vector3(16.4, 0, 21.0), 0.0, {"count": 3})
		k.patrol([Vector2(-24, 8), Vector2(-24, 24), Vector2(-8, 24), Vector2(0, 26)])
		k.patrol([Vector2(-8, -8), Vector2(5, -6), Vector2(0, -18)]))
