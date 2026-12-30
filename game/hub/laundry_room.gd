class_name LaundryRoom
extends Node3D
## The attic itself: walls, vats, map, timetable, shelf, doors. Rebuilds the
## parts that show progress in refresh(). Stations read `spots` for their dots.

const BACK := -2.6
const LEFT := -5.0
const RIGHT := 5.2
const VATS := [Dye.RED, Dye.BLUE, Dye.YELLOW, Dye.NONE]
const VAT_AT := [Vector3(-3.75, 0, 0.0), Vector3(-2.5, 0, 0.75), Vector3(-1.05, 0, 0.45), Vector3(-2.35, 0, -1.3)]
const MIXES := [Dye.GREEN, Dye.ORANGE, Dye.PURPLE]
const MAP_AT := Vector3(-0.75, 2.12, BACK + 0.06)
const MAP_SIZE := Vector2(3.5, 2.1)
const KEEPSAKES := {"found_gull_nest": -0.26, "found_bee_roof": -0.08} ## key in Save.data.heard -> place along the shelf; 0.09 and 0.26 are free
const DAYS_AT := Vector3(-3.45, 2.15, BACK + 0.06)

var spots := {}
var ilo: HubFigure
var oda: HubFigure
var _live: Node3D
var _dome: MeshInstance3D


func _ready() -> void:
	_shell()
	_map()
	_board()
	_furniture()
	for i in VATS.size():
		var v := RoomKit.vat(VATS[i], 0.62 if i < 3 else 0.5, 0.78 if i < 3 else 0.7)
		v.position = VAT_AT[i]
		v.rotation.y = i * 1.3
		add_child(v)
	spots["vats"] = VAT_AT[1] + Vector3(0.05, 0.72, 0.0)
	ilo = HubFigure.make("ilo", Dye.color(Game.start_dye), 1.68)
	ilo.position = Vector3(0.45, 0, 0.35)
	ilo.rotation_degrees.y = 14
	add_child(ilo)
	ilo.set_dye(Game.start_dye)
	oda = HubFigure.make("oda", Color("5a4580"), 1.6)
	oda.position = Vector3(2.0, 0, -0.3)
	oda.rotation_degrees.y = 118
	add_child(oda)
	spots["oda"] = oda.position + Vector3(0, 1.5, 0)
	spots["go"] = Vector3(3.75, 0.75, 0.35)
	spots["yard"] = Vector3(LEFT + 0.1, 1.55, -1.35)
	refresh()
	RoomKit.done_cutting()


