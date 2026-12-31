extends MissionTest
## Nobody stands inside a pillar, a stall or a wall when a job begins.


func test_the_square_fills_round_its_pillars() -> void:
	for day in 3:
		var p := await begin("everyones_colours", day, "", {"seed": 1})
		await seconds(0.5)
		var q := PhysicsPointQueryParameters3D.new()
		q.collision_mask = 1
		var n := 0
		for who in p.crowd.people:
			q.position = who.position + Vector3.UP
			n += 1
			check(p.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty(), "day %d: somebody is inside something at %s" % [day, who.position])
		check(n > 60, "%d people" % n)
		await end(p)
