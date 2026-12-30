class_name CityMap
extends Control
## The city printed on linen: every house, lane, pier and garden where the
## layouts put it, north up. Metres on the ground are the units of the drawing
## (map x is world x, map y is world z), so it is built once for good and only
## scaled to the board. Also answers where a job is and where its ways in are.

const LAYOUTS := ["square", "yellow", "red", "blue", "green"]
const HALF := 97.0 ## metres from the middle to the edge that is shown
const LINEN := Color("f3e4c6")
const INK := Color("3a2618")
const DOME := Vector2(-8, 8)
const DOME_R := 9.4
const COAST := -68.0
## what a stranger would steer by: name, where, metres to clear
const SIGHTS := [["Red Dome", Vector2(-8, 8), 11.0], ["Market house", Vector2(70, 38), 7.5], ["The jail", Vector2(-71, 60), 6.5],
	["Bell tower", Vector2(-74, 25), 3.5], ["Lighthouse", Vector2(-62.9, -88.9), 3.5], ["Glasshouse", Vector2(74, -65), 11.5],
	["Harbour", Vector2(-84, -38), 0.0]]
## markers the Red Dome puts out itself, from its middle
const INDOORS := {"dome_door": Vector2(0, 10.4), "purple_letter": Vector2(-0.6, 1.0)}
const TOWERS := ["y8", "y12", "r12", "r17"] ## with a way up to look out from

static var _layouts: Array[Dictionary] = []
static var _mesh: ArrayMesh
static var _marks := {} ## job id -> {marker id: Vector2}

var labels: Array[Rect2] = [] ## names on the map, in pixels
var keep_clear: Array[Rect2] = [] ## pins, which names make room for
var _named: Array[String] = []
var _face := Control.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/shaders/city_map.gdshader")
	_face.material = mat
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.show_behind_parent = true
	_face.draw.connect(func() -> void:
		_face.draw_set_transform(origin(), 0.0, Vector2.ONE * zoom())
		_face.draw_mesh(sheet(), null))
	add_child(_face)
	resized.connect(redraw)


func redraw() -> void:
	_place_names()
	_face.queue_redraw()
	queue_redraw()


# --- Where things are ----------------------------------------------------------

static func layouts() -> Array[Dictionary]:
	if _layouts.is_empty():
		for n: String in LAYOUTS:
			_layouts.append((load("res://world/layouts/%s.gd" % n) as GDScript).call(&"data"))
	return _layouts


static func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## A marker's place on the ground for a job, or a place given outright.
static func spot(job_id: String, v: Variant) -> Vector2:
	if v is Vector3:
		return flat(v)
	if not _marks.has(job_id):
		var all := {}
		for l: Dictionary in layouts() + (load("res://world/layouts/jobs.gd") as GDScript).call(&"extra", layouts(), {"job": job_id, "index": 0}):
			for id: String in l.markers:
				all[id] = flat(l.markers[id].pos)
		for id: String in INDOORS:
			all[id] = DOME + INDOORS[id]
		_marks[job_id] = all
	return _marks[job_id].get(str(v), Vector2.INF)


static func _by_id(list: Array, id: String) -> Dictionary:
	for d: Dictionary in list:
		if d.id == id:
			return d
	return {}


static func _thing(def: Dictionary, id: String) -> Vector2:
	var t := _by_id(def.things, id)
	return spot(def.id, t.at) if t.has("at") else Vector2.INF


static func start(job_id: String) -> Vector2:
	return spot(job_id, MissionDef.find(job_id).get("start", ""))


## What the job is about: the thing of its main stage.
static func target(job_id: String) -> Vector2:
	var def := MissionDef.find(job_id)
	for s: Dictionary in def.get("stages", []):
		if s.get("main", false):
			return _thing(def, str(s.thing)) if s.has("thing") else spot(job_id, s.get("at", ""))
	return Vector2.INF


