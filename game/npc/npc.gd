class_name Npc
extends CharacterBody3D
## One person: a body that walks the street graph, looks at things and can be
## scripted. Crowd calls tick(); nothing here runs by itself. The origin is at
## the feet and forward is -Z.

signal script_done()

enum Lod { NEAR, MID, FAR }

const EYE := 1.55
const TURN := 7.0
const THINK := [0.1, 0.25, 0.9]
const MASK_SOLID := 1
const LAYER_NPC := 4

static var _shape: CapsuleShape3D

var id := 0
var crowd: Crowd
var graph: StreetGraph
var quarter := Quarter.YELLOW
var wears: int = Dye.YELLOW
var person_name := ""
var look: NpcLook
var rng := RandomNumberGenerator.new()

var lod: int = Lod.NEAR
var sight_range := 18.0
var sight_cos := 0.42 ## half angle 65 degrees
var sees := false ## the player, at the last check
var seen_at := -99.0
var extra := false ## fills the street, over the number the job was balanced for: carries no rumour, raises no suspicion
var busy := false ## minds their own affairs: notices only what is close
var shown_at := -99.0 ## when the player could last have seen this person
var attention: float: ## 0..1, how hard this person is staring; the HUD draws it
	get:
		if not sees or extra or crowd == null:
			return 0.0
		if crowd.is_hunted_by(self):
			return 1.0
		return clampf(Game.suspicion.notice + 0.1, 0.0, 1.0) if crowd.conspic > 0.0 else 0.0

var yaw := 0.0
var gaze := Vector3.INF ## point to turn to while standing
var lane := 0.4
var pace := 1.3
var halt := 0.0 ## seconds to stand still
var on_roof := false
var path := PackedVector3Array()
var path_nodes := PackedInt32Array() ## -1 for the final free point
var leg := 0
var gesture: StringName = &"" ## overrides the walk or idle animation
var stuck_tries := 0
var stuck_for := 0.0 ## seconds of wanting to move and not getting anywhere
var scripted: NpcScript

var half := false ## moved every other step: far off, or behind the camera
var _still := false ## stood there at the last step with nothing left to do
var _think_in := 0.0
var _think_dt := 0.0
var _nudge := Vector3.ZERO
var _strayed := false ## pushed off the line to the next corner; only then can a wall be in the way
var _blocked := false
var _ground := NAN
var _skirt := Vector3.ZERO ## side chosen to get round something
var _skirt_left := 0.0
var _sense_dt := 0.1
var _mark := Vector3.INF
var _mark_t := 0.0
var _slot := 0 ## index in Crowd.people


func setup(owner_crowd: Crowd, new_id: int, at: Vector3, in_quarter: int, model: String) -> void:
	crowd = owner_crowd
	graph = crowd.graph
	id = new_id
	quarter = in_quarter
	rng.seed = hash([new_id, crowd.seed_value])
	lane = rng.randf_range(0.15, 0.85)
	pace = rng.randf_range(1.15, 1.5)
	add_to_group(&"npc")
	collision_layer = LAYER_NPC
	collision_mask = MASK_SOLID
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	if _shape == null:
		## starts above the ankles so kerbs and steps never stop anyone
		_shape = CapsuleShape3D.new()
		_shape.radius = 0.28
		_shape.height = 1.35
	var o := create_shape_owner(self)
	shape_owner_add_shape(o, _shape)
	shape_owner_set_transform(o, Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0)))
	look = NpcLook.new()
	add_child(look)
	look.build(model, wears, new_id)
	yaw = rng.randf_range(-PI, PI)
	_think_in = rng.randf() * 0.2
	place(at)


## --- called by Crowd -------------------------------------------------------

func tick(dt: float) -> void:
	_think_in -= dt
	_think_dt += dt
	if _think_in <= 0.0:
		var step := _think_dt
		_think_dt = 0.0
		_think_in = THINK[lod]
		_still = false
		if scripted and scripted.busy():
			scripted.tick(step)
		else:
			think(step)
		_sense(step)
	if halt > 0.0:
		halt -= dt
	if _still and leg >= path.size() and gaze == Vector3.INF and look.doing == (gesture if gesture != &"" else &"idle"):
		return
	move(dt)


## Behaviour, overridden by Townsfolk and Warden.
func think(_dt: float) -> void:
	pass


