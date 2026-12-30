class_name LayoutKit
extends RefCounted
## Helpers for writing a layout. Everything ends up in `d`, a plain dictionary
## in the form docs/LAYOUTS.md describes; nothing here touches the scene.
## Sides: 0 south (+z), 1 east (+x), 2 north (-z), 3 west (-x).

const S := 0
const E := 1
const N := 2
const W := 3

var d := {}
var q := 0
var dye := 0
var by_id := {}


func _init(quarter: int) -> void:
	q = quarter
	dye = Quarter.dye(quarter)
	d = {"quarter": quarter, "buildings": [], "beams": [], "lines": [], "banners": [], "awnings": [], "stalls": [],
		"climbs": [], "spars": [], "props": [], "grounds": [], "walls": [], "interiors": [], "streets": [], "spots": [], "flows": [],
		"markers": {}, "perches": [], "variants": {}, "life": [], "secrets": []}


## A building over the rectangle x0,z0 .. x1,z1.
func house(id: String, x0: float, z0: float, x1: float, z1: float, floors: int, roof := "flat", opt := {}) -> void:
	var b := {"id": id, "pos": Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5), "size": Vector2(x1 - x0, z1 - z0),
		"floors": floors, "roof": roof, "quarter": q, "dye": dye}
	b.merge(opt, true)
	d.buildings.append(b)
	by_id[id] = b


func rim(id: String) -> float:
	return CityBuilding.rim(by_id[id])


func rect(id: String) -> Rect2:
	var b: Dictionary = by_id[id]
	return Rect2(b.pos.x - b.size.x * 0.5, b.pos.z - b.size.y * 0.5, b.size.x, b.size.y)


static func normal(side: int) -> Vector3:
	return [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side]


## Point on a wall: `at` is the world x (or z) along it, out is metres off it.
func on_wall(id: String, side: int, at: float, y: float, out := 0.0) -> Vector3:
	var r := rect(id)
	match side:
		0: return Vector3(at, y, r.end.y + out)
		1: return Vector3(r.end.x + out, y, at)
		2: return Vector3(at, y, r.position.y - out)
	return Vector3(r.position.x - out, y, at)


## Line between the facing walls of two buildings. `at` is the shared world coordinate.
## how: "mid" just under the roofs, "low" for a lane at head height, "high" on poles above both roofs.
## cloths: [[dye, days?], ...] spread evenly; opt may set y, h (drop), w.
func cross(a: String, b: String, at: float, how: String, cloths: Array, opt := {}) -> void:
	var ra := rect(a)
	var rb := rect(b)
	var p: Vector3
	var r: Vector3
	var inset := -0.45 if how == "high" else 0.02
	if ra.end.x <= rb.position.x + 0.01 or rb.end.x <= ra.position.x + 0.01:
		var flip := ra.position.x > rb.position.x
		p = on_wall(b if flip else a, E, at, 0, inset)
		r = on_wall(a if flip else b, W, at, 0, inset)
	else:
		var flip := ra.position.y > rb.position.y
		p = on_wall(b if flip else a, S, at, 0, inset)
		r = on_wall(a if flip else b, N, at, 0, inset)
	var lowest := minf(rim(a), rim(b))
	var y: float = opt.get("y", {"mid": lowest - 1.0, "low": 3.3, "high": maxf(CityBuilding.height(by_id[a]), CityBuilding.height(by_id[b])) + 3.0}[how])
	p.y = y
	r.y = y + opt.get("rise", 0.0)
	line(p, r, cloths, opt)
	if how == "high":
		for e: Array in [[p, a], [r, b]]:
			d.props.append({"kind": "pole", "pos": Vector3(e[0].x, CityBuilding.height(by_id[e[1]]) - 0.4, e[0].z), "h": e[0].y - CityBuilding.height(by_id[e[1]]) + 0.5})


func line(a: Vector3, b: Vector3, cloths: Array, opt := {}) -> void:
	var n := cloths.size()
	var len := a.distance_to(b)
	var out := []
	for i in n:
		var c: Array = cloths[i]
		var e := {"dye": c[0], "t": (i + 0.5) / n if n > 1 else opt.get("t", 0.5), "w": minf(opt.get("w", 2.7), (len - 0.5) / n - 0.12), "h": opt.get("h", 2.3)}
		if c.size() > 1:
			e.days = c[1]
		out.append(e)
	d.lines.append({"a": a, "b": b, "cloths": out})


## Poles and a line across a flat roof, to run through. axis "x" or "z" is the line's direction.
func roof_line(id: String, axis: String, at: float, cloths: Array, opt := {}) -> void:
	var r := rect(id)
	var y := CityBuilding.height(by_id[id])
	var m: float = opt.get("inset", 0.8)
	var a := Vector3(r.position.x + m, y + 2.65, at) if axis == "x" else Vector3(at, y + 2.65, r.position.y + m)
	var b := Vector3(r.end.x - m, y + 2.65, at) if axis == "x" else Vector3(at, y + 2.65, r.end.y - m)
	line(a, b, cloths, {"h": 2.25, "w": 2.6}.merged(opt, true))
	for p: Vector3 in [a, b]:
		d.props.append({"kind": "pole", "pos": Vector3(p.x, y, p.z), "h": 2.8, "solid": true})


