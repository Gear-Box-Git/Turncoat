class_name CityBuilding
extends RefCounted
## Turns one building dictionary into walls, windows, roof and colliders.
## The dictionary is described in docs/LAYOUTS.md.

const FH := 3.2
const SILL := 0.95
const BAY := 2.5
const PITCH := 0.5
const EAVE := 0.42
const VERGE := 0.22
const PATCH := 1.2
const WALL := 0.25
const REVEAL := 0.24 ## how far a window opening goes in
const NEXT_DOOR := 7.0 ## metres within which two houses are neighbours
const STYLES := {"a": Vector2(1.0, 1.4), "b": Vector2(0.95, 1.8), "c": Vector2(1.1, 1.75)}
const COURSE := [Vector2(0, -0.2), Vector2(0.09, -0.14), Vector2(0.2, -0.08), Vector2(0.2, 0.0), Vector2(0, 0.02)]
const CORNICE := [Vector2(0, -0.36), Vector2(0.07, -0.32), Vector2(0.07, -0.28), Vector2(0.2, -0.23), Vector2(0.24, -0.18), Vector2(0.38, -0.14), Vector2(0.38, 0.0), Vector2(0, 0.0)]
## The same under tiles: its top falls with the roof, or it would come up through the lowest course.
const CORNICE_TILED := [Vector2(0, -0.36), Vector2(0.07, -0.32), Vector2(0.07, -0.28), Vector2(0.2, -0.25), Vector2(0.24, -0.21), Vector2(0.36, -0.19), Vector2(0.36, -0.15), Vector2(0, 0.02)]

var shell: CityShell
var batch: CityBatch
var solids: CitySolids
var blocked: Callable ## (Vector3) -> bool: something stands in front of a window
var detail := true ## off for the backdrop: no colliders, only distant pieces

var d: Dictionary
var xf: Transform3D
var hw: float
var hd: float
var h: float
var rng := RandomNumberGenerator.new()
var wall_tint: Color
var paint: Color
var dye := 0
var _painted: Array = [] ## [Rect2, kind of limewash]


static func height(b: Dictionary) -> float:
	return float(b.floors) * FH + float(b.get("base", 0.0))


## Highest standable edge along the walls: parapet top or eave.
static func rim(b: Dictionary) -> float:
	var y := height(b)
	return y + float(b.get("parapet", 0.55)) if b.roof == "flat" else y + 0.1


static func ridge_height(b: Dictionary) -> float:
	var half := minf(b.size.x, b.size.y) * 0.5
	if b.roof == "gable_x":
		half = b.size.y * 0.5
	elif b.roof == "gable_z":
		half = b.size.x * 0.5
	return height(b) + (half * PITCH + 0.1 if b.roof != "flat" else 0.0)


func make(b: Dictionary) -> void:
	d = b
	hw = b.size.x * 0.5
	hd = b.size.y * 0.5
	h = height(b)
	rng.seed = hash(b.get("id", "")) ^ int(b.pos.x * 13.0 + b.pos.z * 7.0)
	var seed_v := rng.randf()
	xf = Transform3D(Basis(Vector3.UP, deg_to_rad(b.get("rot", 0.0))), Vector3(b.pos.x, 0, b.pos.z))
	dye = b.get("dye", Dye.NONE)
	var q: int = b.get("quarter", Quarter.YELLOW)
	wall_tint = _limewash(b, q, 0.0 if b.has("tint") else rng.randf())
	wall_tint = wall_tint.lerp(Color(rng.randf(), rng.randf(), rng.randf()), 0.03)
	paint = Color.html(b.paint) if b.has("paint") else CityPalette.pick(CityPalette.SHUTTERS[q], rng.randf())
	shell.aim(b.pos, detail) # the backdrop throws no shadow
	shell.seed_v = seed_v
	if not b.get("open", false):
		for side in 4:
			_facade(side)
		if detail:
			_body()
	shell.fine = true
	_bands()
	shell.fine = false
	if b.roof == "flat":
		_flat_roof()
	else:
		_gable_roof(b.roof == "gable_x")
	if detail:
		_chimneys()
		_pipes()
	else:
		_far_chimney()


