class_name MissionScout
extends RefCounted
## Reading the city from above. In a `scout` stage whoever stands still up high
## and looks at one of the job's sights takes note of it: at once through the
## lens, a little later with the naked eye. What is noted is what was seen,
## never what to do about it.
##
## sights: {id, at (marker or Vector3), note (the sign), say [[who, text], ...], days}

const HIGH := 4.5
const FAR := 80.0
const CONE := 0.978 ## about 12 degrees
const LENS := 0.45 ## seconds
const EYES := 2.4
const NEAR_ENOUGH := 2.6 ## a view that ends this close to the thing has found it

var r: MissionRunner
var looked := {} ## id -> seconds
var _signs := {} ## id -> Node3D
var _hint_t := 0.0
var _worth: Array = []
var _worth_at: Array = [] ## the stage and how many were noted when _worth was worked out


func _init(runner: MissionRunner) -> void:
	r = runner


func sight(id: String) -> Dictionary:
	for e: Dictionary in r.todays("sights"):
		if e.id == id:
			return e
	return {}


## Sights of this stage that are there today.
func wanted() -> Array:
	return (r.stage().get("sights", []) as Array).map(sight).filter(func(e: Dictionary) -> bool: return not e.is_empty())


func need() -> int:
	return mini(int(r.stage().get("need", 2)), wanted().size())


func count() -> int:
	return wanted().filter(func(e: Dictionary) -> bool: return r.noted.has(e.id)).size()


func high_and_still() -> bool:
	return r.player.global_position.y > HIGH and r.player.speed() < 0.6 and not r.player.is_climbing()


## [from, towards, through the lens]
func view() -> Array:
	var p := r.player
	var head := p.global_position + Vector3.UP * 1.6
	var b: RouteBot = r.play.bot
	if b != null:
		return [head, (b.peer - head).normalized() if b.peer.is_finite() else Vector3.ZERO, true]
	if r.play.rig != null:
		var c := r.play.rig.camera
		return [c.global_position, -c.global_basis.z, p.looking_closer]
	return [head, Vector3.ZERO, false]


## The places the stage names that still have something to show. Where all there is
## has been noted the sign does not stay: whoever stands there wants to know what next.
func worth_it(places: Array) -> Array:
	var at := [r.index, r.noted.size()]
	if at != _worth_at:
		_worth_at = at
		var left := wanted().filter(func(e: Dictionary) -> bool: return not r.noted.has(e.id))
		_worth = places.filter(func(a: Variant) -> bool:
			return left.any(func(e: Dictionary) -> bool: return can_see(r.place(a) + Vector3.UP * 1.6, e)))
	return places if _worth.is_empty() else _worth


func can_see(from: Vector3, e: Dictionary) -> bool:
	var at := r.place(e.at) + Vector3.UP * 0.8
	var d := from.distance_to(at)
	if d > FAR:
		return false
	var q := PhysicsRayQueryParameters3D.create(from, at, 1, [r.player.get_rid()])
	var hit := r.player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(at) < NEAR_ENOUGH


func tick(dt: float) -> void:
	if not high_and_still():
		return
	var v := view()
	var best := {}
	var best_dot := CONE
	_hint_t -= dt
	var hint := _hint_t <= 0.0
	if hint:
		_hint_t = 0.5
	for e: Dictionary in wanted():
		if r.noted.has(e.id):
			continue
		var at := r.place(e.at) + Vector3.UP * 0.8
		var dot := (at - (v[0] as Vector3)).normalized().dot(v[1])
		var aimed := dot > best_dot
		if not (aimed or hint) or not can_see(v[0], e):
			continue
		if hint: # something worth a look, not what it is
			Events.callout.emit(_sign(e), "?", "info", 0.8)
		if aimed:
			best = e
			best_dot = dot
	if best.is_empty():
		return
	looked[best.id] = looked.get(best.id, 0.0) + dt
	if looked[best.id] >= (LENS if v[2] else EYES):
		note(best)


func note(e: Dictionary) -> void:
	r.noted[e.id] = true
	r.nudge.moved()
	Events.callout.emit(_sign(e), e.note, "gold", 5.0)
	Events.mission_event.emit(&"ui", {"sound": "mark_on"})
	r.speak(e.get("say", []))
	if count() >= need():
		r.pass_stage()
	else:
		r.tell_goal()


func _sign(e: Dictionary) -> Node3D:
	if not _signs.has(e.id):
		var n := Node3D.new()
		r.add_child(n)
		n.global_position = r.place(e.at) + Vector3.UP * 1.2
		_signs[e.id] = n
	return _signs[e.id]