func _shell() -> void:
	var wall := RoomKit.mat(RoomKit.Tile.PLASTER, Color("e8b98a"), 2.6, {"under": RoomKit.Tile.BRICK, "worn": 0.36})
	var timber := RoomKit.mat(RoomKit.Tile.PLANK, Color(0.86, 0.6, 0.42), 1.6)
	var upright := RoomKit.mat(RoomKit.Tile.PLANK, Color(0.86, 0.6, 0.42), 1.6, {"turn": 1.0})
	var stone := RoomKit.mat(RoomKit.Tile.CEMENT, Color("f2e6d2"), 1.8)
	var floor_m := RoomKit.mat(RoomKit.Tile.CEMENT, Color("f3e6cf"), 1.7, {"checker": 0.62, "tint_b": Color("c9774a")})
	RoomKit.add(self, RoomKit.block(Vector3(13, 0.2, 11)), floor_m, Vector3(0, -0.1, 2.2))
	RoomKit.add(self, RoomKit.block(Vector3(13, 4.4, 0.3)), wall, Vector3(0, 2.2, BACK - 0.15))
	## left wall, with the yard door cut into it
	RoomKit.add(self, RoomKit.block(Vector3(0.3, 4.4, 0.85)), wall, Vector3(LEFT - 0.15, 2.2, BACK + 0.42))
	RoomKit.add(self, RoomKit.block(Vector3(0.3, 4.4, 6.5)), wall, Vector3(LEFT - 0.15, 2.2, 2.65))
	RoomKit.add(self, RoomKit.block(Vector3(0.3, 2.1, 1.2)), wall, Vector3(LEFT - 0.15, 3.35, -1.2))
	RoomKit.add(self, RoomKit.block(Vector3(0.3, 4.4, 9)), wall, Vector3(RIGHT + 0.15, 2.2, 1.9))
	for x: Array in [[Vector3(10.4, 0.34, 0.07), Vector3(0.1, 0.17, BACK + 0.03)], [Vector3(0.07, 0.34, 6.4), Vector3(LEFT + 0.03, 0.17, 2.6)], [Vector3(0.07, 0.34, 8.6), Vector3(RIGHT - 0.03, 0.17, 1.8)]]:
		RoomKit.add(self, RoomKit.block(x[0], 0.02), stone, x[1])
	## open rafters: the sun comes through and stripes the wall
	for i in 7:
		var x := -5.4 + i * 1.85
		RoomKit.add(self, RoomKit.block(Vector3(0.16, 0.24, 9.0)), timber, Vector3(x, 4.35, 1.6), Vector3(-7, 0, 0))
	for z: float in [BACK + 0.1, 1.2, 4.2]:
		RoomKit.add(self, RoomKit.block(Vector3(13, 0.2, 0.18)), timber, Vector3(0, 4.12 + (z - BACK) * 0.13, z))
	RoomKit.add(self, RoomKit.block(Vector3(4.6, 0.06, 9.0)), timber, Vector3(4.6, 4.52, 1.6), Vector3(-7, 0, 0))
	## door frames
	for s: float in [-0.66, 0.66]:
		RoomKit.add(self, RoomKit.block(Vector3(0.36, 2.35, 0.12)), upright, Vector3(LEFT - 0.12, 1.17, -1.2 + s))
	RoomKit.add(self, RoomKit.block(Vector3(0.36, 0.14, 1.5)), timber, Vector3(LEFT - 0.12, 2.38, -1.2))
	## daylight and a line of washing outside the yard door
	RoomKit.add(self, RoomKit.block(Vector3(6, 0.1, 8)), RoomKit.mat(RoomKit.Tile.COBBLE, Color("d9c7a6"), 2.0), Vector3(LEFT - 3.3, -0.08, -1.2))
	var out := RoomKit.cloth(Dye.RED, Vector2(1.6, 1.7), 0.6, 0.6, 2.0)
	out.position = Vector3(LEFT - 2.4, 2.2, -2.2)
	out.rotation_degrees.y = 70
	add_child(out)


func _map() -> void:
	var wood := RoomKit.mat(RoomKit.Tile.PLANK, Color(0.55, 0.34, 0.22), 1.2)
	var w := MAP_SIZE.x
	var h := MAP_SIZE.y
	RoomKit.add(self, RoomKit.block(Vector3(w, h, 0.05)), RoomKit.mat(RoomKit.Tile.LINEN, Color("fff1d6"), 1.0), MAP_AT)
	for s: float in [-1.0, 1.0]:
		RoomKit.add(self, RoomKit.block(Vector3(w + 0.26, 0.13, 0.12)), wood, MAP_AT + Vector3(0, s * (h * 0.5 + 0.03), 0.02))
		RoomKit.add(self, RoomKit.block(Vector3(0.13, h + 0.1, 0.12)), wood, MAP_AT + Vector3(s * (w * 0.5 + 0.06), 0, 0.02))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for q in 4:
		var c := Dye.color(Quarter.dye(q))
		var m := RoomKit.mat(RoomKit.Tile.PAINT, c.lightened(0.05), 0.7)
		var side := Vector2(1 if q in [Quarter.YELLOW, Quarter.GREEN] else -1, 1 if q in [Quarter.BLUE, Quarter.GREEN] else -1)
		for i in 4:
			for k in 4:
				var at := Vector2(0.42 + i * 0.36, 0.2 + k * 0.235) * side
				var size := Vector3(rng.randf_range(0.2, 0.29), rng.randf_range(0.12, 0.155), rng.randf_range(0.04, 0.08))
				RoomKit.add(self, RoomKit.block(size, 0.008), m, MAP_AT + Vector3(at.x + rng.randf_range(-0.03, 0.03), at.y, 0.045))
	_dome = RoomKit.add(self, RoomKit.ball(0.2), RoomKit.mat(RoomKit.Tile.PAINT, Dye.color(Dye.RED), 0.7), MAP_AT + Vector3(0, 0, 0.02))
	_dome.scale.z = 0.5
	spots["map"] = MAP_AT + Vector3(0, 0, 0.12)


