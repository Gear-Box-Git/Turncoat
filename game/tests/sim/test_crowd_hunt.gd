extends TestCase
## The rules of the hunt, played by real wardens in a plain street.


func _rig(length := 60.0) -> CrowdRig:
	var r := CrowdRig.make(self)
	r.street(length)
	await r.ready_up()
	return r


func _dress(r: CrowdRig, dye: int, p: Vector3) -> void:
	r.player.coat.set_dry(dye)
	r.player.position = p
	r.crowd.immune_until = -1.0


func _wanted(r: CrowdRig, w: Warden, dye: int) -> void:
	r.step()
	w.shout_out(dye)


## Nobody shouts before the stare; then a warden does.
func test_stare_before_shout() -> void:
	var r: CrowdRig = await _rig()
	var steps: Array[int] = []
	var on := func(_a: int, b: int) -> void: steps.append(b)
	Events.suspicion_changed.connect(on)
	var w := r.warden(Vector3(12, 0, 0), Vector3.ZERO, true)
	r.folk(Vector3(8, 0, 1), Vector3.ZERO)
	_dress(r, Dye.BLUE, Vector3(2, 0, 0))
	var noticed := await r.run(20.0, func() -> bool: return Game.suspicion.level == Suspicion.Level.NOTICED)
	check(noticed > 0.0, "noticed")
	check(w.state != Warden.State.CHASE, "only staring")
	check(w.attention > 0.2 and w.attention < 1.0, "the HUD can show it: %.2f" % w.attention)
	var wanted := await r.run(20.0, func() -> bool: return Game.suspicion.level == Suspicion.Level.WANTED)
	check(wanted > 1.1, "a fair warning, %.1f s" % wanted)
	eq(steps, [Suspicion.Level.NOTICED, Suspicion.Level.WANTED] as Array[int])
	eq(Game.suspicion.wanted_dye, Dye.BLUE)
	Events.suspicion_changed.disconnect(on)


func test_right_colour_walking_is_calm() -> void:
	var r: CrowdRig = await _rig()
	r.warden(Vector3(12, 0, 0), Vector3.ZERO, true)
	r.folk(Vector3(8, 0, 1), Vector3.ZERO)
	_dress(r, Dye.YELLOW, Vector3(2, 0, 0))
	await r.run(20.0)
	eq(Game.suspicion.level, Suspicion.Level.CALM)


func test_caught_doused_thrown_out() -> void:
	var r: CrowdRig = await _rig()
	var log_: Array[String] = []
	var c := func() -> void: log_.append("caught")
	var o := func(_p: Vector3) -> void: log_.append("out")
	Events.player_caught.connect(c)
	Events.player_thrown_out.connect(o)
	var w := r.warden(Vector3(10, 0, 0), Vector3.ZERO)
	_dress(r, Dye.BLUE, Vector3(2, 0, 0))
	_wanted(r, w, Dye.BLUE)
	check(await r.run(8.0, func() -> bool: return log_.has("caught")) > 0.0, "caught standing still")
	eq(r.player.control, false, "held")
	check(await r.run(8.0, func() -> bool: return log_.has("out")) > 0.0, "thrown out")
	eq(log_, ["caught", "out"] as Array[String])
	eq(r.player.coat.dye, Dye.NONE, "washed clean")
	eq(r.player.control, true, "free again")
	eq(Game.suspicion.level, Suspicion.Level.CALM)
	check(r.player.position.distance_to(Vector3(2, 0, 0)) > 20.0, "somewhere else")
	await r.run(3.0)
	eq(log_.size(), 2, "and not caught again at once")
	Events.player_caught.disconnect(c)
	Events.player_thrown_out.disconnect(o)


