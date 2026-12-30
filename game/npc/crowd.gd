class_name Crowd
extends Node3D
## Everyone in the streets. Owns the people, the rumour, the hunt and the sight
## checks, and spends a fixed amount of work on them each tick.
##
##   var crowd := Crowd.new()
##   add_child(crowd)
##   crowd.setup(streets, spots, flows)
##   crowd.spawner.populate(80, 8)

signal splashed(pos: Vector3, hit: bool) ## for water effects and sound

const NEAR := 28.0
const MID := 60.0
const FAR_EVERY := 4
const CELL := 1.2 ## metres; people further apart than this never need to know of each other
const HIGH := 2.4 ## metres above the street that count as a roof
const WARDEN_SHOUT := 14.0
const FOLK_SHOUT := 7.0
const RUMOUR_STEP := 0.125
const BLEND_RADIUS := 2.0
const SEALED_GRACE := 5.0
const DRIP_STEP := 1.3

@export var auto := true ## false: a test calls step() itself

var graph: StreetGraph
var net := RumourNet.new()
var hunt: Hunt
var sight: CrowdSight
var spawner: CrowdSpawner
var refill: CrowdRefill
var view: CrowdView
var scenes: CrowdScenes
var mass: CrowdMass
var voice: CrowdVoice
var people: Array[Npc] = []
var wardens: Array[Warden] = []
var by_id: Dictionary = {}
var positions := PackedVector3Array()
var _cells: Dictionary[Vector2i, int] = {} ## first person of each square of the street
var _next := PackedInt32Array() ## the next one in the same square, or -1
var rng := RandomNumberGenerator.new()
var seed_value := 1
var now := 0.0
var clock := 0.0 ## for routines; missions may set or pause it
var clock_running := true
var quarter_override := -1 ## for test streets that aren't on the city map
var exits: Dictionary = {} ## quarter -> Vector3 where the player is thrown out
var auto_drips := true ## false: something else calls add_drip
var auto_throw_out := true ## false: the mission moves the player itself
var immune_until := -1.0
var part_for_player: bool: ## the gathered crowd opens for a runner and closes behind
	get:
		return mass.part_for_player
	set(on):
		mass.part_for_player = on
var last_ms := 0.0 ## cost of the latest step()
var cost_ms := 0.0 ## the same, smoothed

var player: Node3D
var player_pos := Vector3.ZERO
var player_vel := Vector3.ZERO
var player_dye: int = Dye.NONE
var player_running := false
var player_climbing := false
var player_blending := false
var player_high := false
var player_sealed := false
var in_group := false
var conspic := 0.0

var ticks := 0 ## steps so far
var _slow_in := 0.0
var _rumour_in := 0.0
var _rumour_placed := false
var _sealed: Dictionary = {} ## id -> [Transform3D, half size]
var _sealed_grace := 0.0
var _buckets: Array[Bucket] = []
var _burials: Array[Array] = [] ## [time, position, radius, seconds]
var _last_drip := Vector3.INF
var _query := PhysicsRayQueryParameters3D.new()
var _space: PhysicsDirectSpaceState3D


func _init() -> void:
	hunt = Hunt.new(self)
	sight = CrowdSight.new(self)
	spawner = CrowdSpawner.new(self)
	voice = CrowdVoice.new(self)
	refill = CrowdRefill.new(self)
	view = CrowdView.new(self)
	scenes = CrowdScenes.new(self)
	mass = CrowdMass.new(self)
	add_child(mass)


func _ready() -> void:
	Events.coat_changed.connect(_on_coat_changed)
	Events.coat_expired.connect(_on_coat_expired)
	Events.line_cut.connect(_on_line_cut)
	Events.quarter_entered.connect(_on_quarter_entered)
	net.heard.connect(_on_heard)
	Game.suspicion.level_changed.connect(_on_level_changed)
	Game.suspicion.wanted_changed.connect(_on_wanted_changed)


func _exit_tree() -> void:
	Game.suspicion.level_changed.disconnect(_on_level_changed)
	Game.suspicion.wanted_changed.disconnect(_on_wanted_changed)


## Reads the player before the first step, for whoever fills the streets.
func prepare() -> void:
	_space = get_world_3d().direct_space_state
	_read_player(0.0001)


## Inside a house with no rooms.
func walled(p: Vector3) -> bool:
	return p.y < 2.0 and Game.city is City and Game.city.walled(p)


func space() -> PhysicsDirectSpaceState3D:
	return _space


