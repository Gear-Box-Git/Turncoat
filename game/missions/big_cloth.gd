class_name BigCloth
extends Node3D
## Oda's cloth: six squares on a line in the square, one for each colour. A
## square is white, with a scrap of its colour pinned to it, until Ilo has
## pressed a coat of that colour on it. From then on it drips like any washing:
## red and yellow pressed, orange is two steps away. Later it hangs between two
## towers.
##
## Local X runs along the line; the origin is on the ground under its middle.

const ORDER := [Dye.RED, Dye.ORANGE, Dye.YELLOW, Dye.GREEN, Dye.BLUE, Dye.PURPLE]
const STEP := 1.7
const TOP := 2.35

var _sheets := {} ## dye -> Cloth
var _scraps := {} ## dye -> Node3D
var _line: Node3D
var _hung: Array[Cloth] = []
var city: City


static func make(p_city: City, at: Vector3, yaw: float) -> BigCloth:
	var b := BigCloth.new()
	b.city = p_city
	b.position = at
	b.rotation.y = yaw
	return b


func _ready() -> void:
	_line = Node3D.new()
	add_child(_line)
	for i in ORDER.size():
		_sheets[ORDER[i]] = _sheet(Dye.NONE, Vector2(STEP - 0.08, 1.75), spot(i) + Vector3.UP * TOP, _line)
		var scrap := Node3D.new() # pinned to either side
		_line.add_child(scrap)
		for side: float in [-0.2, 0.2]:
			_sheet(ORDER[i], Vector2(0.5, 0.55), spot(i) + Vector3(0, TOP - 0.1, side), scrap)
		_scraps[ORDER[i]] = scrap


static func spot(i: int) -> Vector3:
	return Vector3((i - (ORDER.size() - 1) * 0.5) * STEP, 0, 0)


## Dry, so nobody is dyed by it.
func _sheet(dye: int, size: Vector2, at: Vector3, to: Node3D) -> Cloth:
	var c := Cloth.make(dye, false, size)
	to.add_child(c)
	c.position = at
	return c


func colour(dye: int) -> void:
	if _line == null:
		return
	var i := ORDER.find(dye)
	var old: Cloth = _sheets[dye]
	if old.dye == dye:
		return
	old.queue_free()
	_sheets[dye] = _sheet(dye, Vector2(STEP - 0.08, 1.75), spot(i) + Vector3.UP * TOP, _line)
	_sheets[dye].wet = true
	city.add_cloth(_sheets[dye])
	_scraps[dye].visible = false


## Down from the line and under Ilo's arm.
func take_down() -> void:
	if _line != null:
		_line.queue_free()
		_line = null


## Half of it, or all, on the rope between the towers.
func hang(a: Vector3, b: Vector3, half: int) -> void:
	var w := a.distance_to(b) / ORDER.size()
	for i in ORDER.size():
		if (i < ORDER.size() / 2) != (half == 0) or _hung.any(func(c: Cloth) -> bool: return c.get_meta(&"n") == i):
			continue
		var c := _sheet(ORDER[i], Vector2(w - 0.06, 5.2), Vector3.ZERO, self)
		c.set_meta(&"n", i)
		c.global_transform = Transform3D(Basis(), a.lerp(b, (i + 0.5) / ORDER.size()))
		_hung.append(c)
