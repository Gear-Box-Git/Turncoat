class_name CityPalette
extends RefCounted
## Limewash, paint and glaze by quarter. Chosen so a dyed coat stands out from every wall.

const WALLS := {
	Quarter.YELLOW: ["d9bd94", "cda981", "d8b09a", "e9d8bc", "c6a27e", "dcc7a6", "d3a895", "e4d2b0"],
	Quarter.RED: ["e6d2bc", "d49c88", "dfb8a2", "ece0ce", "c88f7a", "dcc6a6", "d9b48c"],
	Quarter.BLUE: ["d3d6cf", "86a6b2", "e2dccb", "9bb8b8", "b4c4c4", "d9c8a8", "d6a48c"],
	Quarter.GREEN: ["dfd3ae", "b6bf94", "dcbf88", "ccb88e", "a5b48a", "e4dcc6", "d6a582"],
}
const SHUTTERS := {
	Quarter.YELLOW: ["d9982a", "c98a24", "3c8784", "4d7da8", "e0a63a"],
	Quarter.RED: ["a8262c", "b8383a", "2f7a78", "8c2630", "6d8fa8"],
	Quarter.BLUE: ["2c5fa6", "3a74b8", "24508c", "5e97b8", "d8d4c4"],
	Quarter.GREEN: ["2c7a56", "3c8c64", "24684a", "6f9c84", "d8c48c"],
}


static func pick(list: Array, r: float) -> Color:
	return Color.html(list[clampi(int(r * list.size()), 0, list.size() - 1)])


## A paint colour as the kit shader wants it.
static func custom(c: Color, seed_v: float) -> Color:
	var l := c.srgb_to_linear()
	return Color(l.r, l.g, l.b, seed_v)
