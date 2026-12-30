extends TestCase
## A timber low on a wall asks to be climbed, so the real player must be able to get on
## to it from the street and from there to something higher.

const LOW := 4.0

var p: Player
var go := Vector3.ZERO
var from := Vector3.ZERO
var jump_at := INF
var jumped := false
var again := false


func test_every_low_timber_leads_up() -> void:
	var city := City.build({"index": 0, "wash": [Dye.RED, Dye.YELLOW, Dye.BLUE], "weather": "clear", "backdrop": false})
	add_child(city)
	await _ticks(4)
	p = Player.new()
	p.position = Vector3(0, 0.1, 30)
	add_child(p)
	var s := MoveBench.Script_.new()
	s.f = func(i: PlayerIntent, q: Player, _dt: float) -> void:
		i.dir = go
		i.look = go if go != Vector3.ZERO else Vector3.FORWARD
		i.run = true
		i.jump = again or (not jumped and (q.global_position - from).dot(go) >= jump_at)
		again = false
		jumped = jumped or i.jump
		i.jump_held = jumped
	p.driver = s
	var n := 0
	for l in city.layouts:
		if l.quarter not in [Quarter.YELLOW, Quarter.RED]:
			continue
		for e: Dictionary in l.beams:
			if e.has("links") or e.a.y > LOW or absf(e.a.y - e.b.y) > 0.01:
				continue
			n += 1
			var name := "timber at %s" % (e.a as Vector3).snappedf(0.1)
			check(await _from_the_street(e), name + " cannot be reached")
			check(await _to_something_higher(e), name + " leads nowhere")
	check(n > 5, "only %d low timbers" % n)
	city.queue_free()


func _from_the_street(e: Dictionary) -> bool:
	var out: Vector3 = (e.b - e.a as Vector3).normalized()
	var along := out.cross(Vector3.UP)
	var foot: Vector3 = e.a + out * 0.1
	foot.y = 0.1
	for lead: float in [1.2, 1.7, 0.7, 2.3]:
		for off: float in [0.9, 0.45, 1.35]:
			for way: float in [1.0, -1.0]:
				if await _run(foot + out * off - along * way * 5.0, along * way, 5.0 - lead, e.b.y - 0.25, e.b.y - 2.1):
					return true
	for side: float in [0.0, 0.35, -0.35, 0.6, -0.6]:
		for lead: float in [0.8, 1.3]:
			if await _run(foot + along * side + out * 4.0, -out, 4.0 - lead, e.b.y - 0.25, e.b.y - 2.1):
				return true
	return false


func _to_something_higher(e: Dictionary) -> bool:
	var out: Vector3 = (e.b - e.a as Vector3).normalized()
	for lead: float in [0.6, 0.15, 1.0]:
		for turn: float in [180.0, 150.0, 210.0, 120.0, 240.0, 90.0, 270.0, 45.0, 315.0, 0.0]:
			var stand: Vector3 = (e.a + out * 0.5 if turn < 50.0 or turn > 310.0 else e.b - out * 0.25) + Vector3.UP * 0.2
			if await _run(stand, out.rotated(Vector3.UP, deg_to_rad(turn)), lead, e.b.y + 0.8, INF):
				return true
	return false


## One try: run, jump, pull up twice. True if it ends on its feet above `floor`, or hanging above `hang`.
func _run(start: Vector3, way: Vector3, at: float, floor: float, hang: float) -> bool:
	go = Vector3.ZERO
	jumped = false
	jump_at = INF
	p.warp(Transform3D(Basis.looking_at(way), start))
	await _ticks(6)
	from = p.global_position
	jump_at = at
	go = way
	for i in 170:
		again = i in [90, 120]
		await get_tree().physics_frame
		if p.is_on_floor() and p.global_position.y > floor:
			return true
	return not p.is_on_floor() and p.velocity.length() < 0.5 and p.global_position.y > hang and p.global_position.distance_to(start) < 7.0


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
