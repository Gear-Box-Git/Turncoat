class_name Dye
extends RefCounted
## Dye colours, the mixing table and every non-colour cue that goes with them.

enum { NONE, RED, YELLOW, BLUE, ORANGE, GREEN, PURPLE }

const PRIMARIES: Array[int] = [RED, YELLOW, BLUE]
const ALL: Array[int] = [NONE, RED, YELLOW, BLUE, ORANGE, GREEN, PURPLE]
const NAMES := ["undyed", "red", "yellow", "blue", "orange", "green", "purple"]
## Hex values come from the design artifact.
const HEX := ["f0e6cf", "d8232f", "ffb81f", "1668d6", "f2762a", "18a06a", "7a35b8"]
const PATTERNS := ["plain", "diamonds", "dots", "waves", "chevrons", "stripes", "rings"]


static func is_primary(d: int) -> bool:
	return d == RED or d == YELLOW or d == BLUE


## Result of putting `added` on a still-wet `base`. Same colour keeps it;
## a mixed or empty base is simply replaced.
static func mix(base: int, added: int) -> int:
	if not is_primary(base) or not is_primary(added) or base == added:
		return added
	match [mini(base, added), maxi(base, added)]:
		[RED, YELLOW]: return ORANGE
		[RED, BLUE]: return PURPLE
		[YELLOW, BLUE]: return GREEN
	return added


static func color(d: int) -> Color:
	return Color.html(HEX[d])


static func label(d: int) -> String:
	return NAMES[d]


static func pattern(d: int) -> String:
	return PATTERNS[d]


static func from_name(n: String) -> int:
	return maxi(0, NAMES.find(n))
