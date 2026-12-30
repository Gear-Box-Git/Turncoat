class_name MoveCourse
extends MoveBench
## One lap that uses every move, with the steps a bot needs to run it.
## The street is at 0; roofs are at 3.6, 10, 8 and 4 m.

const START := Vector3(0, 0.05, 2)


static func build(with_looks := false) -> MoveCourse:
	var c := MoveCourse.new()
	c.visuals = with_looks
	return c


func _ready() -> void:
	box(Vector3(-40, -1, -140), Vector3(120, 1, 160))
	box(Vector3(-3, 0, -6.4), Vector3(6, 1.0, 0.4), &"wood")
	box(Vector3(-3, 0, -14), Vector3(6, 0.5, 4))
	box(Vector3(-3, 1.0, -20), Vector3(6, 2.4, 2.0), &"wood")
	box(Vector3(-3, 0, -34), Vector3(6, 3.6, 10))
	box(Vector3(-3, 0, -45.5), Vector3(6, 3.6, 8))
	box(Vector3(-3, 0, -60), Vector3(6, 3.6, 9))
	box(Vector3(-3, 0, -70), Vector3(6, 10, 10))
	add_child(ClimbSurface.make("trellis", Vector2(1.8, 6.2), Vector3(0, 3.6, -59.95), Vector3.BACK))
	add_child(Beam.make(Vector3(0, 10, -69.6), Vector3(0, 10, -80.4)))
	box(Vector3(-3, 0, -90), Vector3(6, 10, 10))
	var l := SwingLine.make(Vector3(-5, 12.5, -93.2), Vector3(5, 12.5, -93.2))
	add_child(l)
	l.hang(Cloth.make(Dye.YELLOW, false, Vector2(2.4, 2.4)), 0.82)
	box(Vector3(-3, 0, -110), Vector3(6, 10, 11))
	add_child(Banner.make_banner(Vector3(0, 10, -110.08), Vector3(0, 1.0, -110.08), Vector3.FORWARD, 2.4, Dye.BLUE, true))
	box(Vector3(16, 0, -121), Vector3(10, 8, 10))
	add_child(ClimbSurface.make("ladder", Vector2(0.7, 7.8), Vector3(15.95, 0, -116), Vector3.LEFT))
	var a := Awning.make_awning(4.0, 2.2, Dye.RED, true)
	a.transform = Transform3D(Basis.looking_at(Vector3.LEFT), Vector3(26, 3.6, -116))
	add_child(a)
	box(Vector3(31, 0, -121), Vector3(10, 4, 10))
	for row: Array in [[-100.0, Dye.RED], [-94.0, Dye.BLUE]]:
		var s := SwingLine.make(Vector3(40, 2.7, row[0]), Vector3(50, 2.7, row[0]))
		add_child(s)
		s.hang(Cloth.make(row[1], true, Vector2(3, 2.4)))


static func steps() -> Array:
	return [
		{"to": Vector3(0, 0, -9), "via": "vault", "pace": "sprint"},
		{"to": Vector3(0, 0.5, -12), "pace": "sprint"},
		{"to": Vector3(0, 0, -21.5), "via": "slide", "pace": "sprint"},
		{"to": Vector3(0, 3.6, -26.5), "via": "climb"},
		{"to": Vector3(0, 3.6, -39.5), "via": "jump"},
		{"to": Vector3(0, 3.6, -53), "via": "jump", "pace": "sprint"},
		{"to": Vector3(0, 10, -61.5), "via": "climb"},
		{"to": Vector3(0, 10, -82), "pace": "jog"},
		{"to": Vector3(0, 10, -101), "via": "swing", "at": Vector3(0, 12.5, -93.2), "pace": "jog"},
		{"to": Vector3(0, 0, -114), "via": "banner"},
		{"to": Vector3(12, 0, -116), "pace": "sprint"},
		{"to": Vector3(18, 8, -116), "via": "climb"},
		{"to": Vector3(33, 4, -116), "via": "awning", "at": Vector3(27.1, 3.3, -116)},
		{"to": Vector3(42, 0, -116), "via": "drop", "hang": true, "at": Vector3(41.2, 4, -116)},
		{"to": Vector3(45, 0, -104), "pace": "sprint"},
		{"to": Vector3(45, 0, -90), "pace": "sprint"},
		{"to": Vector3(45, 0, -93), "at": Vector3(45, 0, -93), "via": "cut"},
		{"via": "bow", "seconds": 0.6},
		{"to": Vector3(30, 0, -60)},
		{"to": Vector3(10, 0, -20)},
		{"to": Vector3(0, 0, 0)},
	]