func test_unseen_change_breaks_hunt() -> void:
	var r: CrowdRig = await _rig(80.0)
	var w := r.warden(Vector3(30, 0, 0), Vector3.ZERO)
	_dress(r, Dye.BLUE, Vector3(18, 0, 0))
	_wanted(r, w, Dye.BLUE)
	var wall := r.box(Vector3(21, 2, 0), Vector3(0.4, 4, 5.9))
	await r.get_tree().physics_frame
	var folk := r.folk(Vector3(24, 0, 1.5))
	folk.yaw = 0.0
	r.player.coat.touch(Dye.YELLOW)
	eq(Game.suspicion.wanted_dye, Dye.BLUE, "still after blue")
	eq(Game.suspicion.seen_changes, 0)
	wall.queue_free()
	await r.get_tree().physics_frame
	r.player.position = Vector3(6, 0, 0)
	var closest := [INF]
	var searched := [false]
	var asked := [false]
	var gone := await r.run(80.0, func() -> bool:
		closest[0] = minf(closest[0], w.position.distance_to(Vector3(18, 0, 0)))
		searched[0] = searched[0] or w.state == Warden.State.SEARCH
		asked[0] = asked[0] or r.crowd.hunt.questions > 0
		return Game.suspicion.level == Suspicion.Level.CALM)
	check(gone > 5.0, "they do give up, after %.1f s" % gone)
	check(closest[0] < 3.0, "went to the last seen place, %.1f m" % closest[0])
	check(searched[0], "looked about")
	check(asked[0], "asked around")
	eq(r.crowd.net.count_knowing(Dye.BLUE), 0)


## Townsfolk who go on pointing at a coat cannot keep a hunt alive for ever when
## there is no warden, or none who can get to it or see it.
func test_a_hunt_no_warden_can_finish_blows_over() -> void:
	for shut_out: bool in [false, true]:
		var r: CrowdRig = await _rig(80.0)
		var n := r.folk(Vector3(6, 0, 0), Vector3.ZERO)
		_dress(r, Dye.BLUE, Vector3(2, 0, 0))
		if shut_out:
			r.box(Vector3(20, 3, 0), Vector3(0.6, 6, 40))
			await r.get_tree().physics_frame
			_wanted(r, r.warden(Vector3(40, 0, 0), Vector3.ZERO), Dye.BLUE)
		else:
			Game.suspicion.raise(Dye.BLUE)
			r.crowd.hunt.sighting()
		r.crowd.net.tell(n.id, Dye.BLUE)
		var gone := await r.run(110.0, func() -> bool:
			for w in r.crowd.wardens: ## no way through for him
				w.place(Vector3(40, 0, 0))
			return Game.suspicion.level == Suspicion.Level.CALM)
		check(gone > 20.0, "calm again in the end, after %.1f s (warden shut out: %s)" % [gone, shut_out])
		r.queue_free()
		await get_tree().process_frame


## Lying low on a roof works against townsfolk; moving about up there, or a
## warden's eye, does not let it.
func test_keeping_still_on_a_roof_hides_from_townsfolk() -> void:
	var r: CrowdRig = await _rig()
	var folk := r.folk(Vector3(16, 0, 0), Vector3.ZERO)
	var warden := r.warden(Vector3(16, 0, 1), Vector3.ZERO, true)
	r.player.position = Vector3(2, 4, 0)
	r.step()
	r.crowd.player_high = true
	r.crowd.player_vel = Vector3.ZERO
	eq(r.crowd.sight.can_see(folk, r.player.position) > 0, false, "a still coat, fourteen metres off")
	check(r.crowd.sight.can_see(warden, r.player.position) > 0, "a warden sees it")
	r.crowd.player_vel = Vector3(3, 0, 0)
	check(r.crowd.sight.can_see(folk, r.player.position) > 0, "and anyone sees it move")


func test_seen_change_keeps_hunt() -> void:
	var r: CrowdRig = await _rig(80.0)
	var seen: Array[int] = []
	var on := func(_n: Node3D, d: int) -> void: seen.append(d)
	Events.change_witnessed.connect(on)
	var w := r.warden(Vector3(30, 0, 0), Vector3.ZERO)
	_dress(r, Dye.BLUE, Vector3(18, 0, 0))
	_wanted(r, w, Dye.BLUE)
	r.player.coat.touch(Dye.YELLOW)
	eq(seen, [Dye.YELLOW] as Array[int])
	eq(Game.suspicion.wanted_dye, Dye.YELLOW)
	var caught := [false]
	var c := func() -> void: caught[0] = true
	Events.player_caught.connect(c)
	check(await r.run(8.0, func() -> bool: return caught[0]) > 0.0, "still chased and caught")
	Events.change_witnessed.disconnect(on)
	Events.player_caught.disconnect(c)


