class_name CityPalette
extends RefCounted
## Limewash, paint and glaze by quarter. Chosen so a dyed coat stands out from every wall.

## Limewash comes in four kinds, and no house wears its neighbour's. The quarter is told by
## roofs, trims and cloth, so every quarter may use them all.
const WALLS := {
	&"pink": ["dda08e", "d9ab9c", "cf9482"],
	&"ochre": ["d9bf94", "cdae84", "e0caa2"],
	&"blue": ["9db9c4", "8dadba", "b2c9cc"],
	&"white": ["efe9db", "e6dfce", "f3eee2"],
}
const WALL_MIX := { ## how often each comes up, in the order above
	Quarter.YELLOW: [0.32, 0.18, 0.24, 0.26],
	Quarter.RED: [0.16, 0.32, 0.24, 0.28],
	Quarter.BLUE: [0.28, 0.32, 0.12, 0.28],
	Quarter.GREEN: [0.32, 0.24, 0.20, 0.24],
}
const SHUTTERS := {
	Quarter.YELLOW: ["d9982a", "c98a24", "3c8784", "4d7da8", "e0a63a"],
	Quarter.RED: ["a8262c", "b8383a", "2f7a78", "8c2630", "6d8fa8"],
	Quarter.BLUE: ["2c5fa6", "3a74b8", "24508c", "5e97b8", "d8d4c4"],
	Quarter.GREEN: ["2c7a56", "3c8c64", "24684a", "6f9c84", "d8c48c"],
}


static func pick(list: Array, r: float) -> Color:
	return Color.html(list[clampi(int(r * list.size()), 0, list.size() - 1)])


## The kind of wall for a house: r picks by the quarter's mix from those that none of its neighbours has.
static func wall_kind(q: int, near: Dictionary, r: float) -> StringName:
	var kinds: Array = WALLS.keys()
	var least := INF
	for k: StringName in kinds:
		least = minf(least, near.get(k, 0))
	var sum := 0.0
	for i in kinds.size():
		if near.get(kinds[i], 0) <= least:
			sum += WALL_MIX[q][i]
	var left := r * sum
	for i in kinds.size():
		if near.get(kinds[i], 0) <= least:
			left -= WALL_MIX[q][i]
			if left <= 0.0:
				return kinds[i]
	return kinds[-1]


## Which kind a colour chosen by hand is closest to.
static func kind_of(c: Color) -> StringName:
	if c.s < 0.12:
		return &"white"
	if c.h > 0.35 and c.h < 0.75:
		return &"blue"
	return &"pink" if c.h < 0.07 or c.h > 0.9 else &"ochre"


## A paint colour as the kit shader wants it.
static func custom(c: Color, seed_v: float) -> Color:
	var l := c.srgb_to_linear()
	return Color(l.r, l.g, l.b, seed_v)
