extends TestCase
## Rumour against runner, drips, roofs, and ten minutes of ordinary life.


## Forty people along a street; returns [seconds the news needed, seconds the player needed].
func _race(speed: float) -> Array[float]:
	var r := CrowdRig.make(self)
	r.street(160.0)
	await r.ready_up()
	for i in 40:
		r.folk(Vector3(2.0 + i * 4.0, 0, 1.8 if i % 2 else -1.8), Vector3(-50, 0, 0))
	r.player.coat.set_dry(Dye.BLUE)
	r.player.position = Vector3(0, 0, 0)
	r.player.speed = speed
	r.player.route = [Vector3(158, 0, 0)]
	r.step()
	r.crowd.net.shout(Vector3.ZERO, Dye.BLUE, 5.0)
	## only the rumour carries it here: everyone faces away
	for n in r.crowd.people:
		n.yaw = -PI / 2
		n.sight_range = 0.0
	var last := r.crowd.people[39]
	var out: Array[float] = [-1.0, -1.0]
	await r.run(130.0, func() -> bool:
		if out[0] < 0.0 and r.crowd.net.knows(last.id) == Dye.BLUE:
			out[0] = r.crowd.now
		if out[1] < 0.0 and r.player.route.is_empty():
			out[1] = r.crowd.now
		return out[0] > 0.0 and out[1] > 0.0)
	r.queue_free()
	await get_tree().process_frame
	return out


func test_sprint_outruns_rumour() -> void:
	var t := await _race(7.4)
	check(t[0] > 0.0, "reaches the last of forty")
	check(t[1] < t[0], "sprint %.0f s, news %.0f s" % [t[1], t[0]])


func test_walk_does_not_outrun_rumour() -> void:
	var t := await _race(1.6)
	check(t[0] > 0.0 and t[0] < t[1], "walk %.0f s, news %.0f s" % [t[1], t[0]])


func test_chase_speed_between_jog_and_sprint() -> void:
	for speed: float in [4.6, 7.4]:
		var r := CrowdRig.make(self)
		r.street(200.0)
		await r.ready_up()
		var w := r.warden(Vector3(2, 0, 0), Vector3(20, 0, 0))
		r.player.coat.set_dry(Dye.BLUE)
		r.player.position = Vector3(10, 0, 0)
		r.step()
		w.shout_out(Dye.BLUE)
		r.player.speed = speed
		r.player.route = [Vector3(195, 0, 0)]
		var got := await r.run(24.0, func() -> bool: return r.crowd.hunt.catching())
		if speed < 5.0:
			check(got > 0.0, "a jogger is caught")
		else:
			check(got < 0.0, "a sprinter isn't (%.1f)" % got)
		r.queue_free()
		await get_tree().process_frame


func test_wardens_follow_drips() -> void:
	var r := CrowdRig.make(self)
	r.town(3)
	await r.ready_up()
	var w := r.warden(r.at(0, 0) + Vector3(2, 0, 0), r.at(1, 0))
	r.player.coat.touch(Dye.RED)
	r.player.position = r.at(0, 0) + Vector3(12, 0, 0)
	r.step()
	w.shout_out(Dye.RED)
	r.player.speed = 7.4
	r.player.route = [r.at(1, 0), r.at(1, 1), r.at(2, 1), r.at(2, 2)]
	var followed := [false]
	var wet := [10.0]
	await r.run(30.0, func() -> bool:
		wet[0] -= CrowdRig.DT
		if wet[0] < 0.0:
			r.player.coat.wet_left = 0.0
		followed[0] = followed[0] or w.state == Warden.State.FOLLOW
		return w.position.distance_to(r.at(2, 1)) < 4.0)
	check(followed[0], "went after the drips")
	check(w.position.distance_to(r.at(2, 1)) < 4.0, "round two corners, now %s" % w.position)