func _board() -> void:
	var wood := RoomKit.mat(RoomKit.Tile.PLANK, Color(0.62, 0.4, 0.27), 1.2)
	RoomKit.add(self, RoomKit.block(Vector3(1.5, 1.7, 0.05)), RoomKit.mat(RoomKit.Tile.LINEN, Color("f7ead0"), 1.0), DAYS_AT)
	for s: float in [-1.0, 1.0]:
		RoomKit.add(self, RoomKit.block(Vector3(1.7, 0.1, 0.1)), wood, DAYS_AT + Vector3(0, s * 0.87, 0.02))
		RoomKit.add(self, RoomKit.block(Vector3(0.1, 1.7, 0.1)), wood, DAYS_AT + Vector3(s * 0.8, 0, 0.02))
	spots["days"] = DAYS_AT + Vector3(0.35, 0.5, 0.1)


func _furniture() -> void:
	var wood := RoomKit.mat(RoomKit.Tile.PLANK, Color(0.8, 0.55, 0.36), 1.0)
	## crate, bottom right
	var crate := Node3D.new()
	crate.position = Vector3(3.75, 0, 0.35)
	crate.rotation_degrees.y = -16
	add_child(crate)
	RoomKit.add(crate, RoomKit.block(Vector3(0.94, 0.6, 0.94)), RoomKit.mat(RoomKit.Tile.PLANK, Color(0.8, 0.58, 0.38), 0.9, {"local_space": true}), Vector3(0, 0.32, 0))
	for y: float in [0.06, 0.6]:
		for s: float in [-1.0, 1.0]:
			RoomKit.add(crate, RoomKit.block(Vector3(1.04, 0.1, 0.07)), wood, Vector3(0, y, s * 0.48))
			RoomKit.add(crate, RoomKit.block(Vector3(0.07, 0.1, 1.04)), wood, Vector3(s * 0.48, y, 0))
	## a folded pile and a satchel, ready to go
	for i in 4:
		RoomKit.add(crate, RoomKit.block(Vector3(0.52, 0.055, 0.4), 0.025), RoomKit.mat(RoomKit.Tile.LINEN, Dye.color([Dye.NONE, Dye.BLUE, Dye.NONE, Dye.YELLOW][i]), 0.6), Vector3(0, 0.69 + i * 0.056, 0), Vector3(0, i * 4 - 5, 0))
	## shelf for the tools
	RoomKit.add(self, RoomKit.block(Vector3(1.5, 0.06, 0.3)), wood, Vector3(3.6, 1.18, BACK + 0.16))
	for s: float in [-0.55, 0.55]:
		RoomKit.add(self, RoomKit.block(Vector3(0.07, 0.26, 0.2)), wood, Vector3(3.6 + s, 1.03, BACK + 0.1))
	spots["tools"] = Vector3(3.6, 1.3, BACK + 0.25)
	## baskets under it
	for x: float in [3.05, 3.9]:
		RoomKit.add(self, RoomKit.lathe([[0.0, 0.0], [0.24, 0.0], [0.3, 0.3], [0.32, 0.34], [0.29, 0.34], [0.26, 0.28], [0.0, 0.26]]), RoomKit.mat(RoomKit.Tile.WICKER, Color(1.1, 0.95, 0.8), 0.5), Vector3(x, 0, BACK + 0.45))
		RoomKit.add(self, RoomKit.ball(0.24), RoomKit.mat(RoomKit.Tile.LINEN, Color("f3ead8"), 0.7), Vector3(x, 0.27, BACK + 0.45)).scale.y = 0.5
	## the line the learned mixes hang on
	RoomKit.add(self, RoomKit.rod(0.012, 3.6), RoomKit.plain(Color("c9b083"), 0.95), Vector3(3.35, 3.52, BACK + 0.22), Vector3(0, 0, 90))
	spots["mixes"] = Vector3(2.95, 2.75, BACK + 0.3)


