class_name Quarter
extends RefCounted
## The four quarters. Ground plan (metres, X east, Z south, Y up):
## Blue NW, Green NE, Red SW, Yellow SE; the square and Red Dome sit in the middle.

enum { YELLOW, RED, BLUE, GREEN }

const NAMES := ["Yellow quarter", "Red quarter", "Blue quarter", "Green quarter"]
const PLACE := ["The market", "The courts", "The harbour", "The gardens"]
const DYES := [Dye.YELLOW, Dye.RED, Dye.BLUE, Dye.GREEN]


static func at(p: Vector3) -> int:
	if p.x >= 0.0:
		return YELLOW if p.z >= 0.0 else GREEN
	return RED if p.z >= 0.0 else BLUE


static func dye(q: int) -> int:
	return DYES[q]