## Cloth hides a change behind it, and doesn't hide the coat running through it.
func test_cloth_hides() -> void:
	var r: CrowdRig = await _rig()
	r.folk(Vector3(12, 0, 0), Vector3.ZERO)
	_dress(r, Dye.BLUE, Vector3(4, 0, 0))
	r.box(Vector3(8, 1.5, 0), Vector3(0.2, 3, 6), 8)
	await r.get_tree().physics_frame
	r.step()
	r.player.coat.touch(Dye.RED)
	eq(Game.suspicion.seen_changes, 0, "behind the sheet")
	r.player.position = Vector3(8, 0, 0)
	r.player.coat.touch(Dye.BLUE)
	eq(Game.suspicion.seen_changes, 1, "in the sheet, in plain view")


func test_three_seen_changes_wash() -> void:
	var r: CrowdRig = await _rig()
	r.folk(Vector3(8, 0, 0), Vector3.ZERO)
	var w := r.warden(Vector3(14, 0, 0), Vector3.ZERO, true)
	_dress(r, Dye.YELLOW, Vector3(1, 0, 0))
	r.step()
	var hits := [0]
	r.crowd.splashed.connect(func(_p: Vector3, hit: bool) -> void: hits[0] += int(hit))
	for d: int in [Dye.BLUE, Dye.RED, Dye.YELLOW]:
		r.player.coat.set_dry(r.player.coat.dye)
		r.player.coat.touch(d)
	eq(Game.suspicion.level, Suspicion.Level.WASHED)
	check(w.hunting(), "any colour will do now")
	check(await r.run(6.0, func() -> bool: return hits[0] > 0) > 0.0, "water lands")
	eq(r.player.coat.dye, Dye.NONE, "doused")


func test_walking_past_in_another_colour_is_safe() -> void:
	var r: CrowdRig = await _rig(80.0)
	var w := r.warden(Vector3(30, 0, 0), Vector3.ZERO)
	var w2 := r.warden(Vector3(40, 0, 1), Vector3.ZERO)
	r.folk(Vector3(20, 0, 1.6), Vector3.ZERO)
	_dress(r, Dye.YELLOW, Vector3(4, 0, 0))
	_wanted(r, w, Dye.BLUE)
	r.player.speed = 1.6
	r.player.route = [Vector3(34, 0, 0), Vector3(4, 0, 0)]
	var bad := [0]
	var near := [INF]
	await r.run(30.0, func() -> bool:
		if Game.suspicion.level != Suspicion.Level.WANTED:
			w.shout_out(Dye.BLUE) ## keep the wrong hunt alive, and point it at the player
		near[0] = minf(near[0], w.distance_to_player())
		bad[0] += int(r.crowd.hunt.catching() or r.crowd.is_hunted_by(w) or r.crowd.is_hunted_by(w2))
		return false)
	eq(bad[0], 0, "never hunted")
	eq(r.player.warped, 0)
	check(near[0] < 3.0, "they did pass each other, %.1f m" % near[0])
	eq(Game.suspicion.seen_changes, 0)


func test_buried_warden_struggles_out() -> void:
	var r: CrowdRig = await _rig()
	var w := r.warden(Vector3(10, 0, 0), Vector3.ZERO)
	_dress(r, Dye.BLUE, Vector3(4, 0, 0))
	_wanted(r, w, Dye.BLUE)
	r.crowd.bury_at(Vector3(10, 4, 0), 2.0, 4.0)
	eq(w.state, Warden.State.BURIED)
	var from := w.position
	await r.run(3.8)
	eq(w.position, from, "pinned")
	eq(r.player.warped, 0)
	await r.run(6.0) # he fetches his helmet first
	check(w.state != Warden.State.BURIED, "out again")