## Everything that depends on progress or on the job and day chosen.
func refresh() -> void:
	if _live != null:
		_live.queue_free()
	_live = Node3D.new()
	add_child(_live)
	for i in MIXES.size():
		var known: bool = Save.data.mixes.has(MIXES[i])
		var c := RoomKit.cloth(MIXES[i] if known else Dye.NONE, Vector2(0.86, 1.75), 0.0, 0.10, i * 1.7)
		c.position = Vector3(2.35 + i * 1.02, 3.5, BACK + 0.22)
		_live.add_child(c)
		if not known:
			c.scale = Vector3(0.9, 0.55, 1.0)
	_tools()
	_keepsakes()
	var job := JobBook.find(Game.job_id)
	if job.is_empty():
		return
	for d in mini(3, job.days.size()):
		var y := 0.52 - d * 0.52
		var on := d == Game.day_index
		RoomKit.add(_live, RoomKit.rod(0.006, 1.3), RoomKit.plain(Color("8a7350"), 0.9), DAYS_AT + Vector3(0, y + 0.17, 0.06), Vector3(0, 0, 90))
		if on:
			RoomKit.add(_live, RoomKit.block(Vector3(1.44, 0.5, 0.012), 0.005), RoomKit.plain(UiKit.NAVY, 0.9), DAYS_AT + Vector3(0, y, 0.03))
		var wet: Array = job.days[d].wet
		for i in wet.size():
			var c := RoomKit.cloth(wet[i], Vector2(0.26, 0.32), 0.5, 0.02, i + d)
			c.position = DAYS_AT + Vector3((i - (wet.size() - 1) * 0.5) * 0.34, y + 0.17, 0.08)
			(c.material_override as ShaderMaterial).set_shader_parameter("noise", RoomKit.noise())
			_live.add_child(c)
	## a pin on the quarter of the chosen job
	var at := map_point(job.quarter, JobBook.index_of(job.id))
	RoomKit.add(_live, RoomKit.rod(0.012, 0.2), RoomKit.plain(Color("d8d0c0"), 0.3, 0.8), at + Vector3(0, 0, 0.12), Vector3(90, 0, 0))
	RoomKit.add(_live, RoomKit.ball(0.065), RoomKit.plain(Dye.color(Dye.PURPLE), 0.25), at + Vector3(0, 0, 0.24))
	spots["map"] = at + Vector3(0, 0, 0.26)


static func map_point(quarter: int, i: int) -> Vector3:
	var side := Vector2(1 if quarter in [Quarter.YELLOW, Quarter.GREEN] else -1, 1 if quarter in [Quarter.BLUE, Quarter.GREEN] else -1)
	return MAP_AT + Vector3(side.x * (0.55 + (i * 7 % 4) * 0.26), side.y * (0.3 + (i * 5 % 3) * 0.26), 0.0)


