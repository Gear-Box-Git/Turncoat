class_name RoutePlanner
extends RefCounted
## Finds ways through the real city, over streets, roofs, ladders, beams, lines,
## banners and cloth, and writes them down as BotDriver steps.
##
##   var plan := planner.to_point(from, to, {"by": "roof"})
##   var plan := planner.to_dye(from, Dye.PURPLE, player.coat)
##   plan: {ok, steps, seconds, end: Vector3, cloths: [Cloth]}
##
## Options: by "street" | "roof" | "" ; keep: Dye the coat should still have on
## arrival (wet cloth of another colour is walked round); pace; hands_full: no
## jumping or climbing if there is a way round; banned: {key:
## seconds} links that went wrong before.

const LIMIT := 60000
const WET_WINDOW := 7.0 ## planned seconds between the two halves of a mix
const STREET_TOP := 2.6

var nav: CityNav
var city: City
var expanded := 0
var _veils := {} ## cell -> Array[Cloth]
var _passes := {} ## Cloth uid -> Array of [near node, far node]
var _pairs := {} ## mixed dye -> Array of pairs
var _cloth_key := 0


func _init(p_city: City) -> void:
	city = p_city
	nav = CityNav.new(city)
	nav.refresh()
	CityLinks.add(nav, city)
	cloth_changed()


## Sheets come and go, and get wet or dry, while a job runs.
func _look_at_cloth() -> void:
	if _cloth_key != _key():
		cloth_changed()


func _key() -> int:
	return city.cloths().map(func(c: Cloth) -> int: return c.uid * 2 + int(c.wet)).hash()


## A sheet was cut, or hung.
func cloth_changed() -> void:
	_cloth_key = _key()
	_veils.clear()
	_pairs.clear()
	_passes.clear()
	for c in city.cloths():
		if not c.wet or c.kind == "awning":
			continue
		var r := c.size.x * 0.5 + 1.0
		var m := c.centre()
		for x in range(floori(m.x - r), ceili(m.x + r) + 1):
			for z in range(floori(m.z - r), ceili(m.z + r) + 1):
				var k := Vector2i(x, z)
				if not _veils.has(k):
					_veils[k] = []
				_veils[k].append(c)


# --- plans ---------------------------------------------------------------------

func to_point(from: Vector3, to: Vector3, opt := {}) -> Dictionary:
	nav.refresh()
	_look_at_cloth()
	var a := _start(from)
	var b := nav.nearest(to, opt.get("dy", 1.2), int(opt.get("reach", 3)))
	var beam := _beam_under(to) if b < 0 else []
	if not beam.is_empty():
		b = beam[0]
	if a < 0 or b < 0:
		return {"ok": false, "why": "no floor at %s" % (from if a < 0 else to)}
	var r := search(a, {b: 0.0}, opt)
	if not r.ok:
		return r
	var steps := to_steps(r, opt)
	if not beam.is_empty():
		steps.append(beam[1])
	if nav.pos(b).distance_to(to) > 0.25:
		steps.append({"to": to, "radius": opt.get("radius", 0.6), "pace": opt.get("pace", "jog")})
	return {"ok": true, "steps": steps, "seconds": r.cost, "end": to, "cloths": []}


## The quickest way to wear a colour, starting from what the coat holds now.
func to_dye(from: Vector3, dye: int, coat: CoatState = null, opt := {}) -> Dictionary:
	nav.refresh()
	_look_at_cloth()
	var a := _start(from)
	if a < 0:
		return {"ok": false, "why": "no floor at %s" % from}
	if Dye.is_primary(dye):
		return _one(a, dye, opt)
	var halves: Array[int] = []
	for d in Dye.PRIMARIES:
		for e in Dye.PRIMARIES:
			if Dye.mix(d, e) == dye and d != e and not halves.has(d):
				halves.append(d)
	if coat != null and coat.dye in halves and coat.wet_left > 4.0:
		var other: int = halves[0] if coat.dye == halves[1] else halves[1]
		var quick := _one(a, other, opt.merged({"most": coat.wet_left - 2.0, "pace": "sprint"}, true))
		if quick.ok:
			return quick
	return _mix(a, dye, halves, opt)


