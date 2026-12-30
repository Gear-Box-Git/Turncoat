extends MissionTest
## Following Mordant in Under glass: losing him, crowding him, moving when he
## looks back, and leaving the game half-way.


func _behind(day := 0) -> Play:
	var p := await begin("under_glass", day, "")
	p.crowd.immune_until = INF
	p.runner.enter(p.runner.stage_index("follow"))
	return p


func _party(p: Play) -> MissionCast.Party:
	return p.runner.cast.parties["mordant"]


func _stand(p: Play, at: Vector3) -> void:
	p.player.warp(Transform3D(Basis(), at))


## Keeps Ilo `gap` metres behind him until ok() or `limit` seconds.
func _trail(p: Play, gap: float, ok: Callable, limit: float) -> void:
	var m := _party(p)
	for i in roundi(limit * 6.0):
		if ok.call():
			return
		if m.pace > 0.0:
			_stand(p, m.at(m.gone - gap) + Vector3(0, 0.05, 0))
		await seconds(1.0 / 6.0)


func test_lost_he_waits() -> void:
	for day in 3:
		var p := await _behind(day)
		var m := _party(p)
		_stand(p, m.path[0] + Vector3(0, 0.1, 0.8))
		await until(p, func() -> bool: return m.gone > 4.0, 20.0)
		check(m.gone > 4.0, "day %d: he sets out" % day)
		_stand(p, Vector3(20.5, 9.7, -36.0) if day != 1 else Vector3(86.0, 0.1, -47.0))
		await seconds(0.3)
		check(m.held, "day %d: he waits" % day)
		var was := m.gone
		var at := m.folk[0].position
		await seconds(4.0)
		near(m.gone, was, 0.01, "not a step further")
		check(m.folk[0].position.distance_to(at) < 0.3, "stands still")
		check(m.folk[0].gesture != &"walk" and m.folk[0].velocity.length() < 0.05, "and not walking on the spot")
		eq(p.runner.stage().id, "follow", "nothing starts over")
		check(p.runner.target().distance_to(m.folk[0].position) < 0.1, "the goal still points at him")
		await _trail(p, 12.0, func() -> bool: return p.runner.stage().id != "follow", 120.0)
		eq(p.runner.stage().id, "listen", "day %d: found again and followed to the end" % day)
		await end(p)


func test_he_minds_being_crowded() -> void:
	var p := await _behind()
	var said := []
	var hear := func(_n: Node3D, t: String, _k: String) -> void: said.append(t)
	Events.bark.connect(hear)
	var turn: String = p.runner.stage().turn
	var m := _party(p)
	await _trail(p, 12.0, func() -> bool: return m.gone > 6.0, 30.0)
	check(not turn in said, "at a distance he does not mind")
	await _trail(p, 2.5, func() -> bool: return turn in said, 6.0)
	check(turn in said, "on his heels he turns round")
	eq(p.runner.stage().id, "follow", "and it goes on")
	Events.bark.disconnect(hear)
	await end(p)


func test_he_looks_back() -> void:
	for moving: bool in [false, true]:
		var p := await _behind()
		var said := []
		var hear := func(_n: Node3D, t: String, _k: String) -> void: said.append(t)
		Events.bark.connect(hear)
		var m := _party(p)
		await _trail(p, 8.0, func() -> bool: return m.pace == 0.0, 40.0)
		eq(m.pace, 0.0, "he stops")
		if moving:
			var walk := _Walker.new()
			add_child(walk)
			p.player.driver = walk
			walk.dir = Vector3(0, 0, -0.4)
			await seconds(3.0)
			walk.queue_free()
			p.player.driver = null
		else:
			await seconds(3.0)
		eq(said.any(func(t: String) -> bool: return t.begins_with("You there.")), moving, "moving %s" % moving)
		await seconds(1.0)
		check(m.pace > 0.0, "and goes on")
		Events.bark.disconnect(hear)
		await end(p)


## Left half-way, he sets out afresh; left later, he has arrived.
func test_taken_up_again() -> void:
	var p := await _behind()
	var m := _party(p)
	var early: Dictionary = Save.data.checkpoint.duplicate(true)
	await _trail(p, 12.0, func() -> bool: return m.pace == 0.0, 60.0)
	p.runner.resume(early)
	await seconds(0.2)
	eq(p.runner.stage().id, "follow", "same place in the job")
	await _trail(p, 12.0, func() -> bool: return p.runner.stage().id != "follow", 120.0)
	eq(p.runner.stage().id, "listen", "still goes to the end")
	var late: Dictionary = Save.data.checkpoint.duplicate(true)
	await end(p)
	var q := await begin("under_glass", 0, "", {"resume": early})
	eq(q.runner.stage().id, "follow", "from the file")
	check(_party(q).folk[0].position.distance_to(_party(q).path[0]) < 3.0, "he sets out afresh")
	await end(q)
	q = await begin("under_glass", 0, "", {"resume": late})
	eq(q.runner.stage().id, "listen", "later on")
	await seconds(0.5)
	check(_party(q).folk[0].position.distance_to(_party(q).path[-1]) < 1.0, "he is at his meeting")
	await end(q)


class _Walker extends Node:
	var dir := Vector3.ZERO

	func fill(i: PlayerIntent, _p: Node3D, _dt: float) -> void:
		i.dir = dir