## Where a way in begins: the place it asks for, the thing it uses, the people
## to walk with; for a coat alone, the first place a walk that way leads to.
static func way(job_id: String, route_id: String) -> Vector2:
	var def := MissionDef.find(job_id)
	var r := _by_id(def.get("routes", []), route_id)
	for key: String in ["at", "party", "used", "cut"]:
		for g: Dictionary in r.get("gate", []):
			if not g.has(key):
				continue
			match key:
				"at": return spot(job_id, g.at)
				"party": return flat(_by_id(def.parties, g.party).path[0])
				_: return _thing(def, g[key])
	for steps: Array in r.get("bot", {}).values():
		for s: Dictionary in steps:
			if s.has("to"):
				return spot(job_id, s.to)
	return Vector2.INF


# --- On the board --------------------------------------------------------------

## Height of the bands above and below the city, for the quarters' names.
func band() -> float:
	return UiKit.fs(24) * 1.25 + 14.0


func zoom() -> float:
	return minf(size.x, size.y - band() * 2.0) / (HALF * 2.0)


func origin() -> Vector2:
	return size * 0.5


func to_board(p: Vector2) -> Vector2:
	return origin() + p * zoom()


## The part of the board that is map, inside its bands.
func field() -> Rect2:
	return Rect2(0, band(), size.x, size.y - band() * 2.0)


## The nearest place to `want` where a box of `box` pixels covers nothing in
## `taken`, trying `lean` first at every distance.
static func clear_near(want: Vector2, box: Vector2, taken: Array[Rect2], inside: Rect2, lean := Vector2.UP) -> Rect2:
	var best := Rect2(want - box * 0.5, box)
	for ring in 90:
		for k in (1 if ring == 0 else 16):
			var turn := ceilf(k * 0.5) * (1.0 if k % 2 == 0 else -1.0) * TAU / 16.0
			var r := Rect2(want + lean.rotated(turn) * ring * 6.0 - box * 0.5, box)
			if not inside.encloses(r):
				continue
			var ok := true
			for t in taken:
				if t.intersects(r):
					ok = false
					break
			if ok:
				return r
	return best


func _draw() -> void:
	if zoom() < 0.1:
		return
	var b := band()
	var bands := [Rect2(0, 0, size.x, b), Rect2(0, size.y - b, size.x, b)]
	for r: Rect2 in bands:
		draw_rect(r, LINEN)
	for y: float in [b, size.y - b]:
		var out := -1.0 if y == b else 1.0
		draw_line(Vector2(0, y), Vector2(size.x, y), INK, 2.5)
		draw_line(Vector2(0, y + out * 5.0), Vector2(size.x, y + out * 5.0), Color(INK, 0.6), 1.2)
	for q in 4:
		_name_quarter(q, bands[1 if q in [Quarter.RED, Quarter.YELLOW] else 0])
	for i in labels.size():
		_name_sight(_named[i], labels[i])


func _name_quarter(q: int, r: Rect2) -> void:
	var font := UiKit.display()
	var fs := UiKit.fs(24)
	var txt: String = Quarter.NAMES[q]
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := to_board(Vector2(HALF * (0.5 if q in [Quarter.YELLOW, Quarter.GREEN] else -0.5), 0)).x
	var y := r.get_center().y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5 + (3.0 if r.position.y > 0.0 else -3.0)
	draw_string(font, Vector2(at - w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)


## A name goes under, over or beside its place, or is left out for a pin.
func _place_names() -> void:
	labels.clear()
	_named.clear()
	if zoom() < 0.1:
		return
	var taken := keep_clear.duplicate()
	for s: Array in SIGHTS:
		var box := UiKit.bold().get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(19)) + Vector2(6, 0)
		var off: float = s[2] * zoom()
		for d: Vector2 in [Vector2(0, off + box.y * 0.5), Vector2(0, -off - box.y * 0.5), Vector2(off + box.x * 0.5, 0), Vector2(-off - box.x * 0.5, 0)]:
			var r := Rect2(to_board(s[1]) + d - box * 0.5, box)
			if field().grow(-4).encloses(r) and not taken.any(func(t: Rect2) -> bool: return t.intersects(r)):
				taken.append(r)
				labels.append(r)
				_named.append(s[0])
				break