## Places too narrow for the grid, a beam or a crow's nest: [the floor to start
## from, the step that leads on to it], or [].
func _beam_under(p: Vector3) -> Array:
	for l in city.layouts:
		for e: Dictionary in l.beams:
			if Geometry3D.get_closest_point_to_segment(p, e.a, e.b).distance_to(p) > 0.8:
				continue
			for ends: Array in [[e.a, e.b], [e.b, e.a]]:
				var way := (ends[1] - ends[0] as Vector3).normalized()
				var n := nav.nearest(ends[0] - way * 1.3 - Vector3.UP * 0.4, 1.4, 1)
				if n >= 0 and CityLinks.on_to(nav, ends[0], way):
					return [n, {"to": ends[0] + way * 0.7, "radius": 0.4}]
		for e: Dictionary in l.climbs:
			var top := Vector3(e.pos.x, e.pos.y + e.size.y, e.pos.z)
			if top.distance_to(p) < 1.3 and e.pos.y < 2.0:
				var at: Vector3 = e.pos + LayoutKit.normal(e.side) * 0.75
				var n := nav.nearest(at, 1.0, 1)
				if n >= 0:
					return [n, {"to": p, "via": "climb", "at": at, "radius": 0.8}]
	return []


func _start(p: Vector3) -> int:
	var a := nav.nearest(p, 0.7, 2)
	return a if a >= 0 else nav.nearest(p, 3.0, 4)


func _one(a: int, dye: int, opt: Dictionary) -> Dictionary:
	var goals := {}
	var by := {}
	for c in _wet(dye):
		for p: Array in passes(c):
			goals[p[0]] = 0.4
			by[p[0]] = [c, p[1]]
	if goals.is_empty():
		return {"ok": false, "why": "no wet %s cloth to reach" % Dye.label(dye)}
	var r := search(a, goals, opt.merged({"keep": dye}))
	if not r.ok:
		return r
	var hit: Array = by[r.end]
	return _through(r, hit[0], hit[1], opt)


func _through(r: Dictionary, c: Cloth, far: int, opt: Dictionary) -> Dictionary:
	var steps := to_steps(r, opt)
	steps.append_array(_pass_steps(c, far, opt))
	return {"ok": true, "steps": steps, "seconds": r.cost + 0.6, "end": nav.pos(far), "end_id": far, "cloths": [c]}


func _pass_steps(c: Cloth, far: int, opt: Dictionary) -> Array:
	if c is Banner:
		return [{"to": nav.pos(far), "via": "banner", "at": (c as Banner).top, "radius": 1.5}]
	return [{"to": nav.pos(far), "radius": 0.6, "pace": opt.get("pace", "jog"), "cloth": c.uid}]


func _mix(a: int, dye: int, halves: Array[int], opt: Dictionary) -> Dictionary:
	var pairs := pairs_for(dye, halves)
	if pairs.is_empty():
		return {"ok": false, "why": "no two wet cloths for %s near each other" % Dye.label(dye)}
	var goals := {}
	var by := {}
	for p: Dictionary in pairs:
		if not goals.has(p.near) or p.seconds < goals[p.near]:
			goals[p.near] = p.seconds
			by[p.near] = p
	var r := search(a, goals, opt.merged({"keep": -1}))
	if not r.ok:
		return r
	var p: Dictionary = by[r.end]
	var out := _through(r, p.first, p.mid, opt)
	var fast := opt.merged({"pace": "sprint"}, true)
	(out.steps as Array).append_array(to_steps(p.route, fast))
	(out.steps as Array).append_array(_pass_steps(p.second, p.far, fast))
	out.seconds += p.seconds
	out.end = nav.pos(p.far)
	out.cloths = [p.first, p.second]
	return out


## Every pair of cloths that makes `dye` with time to spare, in both orders.
func pairs_for(dye: int, halves: Array[int]) -> Array:
	if _pairs.has(dye):
		return _pairs[dye]
	var out := []
	for o: Array in [[halves[0], halves[1]], [halves[1], halves[0]]]:
		for c in _wet(o[0]):
			var goals := {}
			var by := {}
			for e in _wet(o[1]):
				if c.centre().distance_to(e.centre()) > 38.0:
					continue
				for q: Array in passes(e):
					goals[q[0]] = 0.4
					by[q[0]] = [e, q[1]]
			if goals.is_empty():
				continue
			for p: Array in passes(c):
				var r := search(p[1], goals, {"most": WET_WINDOW, "keep": o[1], "pace": "sprint"})
				if r.ok:
					out.append({"near": p[0], "mid": p[1], "far": by[r.end][1], "first": c, "second": by[r.end][0], "route": r, "seconds": r.cost})
	_pairs[dye] = out
	return out


func _wet(dye: int) -> Array[Cloth]:
	var out: Array[Cloth] = []
	for c in city.cloths():
		if c.wet and c.dye == dye and c.kind != "awning":
			out.append(c)
	return out


