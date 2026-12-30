extends TestCase
## Four flat roofs in the south are lived on, and what stands there is in the way on purpose:
## each is one line of vault, slide and leap on to the next roof, over r24 by its washing line.

const RUNS := [ ## roof, start, end of the line on the roof, slide from, roof it leads to
	["y30", Vector3(76, 12.9, 69.3), Vector3(76, 12.9, 78), 73.6, "y33"],
	["r12", Vector3(-54.9, 16.1, 24.0), Vector3(-57.6, 16.1, 31), 27.5, "r15"],
	["r17", Vector3(-58, 16.1, 54.9), Vector3(-58, 16.1, 64), 59.8, "r22"],
	["r27", Vector3(-30, 16.1, 77.3), Vector3(-30, 16.1, 68), 72.6, "r24"],
]


func test_every_lived_on_roof_is_one_run() -> void:
	var city := City.build({"index": 0, "wash": [Dye.RED, Dye.YELLOW, Dye.BLUE], "weather": "clear", "backdrop": false})
	add_child(city)
	var p := Player.new()
	p.position = Vector3(0, 0.1, 30)
	add_child(p)
	var s := MoveBench.Script_.new()
	var run := {}
	s.f = func(i: PlayerIntent, q: Player, _dt: float) -> void:
		if run.is_empty() or not run.go:
			return
		var way: Vector3 = run.way
		var z := q.global_position.z
		i.dir = way
		i.look = way
		i.run = true
		i.slide = signf(way.z) * (z - run.slide) > 0.0 and signf(way.z) * (z - run.slide) < 2.2
		i.jump = signf(way.z) * (run.edge - z) < 0.75 and not run.jumped
		run.jumped = run.jumped or i.jump
		run.swung = run.swung + 1 if q.state == &"swing" else 0
		i.jump = i.jump or run.swung == 40 # off the washing line that hangs over r24
	p.driver = s
	await _ticks(4)
	for e: Array in RUNS:
		var way := ((e[2] - e[1]) * Vector3(1, 0, 1) as Vector3).normalized()
		run.merge({"go": false, "way": way, "slide": e[3], "edge": e[2].z, "jumped": false, "swung": 0}, true)
		p.warp(Transform3D(Basis.looking_at(way), e[1]))
		await _ticks(10)
		run.go = true
		var states := []
		var t := 0
		for b: Dictionary in city.buildings():
			if b.id != e[4]:
				continue
			var r := CityGraph.rect_of(b).grow(0.4)
			while t < 420 and not (p.is_on_floor() and r.has_point(Vector2(p.global_position.x, p.global_position.z))):
				t += 1
				await get_tree().physics_frame
				if states.is_empty() or states[-1] != p.state:
					states.append(p.state)
		check(states.has(&"vault"), "%s: nothing vaulted" % e[0])
		check(states.has(&"slide"), "%s: nothing slid under" % e[0])
		check(t < 420, "%s: did not reach %s, but %s" % [e[0], e[4], p.global_position])
	city.queue_free()


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