func heard(_dye: int, _from: Npc) -> void:
	pass


## --- movement --------------------------------------------------------------

func place(at: Vector3) -> void:
	velocity = Vector3.ZERO
	path = PackedVector3Array()
	_mark = Vector3.INF
	_ground = NAN
	transform = Transform3D(Basis(Vector3.UP, yaw), at)
	reset_physics_interpolation()
	crowd.net.move(id, at) ## or they would hear what is said where they were


func walk_to(target: Vector3, roofs := false, avoid := -1) -> void:
	path_nodes = graph.route(position, target, roofs, avoid)
	path = graph.points(path_nodes, lane)
	path.append(target)
	path_nodes.append(-1)
	if not roofs:
		_round_corners(target)
	leg = 0
	_mark = Vector3.INF


## Where a house stands into the lane, along the middle of the street instead;
## and off the street at either end, by way of the street.
func _round_corners(target: Vector3) -> void:
	for i in range(1, path.size() - 1):
		if not crowd.is_clear(path[i - 1], path[i]):
			path[i - 1] = graph.pos[path_nodes[i - 1]]
			path[i] = graph.pos[path_nodes[i]]
	if not crowd.is_clear(path[0], position):
		path.insert(0, graph.nearest_on(position).pos)
		path_nodes.insert(0, -1)
	var before := path[path.size() - 2] if path.size() > 1 else position
	if not crowd.is_clear(before, target):
		path.insert(path.size() - 1, graph.nearest_on(target).pos)
		path_nodes.insert(path_nodes.size() - 1, -1)


func stop() -> void:
	path = PackedVector3Array()
	leg = 0


func walking() -> bool:
	return leg < path.size()


func destination() -> Vector3:
	return path[path.size() - 1] if not path.is_empty() else position


func speed_now() -> float:
	return pace


## Kind of ground the current leg crosses.
func leg_kind() -> int:
	if leg <= 0 or leg >= path_nodes.size() or path_nodes[leg] < 0 or path_nodes[leg - 1] < 0:
		return StreetGraph.Kind.ROOF if on_roof else StreetGraph.Kind.STREET
	var e := graph.edge_between(path_nodes[leg - 1], path_nodes[leg])
	return graph.kind[e] if e >= 0 else StreetGraph.Kind.STREET


func move(dt: float) -> void:
	var p := position
	var moving := walking() and halt <= 0.0
	if moving:
		var to := path[leg] - p
		var flat := Vector3(to.x, 0.0, to.z)
		var d := flat.length()
		var reach := 0.25 if leg == path.size() - 1 else (1.8 if _blocked else 0.6)
		if d < reach and absf(to.y) < 1.2 and (d < 0.2 or _may_turn()):
			if path_nodes[leg] >= 0:
				on_roof = graph.roof[path_nodes[leg]] == 1
			leg += 1
			_strayed = d > 0.7
			moving = walking()
			if not moving:
				arrived()
		else:
			var climbing := absf(to.y) > 0.15 and leg_kind() == StreetGraph.Kind.CLIMB
			if climbing:
				_climb(to, dt)
				return
			var v := flat / maxf(d, 0.001) * speed_now()
			if _blocked:
				v *= 0.15
			v += _nudge
			velocity = velocity.lerp(v, minf(1.0, dt * 8.0))
			var step := velocity * dt
			var y := p.y
			if is_nan(_ground):
				y += to.y * minf(1.0, step.length() / maxf(d, 0.001))
			else:
				y = lerpf(y, _ground, minf(1.0, dt * 12.0))
			p = _outside(p, Vector3(p.x + step.x, y, p.z + step.z))
			_turn(velocity, dt)
			transform = Transform3D(Basis(Vector3.UP, yaw), p)
			look.turns_to(gaze, dt)
			_animate(velocity.length())
			return
	velocity = Vector3.ZERO
	var follow := look.turns_to(gaze, dt) ## eyes and head first
	if _nudge.length_squared() > 0.01:
		p = _outside(p, p + _nudge * dt)
		transform = Transform3D(Basis(Vector3.UP, yaw), p)
	elif follow:
		var before := yaw
		_turn(gaze - p, dt)
		if absf(before - yaw) > 0.0005:
			transform = Transform3D(Basis(Vector3.UP, yaw), p)
	_animate(0.0)
	_still = not follow and _nudge == Vector3.ZERO