## `spots` as in CrowdSpot.from_dict; `flows` [{from, to, quarter?, weight?}].
func setup(streets: StreetGraph, spots: Array = [], flows: Array = [], random_seed := 1) -> void:
	graph = streets
	seed_value = random_seed
	rng.seed = random_seed
	for s: Dictionary in spots:
		spawner.spots.append(CrowdSpot.from_dict(s))
	for f: Dictionary in flows:
		var from := StreetGraph._vec(f.from)
		spawner.flows.append({"from": from, "to": StreetGraph._vec(f.to),
			"quarter": int(f.get("quarter", Quarter.at(from))), "weight": float(f.get("weight", 1.0))})


func _physics_process(dt: float) -> void:
	if auto and graph:
		step(dt)


func step(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	now += dt
	if clock_running:
		clock += dt
	ticks += 1
	_space = get_world_3d().direct_space_state
	_read_player(dt)
	positions.resize(people.size())
	_next.resize(people.size())
	_cells.clear()
	for i in people.size():
		if not auto:
			people[i].force_update_transform() ## outside the physics loop nobody flushes these
		people[i]._slot = i
		var at := people[i].position
		positions[i] = at
		var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
		_next[i] = _cells.get(cell, -1)
		_cells[cell] = i
	for i in people.size():
		var n := people[i]
		if n.lod == Npc.Lod.FAR:
			if (ticks + i) % FAR_EVERY == 0:
				n.tick(dt * FAR_EVERY)
		elif n.half: ## two centimetres a step
			if (ticks + i) % 2 == 0:
				n.tick(dt * 2.0)
		else:
			n.tick(dt)
	_rumour_in += dt
	if _rumour_in >= RUMOUR_STEP * 0.5 and not _rumour_placed: ## two halves, two steps
		_rumour_placed = true
		for n in people:
			if not n.extra:
				net.move(n.id, n.position)
	elif _rumour_in >= RUMOUR_STEP:
		net.tick(_rumour_in)
		_rumour_in = 0.0
		_rumour_placed = false
	sight.tick(dt)
	hunt.tick(dt)
	view.tick()
	refill.step(dt)
	scenes.step(dt)
	mass.step(dt)
	for b: Bucket in _buckets.duplicate():
		if b.step(dt):
			_buckets.erase(b)
			b.queue_free()
	_fall_of_cloth()
	_slow_in -= dt
	if _slow_in <= 0.0:
		_slow_in = 0.5
		_slow_tick()
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0
	cost_ms = lerpf(cost_ms, last_ms, 0.05)


## Indices in `people` of everybody who may be within CELL of p, seen from above.
func around(p: Vector3) -> PackedInt32Array:
	var out := PackedInt32Array()
	var x := floori(p.x / CELL)
	var z := floori(p.z / CELL)
	for cx in range(x - 1, x + 2):
		for cz in range(z - 1, z + 2):
			var i: int = _cells.get(Vector2i(cx, cz), -1)
			while i >= 0:
				out.append(i)
				i = _next[i]
	return out


## --- the player ------------------------------------------------------------

func _read_player(dt: float) -> void:
	player = Game.player if is_instance_valid(Game.player) and Game.player.is_inside_tree() else null
	if player == null:
		return
	var p := player.global_position
	var moved := (p - player_pos) / maxf(dt, 0.001)
	player_vel = player_vel.lerp(moved, 0.3) if moved.length() < 30.0 else Vector3.ZERO
	player_pos = p
	var coat: CoatState = player.get(&"coat")
	player_dye = coat.dye if coat else Dye.NONE
	player_running = player.call(&"is_running")
	player_climbing = player.call(&"is_climbing")
	player_blending = player.call(&"is_blending")
	if auto_drips and coat and coat.is_wet() and p.distance_squared_to(_last_drip) > DRIP_STEP * DRIP_STEP:
		_last_drip = p
		add_drip(p, player_dye)
	_sealed_grace = maxf(0.0, _sealed_grace - dt)
	var home := Quarter.dye(quarter_here())
	conspic = Suspicion.conspicuousness(player_dye, home, player_running, player_climbing, player_blending,
			player_sealed and _sealed_grace <= 0.0)
	if hunt.catching() or now < immune_until or (player_sealed and _sealed_grace > 0.0):
		conspic = 0.0


func quarter_here() -> int:
	return quarter_override if quarter_override >= 0 else Game.quarter


## Does this person want this coat, knowing what they know?
func is_hunted_by(n: Npc) -> bool:
	if player == null or now < immune_until:
		return false
	var s := Game.suspicion
	if s.level == Suspicion.Level.WASHED:
		return n.quarter == s.washed_quarter
	return s.matches(player_dye) and net.knows(n.id) == player_dye


func is_hunting(n: Npc) -> bool:
	var s := Game.suspicion
	match s.level:
		Suspicion.Level.WASHED:
			return n.quarter == s.washed_quarter
		Suspicion.Level.WANTED:
			return net.knows(n.id) == s.wanted_dye
	return false


func height_above_street(p: Vector3) -> float:
	var near := graph.nearest_on(p)
	return p.y - float(near.pos.y) if int(near.edge) >= 0 else 0.0


func add_drip(pos: Vector3, dye: int, time := -1.0) -> void:
	hunt.add_drip(pos, dye, time if time >= 0.0 else now)


## --- a gathering -----------------------------------------------------------

## A full square: `count` bystanders within `radius` of `centre`, looking that
## way, in the colours of `quarters`. Called again it moves and tops them up.
func gather(centre: Vector3, radius: float, count: int, quarters: Array) -> void:
	mass.gather(centre, radius, count, quarters)


## Everybody who was gathered goes home, out of sight.
func disperse() -> void:
	mass.disperse()


## --- sealed rooms ----------------------------------------------------------

## A box, `size` across, centred on `centre`.
func add_sealed_room(id: StringName, centre: Transform3D, size: Vector3) -> void:
	_sealed[id] = [centre.affine_inverse(), size * 0.5]


func remove_sealed_room(id: StringName) -> void:
	_sealed.erase(id)


func is_sealed_room(p: Vector3) -> bool:
	for id: StringName in _sealed:
		var l: Vector3 = _sealed[id][0] * p
		var h: Vector3 = _sealed[id][1]
		if absf(l.x) <= h.x and absf(l.y) <= h.y and absf(l.z) <= h.z:
			return true
	return false


## Seconds left to get out after the purple ran dry inside, for the HUD.
func sealed_grace() -> float:
	return _sealed_grace


## --- hunting ---------------------------------------------------------------

func raise_hunt(w: Npc, dye: int) -> void:
	Game.suspicion.raise(dye)
	hunt.sighting()
	bark(w, &"w_shout", "shout", dye)
	net.shout(w.position, dye, WARDEN_SHOUT, w.id)


func _on_coat_changed(from: int, to: int, _mixed: bool, _pos: Vector3) -> void:
	if from == to: ## a job showing the coat it starts with
		return
	if hunt.dousing or hunt.catching() or graph == null or not is_inside_tree():
		return
	_space = get_world_3d().direct_space_state
	_read_player(0.0001)
	if player == null or now < immune_until:
		return
	player_dye = to
	var seen_by := sight.witnesses()
	if seen_by.is_empty():
		return
	var s := Game.suspicion
	var first := seen_by[0]
	s.witnessed_change(to, quarter_here(), int(Game.tune("seen_limit")))
	Events.change_witnessed.emit(first, to)
	for n in seen_by:
		n.sees = true
		n.seen_at = now
		net.tell(n.id, to)
	hunt.sighting()
	var warden_saw := first is Warden
	for n in seen_by:
		warden_saw = warden_saw or n is Warden
	net.shout(first.position, to, WARDEN_SHOUT if warden_saw else FOLK_SHOUT, first.id)
	for n in seen_by:
		if n is Townsfolk:
			n.react(Townsfolk.React.GASP) ## and then points, being on the hunt now
	bark(first, &"w_shout" if first is Warden else &"change", "shout", to)


func _on_coat_expired(_old: int) -> void:
	if player_sealed:
		_sealed_grace = SEALED_GRACE
	if graph == null or player == null or hunt.catching() or Game.suspicion.level != Suspicion.Level.WANTED:
		return
	_space = get_world_3d().direct_space_state
	var seen_by := sight.witnesses()
	if not seen_by.is_empty():
		Game.suspicion.witnessed_fade(Dye.NONE)
		for n in seen_by:
			net.tell(n.id, Dye.NONE)


func throw_bucket(w: Npc, sure: bool) -> void:
	if player == null or not is_instance_valid(w):
		return
	var from := w.position + Vector3(0, 1.4, 0) + Vector3.FORWARD.rotated(Vector3.UP, w.yaw) * 0.4
	var chest := player_pos + Vector3.UP
	var time := clampf(from.distance_to(chest) / 9.0, 0.3, 1.1)
	var b := Bucket.new()
	b.crowd = self
	b.sure = sure
	add_child(b)
	b.launch(from, chest if sure else chest + player_vel * time * 0.6, time)
	_buckets.append(b)


func splash(at: Vector3, hit: bool) -> void:
	splashed.emit(at, hit)
	if not hit:
		return
	if hunt.catching():
		hunt.soaked()
	else:
		hunt.douse_player()


## Everyone under a falling sheet: wardens are trapped.
func bury_at(at: Vector3, radius: float, seconds := 4.0) -> void:
	for w in wardens:
		var d := w.position - at
		if Vector2(d.x, d.z).length() <= radius and d.y < 1.0 and d.y > -14.0:
			w.bury(seconds)


func _on_line_cut(cloth: Node3D) -> void:
	if cloth == null:
		return
	var size: Variant = cloth.get(&"size")
	var half: float = size.x * 0.5 if size is Vector2 else 1.5
	_burials.append([now + 0.45, cloth.global_position, half + 1.0, 4.0])


func _fall_of_cloth() -> void:
	while not _burials.is_empty() and _burials[0][0] <= now:
		var b: Array = _burials.pop_front()
		bury_at(b[1], b[2], b[3])


## --- voices ----------------------------------------------------------------

func bark(n: Npc, situation: StringName, kind := "talk", dye := -2) -> void:
	voice.bark(n, situation, kind, dye)


func _on_heard(id: int, from_id: int, dye: int) -> void:
	var n: Npc = by_id.get(id)
	if n == null:
		return
	var from: Npc = by_id.get(from_id)
	if from is Townsfolk and from != n and from.lod == Npc.Lod.NEAR:
		from.gaze = n.position
		from.react(Townsfolk.React.WHISPER)
	n.heard(dye, from)
	Events.rumour_heard.emit(n, dye)


func _on_level_changed(from: int, to: int) -> void:
	Events.suspicion_changed.emit(from, to)


func _on_wanted_changed(dye: int) -> void:
	Events.wanted_changed.emit(dye)


## --- housekeeping ----------------------------------------------------------

func _slow_tick() -> void:
	var eye := player_pos
	var cam := get_viewport().get_camera_3d() if player == null else null
	if cam:
		eye = cam.global_position ## the title and the benchmark have nobody to be near to
	var lens := get_viewport().get_camera_3d()
	for n in people:
		var d := n.position.distance_to(eye) if player or cam else 0.0
		n.lod = Npc.Lod.NEAR if d < NEAR else (Npc.Lod.MID if d < MID else Npc.Lod.FAR)
		if n is Warden and n.state != Warden.State.PATROL:
			n.lod = Npc.Lod.NEAR
		n.half = n is Townsfolk and (n.lod == Npc.Lod.MID or d > 8.0 and lens and (n.position - lens.global_position).dot(lens.global_basis.z) > 2.0)
	spawner.tick()
	if player == null:
		return
	player_high = height_above_street(player_pos) > HIGH
	player_sealed = is_sealed_room(player_pos)
	_check_quarter()
	_check_group()
	voice.small_talk(0.5)


func _check_quarter() -> void:
	if quarter_override >= 0:
		return
	var q := Quarter.at(player_pos)
	## a step over the line isn't leaving
	if q != Game.quarter and minf(absf(player_pos.x), absf(player_pos.z)) > 1.5:
		Game.quarter = q
		Events.quarter_entered.emit(q)


func _on_quarter_entered(q: int) -> void:
	Game.suspicion.entered_quarter(q)


func _check_group() -> void:
	var inside := false
	if not player_running and not player_climbing:
		for s in spawner.spots:
			if s.kind != &"group" or s.pos.distance_squared_to(player_pos) > 16.0:
				continue
			if player_dye != Quarter.dye(s.quarter) or s.present() < 3:
				continue
			for i: int in s.who:
				if s.who[i].distance_to_player() <= BLEND_RADIUS:
					inside = true
	if inside == in_group:
		return
	in_group = inside
	if player.has_method(&"set_group_blend"):
		player.call(&"set_group_blend", inside)
	if inside:
		var n := neighbour_of(player_pos, 3.0)
		if n:
			bark(n, &"join")


## Could the player notice something happening here?
func in_view(p: Vector3) -> bool:
	return view.covers(p)


func ray(from: Vector3, to: Vector3, mask: int, skip: Array[RID] = []) -> Dictionary:
	_query.from = from
	_query.to = to
	_query.collision_mask = mask
	_query.collide_with_areas = mask & 8 != 0
	_query.exclude = skip
	return _space.intersect_ray(_query)


## Nothing solid at chest height between two points on the ground.
func is_clear(from: Vector3, to: Vector3) -> bool:
	return absf(from.y - to.y) > 1.5 or ray(from + Vector3.UP, to + Vector3.UP, Npc.MASK_SOLID).is_empty()


func neighbour(n: Npc, radius: float) -> Npc:
	return neighbour_of(n.position, radius, n)


func neighbour_of(p: Vector3, radius: float, but: Npc = null) -> Townsfolk:
	var best: Townsfolk = null
	var best_d := radius
	for n in people:
		if n is Townsfolk and n != but:
			var d := n.position.distance_to(p)
			if d < best_d:
				best_d = d
				best = n
	return best


func nearest_warden(p: Vector3) -> Warden:
	var best: Warden = null
	for w in wardens:
		if best == null or w.position.distance_squared_to(p) < best.position.distance_squared_to(p):
			best = w
	return best