## Where to stand on either side of a sheet to go through it.
func passes(c: Cloth) -> Array:
	if _passes.has(c.uid):
		return _passes[c.uid]
	var out := []
	if c is Banner:
		for id: int in nav._special:
			for l: Array in nav._special[id]:
				if l[2] == "banner" and l[3].cloth == c:
					out.append([id, l[0]])
	elif c.size.x > 1.2: # the little ones only mark a line to swing on
		var mid := c.centre()
		var n := c.face()
		n = Vector3(n.x, 0, n.z).normalized()
		var top := mid.y + c.size.y * 0.5
		var low := mid.y - c.size.y * 0.5
		for u: float in [0.0, 0.7, -0.7]:
			var at := mid + c.global_basis.x.normalized() * u
			var p := _beside(at + n * 1.7, low, top)
			var q := _beside(at - n * 1.7, low, top)
			if p < 0 or q < 0 or absf(nav.pos(p).y - nav.pos(q).y) > 0.5 or not nav.swept(nav.pos(p), nav.pos(q)):
				continue
			if not _crosses(c, nav.pos(p), nav.pos(q)):
				continue
			out.append([p, q])
			out.append([q, p])
			break
	_passes[c.uid] = out
	return out


func _beside(p: Vector3, low: float, top: float) -> int:
	var k := Vector2i(roundi(p.x), roundi(p.z))
	var ys := nav.column(k)
	for i in ys.size():
		if ys[i] < top - 0.6 and ys[i] + 1.45 > low:
			return CityNav.make_id(k.x, k.y, i)
	return -1


# --- the search --------------------------------------------------------------------

## Cheapest way from node a to any of `goals` {node: extra seconds}.
func search(a: int, goals: Dictionary, opt := {}) -> Dictionary:
	var most: float = opt.get("most", 400.0)
	var keep: int = opt.get("keep", -1)
	var banned: Dictionary = opt.get("banned", {})
	var by: String = opt.get("by", "")
	var hands_full: bool = opt.get("hands_full", false)
	var aims: Array[Vector3] = []
	for g: int in goals:
		if g >= 0:
			aims.append(nav.pos(g))
	var cost := {a: 0.0}
	var from := {}
	var done := {}
	var heap: Array[Vector2] = [] ## x = priority, y = index into ids
	var ids: Array[int] = [a]
	_push(heap, Vector2(_guess(nav.pos(a), aims), 0))
	expanded = 0
	while not heap.is_empty():
		var top := _pop(heap)
		var id := ids[int(top.y)]
		if done.has(id):
			continue
		done[id] = true
		if goals.has(id):
			var at := id
			var chain := []
			while from.has(at):
				chain.append([from[at][0], from[at][1]])
				at = from[at][0]
			chain.reverse()
			return {"ok": true, "start": a, "chain": chain, "cost": cost[id], "end": id}
		expanded += 1
		if expanded > LIMIT:
			break
		var p := nav.pos(id)
		var here: float = cost[id]
		for l: Array in nav.links(id):
			var to: int = l[0]
			if done.has(to):
				continue
			var c: float = l[1]
			var q := nav.pos(to)
			if by == "roof" and q.y < STREET_TOP and l[2] == "":
				c *= 3.0
			elif by == "street" and q.y > STREET_TOP:
				c = c * 3.0 + 1.0
			if hands_full and l.size() > 2 and l[2] != "":
				c += 40.0 # whatever is carried would be left behind
			if not banned.is_empty():
				c += banned.get(Vector2i(id, to), 0.0)
			if _veils.has(CityNav.cell_of(to)) or _veils.has(CityNav.cell_of(id)):
				c += _veil(p, q, keep, l)
			var total := here + c
			if total > most or total >= cost.get(to, INF):
				continue
			cost[to] = total
			from[to] = [id, l]
			ids.append(to)
			_push(heap, Vector2(total + _guess(q, aims) + float(goals.get(to, 0.0)), ids.size() - 1))
	return {"ok": false, "why": "no way found (%d places looked at)" % expanded}


func _guess(p: Vector3, aims: Array[Vector3]) -> float:
	if aims.size() > 24:
		return 0.0
	var best := INF
	for q in aims:
		best = minf(best, p.distance_to(q))
	return best / 5.2


## Seconds a wet sheet in the way is worth avoiding.
func _veil(p: Vector3, q: Vector3, keep: int, l: Array) -> float:
	var extra := 0.0
	for k: Vector2i in [Vector2i(roundi(q.x), roundi(q.z)), Vector2i(roundi(p.x), roundi(p.z))]:
		for c: Variant in _veils.get(k, []):
			if not is_instance_valid(c) or c.gone or c.dye == keep or (keep <= Dye.NONE and l[2] == "banner" and l[3].cloth == c):
				continue
			if l[2] == "drop":
				var over := Vector3(q.x, p.y, q.z)
				if _crosses(c, p, over) or _crosses(c, over, q):
					extra = 40.0
			elif _crosses(c, p, q):
				extra = 40.0
	return extra