## A colour that no house close by has. Those built first choose first.
func _limewash(b: Dictionary, q: int, r: float) -> Color:
	var me := Rect2(b.pos.x - hw, b.pos.z - hd, hw * 2.0, hd * 2.0).grow(NEXT_DOOR)
	var near := {}
	for e: Array in _painted:
		if me.intersects(e[0]):
			near[e[1]] = near.get(e[1], 0) + 1
	var kind := CityPalette.kind_of(Color.html(b.tint)) if b.has("tint") else CityPalette.wall_kind(q, near, fposmod(r * 7.0, 1.0))
	_painted.append([me.grow(-NEXT_DOOR), kind])
	return Color.html(b.tint) if b.has("tint") else CityPalette.pick(CityPalette.WALLS[kind], r)


## side 0 south(+z), 1 east(+x), 2 north, 3 west. Returns the frame of that wall:
## x along the wall, y up, z outwards, origin at the middle of its foot.
func side_xf(side: int) -> Transform3D:
	var a := side * PI * 0.5
	var out := hd if side % 2 == 0 else hw
	var bs := Basis(Vector3.UP, a)
	return xf * Transform3D(bs, bs * Vector3(0, 0, out))


func side_len(side: int) -> float:
	return (hw if side % 2 == 0 else hd) * 2.0


func _facade(side: int) -> void:
	var f := side_xf(side)
	var len := side_len(side)
	var wear: float = d.get("wear", rng.randf_range(0.2, 0.68))
	var style: String = d.get("win", "abc"[rng.randi() % 3])
	var lower := style
	var dim: Vector2 = STYLES[style]
	var n := maxi(1, int((len - 0.7) / BAY))
	var step := len / n
	var doors: Array = (d.get("doors", []) as Array).filter(func(e: Dictionary) -> bool: return e.side == side)
	var gable: bool = d.roof == ("gable_x" if side % 2 == 1 else "gable_z")
	if int(d.get("hollow", 0)) == 0: # one plain wall stands in for all this in shadows from far off
		shell.fine = true
		shell.cast(f * Vector3(-len * 0.5, -0.3, 0), f * Vector3(len * 0.5, -0.3, 0), f * Vector3(len * 0.5, h, 0), f * Vector3(-len * 0.5, h, 0))
	for fl in int(d.floors):
		var y0 := fl * FH
		# Short windows under the painted band, whatever the floors below have.
		style = "a" if fl == int(d.floors) - 1 and dye != Dye.NONE and not d.get("no_band", false) else lower
		dim = STYLES[style]
		var holes: Array[Rect2] = []
		for i in n:
			var x := (i - (n - 1) * 0.5) * step
			var r := Rect2(x - dim.x * 0.5, y0 + SILL, dim.x, dim.y)
			if fl == 0:
				var hit := false
				for e: Dictionary in doors:
					hit = hit or absf(float(e.get("at", 0.0)) - x) < 1.95
				if hit:
					continue
			if rng.randf() < 0.1 or blocked.call(f * Vector3(x, y0 + 1.6, 0.9)) or (fl == 0 and _bare(side, f * Vector3(x, 0, 0))):
				continue
			holes.append(r)
			_window(f, x, y0 + SILL, style, dim)
			if fl < int(d.get("hollow", 0)):
				batch.put(&"win_inner", f * Transform3D(Basis(Vector3.UP, PI).scaled_local(Vector3(dim.x, dim.y, 1)), Vector3(x, y0 + SILL, -WALL + 0.02)), Color(1, 1, 1, 0.5))
		if fl == 0:
			for e: Dictionary in doors:
				var big: bool = e.get("kind", "a") == "b"
				var wd := Vector2(1.9, 2.7) if big else Vector2(1.1, 2.3)
				var at := float(e.get("at", 0.0))
				holes.append(Rect2(at - wd.x * 0.5, 0, wd.x, wd.y))
				if detail and not e.get("open", false):
					batch.put(&"door_b" if big else &"door_a", f * Transform3D(Basis(), Vector3(at, 0, 0)), CityPalette.custom(paint, rng.randf()))
		_wall_strip(f, len, y0 - (0.3 if fl == 0 else 0.0), y0 + FH, holes, clampf(wear + (0.17 if fl == int(d.floors) - 1 else 0.05), 0.0, 0.9) if detail else wear)
		if fl < int(d.get("hollow", 0)):
			_inner_strip(f, len, y0, y0 + FH, holes)
	shell.fine = false
	if gable:
		var rise := len * 0.5 * PITCH
		shell.ink(CityShell.PLASTER, wall_tint, wear)
		var a := f * Vector3(-len * 0.5, h, 0)
		var b := f * Vector3(len * 0.5, h, 0)
		var c := f * Vector3(0, h + rise, 0)
		shell.tri(a, b, c, Vector2(0, h), Vector2(len, h), Vector2(len * 0.5, h + rise))
		if rise > 2.2 and detail:
			var at := f * Transform3D(Basis.from_scale(Vector3(0.62, 0.62, 1.0)), Vector3(0, h + 0.55, 0.2))
			batch.put_lod(&"win_a_bare", at, Color(1, 1, 1, rng.randf()), Vector3(1.0, 1.4, 1))