func banner(id: String, side: int, at: float, w := 2.4, p_dye := -1, days: Array = [], opt := {}) -> void:
	var b: Dictionary = by_id[id]
	var gable: bool = b.roof != "flat"
	var top := on_wall(id, side, at, rim(id) - (0.1 if gable else 0.04), 0.62 if gable else 0.46)
	var e := {"top": top, "bottom": on_wall(id, side, at, opt.get("low", 0.7), opt.get("out", 1.3)), "normal": normal(side), "w": w,
		"dye": dye if p_dye < 0 else p_dye}
	if not days.is_empty():
		e.days = days
	d.banners.append(e)


func awning(id: String, side: int, at: float, w := 3.0, opt := {}) -> void:
	d.awnings.append({"pos": on_wall(id, side, at, opt.get("y", 3.0), 0.05), "side": side, "w": w, "depth": opt.get("depth", 2.0),
		"striped": opt.get("striped", true), "dye": opt.get("dye", dye)})


## Height of the roof's edge where a wall meets it: higher under a gable end.
func edge_at(id: String, side: int, at: float) -> float:
	var b: Dictionary = by_id[id]
	var y := rim(id)
	if b.roof == "gable_x" and side in [E, W]:
		y += maxf(0.0, b.size.y * 0.5 - absf(at - b.pos.z)) * CityBuilding.PITCH
	elif b.roof == "gable_z" and side in [S, N]:
		y += maxf(0.0, b.size.x * 0.5 - absf(at - b.pos.x)) * CityBuilding.PITCH
	return y


## Trellis, net or ladder up to the roof (or to `top`).
func climb(id: String, side: int, at: float, kind := "trellis", w := 1.6, opt := {}) -> void:
	d.climbs.append({"kind": kind, "pos": on_wall(id, side, at, opt.get("base", 0.0), 0.36), "side": side, "size": Vector2(w, opt.get("top", edge_at(id, side, at)) - opt.get("base", 0.0)),
		"building": id, "green": opt.get("green", "")})


## Walkable beam between two roofs or walls at the lower rim.
func beam(a: String, b: String, at: float, opt := {}) -> void:
	var ra := rect(a)
	var rb := rect(b)
	var y: float = opt.get("y", minf(rim(a), rim(b)) + 0.24)
	var p: Vector3
	var r: Vector3
	var over: float = opt.get("over", 0.5)
	if ra.end.x <= rb.position.x + 0.01:
		p = Vector3(ra.end.x - over, y, at); r = Vector3(rb.position.x + over, y, at)
	elif rb.end.x <= ra.position.x + 0.01:
		p = Vector3(rb.end.x - over, y, at); r = Vector3(ra.position.x + over, y, at)
	elif ra.end.y <= rb.position.y + 0.01:
		p = Vector3(at, y, ra.end.y - over); r = Vector3(at, y, rb.position.y + over)
	else:
		p = Vector3(at, y, rb.end.y - over); r = Vector3(at, y, ra.position.y + over)
	d.beams.append({"a": p, "b": r, "links": [a, b]})


## From a low roof up to the next one: something to climb on b's wall, above the end of
## a beam from a (or above a's own roof where the two touch).
func way_up(a: String, b: String, at: float, kind := "net", w := 1.6, opt := {}) -> void:
	var ra := rect(a)
	var rb := rect(b)
	var side := W if ra.end.x <= rb.position.x + 0.01 else E if rb.end.x <= ra.position.x + 0.01 else N if ra.end.y <= rb.position.y + 0.01 else S
	var y: float = opt.get("y", rim(a) + 0.24)
	if opt.get("beam", true):
		beam(a, b, at, {"y": y, "over": 0.35})
	climb(b, side, at, kind, w, {"base": y - 0.1, "green": opt.get("green", "")})


