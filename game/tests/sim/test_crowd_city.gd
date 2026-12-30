extends TestCase
## The real city with everyone in it, and a full square.

const MINUTES := 10.0
const DT := 1.0 / 60.0
const TOUR: Array[Vector2] = [Vector2(8, 20), Vector2(42, 46), Vector2(70, 46), Vector2(60, 10), Vector2(50, -46), Vector2(14, -46), Vector2(0, -26),
	Vector2(-20, -46), Vector2(-60, -46), Vector2(-50, -2), Vector2(-50, 40), Vector2(-20, 50), Vector2(0, 60), Vector2(8, 20)]

var city: City
var crowd: Crowd
var player: MockPlayer
var camera: Camera3D
var _slow: float = 4.0 if OS.has_environment("CI") else 1.0


func _town(people: int, wardens: int, at: Vector3) -> void:
	SoundPool.muted = true
	Game.suspicion.reset()
	Settings.values["difficulty"] = 1
	city = City.build({"index": 0, "wash": [Dye.YELLOW], "weather": "clear", "wind": 0.3, "backdrop": false})
	add_child(city)
	await get_tree().physics_frame
	player = MockPlayer.new()
	add_child(player)
	player.position = at
	player.coat.set_dry(Dye.ORANGE)
	Game.player = player
	Game.quarter = Quarter.at(at)
	camera = Camera3D.new()
	camera.fov = 70.0
	add_child(camera)
	camera.make_current()
	crowd = Crowd.new()
	crowd.auto = false
	add_child(crowd)
	crowd.setup(city.streets, city.spots(), city.flows(), 5)
	for q: int in 4:
		crowd.exits[q] = city.marker(["yellow", "red", "blue", "green"][q] + "_edge").origin
	crowd.spawner.populate(people, wardens)
	for n in crowd.people:
		n.look.process_mode = Node.PROCESS_MODE_DISABLED
	_film(0.0)
	await get_tree().physics_frame


func _exit_tree() -> void:
	SoundPool.muted = false


func _walk_to(points: Array[Vector2]) -> void:
	var at := player.position
	player.route.clear()
	for p in points:
		var to := Vector3(p.x, 0, p.y)
		for q in city.streets.points(city.streets.route(at, to), 0.3):
			player.route.append(q)
		player.route.append(to)
		at = to


## Behind the shoulder, looking where the player goes and now and then about.
func _film(t: float) -> void:
	var ahead := (player.route[0] - player.position) if not player.route.is_empty() else Vector3.FORWARD
	var yaw := atan2(-ahead.x, -ahead.z) + (sin(t * 0.7) * 1.6 if fmod(t, 40.0) > 25.0 else 0.0)
	var aim := Basis(Vector3.UP, lerp_angle(camera.rotation.y, yaw, 0.12))
	camera.transform = Transform3D(aim * Basis(Vector3.RIGHT, -0.12), player.position + aim * Vector3(0.4, 2.3, 3.6))
	camera.reset_physics_interpolation()
	camera.force_update_transform()


## Not the crowd's own idea of what is in view: a plain look through the camera.
func _on_screen(p: Vector3) -> bool:
	for up: float in [0.3, 1.0, 1.6]:
		var q := p + Vector3.UP * up
		if camera.is_position_in_frustum(q) and crowd.ray(camera.position, q, 1).is_empty():
			return true
	return false


## Halls and the jail have rooms people may walk into; other houses are solid.
func _in_a_wall(p: Vector3) -> bool:
	if not city.occupied(p, -0.3):
		return false
	for b: Dictionary in city.buildings():
		if b.get("hollow", false) and absf(p.x - b.pos.x) < b.size.x * 0.5 and absf(p.z - b.pos.z) < b.size.y * 0.5:
			return false
	return true


