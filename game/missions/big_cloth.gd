class_name BigCloth
extends Node3D
## Oda's cloth: six squares on a line in the square, one for each colour. A
## square is white, with a scrap of its colour pinned to it, until Ilo has
## pressed a coat of that colour on it. Later it hangs between two towers.
##
## Local X runs along the line; the origin is on the ground under its middle.

const ORDER := [Dye.RED, Dye.ORANGE, Dye.YELLOW, Dye.GREEN, Dye.BLUE, Dye.PURPLE]
const STEP := 1.45
const TOP := 2.35

var _sheets := {} ## dye -> Cloth
var _scraps := {} ## dye -> Node3D
var _line: Node3D
var _hung: Array[Cloth] = []


static func make(at: Vector3, yaw: float) -> BigCloth:
	var b := BigCloth.new()
	b.position = at
	b.rotation.y = yaw
	return b


func _ready() -> void:
	_line = Node3D.new()
	add_child(_line)
	for i in ORDER.size():
		_sheets[ORDER[i]] = _sheet(ORDER[i], Dye.NONE, Vector2(STEP - 0.08, 1.75), spot(i) + Vector3.UP * TOP, _line)
		var scrap := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(0.42, 0.42, 0.62)
		scrap.mesh = q
		var m := StandardMaterial3D.new()
		m.albedo_color = Dye.color(ORDER[i])
		m.roughness = 0.95
		scrap.material_override = m
		_line.add_child(scrap)
		scrap.position = spot(i) + Vector3.UP * (TOP + 0.24)
		scrap.scale = Vector3(1, 1, 0.12)
		_scraps[ORDER[i]] = scrap


static func spot(i: int) -> Vector3:
	return Vector3((i - (ORDER.size() - 1) * 0.5) * STEP, 0, 0)


## Dry cloth, so nobody is dyed by it.
func _sheet(_id: int, dye: int, size: Vector2, at: Vector3, to: Node3D) -> Cloth:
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
	_sheets[dye] = _sheet(dye, dye, Vector2(STEP - 0.08, 1.75), spot(i) + Vector3.UP * TOP, _line)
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
		var c := _sheet(ORDER[i], ORDER[i], Vector2(w - 0.06, 5.2), Vector3.ZERO, self)
		c.set_meta(&"n", i)
		c.global_transform = Transform3D(Basis(), a.lerp(b, (i + 0.5) / ORDER.size()))
		_hung.append(c)