func test_roof_chase_is_lost() -> void:
	var r := CrowdRig.make(self)
	r.town(4)
	await r.ready_up()
	var up := Vector3.UP * CrowdRig.ROOF
	r.player.coat.set_dry(Dye.BLUE)
	r.player.position = r.at(0.5, 0.5) + up
	var a := r.warden(r.at(0, 0) + Vector3(5, 0, 0), r.at(1, 0))
	var b := r.warden(r.at(1, 0) + Vector3(2, 0, 0), r.at(0, 0))
	r.step()
	a.shout_out(Dye.BLUE)
	r.crowd.net.tell(b.id, Dye.BLUE)
	var climbed := [false]
	var caught := [0]
	## wait up there until one of them has struggled up, then run
	await r.run(45.0, func() -> bool:
		if r.crowd.hunt.age() > 2.0:
			r.crowd.hunt.sighting()
		climbed[0] = climbed[0] or a.on_roof or b.on_roof
		return climbed[0])
	check(climbed[0], "a warden gets up there in the end")
	r.player.speed = 7.4
	r.player.route = [r.at(1.5, 0.5) + up, r.at(2.5, 0.5) + up, r.at(3.5, 0.5) + up, r.at(3.5, 3.5) + up]
	var lost := await r.run(90.0, func() -> bool:
		caught[0] += int(r.crowd.hunt.catching())
		return Game.suspicion.level == Suspicion.Level.CALM)
	eq(caught[0], 0, "never caught on the roofs")
	check(lost > 0.0, "they lose you and give up")
	var down := await r.run(120.0, func() -> bool: return not a.on_roof and not b.on_roof and a.position.y < 0.5 and b.position.y < 0.5)
	check(down >= 0.0, "and find their way down: %s %s" % [a.position, b.position])


func test_ten_minutes_without_getting_stuck() -> void:
	var r := CrowdRig.make(self)
	r.town(4)
	for i in 4:
		r.spots.append({"kind": "group", "pos": r.at(i + 0.5, i), "quarter": Quarter.YELLOW, "count": 4})
		r.spots.append({"kind": "stall", "pos": r.at(i + 0.5, 1) + Vector3(0, 0, 2), "quarter": Quarter.YELLOW})
		r.spots.append({"kind": "sit", "pos": r.at(i, 2.5) + Vector3(2, 0, 0), "quarter": Quarter.YELLOW})
		r.spots.append({"kind": "sweep", "pos": r.at(4, i + 0.5), "quarter": Quarter.YELLOW})
	## things in the way that nobody told the street graph about
	r.box(r.at(1.5, 1) + Vector3(0, 0.6, 0), Vector3(2, 1.2, 2))
	r.box(r.at(2, 2.4) + Vector3(1, 0.6, 0), Vector3(3, 1.2, 1))
	await r.ready_up()
	r.crowd.spawner.populate(80, 8)
	eq(r.crowd.people.size(), 80)
	r.player.position = r.at(2, 2)
	r.player.coat.set_dry(Dye.YELLOW)
	var worst := {}
	var travelled := {}
	var last := {}
	var i := [0]
	var inside := [0]
	await r.run(600.0, func() -> bool:
		i[0] += 1
		if i[0] % 60 == 0:
			for n in r.crowd.people:
				worst[n.id] = maxf(worst.get(n.id, 0.0), n.stuck_for)
				travelled[n.id] = float(travelled.get(n.id, 0.0)) + n.position.distance_to(last.get(n.id, n.position))
				last[n.id] = n.position
				var l := Vector3(fposmod(n.position.x, 24.0), 0, fposmod(n.position.z, 24.0))
				inside[0] += int(l.x > 3.6 and l.x < 20.4 and l.z > 3.6 and l.z < 20.4 and n.position.x > 0 and n.position.z > 0)
		return false)
	var most := 0.0
	var still := 0
	for id: int in worst:
		most = maxf(most, worst[id])
		still += int(travelled[id] < 15.0)
	print("     longest stuck %.1f s, %d barely moved, %d samples inside walls, %.2f ms a step" % [most, still, inside[0], r.crowd.cost_ms])
	check(most < 15.0, "longest stuck %.1f s" % most)
	check(still <= 12, "%d people barely moved" % still)
	eq(inside[0], 0, "nobody walks through houses")
	check(r.crowd.cost_ms < 3.0 * (4.0 if OS.has_environment("CI") else 1.0), "%.2f ms a step" % r.crowd.cost_ms)