func _in_water(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p + Vector3.UP * 0.1
	q.collision_mask = 1 << 6
	q.collide_with_areas = true
	return not crowd.space().intersect_point(q, 1).is_empty()


func test_ten_minutes_in_the_city() -> void:
	await _town(80, 10, Vector3(8, 0, 20)) ## as a job asks; the city fills up from there
	var told := {}
	crowd.refill.moved.connect(func(n: Npc, _a: Vector3, _b: Vector3) -> void: told[n.id] = true)
	var last := {}
	for n in crowd.people:
		last[n.id] = n.position
	var bad: Array[String] = []
	var noted := {}
	var note := func(what: String, once := "") -> void:
		if bad.size() < 16 and not noted.has(once):
			bad.append(what)
			if once != "":
				noted[once] = true
	var stuck := {}
	var near := 0.0
	var samples := 0
	var least := 1.0
	var moves := 0
	var cost := 0.0
	var peak := 0
	var nodes := 0.0
	var objects := 0.0
	var steps := roundi(MINUTES * 60.0 / DT)
	var warped := 0
	var t0 := Time.get_ticks_msec()
	for i in steps:
		var t := i * DT
		if player.route.is_empty() or player.warped != warped:
			warped = player.warped
			_walk_to(TOUR)
			player.speed = [4.6, 7.4, 1.6][samples / 90 % 3]
		if i % 1800 == 0:
			player.speed = [4.6, 7.4, 1.6][i / 1800 % 3]
			## two minutes in the wrong colour, so the wardens have work too
			player.coat.set_dry(Dye.BLUE if t >= 240.0 and t < 360.0 else Dye.ORANGE)
		told.clear()
		player.step(DT)
		_film(t)
		crowd.step(DT)
		cost += crowd.last_ms
		peak += int(crowd.last_ms > 8.0 * _slow)
		for n in crowd.people:
			var was: Vector3 = last.get(n.id, Vector3.INF)
			if was.distance_squared_to(n.position) > 0.6:
				moves += 1
				if not told.has(n.id):
					note.call("%d jumped from %s to %s unasked" % [n.id, was, n.position])
				if _on_screen(was):
					note.call("%d vanished in view at %s, %.0f m off, t %.1f" % [n.id, was, was.distance_to(player.position), t])
				if _on_screen(n.position):
					note.call("%d appeared in view at %s, %.0f m off, t %.1f" % [n.id, n.position, n.distance_to_player(), t])
			last[n.id] = n.position
		if i % 30 == 0:
			samples += 1
			var here := 0
			for n in crowd.people:
				var p := n.position
				here += int(n is Townsfolk and n.distance_to_player() < 45.0)
				if n.stuck_for > 15.0 and not stuck.has(n.id):
					stuck[n.id] = true
					note.call("%d (%s) stuck %.0f s at %s, bound for %s" % [n.id, "warden" if n is Warden else "folk", n.stuck_for, p, n.destination()])
				if not n.on_roof and p.y < 2.0 and _in_a_wall(p):
					note.call("%d (%s) inside a building at %s" % [n.id, "warden" if n is Warden else "folk", p], "in%d" % n.id)
				if p.y < -0.3:
					note.call("%d below ground at %s" % [n.id, p], "low%d" % n.id)
				if _in_water(p):
					note.call("%d in the water at %s" % [n.id, p], "wet%d" % n.id)
			var share := here / float(crowd.people.size() - crowd.wardens.size())
			near += share
			if t > 10.0:
				least = minf(least, share)
			if crowd.people.size() != crowd.spawner.target + crowd.scenes.cast.size():
				note.call("%d people" % crowd.people.size(), "n")
		if i % 600 == 0:
			await get_tree().process_frame
		if i == 3600:
			nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
			objects = Performance.get_monitor(Performance.OBJECT_COUNT)
	near /= samples
	cost /= steps
	print("     %.0f%% of the townsfolk within 45 m (least %.0f%%), %d moved, %.2f ms a step, %d slow ones, caught %d, %.0f s" % [
			near * 100.0, least * 100.0, moves, cost, peak, player.warped, (Time.get_ticks_msec() - t0) / 1000.0])
	check(bad.is_empty(), "\n     ".join(bad))
	check(near > 0.62, "most people are near the player: %.2f" % near)
	check(moves > 100, "they are brought along, %d moves" % moves)
	check(cost < 1.6 * _slow, "%.2f ms a step" % cost)
	check(peak < steps / 200, "%d steps over 8 ms" % peak)
	check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes + 90.0, "more than a basket each: nodes %.0f, then %.0f" % [nodes, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	check(Performance.get_monitor(Performance.OBJECT_COUNT) <= objects * 1.02 + 400.0, "objects %.0f, then %.0f" % [
			objects, Performance.get_monitor(Performance.OBJECT_COUNT)])


func test_full_square_parts_for_a_runner() -> void:
	await _town(60, 6, Vector3(20, 0, 40))
	var mid := Vector3(-8, 0, 8)
	crowd.now = 0.0
	crowd.gather(mid, 27.0, 120, [Quarter.YELLOW, Quarter.RED, Quarter.BLUE, Quarter.GREEN])
	eq(crowd.mass.count(), 120, "the square is full at once before anybody looks")
	_check_standing("at the start")
	var dyes := {}
	for b in crowd.mass.people:
		dyes[b.wears] = int(dyes.get(b.wears, 0)) + 1
		var to := (mid - b.pos).normalized()
		check(Vector3(-sin(b.home_yaw), 0, -cos(b.home_yaw)).dot(to) > -0.8, "turned to the middle at %s" % b.pos)
	eq(dyes.size(), 4, "all four quarters: %s" % dyes)
	crowd.part_for_player = true
	player.position = Vector3(8, 0, 34)
	crowd.step(DT)
	player.speed = 7.4
	player.route = [Vector3(5, 0, 23), Vector3(-9, 0, 24.5), Vector3(-24, 0, 21), Vector3(-24, 0, 6), Vector3(-21, 0, -4), Vector3(-8, 0, -8), Vector3(5, 0, -6), Vector3(8, 0, 16)]
	var touched := INF
	var where := Vector3.ZERO
	var pushed := 0
	var cost := 0.0
	var worst := 0.0
	var held := 0.0
	var n := 0
	var trail: Array[Vector3] = []
	while not player.route.is_empty():
		player.step(DT)
		_film(n * DT)
		crowd.step(DT)
		n += 1
		cost += crowd.mass.last_ms
		worst = maxf(worst, crowd.mass.last_ms)
		trail.append(player.position)
		if trail.size() > 60:
			held = maxf(held, crowd.mass.blocks(trail[trail.size() - 60]))
		for b in crowd.mass.people:
			var d := Vector2(b.pos.x - player.position.x, b.pos.z - player.position.z).length()
			if d < touched:
				touched = d
				where = player.position
			pushed += int(b.pos.distance_to(b.home) > 0.5)
	check(touched > 0.45, "nobody is run over: %.2f m at %s" % [touched, where])
	check(pushed > 100, "somebody did step aside")
	check(held > 0.3, "and they are in the way of whoever comes a second later: %.2f" % held)
	cost /= n
	print("     square: nearest %.2f m, behind the runner %.2f, %.3f ms a step, worst %.2f" % [touched, held, cost, worst])
	check(cost < 0.5 * _slow, "%.3f ms a step" % cost)
	player.position = Vector3(20, 0, 40)
	for i in 300:
		crowd.step(DT)
	## a warden on the round may be squeezing past two or three
	var out := crowd.mass.people.filter(func(b: CrowdMass.Bystander) -> bool: return b.pos.distance_to(b.home) > 0.1).size()
	check(out <= 5, "%d not back in their places" % out)
	_check_standing("afterwards")


## Called while the player looks on: they come on foot, and leave on foot.
func test_people_walk_into_a_square_in_view() -> void:
	await _town(40, 4, Vector3(8, 0, 22))
	player.route = [Vector3(-24, 0, -4)] as Array[Vector3]
	player.speed = 0.0
	for i in 120:
		_film(0.0)
		crowd.step(DT)
	crowd.gather(Vector3(-8, 0, 8), 24.0, 100, [Quarter.RED])
	check(crowd.mass.count() < 5, "nobody out of thin air")
	var bad := await _watch_mass(60.0)
	check(bad.is_empty(), "\n     ".join(bad))
	check(crowd.mass.count() > 90, "%d came" % crowd.mass.count())
	var there := crowd.mass.people.filter(func(b: CrowdMass.Bystander) -> bool: return not b.walking).size()
	check(there > 80, "%d have arrived" % there)
	_check_standing("after walking in")
	crowd.mass.recolour(Quarter.RED, Dye.GREEN)
	bad = await _watch_mass(4.0)
	check(crowd.mass.people.all(func(b: CrowdMass.Bystander) -> bool: return b.wears == Dye.GREEN), "in green")
	crowd.disperse()
	bad = await _watch_mass(70.0)
	check(bad.is_empty(), "\n     ".join(bad))
	eq(crowd.mass.count(), 0, "all gone")


func _watch_mass(seconds: float) -> Array[String]:
	var bad: Array[String] = []
	var last := {}
	var cost := 0.0
	var worst := 0.0
	for b in crowd.mass.people:
		last[b] = b.pos
	for i in roundi(seconds / DT):
		_film(0.0)
		crowd.step(DT)
		cost += crowd.mass.last_ms
		worst = maxf(worst, crowd.mass.last_ms)
		var now := {}
		for b in crowd.mass.people:
			now[b] = b.pos
			if not last.has(b) and _on_screen(b.pos) and i > 0:
				bad.append("appeared at %s" % b.pos)
			elif last.has(b) and b.pos.distance_to(last[b]) > 0.6:
				bad.append("jumped to %s" % b.pos)
		for b: CrowdMass.Bystander in last:
			if not now.has(b) and _on_screen(last[b]):
				bad.append("vanished at %s" % last[b])
		last = now
		if i % 600 == 0:
			await get_tree().process_frame
	cost /= seconds / DT
	print("     %d on the move: %.3f ms a step, worst %.2f" % [last.size(), cost, worst])
	check(cost < 0.5 * _slow, "%.3f ms a step" % cost)
	return bad


func _check_standing(when: String) -> void:
	var all := crowd.mass.people.filter(func(b: CrowdMass.Bystander) -> bool: return not b.walking)
	for b: CrowdMass.Bystander in all:
		check(not city.occupied(b.pos) and crowd.refill.is_free(b.pos + Vector3.UP * 0.02), "%s: in something solid at %s" % [when, b.pos])
		for o: CrowdMass.Bystander in all:
			if o != b and o.i > b.i and o.pos.distance_to(b.pos) < 0.42:
				check(false, "%s: two on one spot at %s" % [when, b.pos])


## A sheet carried home, a chase, the washing and an apple: they happen near the
## player, bar no way, and a warden who eats is a warden again when it matters.
func test_small_scenes_in_the_market() -> void:
	await _town(80, 10, Vector3(46, 0, 44))
	var s := crowd.scenes
	s._apple_in = 0.0
	eq(s.cast.size(), 5)
	check(s.racks.size() >= 6, "%d racks" % s.racks.size())
	for r in s.racks:
		var near := crowd.graph.nearest_on(r.pos)
		check(near.dist > 1.2, "a rack stands in the way at %s" % r.pos)
	var first := s.cast[2]
	var tags := 0
	var apart := 0.0
	var ate := false
	for i in roundi(150.0 / DT):
		_film(i * DT)
		crowd.step(DT)
		if s.cast[2] != first:
			first = s.cast[2]
			tags += 1
		apart = maxf(apart, s.cast[0].position.distance_to(s.cast[1].position) if i > 60 else 0.0)
		if s.buyer and s.buyer.look.eating:
			ate = true
			if i * DT > 60.0 and tags > 2:
				break
		if i % 600 == 0:
			await get_tree().process_frame
	check(tags > 2, "the children caught each other %d times" % tags)
	check(apart < 3.2, "the sheet was %.1f m long" % apart)
	check(ate, "a warden bought an apple")
	if s.buyer:
		var w := s.buyer
		Game.suspicion.raise(Dye.ORANGE)
		for i in 60:
			crowd.step(DT)
		check(s.buyer == null and not w.scripted.busy(), "he drops it when there is a hunt")
	Game.suspicion.reset()


## Whoever steps round a wall looks where the step leads: here into the pillar
## at the wall's end.
func test_a_step_round_a_wall_is_not_into_another() -> void:
	await _town(10, 0, Vector3(-50, 0, -2))
	var n: Npc = crowd.people[0]
	n.place(Vector3(-53.7, 0, 4.05))
	n.path = PackedVector3Array([Vector3(-52.1, 0, 5.7)])
	n.path_nodes = PackedInt32Array([-1])
	n.leg = 0
	n._nudge = Vector3.ZERO
	n._skirt = Vector3.LEFT
	n._skirt_left = 2.0
	n._probe()
	check(n._nudge.x > 0.5, "steps away from the pillar: %s" % n._nudge)