## A stretch of ground floor wall kept free of windows: `bare` is [[side, from, to], ...] in world x or z.
func _bare(side: int, p: Vector3) -> bool:
	for e: Array in d.get("bare", []):
		var v := p.x if side % 2 == 0 else p.z
		if e[0] == side and v > e[1] and v < e[2]:
			return true
	return false


func _wall_strip(f: Transform3D, len: float, y0: float, y1: float, holes: Array[Rect2], wear: float) -> void:
	holes.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	shell.ink(CityShell.PLASTER, wall_tint, wear)
	var x := -len * 0.5
	for r in holes:
		_wall_quad(f, x, r.position.x, y0, y1)
		_wall_quad(f, r.position.x, r.end.x, y0, r.position.y)
		_wall_quad(f, r.position.x, r.end.x, r.end.y, y1)
		var a := r.position
		var b := r.end
		var z := -REVEAL
		shell.plane(f * Vector3(a.x, a.y, 0), f * Vector3(a.x, a.y, z), f * Vector3(a.x, b.y, z), f * Vector3(a.x, b.y, 0), Vector2(a.x, a.y))
		shell.plane(f * Vector3(b.x, a.y, z), f * Vector3(b.x, a.y, 0), f * Vector3(b.x, b.y, 0), f * Vector3(b.x, b.y, z), Vector2(b.x, a.y))
		shell.plane(f * Vector3(a.x, b.y, 0), f * Vector3(a.x, b.y, z), f * Vector3(b.x, b.y, z), f * Vector3(b.x, b.y, 0), Vector2(a.x, b.y))
		x = r.end.x
	_wall_quad(f, x, len * 0.5, y0, y1)


## Inside face of a room wall, WALL thick.
func _inner_strip(f: Transform3D, len: float, y0: float, y1: float, holes: Array[Rect2]) -> void:
	shell.ink(CityShell.PLASTER, Color.html(d.get("inner", "e8dcc4")), 0.16)
	var e := len * 0.5 - WALL
	var x := -e
	for r in holes:
		_inner_quad(f, x, r.position.x, y0, y1)
		_inner_quad(f, r.position.x, r.end.x, y0, r.position.y)
		_inner_quad(f, r.position.x, r.end.x, r.end.y, y1)
		x = r.end.x
	_inner_quad(f, x, e, y0, y1)


