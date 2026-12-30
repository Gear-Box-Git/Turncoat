class_name CrowdSpot
extends RefCounted
## Somewhere to be: a stall, a talking circle, a bench, a doorstep, a warden's round.

const KINDS: Array[StringName] = [&"stall", &"group", &"sweep", &"sit", &"patrol"]
const RING := 0.8

var kind: StringName = &"stall"
var pos := Vector3.ZERO
var yaw := 0.0
var quarter := 0
var size := 1
var points: Array[Vector3] = [] ## patrol only
var who: Dictionary = {} ## slot -> Npc


static func from_dict(d: Dictionary) -> CrowdSpot:
	var s := CrowdSpot.new()
	s.kind = StringName(str(d.get("kind", "stall")))
	s.pos = StreetGraph._vec(d.get("pos", Vector3.ZERO))
	s.yaw = float(d.get("yaw", 0.0))
	s.quarter = int(d.get("quarter", Quarter.at(s.pos)))
	s.size = int(d.get("count", {&"group": 4, &"stall": 2}.get(s.kind, 1)))
	for p: Variant in d.get("points", []):
		s.points.append(StreetGraph._vec(p))
	if s.kind == &"patrol" and not s.points.is_empty() and not d.has("pos"):
		s.pos = s.points[0]
	return s


func room() -> bool:
	return who.size() < size


func join(n: Npc) -> int:
	for i in size:
		if not who.has(i):
			who[i] = n
			return i
	return -1


func leave(n: Npc) -> void:
	for i: int in who.keys():
		if who[i] == n:
			who.erase(i)


## Where slot i stands and what it looks at.
func place(i: int) -> Vector3:
	if kind == &"group":
		var a := yaw + TAU * i / size
		return pos + Vector3(sin(a), 0, cos(a)) * RING
	var right := Vector3.RIGHT.rotated(Vector3.UP, yaw)
	return pos + right * (i - (size - 1) * 0.5) * 0.9


func looks_at(i: int) -> Vector3:
	return pos if kind == &"group" else place(i) + Vector3.FORWARD.rotated(Vector3.UP, yaw) * 2.0


## People of a talking circle who have actually arrived.
func present() -> int:
	var n := 0
	for i: int in who:
		if who[i].position.distance_to(place(i)) < 0.8:
			n += 1
	return n
