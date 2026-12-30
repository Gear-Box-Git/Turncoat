class_name CrowdRig
extends Node3D
## A town of plain boxes to try the crowd in: `n` by `n` blocks with streets
## between, or one long street. Runs by hand, as fast as the machine allows.

const BLOCK := 18.0
const STREET := 6.0
const ROOF := 6.4
const DT := 1.0 / 60.0

var crowd: Crowd
var player: MockPlayer
var graph := StreetGraph.new()
var spots: Array = []


static func make(host: Node, with_player := true) -> CrowdRig:
	var r := CrowdRig.new()
	host.add_child(r)
	Game.suspicion.reset()
	Game.quarter = Quarter.YELLOW
	Settings.values["difficulty"] = 1
	r.crowd = Crowd.new()
	r.crowd.auto = false
	r.crowd.quarter_override = Quarter.YELLOW
	r.crowd.spawner.recycling = false
	r.add_child(r.crowd)
	if with_player:
		r.player = MockPlayer.new()
		r.add_child(r.player)
		r.player.position = Vector3(500, 0, 500)
		Game.player = r.player
	else:
		Game.player = null
	return r


## Straight along +X from the origin, walls on both sides.
func street(length: float, every := 10.0) -> void:
	box(Vector3(length * 0.5, -0.5, 0), Vector3(length + 40, 1, 40))
	for side: float in [-1.0, 1.0]:
		box(Vector3(length * 0.5, ROOF * 0.5, side * (STREET * 0.5 + 2.0)), Vector3(length, ROOF, 4))
	var last := -1
	var n := ceili(length / every)
	for i in n + 1:
		var at := graph.add_node(Vector3(length * i / n, 0, 0))
		if last >= 0:
			graph.add_edge(last, at, STREET)
		last = at


## Streets run along x and z at multiples of BLOCK + STREET, crossing at the nodes.
func town(n: int) -> void:
	var pitch := BLOCK + STREET
	var size := pitch * n
	box(Vector3(size * 0.5, -0.5, size * 0.5), Vector3(size + 40, 1, size + 40))
	for ix in n + 1:
		for iz in n + 1:
			graph.add_node(Vector3(ix * pitch, 0, iz * pitch))
	for ix in n + 1:
		for iz in n + 1:
			if ix < n:
				graph.add_edge(node(ix, iz, n), node(ix + 1, iz, n), STREET)
			if iz < n:
				graph.add_edge(node(ix, iz, n), node(ix, iz + 1, n), STREET)
	var roofs := []
	for bx in n:
		for bz in n:
			var c := Vector3((bx + 0.5) * pitch, 0, (bz + 0.5) * pitch)
			box(c + Vector3.UP * ROOF * 0.5, Vector3(BLOCK, ROOF, BLOCK))
			roofs.append(graph.add_node(c + Vector3.UP * ROOF, true))
			## one ladder a block, at the middle of its north side
			var foot := graph.add_node(Vector3(c.x, 0, bz * pitch + STREET * 0.5 - 0.4))
			graph.add_edge(foot, node(bx, bz, n), 1.5)
			graph.add_edge(foot, node(bx + 1, bz, n), 1.5)
			var top := graph.add_node(Vector3(c.x, ROOF, bz * pitch + STREET * 0.5 + 0.8), true)
			graph.add_climb(foot, top)
			graph.add_edge(top, roofs.back(), 6.0)
	for bx in n:
		for bz in n:
			if bx < n - 1:
				graph.add_edge(roofs[bx * n + bz], roofs[(bx + 1) * n + bz], 1.0)


func node(ix: int, iz: int, n: int) -> int:
	return ix * (n + 1) + iz


func at(ix: float, iz: float) -> Vector3:
	return Vector3(ix, 0, iz) * (BLOCK + STREET)


func box(centre: Vector3, size: Vector3, layer := 1) -> CollisionObject3D:
	var b: CollisionObject3D = StaticBody3D.new() if layer == 1 else Area3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	s.shape = shape
	b.add_child(s)
	b.position = centre
	add_child(b)
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	b.add_child(m)
	return b


## Call after building and before running.
func ready_up() -> void:
	crowd.setup(graph, spots)
	await get_tree().physics_frame
	await get_tree().physics_frame


func folk(p: Vector3, look_to := Vector3.INF, still := true) -> Townsfolk:
	var n := crowd.spawner.add_folk(p, Quarter.YELLOW)
	_turn(n, look_to)
	if still:
		n.dwell = INF
	return n


func warden(p: Vector3, look_to := Vector3.INF, still := false) -> Warden:
	var w := crowd.spawner.add_warden(p)
	_turn(w, look_to)
	if still:
		w._seek_t = INF
	return w


func step() -> void:
	if player:
		player.step(DT)
	crowd.step(DT)


## Runs until `done` returns true or time is up; returns the seconds it took, or -1.
func run(seconds: float, done := Callable()) -> float:
	var t := 0.0
	var i := 0
	while t < seconds:
		step()
		t += DT
		i += 1
		if done.is_valid() and done.call():
			return t
		if i % 600 == 0:
			await get_tree().process_frame ## lets freed nodes go
	return -1.0 if done.is_valid() else t


func _turn(n: Npc, look_to: Vector3) -> void:
	if look_to != Vector3.INF:
		var d := look_to - n.position
		n.yaw = atan2(-d.x, -d.z)
		n.place(n.position)