## Would a body walking from p to q touch the sheet?
static func _crosses(c: Cloth, p: Vector3, q: Vector3) -> bool:
	var inv := c.global_transform.affine_inverse()
	var a := inv * p
	var b := inv * q
	var hit := false
	var thick := 0.95 if c is Banner else 0.6
	for i in 5:
		var m := a.lerp(b, i / 4.0)
		hit = hit or (absf(m.z) < thick and absf(m.x) < c.size.x * 0.5 + 0.35 and m.y < 0.0 and m.y + 1.75 > -c.size.y)
	return hit or (a.z * b.z < 0.0 and absf(lerpf(a.x, b.x, a.z / (a.z - b.z))) < c.size.x * 0.5 + 0.35 and a.y < 0.0 and a.y + 1.75 > -c.size.y)


static func _push(h: Array[Vector2], v: Vector2) -> void:
	h.append(v)
	var i := h.size() - 1
	while i > 0:
		var up := (i - 1) >> 1
		if h[up].x <= v.x:
			break
		h[i] = h[up]
		i = up
	h[i] = v


static func _pop(h: Array[Vector2]) -> Vector2:
	var top := h[0]
	var v: Vector2 = h.pop_back()
	var n := h.size()
	if n == 0:
		return top
	var i := 0
	while true:
		var k := i * 2 + 1
		if k >= n:
			break
		if k + 1 < n and h[k + 1].x < h[k].x:
			k += 1
		if h[k].x >= v.x:
			break
		h[i] = h[k]
		i = k
	h[i] = v
	return top


# --- writing it down ------------------------------------------------------------------

func to_steps(r: Dictionary, opt := {}) -> Array:
	var pace: String = opt.get("pace", "jog")
	var keep: int = opt.get("keep", -1)
	var steps := []
	var walk: Array[Vector3] = [nav.pos(r.start)]
	var last: Vector3 = walk[0]
	for e: Array in r.chain:
		var l: Array = e[1]
		var q := nav.pos(l[0])
		var key := Vector2i(e[0], l[0])
		if l[2] == "":
			walk.append(q)
			last = q
			continue
		_flush(steps, walk, pace, keep)
		match l[2]:
			"vault":
				steps.append({"to": q, "via": "vault", "radius": 0.8, "key": key})
			"climb":
				for m: Vector3 in l[3].get("over", []):
					steps.append({"to": m, "radius": 0.45, "key": key})
				var s := {"to": q, "via": "climb", "radius": l[3].get("radius", 1.0), "key": key}
				if l[3].has("at"):
					s.at = l[3].at
				steps.append(s)
			"drop":
				steps.append({"to": q, "via": "drop", "radius": 1.3, "key": key,
						"pace": "sprint" if nav.pos(e[0]).y > 3.0 else "jog"})
			"jump":
				steps.append({"to": q, "via": "jump", "pace": "sprint", "radius": 1.3, "key": key})
			"beam":
				steps.append({"to": l[3].a, "radius": 0.35, "key": key})
				steps.append({"to": l[3].b, "radius": 0.6, "key": key})
				steps.append({"to": q, "radius": 0.8, "key": key})
			"swing":
				steps.append({"to": l[3].from, "radius": 0.8, "key": key})
				steps.append({"to": l[3].to, "via": "swing", "at": l[3].at, "pace": "sprint", "radius": 5.2, "key": key})
			"banner":
				steps.append({"to": q, "via": "banner", "at": l[3].at, "radius": 1.5, "key": key})
			"path":
				for p: Vector3 in l[3].points:
					steps.append({"to": p, "radius": 0.6, "key": key, "pace": "walk" if pace == "walk" else "jog"})
		walk = [q]
		last = q
	_flush(steps, walk, pace, keep)
	return steps


## Straightens a run of cells into as few points as it can.
func _flush(steps: Array, walk: Array[Vector3], pace: String, keep: int) -> void:
	var i := 0
	while i < walk.size() - 1:
		var k := mini(walk.size() - 1, i + 24)
		while k > i + 1:
			if nav.walkable(walk[i], walk[k]) and not _wet_between(walk[i], walk[k], keep):
				break
			k -= 1 if k - i < 6 else 3
		k = maxi(k, i + 1)
		steps.append({"to": walk[k], "radius": 0.7 if k < walk.size() - 1 else 0.5, "pace": pace})
		i = k
	walk.clear()


func _wet_between(a: Vector3, b: Vector3, keep: int) -> bool:
	var n := ceili(a.distance_to(b))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		for c: Variant in _veils.get(Vector2i(roundi(p.x), roundi(p.z)), []):
			if is_instance_valid(c) and not c.gone and c.dye != keep and _crosses(c, p, q):
				return true
	return false