func _name_sight(txt: String, r: Rect2) -> void:
	var font := UiKit.bold()
	var fs := UiKit.fs(19)
	var base := r.position + Vector2(3, font.get_ascent(fs))
	draw_string_outline(font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(6, fs / 3), LINEN)
	draw_string(font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)


## The print itself, made the first time it is asked for.
static func sheet() -> ArrayMesh:
	if _mesh == null:
		_mesh = Print.new().make(layouts())
	return _mesh


## Cuts the blocks: everything as triangles in one mesh, one draw call.
class Print:
	const SOFT := 0.16 ## metres over which an edge fades
	const PLAIN := 0.0
	const CLOTH := 10.0
	const SEA := 11.0
	const EARTH := Color("dcc294")
	const PAVED := Color("eadbb8")
	const LEAF := Color("7f9c55")
	const PLANK := Color("b98d58")
	const STONE := Color("e2d6bb")

	var _p := PackedVector2Array()
	var _c := PackedColorArray()
	var _u := PackedVector2Array()
	var _i := PackedInt32Array()
	var _rng := RandomNumberGenerator.new()

	func make(all: Array[Dictionary]) -> ArrayMesh:
		_rng.seed = 11
		_quad(Rect2(-400, -400, 800, 800), LINEN, CLOTH)
		_land()
		for l: Dictionary in all:
			for g: Dictionary in l.grounds:
				_ground(g)
		for l: Dictionary in all:
			for s: Dictionary in l.get("streets", []):
				_lane(s.points, s.width)
		for l: Dictionary in all:
			for w: Dictionary in l.get("walls", []):
				ink([CityMap.flat(w.a), CityMap.flat(w.b)], 1.0, INK)
				ink([CityMap.flat(w.a), CityMap.flat(w.b)], 0.45, STONE)
			for s: Dictionary in l.get("stalls", []):
				_stall(CityMap.flat(s.pos), s.yaw, s.dye)
			for p: Dictionary in l.props:
				if float(p.pos.y) < 1.0:
					_prop(p)
		for l: Dictionary in all:
			for b: Dictionary in l.buildings:
				_shade(b)
		for l: Dictionary in all:
			for b: Dictionary in l.buildings:
				_house(b)
		_dome()
		_compass(Vector2(-90.0, -83.0))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _p
		a[Mesh.ARRAY_COLOR] = _c
		a[Mesh.ARRAY_TEX_UV] = _u
		a[Mesh.ARRAY_INDEX] = _i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

	# Strokes and blocks

	func _add(p: Vector2, c: Color, uv: Vector2) -> void:
		_p.append(p)
		_c.append(c)
		_u.append(uv)

	func _quad(r: Rect2, c: Color, pat := PLAIN, wear := 0.0) -> void:
		block([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], c, pat, wear)

	## A convex patch of dye with a soft edge.
	func block(pts: Array, c: Color, pat := PLAIN, wear := 0.0) -> void:
		var n := pts.size()
		var mid := Vector2.ZERO
		for p: Vector2 in pts:
			mid += p / n
		var uv := Vector2(pat, wear)
		var at := _p.size()
		for p: Vector2 in pts:
			_add(p, c, uv)
			_add(p + (p - mid).normalized() * SOFT, Color(c, 0.0), uv)
		for k in n:
			var a := at + k * 2
			var b := at + (k + 1) % n * 2
			if k > 0 and k < n - 1:
				_i.append_array([at, a, b])
			_i.append_array([a, a + 1, b, b, a + 1, b + 1])

	## A pen line: it swells and wavers a little.
	func ink(pts: Array, w: float, c := INK, shake := 0.07) -> void:
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var n := maxi(1, int(a.distance_to(b) / 5.0))
			var dir := a.direction_to(b)
			var side := dir.orthogonal()
			for i in n + 1:
				var p := a.lerp(b, float(i) / n)
				if i == 0:
					p -= dir * w * 0.3
				elif i == n:
					p += dir * w * 0.3
				p += side * _rng.randf_range(-shake, shake)
				var half := w * _rng.randf_range(0.42, 0.56)
				for e: Array in [[half + SOFT, 0.0], [half, c.a], [-half, c.a], [-half - SOFT, 0.0]]:
					_add(p + side * e[0], Color(c, e[1]), Vector2.ZERO)
				if i > 0:
					var v := _p.size() - 8
					for s in 3:
						_i.append_array([v + s, v + s + 1, v + s + 4, v + s + 1, v + s + 5, v + s + 4])

	func box(r: Rect2, w: float, c := INK) -> void:
		ink([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position], w, c)

	func ring(at: Vector2, r: float, n := 20) -> Array:
		var out := []
		for k in n + 1:
			out.append(at + Vector2.from_angle(TAU * k / n) * r)
		return out

	func disc(at: Vector2, r: float, c: Color, pat := PLAIN, wear := 0.0, edge := 0.3) -> void:
		var pts := ring(at, r, 14 if r < 3.0 else 36)
		block(pts.slice(1), c, pat, wear)
		if edge > 0.0:
			ink(pts, edge, INK, 0.02)

	# The ground

	func _land() -> void:
		_quad(Rect2(-HALF, 0, HALF * 2, HALF), EARTH, PLAIN, 0.35)
		_quad(Rect2(COAST, -HALF, HALF - COAST, HALF), EARTH, PLAIN, 0.35)
		_quad(Rect2(-400, -160, 400 + COAST, 156), Color("6f9fc0"), SEA)
		for k in 3: # the shore, drawn three times fainter outwards
			var o := 1.1 * k
			ink([Vector2(COAST - o, -160), Vector2(COAST - o, -4 - o), Vector2(-400, -4 - o)], 0.5 - 0.12 * k, Color(INK, 1.0 - 0.32 * k), 0.12)

	func _ground(g: Dictionary) -> void:
		var r: Rect2 = g.rect
		match str(g.layer):
			"grass":
				_quad(r, LEAF.lightened(0.18), PLAIN, 0.3)
				for k in int(r.get_area() / 9.0):
					var p := Vector2(_rng.randf_range(r.position.x + 1, r.end.x - 1), _rng.randf_range(r.position.y + 1, r.end.y - 1))
					ink([p + Vector2(-0.45, -0.5), p, p + Vector2(0.4, -0.6)], 0.16, Color("3f5a2c"), 0.0)
			"quay":
				_quad(r, PAVED.darkened(0.06), PLAIN, 0.2)
			"flags":
				_quad(r, PAVED, PLAIN, 0.2)
				for x in range(4, int(r.size.x), 4):
					ink([r.position + Vector2(x, 0), r.position + Vector2(x, r.size.y)], 0.12, Color(INK, 0.28))
				for y in range(4, int(r.size.y), 4):
					ink([r.position + Vector2(0, y), r.position + Vector2(r.size.x, y)], 0.12, Color(INK, 0.28))
			"gravel", "earth", "slate":
				_quad(r, PAVED.darkened(0.1), PLAIN, 0.4)

	## Lanes keep the colour of the cloth.
	func _lane(pts: Array, w: float) -> void:
		var line := []
		for p: Vector2 in pts:
			line.append(p.clamp(Vector2.ONE * -HALF, Vector2.ONE * HALF))
		ink(line, w, LINEN.lightened(0.25), 0.0)
		for p: Vector2 in line.slice(1, -1):
			disc(p, w * 0.5, LINEN.lightened(0.25), PLAIN, 0.0, 0.0)

	# What stands on it

	func turned(at: Vector2, yaw: float, pts: Array) -> Array:
		return pts.map(func(p: Vector2) -> Vector2: return at + p.rotated(-deg_to_rad(yaw)))

	func shape(pts: Array, c: Color, w := 0.3, pat := PLAIN) -> void:
		block(pts, c, pat)
		ink(pts + [pts[0]], w, INK, 0.03)

	func oblong(x: float, y0: float, y1: float) -> Array:
		return [Vector2(-x, y0), Vector2(x, y0), Vector2(x, y1), Vector2(-x, y1)]

	func _stall(at: Vector2, yaw: float, dye: int) -> void:
		shape(turned(at, yaw, oblong(1.4, -0.9, 0.9)), Dye.color(dye).lerp(LINEN, 0.2), 0.25)

	func _prop(p: Dictionary) -> void:
		var at := CityMap.flat(p.pos)
		var yaw: float = p.get("yaw", 0.0)
		var n := float(p.get("n", 1))
		match str(p.kind):
			"pier":
				shape(turned(at, yaw, oblong(1.3, 0.0, -2.0 * n)), PLANK, 0.35)
				for k in range(1, int(n) * 2):
					ink(turned(at, yaw, [Vector2(-1.1, -k), Vector2(1.1, -k)]), 0.13, Color(INK, 0.6), 0.0)
			"ship":
				var hull := [Vector2(-2.3, 7.0), Vector2(2.3, 7.0), Vector2(2.6, 1.0), Vector2(2.1, -4.0), Vector2(0, -8.6), Vector2(-2.1, -4.0), Vector2(-2.6, 1.0)]
				shape(turned(at, yaw, hull), PLANK.lightened(0.12), 0.45)
				shape(turned(at, yaw, oblong(1.4, 4.8, 6.8)), PLANK.darkened(0.2), 0.2)
				for z: float in [-2.6, 3.0]:
					ink(turned(at, yaw, [Vector2(-3.4, z), Vector2(3.4, z)]), 0.4)
					disc(turned(at, yaw, [Vector2(0, z)])[0], 0.45, INK, PLAIN, 0.0, 0.0)
			"rowboat":
				shape(turned(at, yaw, [Vector2(-0.6, 1.8), Vector2(0.6, 1.8), Vector2(0.8, 0), Vector2(0, -2.2), Vector2(-0.8, 0)]), PLANK, 0.22)
			"crane":
				shape(turned(at, yaw, oblong(1.3, -1.3, 1.3)), PLANK, 0.4)
				ink(turned(at, yaw, [Vector2.ZERO, Vector2(0, 7.0)]), 0.6)
			"glasshouse":
				shape(turned(at, yaw, oblong(3.0, -n, n)), Color("cfe3df"), 0.45)
				for k in range(1, int(n)):
					ink(turned(at, yaw, [Vector2(-3, -n + k * 2), Vector2(3, -n + k * 2)]), 0.18, INK, 0.0)
				ink(turned(at, yaw, [Vector2(0, -n), Vector2(0, n)]), 0.32)
			"hedge":
				for k in int(n):
					disc(turned(at, yaw, [Vector2(k + 0.5, 0)])[0], 0.75, LEAF.darkened(0.25), PLAIN, 0.0, 0.18)
			"pergola":
				shape(turned(at, yaw, oblong(1.7, -1.7, 1.7)), LEAF, 0.2)
				for x: float in [-0.85, 0.0, 0.85]:
					ink(turned(at, yaw, [Vector2(x, -1.7), Vector2(x, 1.7)]), 0.15, INK, 0.0)
			"tree_oak":
				_tree(at, 2.1)
			"tree_olive", "tree_lemon":
				_tree(at, 1.3)
			"cypress":
				_tree(at, 0.9)
			"fountain":
				disc(at, 2.3, STONE)
				disc(at, 1.6, Color("6f9fc0"), PLAIN, 0.0, 0.2)
				disc(at, 0.4, STONE, PLAIN, 0.0, 0.2)
			"well":
				disc(at, 1.2, STONE)
				disc(at, 0.6, INK, PLAIN, 0.0, 0.0)

	func _tree(at: Vector2, r: float) -> void:
		disc(at + Vector2(0.4, 0.5), r, Color(INK, 0.3), PLAIN, 0.0, 0.0)
		disc(at, r, LEAF.darkened(0.12), PLAIN, 0.0, 0.22)
		ink([at + Vector2(-0.3, -0.45) * r, at + Vector2(0.1, -0.1) * r, at + Vector2(0.5, -0.4) * r], 0.18, INK, 0.0)

	static func plan(b: Dictionary) -> Rect2:
		return Rect2(CityMap.flat(b.pos) - b.size * 0.5, b.size)

	## Shadow to the south-east, longer for a taller house.
	func _shade(b: Dictionary) -> void:
		var r := plan(b)
		var d := Vector2(0.24, 0.3) * float(b.floors)
		block([r.position + Vector2(d.x, d.y), Vector2(r.end.x, r.position.y) + d, r.end + d, Vector2(r.position.x, r.end.y) + d], Color(INK, 0.34))

	func _house(b: Dictionary) -> void:
		var r := plan(b)
		var dye := Dye.color(Quarter.dye(b.quarter)).lerp(LINEN, _rng.randf_range(0.10, 0.30))
		var pat := float(Quarter.dye(b.quarter))
		var off := Vector2(_rng.randf_range(-0.05, 0.3), _rng.randf_range(-0.05, 0.3))
		_quad(r, LINEN)
		var pressed := Rect2(r.position + off, r.size - Vector2.ONE * 0.15)
		_quad(pressed, dye, pat, 0.26)
		if str(b.roof) == "flat":
			box(r.grow(-0.95), 0.16, Color(INK, 0.7))
		else:
			var long_x := str(b.roof) == "gable_x"
			var half := Rect2(r.position + (Vector2(0, r.size.y * 0.5) if long_x else Vector2(r.size.x * 0.5, 0)), r.size * (Vector2(1, 0.5) if long_x else Vector2(0.5, 1)))
			_quad(half, Color(INK, 0.24))
			ink([half.position, Vector2(r.end.x, half.position.y) if long_x else Vector2(half.position.x, r.end.y)], 0.32)
		box(r, 0.42)
		if b.id in TOWERS or b.id in ["campanile", "light"]:
			_tower(b, r)
		elif b.id == "jail":
			for k in range(1, 7):
				ink([Vector2(r.position.x + k * 2.0, r.position.y + 1), Vector2(r.position.x + k * 2.0, r.end.y - 1)], 0.4)
		elif b.id == "hall":
			for k in range(1, 4):
				ink([Vector2(r.position.x + k * 4.0, r.position.y), Vector2(r.position.x + k * 4.0, r.end.y)], 0.26)

	func _tower(b: Dictionary, r: Rect2) -> void:
		var at := r.get_center()
		if b.id == "light":
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				ink([at + d * 3.6, at + d * 5.4], 0.45, Color("a5641a"))
			disc(at, 2.0, Color("ffcf52"), PLAIN, 0.0, 0.4)
			return
		var s := minf(r.size.x, r.size.y) * 0.5 - 0.9
		shape([at + Vector2(-s, -s), at + Vector2(s, -s), at + Vector2(s, s), at + Vector2(-s, s)], STONE, 0.35)
		ink([at + Vector2(-s, -s), at + Vector2(s, s)], 0.3)
		ink([at + Vector2(s, -s), at + Vector2(-s, s)], 0.3)

	func _dome() -> void:
		disc(DOME + Vector2(1.6, 2.0), DOME_R, Color(INK, 0.34), PLAIN, 0.0, 0.0)
		disc(DOME, DOME_R, STONE, PLAIN, 0.0, 0.5)
		disc(DOME, 8.0, Dye.color(Dye.RED), Dye.RED, 0.25, 0.4)
		for k in 12:
			var d := Vector2.from_angle(TAU * (k + 0.5) / 12.0)
			ink([DOME + d * 1.8, DOME + d * 8.0], 0.2, INK, 0.0)
		disc(DOME, 1.7, Color("ffcf52"), PLAIN, 0.0, 0.4)

	func _compass(at: Vector2) -> void:
		for k in 4:
			var d := Vector2.UP.rotated(TAU * k / 4.0)
			var reach := 6.4 if k == 0 else 4.4
			var s := d.orthogonal() * 1.0
			shape([at, at + d * 1.2 + s, at + d * reach, at + d * 1.2 - s], INK if k == 0 else LINEN, 0.22)
		disc(at, 0.7, LINEN, PLAIN, 0.0, 0.25)
		var n := at + Vector2(0, -8.6)
		ink([n + Vector2(-0.8, 1.1), n + Vector2(-0.8, -1.1), n + Vector2(0.8, 1.1), n + Vector2(0.8, -1.1)], 0.42, INK, 0.0)