func test_group_blend() -> void:
	var r := CrowdRig.make(self)
	r.street(40)
	r.spots = [{"kind": "group", "pos": Vector3(20, 0, 0), "quarter": Quarter.YELLOW, "count": 4}]
	await r.ready_up()
	r.crowd.spawner.populate(3, 0)
	_dress(r, Dye.YELLOW, Vector3(20, 0, 2.2))
	await r.run(1.5)
	check(r.player.group, "standing with three in yellow")
	r.player.coat.set_dry(Dye.BLUE)
	await r.run(1.0)
	check(not r.player.group, "not in blue")
	r.player.coat.set_dry(Dye.YELLOW)
	r.player.position = Vector3(30, 0, 0)
	await r.run(1.0)
	check(not r.player.group, "not from ten metres off")


func test_sealed_room_grace() -> void:
	var r: CrowdRig = await _rig()
	r.crowd.add_sealed_room(&"vault", Transform3D(Basis.IDENTITY, Vector3(5, 1.5, 0)), Vector3(8, 4, 6))
	_dress(r, Dye.PURPLE, Vector3(5, 0, 0))
	await r.run(1.0)
	check(r.crowd.is_sealed_room(r.player.position) and not r.crowd.is_sealed_room(Vector3(20, 0, 0)))
	eq(r.crowd.conspic, 0.0, "judges may be here")
	r.player.coat.dye_left = 0.01
	r.player.coat.tick(1.0, CoatState.Pace.STILL)
	await r.run(4.5)
	eq(r.crowd.conspic, 0.0, "five seconds to leave")
	await r.run(1.0)
	check(r.crowd.conspic > 1.0, "then it is a stranger in a sealed room")


func test_script_and_routine() -> void:
	var r: CrowdRig = await _rig()
	var said: Array[String] = []
	var on := func(who: String, text: String, _s: float) -> void: said.append(who + ": " + text)
	Events.subtitle.connect(on)
	var j := r.crowd.spawner.add_special("judge", "Judge Pell", Vector3(2, 0, 0))
	var done := [false]
	j.script_done.connect(func() -> void: done[0] = true)
	j.goto(Vector3(12, 0, 1)).face(Vector3(12, 0, -5)).say(["One.", "Two."]).wait(1.0)
	check(await r.run(30.0, func() -> bool: return done[0]) > 0.0, "script ends")
	check(j.position.distance_to(Vector3(12, 0, 1)) < 0.6)
	eq(said, ["Judge Pell: One.", "Judge Pell: Two."] as Array[String])
	j.set_routine([{"at": 0, "goto": Vector3(2, 0, 0)}, {"at": 30, "goto": Vector3(25, 0, 0)}], 60.0)
	r.crowd.clock = 0.0
	await r.run(20.0)
	check(j.position.distance_to(Vector3(2, 0, 0)) < 0.6, "morning place")
	await r.run(35.0)
	check(j.position.distance_to(Vector3(25, 0, 0)) < 0.6, "afternoon place")
	Events.subtitle.disconnect(on)


class Lamps extends Node3D:
	var at := 1.0
	func light_at(_p: Vector3) -> float:
		return at


## At night a dark lane hides a coat that a lantern gives away; by day, in rain
## and at dusk nothing changes.
func test_the_dark_hides_and_a_lantern_tells() -> void:
	var r := CrowdRig.make(self)
	r.street(60)
	await r.ready_up()
	var lamps := Lamps.new()
	r.add_child(lamps)
	var before := Game.city
	Game.city = lamps
	var w := r.warden(Vector3(20, 0, 0), Vector3.ZERO, true)
	r.player.position = Vector3(4, 0, 0)
	r.player.coat.set_dry(Dye.BLUE)
	var seen := {}
	for light: float in [1.0, 0.64, 0.5, 0.1]:
		lamps.at = light
		w.sees = false
		await r.run(0.4)
		w.yaw = PI / 2
		seen[light] = r.crowd.sight.can_see(w, r.player.position) > 0
	Game.city = before
	eq(seen, {1.0: true, 0.64: true, 0.5: true, 0.1: false}, "sixteen metres off")
	lamps.at = 0.1
	r.player.position = Vector3(18.4, 0, 0)
	check(r.crowd.sight.can_see(w, r.player.position) > 0, "an arm's length off is seen even in the dark")