## Corners are cut only where the next point is in plain sight.
func _may_turn() -> bool:
	return on_roof or stuck_tries > 0 or leg + 1 >= path.size() or crowd.is_clear(position, path[leg + 1])


func arrived() -> void:
	pass


func _climb(to: Vector3, dt: float) -> void:
	velocity = Vector3.ZERO
	var goal := position + to
	_turn(to, dt)
	## straight up the ladder first, then over the edge
	var p := position
	if to.y > 0.1:
		p.y = move_toward(p.y, goal.y, climb_speed() * dt)
		if goal.y - p.y < 0.15:
			p = p.move_toward(goal, dt * 1.2)
	else:
		p = Vector3(goal.x, p.y, goal.z) if Vector2(to.x, to.z).length() < 0.05 else \
				p.move_toward(Vector3(goal.x, p.y, goal.z), dt * 1.2)
		if Vector2(goal.x - p.x, goal.z - p.z).length() < 0.05:
			p.y = move_toward(p.y, goal.y, climb_speed() * dt)
	_ground = NAN
	_mark = Vector3.INF
	transform = Transform3D(Basis(Vector3.UP, yaw), p)
	look.play(&"climb")


func climb_speed() -> float:
	return 0.9


func _turn(dir: Vector3, dt: float) -> void:
	if absf(dir.x) + absf(dir.z) > 0.05:
		yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), minf(1.0, TURN * dt))


func _animate(speed: float) -> void:
	if speed > 0.3:
		look.walk(speed)
	elif gesture != &"":
		look.play(gesture)
	else:
		look.play(&"idle")


## Neighbours, walls, the ground and being stuck; runs at the thinking rate.
func _sense(dt: float) -> void:
	_nudge = Vector3.ZERO
	_blocked = false
	_sense_dt = dt
	if not walking() or halt > 0.0:
		_mark = Vector3.INF
		stuck_for = 0.0
		if lod == Lod.NEAR:
			_give_room(0.55)
		return
	if lod == Lod.NEAR:
		_give_room(1.1)
	if lod == Lod.NEAR and leg_kind() != StreetGraph.Kind.CLIMB:
		_probe()
	elif not is_nan(_ground):
		_ground = NAN
		_back_on_course() ## from here on walls are not looked for
	_mark_t += dt
	if _mark == Vector3.INF:
		_mark = position
		_mark_t = 0.0
	elif _mark_t >= 1.5:
		if position.distance_to(_mark) < 0.3:
			stuck_for += _mark_t
			stuck_tries += 1
			crowd.refill.unstick(self)
		else:
			stuck_tries = 0
			stuck_for = 0.0
			_back_on_course()
		_mark = position
		_mark_t = 0.0


## Making room can lead a long way along a wall. With a house in between, the
## next corner is no longer straight ahead, so the way is found anew from here.
func _back_on_course() -> void:
	if walking() and not on_roof and leg_kind() == StreetGraph.Kind.STREET and not crowd.is_clear(position, path[leg]):
		walk_to(destination(), on_roof)


func _give_room(radius: float) -> void:
	var p := position
	var ahead := -transform.basis.z
	var near := radius * radius
	var others := crowd.positions
	for i in crowd.around(p):
		var d := others[i] - p
		if d.x * d.x + d.z * d.z < near and i != _slot and absf(d.y) < 1.5:
			d.y = 0.0
			var l := maxf(d.length(), 0.05)
			if radius < 1.0:
				if l < radius:
					_nudge -= d / l * 0.4
			elif ahead.dot(d) > 0.0:
				## everybody passes on the same side
				_nudge += ahead.cross(Vector3.UP) * (1.0 - l / radius) * 0.9
	_nudge += crowd.mass.push(p, ahead, radius)
	if crowd.player:
		var d := crowd.player_pos - p
		if absf(d.y) < 1.5:
			d.y = 0.0
			var l := maxf(d.length(), 0.05)
			if l < 1.1 and ahead.dot(d) > 0.0 and not wants_player():
				var side := ahead.cross(Vector3.UP)
				_nudge += side * (0.9 if side.dot(d) <= 0.0 else -0.9)
				_blocked = l < 0.75
	_nudge = _nudge.limit_length(1.2)
	if _nudge.length_squared() > 0.01:
		var chest := p + Vector3.UP
		if not crowd.ray(chest, chest + _nudge.normalized() * 0.5, MASK_SOLID).is_empty():
			_nudge = Vector3.ZERO