func _tools() -> void:
	var y := 1.21
	var z := BACK + 0.17
	if "flask" in Save.data.tools:
		var glass := RoomKit.plain(Dye.color(Game.flask_dye), 0.08)
		RoomKit.add(_live, RoomKit.lathe([[0.0, 0.0], [0.09, 0.0], [0.1, 0.08], [0.06, 0.17], [0.028, 0.2], [0.028, 0.27]]), glass, Vector3(3.12, y, z))
		RoomKit.add(_live, RoomKit.rod(0.024, 0.05), RoomKit.plain(Color("9a7048"), 0.9), Vector3(3.12, y + 0.29, z))
	if "hook" in Save.data.tools:
		var iron := RoomKit.plain(Color("55585c"), 0.4, 0.9)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.07
		ring.outer_radius = 0.1
		RoomKit.add(_live, ring, RoomKit.plain(Color("c9b083"), 0.95), Vector3(3.6, y + 0.1, z), Vector3(80, 0, 0))
		RoomKit.add(_live, RoomKit.rod(0.014, 0.26), iron, Vector3(3.72, y + 0.12, z), Vector3(0, 0, -20))
		RoomKit.add(_live, RoomKit.rod(0.012, 0.12), iron, Vector3(3.8, y + 0.21, z), Vector3(0, 0, 60))
	if "wax" in Save.data.tools:
		RoomKit.add(_live, RoomKit.lathe([[0.0, 0.0], [0.1, 0.0], [0.1, 0.07], [0.106, 0.07], [0.106, 0.1], [0.0, 0.1]]), RoomKit.plain(Color("d8b45a"), 0.35, 0.8), Vector3(4.08, y, z))


## Brought home from the city's secrets, without a word: a key in `heard` and a
## place on the little shelf in the corner, which holds four.
func _keepsakes() -> void:
	var have: Array = KEEPSAKES.keys().filter(func(k: String) -> bool: return Save.data.heard.has(k))
	if have.is_empty():
		return
	var shelf := Vector3(4.76, 1.5, BACK + 0.13)
	RoomKit.add(_live, RoomKit.block(Vector3(0.72, 0.04, 0.24)), RoomKit.mat(RoomKit.Tile.PLANK, Color(0.8, 0.62, 0.45), 1.0), shelf)
	for k: String in have:
		var n := Node3D.new()
		n.name = k
		n.scale = Vector3.ONE * 1.3
		n.position = shelf + Vector3(KEEPSAKES[k], 0.02, 0.02)
		_live.add_child(n)
		match k:
			"found_gull_nest": _egg(n)
			"found_bee_roof": _honey(n)


## A speckled shell in a twist of straw.
func _egg(n: Node3D) -> void:
	for i in 5:
		var twist := TorusMesh.new()
		twist.inner_radius = 0.036 + 0.004 * (i % 3)
		twist.outer_radius = twist.inner_radius + 0.02
		RoomKit.add(n, twist, RoomKit.plain(Color("c9a75c").lerp(Color("e0c47e"), i * 0.25), 0.95), Vector3(0, 0.024 + i * 0.007, 0), Vector3(i * 5 - 9, i * 67, 7 - i * 4))
	var tilt := Node3D.new()
	tilt.position.y = 0.07
	tilt.rotation_degrees = Vector3(12, 0, -14)
	n.add_child(tilt)
	RoomKit.add(tilt, RoomKit.ball(0.04), RoomKit.plain(Color("b9cbb8"), 0.55), Vector3.ZERO).scale.y = 1.32
	for i in 16:
		var a := i * 2.4
		var up := 0.85 - i * 0.075
		var out := sqrt(1.0 - up * up)
		RoomKit.add(tilt, RoomKit.ball(0.0035 + 0.0015 * (i % 3)), RoomKit.plain(Color("5b4632"), 0.8), Vector3(cos(a) * out * 0.039, up * 0.0515, sin(a) * out * 0.039))


## A small jar with a cloth tied over it.
func _honey(n: Node3D) -> void:
	RoomKit.add(n, RoomKit.lathe([[0.0, 0.0], [0.048, 0.0], [0.056, 0.012], [0.056, 0.078], [0.042, 0.094], [0.042, 0.104], [0.0, 0.104]]), RoomKit.plain(Color("d98a12"), 0.12), Vector3.ZERO)
	var linen := RoomKit.plain(Color("f3ead8"), 0.95)
	RoomKit.add(n, RoomKit.lathe([[0.066, 0.082], [0.047, 0.1], [0.046, 0.108], [0.03, 0.116], [0.0, 0.118]]), linen, Vector3.ZERO)
	RoomKit.add(n, RoomKit.lathe([[0.047, 0.096], [0.051, 0.1], [0.047, 0.104]]), RoomKit.plain(Dye.color(Dye.GREEN), 0.9), Vector3.ZERO)
