extends MissionTest
## Parts that belong to one job: the lamps of The hidden book, and the clock on
## the dispatches of Running orange.


func _lit(p: Play, at: Vector3) -> bool:
	p.player.warp(Transform3D(Basis(), at))
	await seconds(0.4)
	return p.runner.flags.get("lit", false)


func test_a_lamp_put_out_is_dark() -> void:
	for day in 3:
		var p := await begin("hidden_book", day, "")
		p.crowd.immune_until = INF
		p.runner.enter(p.runner.stage_index("lamps"))
		var left: Array = ["lamp_a", "lamp_b", "lamp_c"]
		for id: String in left:
			check(p.runner.flags_node.has(id) and p.runner.flags_node[id].visible, "day %d: %s burns" % [day, id])
		var spots := left.map(func(id: String) -> Vector3: return p.runner.thing(id).global_position)
		var before: int = p.runner.flags_node["lamps"].size() if p.runner.flags_node.has("lamps") else -1
		check(await _lit(p, spots[0] + Vector3(0, -1.6, 0.8)), "day %d: lit beside it" % day)
		before = p.runner.flags_node["lamps"].size()
		p.runner._on_used(p.runner.thing("lamp_a"))
		p.runner._on_used(p.runner.thing("lamp_b"))
		eq(p.runner.stage().id, "book", "two are enough")
		await seconds(0.4)
		eq(p.runner.flags_node["lamps"].size(), before - 2, "day %d: off the list" % day)
		for i in 3:
			var near: Array = p.runner.flags_node["lamps"].filter(func(l: Vector3) -> bool: return l.distance_to(spots[i]) < 0.5)
			eq(near.size(), int(i == 2), "day %d: %s" % [day, left[i]])
		p.city.weather.change("night", 0.1)
		await seconds(0.5)
		eq(p.runner.flags_node.has("lamp_a"), false, "the weather does not light it again")
		var c: Dictionary = Save.data.checkpoint.duplicate(true)
		await end(p)
		p = await begin("hidden_book", day, "", {"resume": c})
		await seconds(0.5)
		eq(p.runner.stage().id, "book", "taken up again")
		eq(p.runner.flags_node["lamps"].size(), before - 2, "day %d: still dark after loading" % day)
		check(p.runner.flags_node.has("lamp_c") and not p.runner.flags_node.has("lamp_a"), "the third still burns")
		await end(p)


## What Ilo carries is in his hands and nowhere else, also after coming back to the game.
func test_one_basket_not_two() -> void:
	var p := await begin("first_wash", 0, "")
	p.crowd.immune_until = INF
	var t: MissionThing = p.runner.thing("basket")
	p.player.warp(Transform3D(Basis(), t.global_position + Vector3(0, 0.05, 1.0)))
	p.runner._done_with(t)
	await seconds(0.2)
	check(p.runner._in_hand != null, "it is in his hands")
	check(not t.look.visible and not t.can_interact(p.player), "and not on the ground too")
	MissionMemory.write(p.runner)
	var c: Dictionary = Save.data.checkpoint.duplicate(true)
	p.player.carrying = &""
	await seconds(0.2)
	check(p.runner._in_hand == null and t.look.visible and t.can_interact(p.player), "dropped, it can be fetched again")
	await end(p)
	p = await begin("first_wash", 0, "", {"resume": c})
	await seconds(0.3)
	eq(p.player.carrying, &"basket", "still carried")
	check(p.runner._in_hand != null, "and to be seen")
	check(not p.runner.thing("basket").look.visible, "only once")
	await end(p)


## With one side left to read the captain gives up, and coming back to the game
## doesn't change his mind.
func test_the_captain_stays_given_up() -> void:
	for day in 3:
		var p := await begin("everyones_colours", day, "")
		p.crowd.immune_until = INF
		p.runner.enter(p.runner.stage_index("rest"))
		var shut: String = p.runner.flags.shut
		eq(p.runner.zones.size(), 1, "day %d: one side is shut" % day)
		for side: String in ["red", "blue", "green"]:
			if side != shut:
				p.runner._done_with(p.runner.thing("read_" + side))
		eq(p.runner.stage().id, "rest", "one to go")
		eq(p.runner.zones.size(), 0, "day %d: he gives up" % day)
		var c: Dictionary = Save.data.checkpoint.duplicate(true)
		await end(p)
		p = await begin("everyones_colours", day, "", {"resume": c})
		eq(p.runner.stage().id, "rest", "taken up again")
		eq(p.runner.zones.size(), 0, "day %d: and he still has" % day)
		await end(p)


## Late costs nothing: the same people still take the same letters.
func test_late_dispatches_are_still_delivered() -> void:
	for late: bool in [false, true]:
		var p := await begin("running_orange", 0, "")
		p.crowd.immune_until = INF
		p.runner.enter(p.runner.stage_index("run"))
		var shown := []
		var see := func(_n: Node3D, t: String, _k: String, _s: float) -> void: shown.append(t)
		Events.callout.connect(see)
		if late:
			p.runner._stage_t = float(p.runner.stage().clock.seconds) * 3.0
			await seconds(0.2)
		eq(p.runner.late, late, "the bell")
		check(p.runner.target().is_finite(), "somewhere to go")
		p.runner._on_used(p.runner.thing("usher"))
		eq(p.runner.stage().id, "run", "one to go")
		p.runner._on_used(p.runner.thing("cook"))
		eq(p.runner.stage().id, "refusal", "late %s: on to the registry" % late)
		await seconds(6.0)
		eq("Both before the bell" in shown, not late, "praise only when in time")
		Events.callout.disconnect(see)
		await end(p)


## The wrong coat standing about in a guarded place is shouted at, but not at once.
func test_guards_are_neither_blind_nor_hasty() -> void:
	for e: Array in [["under_glass", Vector3(74.0, 0.05, -60.5)], ["hidden_book", Vector3(26.6, 0.05, -61.4)], ["running_orange", Vector3(-59.0, 0.05, 24.0)]]:
		for day in 3:
			var p := await begin(e[0], day, "")
			for i in 5: # everybody but the guards looks elsewhere
				await get_tree().physics_frame
			var z: MissionZone = p.runner.zones[0]
			p.player.warp(Transform3D(Basis(), e[1]))
			p.player.coat.set_dry(Dye.BLUE)
			var began := p.runner.time
			await until(p, func() -> bool: return z.shouted > 0.0 or Game.suspicion.level >= Suspicion.Level.WANTED, 15.0)
			var t := p.runner.time - began
			print("     %s day %d: shouted after %.1f s" % [e[0], day, t])
			check(t > 1.5, "%s day %d: time to leave, %.1f s" % [e[0], day, t])
			check(t < 14.0, "%s day %d: nobody minds" % [e[0], day])
			await end(p)


## Seen changing too often, no colour helps any more: then lying low must.
func test_washed_out_and_lying_low() -> void:
	var p := await begin("running_orange", 0, "")
	p.player.coat.set_dry(Dye.RED)
	p.runner.enter(p.runner.stage_index("bell"))
	await seconds(4.0)
	for i in 3:
		Game.suspicion.witnessed_change(Dye.RED, Quarter.RED)
	eq(Game.suspicion.level, Suspicion.Level.WASHED, "washed")
	p.crowd.immune_until = INF # nobody finds the hiding place
	await seconds(10.0)
	eq(p.runner.stage().id, "bell", "not at once")
	await until(p, func() -> bool: return p.runner.stage().id != "bell", 30.0)
	eq(p.runner.stage().id, "names", "but in the end")
	await end(p)