## Wardens in a chase don't step round the person they are chasing.
func wants_player() -> bool:
	return false


func _probe() -> void:
	var feet := position
	var g := crowd.ray(feet + Vector3.UP, feet + Vector3.DOWN * 1.5, MASK_SOLID)
	_ground = NAN if g.is_empty() else float(g.position.y)
	_skirt_left -= _sense_dt
	var to := path[leg] - feet
	to.y = 0.0
	var dist := to.length()
	if dist < 0.3:
		return
	var dir := (to / dist * speed_now() + _nudge).normalized()
	var chest := feet + Vector3.UP * 1.0
	var hit := crowd.ray(chest, chest + dir * minf(0.9, dist), MASK_SOLID)
	if hit.is_empty() or absf(hit.normal.y) > 0.6:
		return
	_blocked = hit.position.distance_to(chest) < 0.5
	var n: Vector3 = hit.normal
	n.y = 0.0
	var along := n.cross(Vector3.UP).normalized()
	if along.dot(to) < 0.0:
		along = -along
	## pick the freer way round once and stick to it, or a flat front holds people for ever
	if _skirt_left <= 0.0:
		if absf(along.dot(to / dist)) < 0.25: # else one end is clearly nearer
			var l := crowd.ray(chest, chest + along * 3.0, MASK_SOLID)
			var r := crowd.ray(chest, chest - along * 3.0, MASK_SOLID)
			var dl: float = 3.0 if l.is_empty() else l.position.distance_to(chest)
			var dr: float = 3.0 if r.is_empty() else r.position.distance_to(chest)
			if dr > dl + 0.3 or (absf(dr - dl) <= 0.3 and id % 2 == 0):
				along = -along
		_skirt = along
	elif along.dot(_skirt) < 0.0:
		along = -along
	_skirt_left = 2.0
	## in an inside corner the way along one wall leads into the other
	var corner := crowd.ray(chest, chest + along * 0.5, MASK_SOLID)
	if not corner.is_empty():
		_skirt = -along
		along = -along
		n = (n + corner.normal * Vector3(1, 0, 1)).normalized()
	_nudge = (n * 0.4 + along * 1.2).limit_length(1.2)


## No step goes through a house wall, whatever pushes and however far off the
## player is: along the wall instead, which runs along x or z.
func _outside(was: Vector3, to: Vector3) -> Vector3:
	if _nudge != Vector3.ZERO:
		_strayed = true
	if not _strayed or on_roof or not crowd.walled(to) or crowd.walled(was):
		return to
	var along_x := Vector3(to.x, to.y, was.z)
	if not crowd.walled(along_x):
		return along_x
	var along_z := Vector3(was.x, to.y, to.z)
	return was if crowd.walled(along_z) else along_z


func distance_to_player() -> float:
	return position.distance_to(crowd.player_pos) if crowd.player else INF


## --- script API for missions ----------------------------------------------
## Orders queue up and can be chained: npc.goto("bench").face(player).say([...]).wait(2)

func say(lines: Variant) -> Npc:
	_script().add(NpcScript.Op.SAY, lines)
	return self


## A marker id of the city, a Vector3, a Transform3D or a Node3D.
func goto(marker: Variant, at_pace := 0.0) -> Npc:
	_script().add(NpcScript.Op.GOTO, marker, at_pace)
	return self


func wait(seconds: float) -> Npc:
	_script().add(NpcScript.Op.WAIT, seconds)
	return self


func face(target: Variant) -> Npc:
	_script().add(NpcScript.Op.FACE, target)
	return self


func perform(animation: StringName, seconds := 2.0) -> Npc:
	_script().add(NpcScript.Op.ACT, animation, seconds)
	return self


## Steps [{at, goto?, face?, say?, act?, for?}, ...] on Crowd.clock; `length` > 0 repeats.
func set_routine(steps: Array, length := 0.0) -> Npc:
	_script().set_routine(steps, length)
	return self


## Keep standing where the script ends instead of going back to town life.
func hold_script(on := true) -> Npc:
	_script().hold = on
	return self


func clear_script() -> void:
	if scripted:
		scripted.clear()


func _script() -> NpcScript:
	if scripted == null:
		scripted = NpcScript.new(self)
	return scripted