func _inner_quad(f: Transform3D, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.005 or y1 - y0 < 0.005:
		return
	shell.quad(f * Vector3(x1, y0, -WALL), f * Vector3(x0, y0, -WALL), f * Vector3(x0, y1, -WALL), f * Vector3(x1, y1, -WALL),
		Vector2(x1, y0), Vector2(x0, y0), Vector2(x0, y1), Vector2(x1, y1))


## Solid block, or for a hollow building four walls round the open doors.
func _body() -> void:
	var hollow := int(d.get("hollow", 0)) * FH
	if hollow <= 0.0:
		solids.box(xf * Transform3D(Basis(), Vector3(0, h * 0.5 - 0.5, 0)), Vector3(hw * 2, h + 1.0, hd * 2), &"stone")
		return
	var top := maxf(h - hollow, 0.0) + 0.25
	solids.box(xf * Transform3D(Basis(), Vector3(0, h - top * 0.5, 0)), Vector3(hw * 2, top, hd * 2), &"stone")
	shell.ink(CityShell.PLANK, Color(0.72, 0.62, 0.52))
	var c := h - top
	shell.plane(xf * Vector3(-hw, c, -hd), xf * Vector3(hw, c, -hd), xf * Vector3(hw, c, hd), xf * Vector3(-hw, c, hd))
	shell.ink(CityShell.FLAGS, Color(0.9, 0.84, 0.74))
	shell.plane(xf * Vector3(-hw, 0.015, hd), xf * Vector3(hw, 0.015, hd), xf * Vector3(hw, 0.015, -hd), xf * Vector3(-hw, 0.015, -hd))
	for side in 4:
		var f := side_xf(side)
		var l := side_len(side) * 0.5
		var x := -l
		var doors: Array = (d.get("doors", []) as Array).filter(func(e: Dictionary) -> bool: return e.side == side and e.get("open", false))
		doors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
		for e: Dictionary in doors:
			var w := 0.95 if e.get("kind", "a") == "b" else 0.55
			var t := 2.7 if e.get("kind", "a") == "b" else 2.3
			_wall_box(f, x, e.at - w, 0.0, c)
			_wall_box(f, e.at - w, e.at + w, t, c)
			x = e.at + w
		_wall_box(f, x, l, 0.0, c)


func _wall_box(f: Transform3D, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 > 0.02 and y1 - y0 > 0.02:
		solids.box(f * Transform3D(Basis(), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, -WALL * 0.5)), Vector3(x1 - x0, y1 - y0, WALL), &"stone")


func _wall_quad(f: Transform3D, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.005 or y1 - y0 < 0.005:
		return
	shell.quad(f * Vector3(x0, y0, 0), f * Vector3(x1, y0, 0), f * Vector3(x1, y1, 0), f * Vector3(x0, y1, 0),
		Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1))


func _window(f: Transform3D, x: float, y: float, style: String, dim: Vector2) -> void:
	var at := f * Transform3D(Basis(), Vector3(x, y, 0))
	var r := rng.randf()
	var state := "open" if r < 0.58 else "half" if r < 0.74 else "closed" if r < 0.84 else "bare"
	if d.get("shutters", true) == false:
		state = "bare"
	var c := CityPalette.custom(paint.lerp(paint.lightened(0.3), rng.randf() * 0.35), rng.randf())
	if not detail:
		batch.put(&"win_far_bare" if state == "bare" else &"win_far_shut", at * Transform3D(Basis.from_scale(Vector3(dim.x, dim.y, 1)), Vector3.ZERO), c)
		return
	batch.put_lod(StringName("win_%s_%s" % [style, state]), at, c, Vector3(dim.x, dim.y, 1))
	# The sill is a hand hold, flush with the visible stone.
	solids.box(f * Transform3D(Basis(), Vector3(x, y - 0.05, 0.08)), Vector3(dim.x + 0.28, 0.1, 0.16), &"stone")
	if rng.randf() < 0.13 and y > 1.5 and state != "closed":
		var bloom: Color = [Color("e8d9e6"), Color("e2574c"), Color("f0b840"), Color("d982a8")][rng.randi() % 4]
		batch.put(&"flower_box", f * Transform3D(Basis(), Vector3(x, y - 0.04, 0.17)), CityPalette.custom(bloom, rng.randf()))
	else:
		_on_sill(f * Transform3D(Basis(), Vector3(x, y, 0)), state)


## Pots, or now and then a cat, on the ledge outside the glass. What comes up depends only on
## the window's place, so nothing else about the house changes with it.
func _on_sill(at: Transform3D, state: String) -> void:
	var r := fposmod(sin(at.origin.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453, 1.0)
	if state in ["closed", "half"]:
		return
	if r < 0.17:
		batch.put(&"sill_pots", at, CityPalette.custom([Color("e2574c"), Color("e8d9e6"), Color("d982a8")][int(r * 1000.0) % 3], r * 5.0))
	elif r < 0.195:
		batch.put(&"cat", at * Transform3D(Basis(Vector3.UP, r * 60.0).scaled(Vector3.ONE * 0.85), Vector3(0.1, 0, 0.03)), CityPalette.custom([Color("c07a3a"), Color("3a3634"), Color("cfc4b2")][int(r * 1000.0) % 3], r))


func _bands() -> void:
	shell.ink(CityShell.STONE, Color(0.88, 0.86, 0.8))
	var plain: bool = d.get("plain", false)
	for fl in range(1, int(d.floors)):
		if plain and fl > 1:
			break
		shell.moulding(xf, hw, hd, fl * FH, COURSE)
		if detail:
			if fl < int(d.get("hollow", 0)): # only the ledge outside, not a floor across the room
				for s: float in [-1.0, 1.0]:
					solids.box(xf * Transform3D(Basis(), Vector3(0, fl * FH - 0.06, s * hd)), Vector3(hw * 2 + 0.4, 0.14, 0.4), &"stone")
					solids.box(xf * Transform3D(Basis(), Vector3(s * hw, fl * FH - 0.06, 0)), Vector3(0.4, 0.14, hd * 2 + 0.4), &"stone")
				continue
			solids.box(xf * Transform3D(Basis(), Vector3(0, fl * FH - 0.06, 0)), Vector3(hw * 2 + 0.4, 0.14, hd * 2 + 0.4), &"stone")
	shell.moulding(xf, hw, hd, h, CORNICE if d.roof == "flat" else CORNICE_TILED)
	if detail:
		solids.box(xf * Transform3D(Basis(), Vector3(0, h - 0.08, 0)), Vector3(hw * 2 + 0.76, 0.16, hd * 2 + 0.76), &"stone")
	# Painted band under the cornice carries the quarter's colour and pattern.
	if dye != Dye.NONE and not d.get("no_band", false):
		shell.ink(CityShell.FRIEZE, Dye.color(dye), 0.0, dye)
		shell.moulding(xf, hw, hd, h - 0.71, [Vector2(0.0, 0.0), Vector2(0.025, 0.02), Vector2(0.025, 0.36)])


func _flat_roof() -> void:
	var ph: float = d.get("parapet", 0.55)
	var t := 0.3
	var slate: bool = d.get("deck", "slate") == "slate"
	shell.ink(CityShell.SLATE if slate else CityShell.SCREED, Color(0.98, 0.95, 0.9) if slate else Color(1, 0.98, 0.94))
	var o := Vector2(d.pos.x, d.pos.z)
	shell.plane(xf * Vector3(-hw + t, h, hd - t), xf * Vector3(hw - t, h, hd - t), xf * Vector3(hw - t, h, -hd + t), xf * Vector3(-hw + t, h, -hd + t), o)
	if dye != Dye.NONE and d.get("carpet", false):
		# Dyers' yards are painted with the quarter's sign, faded by feet.
		var m := minf(hw, hd) * 0.62
		shell.ink(CityShell.FRIEZE, Dye.color(dye), 0.0, dye)
		shell.plane(xf * Vector3(-m, h + 0.012, m), xf * Vector3(m, h + 0.012, m), xf * Vector3(m, h + 0.012, -m), xf * Vector3(-m, h + 0.012, -m), o)
	shell.ink(CityShell.PLASTER, wall_tint, 0.35)
	for side in 4:
		var f := side_xf(side)
		var l := side_len(side) * 0.5
		shell.plane(f * Vector3(-l, h, 0), f * Vector3(l, h, 0), f * Vector3(l, h + ph, 0), f * Vector3(-l, h + ph, 0), Vector2(0, h))
		shell.plane(f * Vector3(l - t, h, -t), f * Vector3(-l + t, h, -t), f * Vector3(-l + t, h + ph, -t), f * Vector3(l - t, h + ph, -t), Vector2(0, h))
		if detail:
			solids.box(f * Transform3D(Basis(), Vector3(0, h + ph * 0.5, -t * 0.5)), Vector3(l * 2, ph, t), &"stone")
	# coping
	shell.ink(CityShell.STONE, Color(0.9, 0.87, 0.81))
	shell.fine = true
	shell.moulding(xf, hw, hd, h + ph, [Vector2(0, -0.12), Vector2(0.06, -0.1), Vector2(0.06, 0.0), Vector2(-t - 0.05, 0.0), Vector2(-t - 0.05, -0.1), Vector2(-t, -0.12)])
	shell.fine = false


func _gable_roof(along_x: bool) -> void:
	var g := xf if along_x else xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var half := hd if along_x else hw ## eave to ridge, level
	var run := (hw if along_x else hd) + VERGE ## half the ridge
	var rise := half * PITCH
	var ey := h - EAVE * PITCH + 0.06
	var ry := h + rise + 0.06
	var slope := Vector2(half + EAVE, ry - ey).length()
	var ang := atan2(ry - ey, half + EAVE)
	var nx := maxi(2, roundi(run * 2.0 / PATCH))
	var nz := maxi(2, roundi(slope / PATCH))
	var sx := run * 2.0 / (nx * PATCH)
	var sz := slope / (nz * PATCH)
	var cover: float = d.get("glaze", 0.97 if dye in [Dye.BLUE, Dye.GREEN] else 0.88)
	var code := float(dye + 8 * clampi(roundi(cover * 7.0), 0, 7))
	var gl := Color.WHITE.lerp(Color(Dye.color(dye).srgb_to_linear().r / 0.5, Dye.color(dye).srgb_to_linear().g / 0.2, Dye.color(dye).srgb_to_linear().b / 0.1), cover * 0.8 if dye else 0.0)
	for s: float in [1.0, -1.0]:
		var turn := Basis(Vector3.UP, 0.0 if s > 0 else PI)
		# patch frame: x along the eave, -z up the slope, y off the roof
		var face := turn * Basis(Vector3.RIGHT, ang)
		var foot := turn * Vector3(0, ey, half + EAVE)
		var bs := face * Basis.from_scale(Vector3(sx, 1, sz))
		for j in nz:
			for i in nx:
				var p := foot + face * Vector3((i - (nx - 1) * 0.5) * PATCH * sx, 0, -j * PATCH * sz)
				var c := Color(i * PATCH, j * PATCH + (0.0 if s > 0 else 24.0), code, rng.randf())
				var t := g * Transform3D(bs, p)
				if detail:
					batch.put(StringName("tiles_%d" % (rng.randi() % 3)), t, c)
				batch.put(&"tiles_far", t, c)
		if detail:
			var nv := roundi(slope / 0.4)
			var vb := face * Basis.from_scale(Vector3(1, 1, slope / (nv * 0.4)))
			for e: float in [-1.0, 1.0]:
				for j in nv:
					batch.put(&"verge", g * Transform3D(vb, foot + face * Vector3(e * (run - 0.02), 0.012, -(j) * slope / nv)), Color(gl.r, gl.g, gl.b, rng.randf()))
			var ng := int(run * 2.0)
			for i in ng:
				batch.put(&"gutter", g * Transform3D(turn, turn * Vector3((i + 0.5) * run * 2.0 / ng - run, ey - 0.02, half + EAVE - 0.03)), Color(1, 1, 1, rng.randf()))
		# deck: underside, fascia and the plane that throws the shadow
		var e0 := turn * Vector3(-run, ey, half + EAVE)
		var e1 := turn * Vector3(run, ey, half + EAVE)
		var r0 := turn * Vector3(-run, ry, 0)
		var r1 := turn * Vector3(run, ry, 0)
		var dn := Vector3(0, -0.16, 0)
		shell.ink(CityShell.PLANK, Color(0.27, 0.22, 0.19)) # in shade for a hundred years
		shell.plane(g * (e1 + dn), g * (e0 + dn), g * (r0 + dn), g * (r1 + dn))
		shell.plane(g * (e0 + dn), g * (e1 + dn), g * e1, g * e0)
		shell.plane(g * e0, g * e1, g * r1, g * r0)
		for e: float in [-1.0, 1.0]:
			var a := turn * Vector3(run * e, ey, half + EAVE)
			var b := turn * Vector3(run * e, ry, 0)
			if e > 0:
				shell.plane(g * (a + dn), g * (b + dn), g * b, g * a)
			else:
				shell.plane(g * (b + dn), g * (a + dn), g * a, g * b)
	var nr := maxi(1, roundi(run * 2.0 / PATCH))
	for i in nr:
		var t := g * Transform3D(Basis.from_scale(Vector3(run * 2.0 / (nr * PATCH), 1, 1)), Vector3((i + 0.5) * run * 2.0 / nr - run, ry + 0.07, 0))
		batch.put_lod(&"ridge", t, Color(gl.r, gl.g, gl.b, rng.randf())) if detail else batch.put(&"ridge_far", t, Color(gl.r, gl.g, gl.b, 0.5))
	if detail:
		var up := 0.09
		var pts := PackedVector3Array()
		for x: float in [-run, run]:
			for z: float in [-half - EAVE, half + EAVE]:
				pts.append(Vector3(x, ey + up, z))
				pts.append(Vector3(x, ey - 0.16, z))
			pts.append(Vector3(x, ry + up + 0.04, 0))
		solids.hull(g, pts, &"tile")


## Height of the roof surface at a local point.
func roof_y(x: float, z: float) -> float:
	if d.roof == "flat":
		return h
	return h + ((hd - absf(z)) if d.roof == "gable_x" else (hw - absf(x))) * PITCH + 0.1


func _chimneys() -> void:
	var list: Array = d.get("chimneys", [])
	var own := rng
	if not d.has("chimneys") and minf(hw, hd) > 3.5:
		if rng.randf() >= 0.8: # one more than the dice gave, thrown apart so that pipes stay where they were
			own = RandomNumberGenerator.new()
			own.seed = hash("chimney%s" % d.get("id", ""))
		var sx := 1.0 if own.randf() < 0.5 else -1.0
		var sz := 1.0 if own.randf() < 0.5 else -1.0
		list = [Vector2(sx * (hw - 1.1), sz * (hd - 1.0) * own.randf_range(0.2, 0.75))]
	for c: Vector2 in list:
		var k := own.randi() % 3
		var o := Vector3(c.x, roof_y(c.x, c.y), c.y)
		var turn := Basis(Vector3.UP, 0.0 if hw > hd else PI * 0.5)
		batch.put(StringName("chimney_%d" % k), xf * Transform3D(turn, o), Color(1, 1, 1, own.randf()))
		var sz: Vector3 = [Vector3(1.05, 1.7, 0.7), Vector3(1.35, 2.1, 0.7), Vector3(0.75, 1.45, 0.75)][k]
		solids.box(xf * Transform3D(turn, o + Vector3(0, sz.y * 0.5, 0)), sz, &"stone")


## A plain brick stack and its pots, in the shell, for houses nobody can reach.
func _far_chimney() -> void:
	if rng.randf() < 0.12:
		return
	var c := Vector2(hw * rng.randf_range(-0.6, 0.6), hd * rng.randf_range(-0.6, 0.6))
	var y := roof_y(c.x, c.y)
	var at := xf * Transform3D(Basis(), Vector3(c.x, y, c.y))
	var top := rng.randf_range(1.5, 2.3)
	shell.ink(CityShell.BRICK, Color(0.95, 0.88, 0.84))
	shell.box(at, Vector3(-0.55, -0.9, -0.36), Vector3(0.55, top, 0.36))
	shell.ink(CityShell.CLAY, Color(0.80, 0.42, 0.28))
	for x: float in [-0.26, 0.26]:
		shell.box(at, Vector3(x - 0.13, top, -0.13), Vector3(x + 0.13, top + 0.55, 0.13))


func _pipes() -> void:
	for side: int in ([0, 2] if d.roof == "gable_x" else [1, 3]):
		if rng.randf() < 0.55:
			var f := side_xf(side)
			var x := (side_len(side) * 0.5 - 0.25) * (1.0 if rng.randf() < 0.5 else -1.0)
			if not blocked.call(f * Vector3(x, 1.0, 0.6)):
				batch.put(&"downpipe", f * Transform3D(Basis.from_scale(Vector3(1, h - 0.45, 1)), Vector3(x, 0, 0)), Color(1, 1, 1, rng.randf()))