## A line to swing across a street on: it runs along the street, strung between two
## spars that span it on poles. Take off from a (the higher roof); `at` is the middle.
func swing(a: String, b: String, at: float, w := 4.0, p_dye := -1) -> void:
	var ra := rect(a)
	var rb := rect(b)
	var y := rim(a) + 2.8
	var ew := ra.end.x <= rb.position.x + 0.01 or rb.end.x <= ra.position.x + 0.01
	var from: float
	var to: float
	if ew:
		from = ra.end.x if ra.end.x <= rb.position.x + 0.01 else ra.position.x
		to = rb.position.x if ra.end.x <= rb.position.x + 0.01 else rb.end.x
	else:
		from = ra.end.y if ra.end.y <= rb.position.y + 0.01 else ra.position.y
		to = rb.position.y if ra.end.y <= rb.position.y + 0.01 else rb.end.y
	var way := signf(to - from)
	var mid := from + way * minf(absf(to - from) * 0.5, 3.4)
	var ends: Array[Vector3] = []
	for s: float in [-0.5, 0.5]:
		var v := at + s * w
		var p := Vector3(from - way * 0.45, y, v) if ew else Vector3(v, y, from - way * 0.45)
		var r := Vector3(to + way * 0.45, y, v) if ew else Vector3(v, y, to + way * 0.45)
		d.spars.append({"a": p, "b": r})
		ends.append(Vector3(mid, y, v) if ew else Vector3(v, y, mid))
		for e: Array in [[p, a], [r, b]]:
			var foot := CityBuilding.height(by_id[e[1]]) - 0.4
			d.props.append({"kind": "pole", "pos": Vector3(e[0].x, foot, e[0].z), "h": y - foot + 0.25})
	line(ends[0], ends[1], [[dye if p_dye < 0 else p_dye]], {"w": 0.9, "h": 1.0, "t": 0.16})
	d.lines[-1].swing = [a, b]


## A timber sticking out of a wall: a step up, or a perch over the street.
func stub(id: String, side: int, at: float, y: float, len := 1.6) -> void:
	d.beams.append({"a": on_wall(id, side, at, y, -0.1), "b": on_wall(id, side, at, y, len)})


func prop(kind: String, x: float, z: float, y := 0.0, yaw := 0.0, opt := {}) -> void:
	var e := {"kind": kind, "pos": Vector3(x, y, z), "yaw": yaw}
	e.merge(opt, true)
	d.props.append(e)


## Props on a building's roof, by offset from its middle.
func on_roof(id: String, kind: String, dx: float, dz: float, yaw := 0.0, opt := {}) -> void:
	var b: Dictionary = by_id[id]
	var y := CityBuilding.height(b)
	if b.roof != "flat":
		y += ((b.size.y * 0.5 - absf(dz)) if b.roof == "gable_x" else (b.size.x * 0.5 - absf(dx))) * CityBuilding.PITCH + 0.12
		opt = opt.merged({"tilt": b.roof, "side": signf(dz if b.roof == "gable_x" else dx)})
	prop(kind, b.pos.x + dx, b.pos.z + dz, y, yaw, opt)


## Stall with its own awning on two posts. yaw 0 faces south.
func stall(kind: String, x: float, z: float, yaw := 0.0, opt := {}) -> void:
	d.stalls.append({"kind": kind, "pos": Vector3(x, 0, z), "yaw": yaw, "dye": opt.get("dye", dye), "awning": opt.get("awning", true)})
	var f := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw))
	spot("stall", Vector3(x, 0, z) + f * 1.35, deg_to_rad(yaw), {"count": 2})
	marker("stall_%d_%d" % [int(x), int(z)], Vector3(x, 0, z) + f * 1.35, deg_to_rad(yaw))


func ground(x0: float, z0: float, x1: float, z1: float, layer: String) -> void:
	d.grounds.append({"rect": Rect2(x0, z0, x1 - x0, z1 - z0), "layer": layer})


## Free standing garden or yard wall, 0.5 thick, top walkable.
func wall(x0: float, z0: float, x1: float, z1: float, h := 2.3) -> void:
	d.walls.append({"a": Vector3(x0, 0, z0), "b": Vector3(x1, 0, z1), "h": h})


## Street centre line; nodes land every few metres and lines that meet are joined.
func street(pts: Array, width := 5.0) -> void:
	d.streets.append({"points": pts, "width": width})


func spot(kind: String, at: Vector3, yaw := 0.0, opt := {}) -> void:
	var e := {"kind": kind, "pos": at, "yaw": yaw, "quarter": q}
	e.merge(opt, true)
	d.spots.append(e)


func patrol(pts: Array) -> void:
	var out: Array = pts.map(func(p: Vector2) -> Vector3: return Vector3(p.x, 0, p.y))
	d.spots.append({"kind": "patrol", "pos": out[0], "points": out, "quarter": q})


func flow(a: Vector2, b: Vector2, weight := 1.0) -> void:
	d.flows.append({"from": Vector3(a.x, 0, a.y), "to": Vector3(b.x, 0, b.y), "quarter": q, "weight": weight})


func marker(id: String, at: Vector3, yaw := 0.0) -> void:
	d.markers[id] = {"pos": at, "yaw": yaw}


## A high place to look from: also a marker.
func perch(id: String, building: String, dx := 0.0, dz := 0.0) -> void:
	var b: Dictionary = by_id[building]
	var at := Vector3(b.pos.x + dx, CityBuilding.height(b), b.pos.z + dz)
	if b.roof != "flat":
		at.y = CityBuilding.ridge_height(b) - absf(dz if b.roof == "gable_x" else dx) * CityBuilding.PITCH + 0.15
	d.perches.append(at)
	marker(id, at)
