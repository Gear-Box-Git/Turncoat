extends TestCase
## Hands, helmets, small life, a gathered square, and the tune of a clean run.

const STEP := 1.0 / 60.0


## Hears what is asked for instead of judging it.
class Ear extends SoundPool:
	var heard: Array[String] = []

	func at(sound: String, pos: Vector3, db := 0.0, pitch := 1.0, bus: StringName = &"Sfx", index := -1, reach := "") -> AudioStreamPlayer3D:
		heard.append(sound if resolve(sound) != "" else "MISSING " + sound)
		return super(sound, pos, db, pitch, bus, index, reach)

	func flat(sound: String, db := 0.0, pitch := 1.0, bus: StringName = &"Sfx", index := -1, vary := true) -> AudioStreamPlayer:
		heard.append(sound if resolve(sound) != "" else "MISSING " + sound)
		return super(sound, db, pitch, bus, index, vary)


class FakeActor extends Node3D:
	var player := AnimationPlayer.new()


class FakeLook extends Node3D:
	var actor: Node3D
	var helmet: Node3D


class FakeNpc extends Node3D:
	var look: Node3D
	var id := 1


class Stander:
	var pos := Vector3.ZERO


class FakeMass:
	var people: Array = []


class FakeCrowd extends Node3D:
	signal splashed(pos: Vector3, hit: bool)
	var people: Array[Node3D] = []
	var mass := FakeMass.new()


func _ear() -> Ear:
	var e := Ear.new()
	add_child(e)
	return e


func _person(clip: String, length: float) -> FakeNpc:
	var n := FakeNpc.new()
	n.look = FakeLook.new()
	n.add_child(n.look)
	var a := FakeActor.new()
	n.look.set("actor", a)
	n.look.add_child(a)
	a.add_child(a.player)
	var lib := AnimationLibrary.new()
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation(clip, anim)
	a.player.add_animation_library("", lib)
	a.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(n)
	a.player.play(clip)
	return n


func test_hands_are_heard_in_time() -> void:
	var h := HandCues.new()
	var e := _ear()
	h.pool = e
	var n := _person("sweep", 1.4)
	var s := _person("call_wares", 5.6)
	for i in 60 * 7:
		for p: FakeNpc in [n, s]:
			(p.look.get("actor") as FakeActor).player.advance(STEP)
		h.advance(STEP, [n, s], [])
	eq(e.heard.count("sweep"), 10, "two strokes each time round")
	var calls := e.heard.filter(func(x: String) -> bool: return x.ends_with("_call"))
	eq(calls.size(), 2, "a seller calls once each time round")
	n.free()
	h.advance(STEP, [n, s], [])
	check(not e.heard.any(func(x: String) -> bool: return x.begins_with("MISSING")), "every sound exists: %s" % [e.heard])


func test_helmet_bounces_and_rolls() -> void:
	var h := HandCues.new()
	var e := _ear()
	h.pool = e
	var w := FakeNpc.new()
	w.look = FakeLook.new()
	w.add_child(w.look)
	var brass := Node3D.new()
	w.look.add_child(brass)
	w.look.set("helmet", brass)
	add_child(w)
	brass.position.y = 1.7
	h.advance(STEP, [], [w])
	eq(e.heard.size(), 0, "a helmet on a head is quiet")
	brass.top_level = true
	var y := 1.7
	var v := 0.0
	var x := 0.0
	for i in 240: # two frames to a step, as on a fast screen
		if i % 2 == 0:
			v -= 9.8 / 60.0
			y += v / 60.0
			if y < 0.0:
				y = 0.0
				v = -v * 0.38 if v < -0.6 else 0.0
			x += 0.02
			brass.global_position = Vector3(x, y, 0)
		h.advance(STEP * 0.5, [], [w])
		e.advance(STEP * 0.5)
	check(e.heard.count("helmet_clank") in [2, 3], "clanks: %d" % e.heard.count("helmet_clank"))
	check(e.loop_level("helmet") > 0.4, "rolls: %.2f" % e.loop_level("helmet"))
	for i in 60:
		h.advance(STEP, [], [w])
		e.advance(STEP)
	near(e.loop_level("helmet"), 0.0, 0.01, "lies still")
	brass.top_level = false
	h.advance(STEP, [], [w])
	eq(e.heard.back(), "helmet_clank", "back on the head")


func test_small_life_near_the_ear() -> void:
	var l := LifeCues.new()
	var e := _ear()
	l.pool = e
	l.enter([{}, {"life": [{"kind": "bee", "at": Vector3(2, 1, 0), "n": 7}, {"kind": "smoke", "at": Vector3(90, 0, 0)},
		{"kind": "drip", "at": Vector3(3, 1, 0), "fall": 0.5}, {"kind": "hoist", "at": Vector3(0, 8, 5)}, {"kind": "butterfly", "at": Vector3.ZERO, "n": 2}]}])
	for i in 900:
		l.advance(STEP, Vector3.ZERO, false, 0.3, false)
		e.advance(STEP)
	check(e.loop_level("bees") > 0.9, "a hive hums")
	near(e.loop_level("galley"), 0.0, 0.01, "the galley is far off")
	check(e.heard.has("drip") and e.heard.has("rope_creak"), "nets and hoists")
	e.heard.clear()
	for i in 300:
		l.advance(STEP, Vector3.ZERO, true, 0.3, true)
		e.advance(STEP)
	near(e.loop_level("bees"), 0.0, 0.01, "bees stay in when it rains")
	eq(e.heard.size(), 0, "nothing sways with reduced motion")


func test_a_square_grows_hushes_and_answers() -> void:
	var c := CrowdCues.new()
	var e := _ear()
	c.pool = e
	var f := FakeCrowd.new()
	add_child(f)
	c.enter(f)
	var run := func(seconds: float) -> float:
		for i in int(seconds / STEP):
			c.advance(STEP, Vector3.ZERO, 0)
			e.advance(STEP)
		return e.loop_level("square")
	near(run.call(1.0), 0.0, 0.01, "an ordinary street has no hum of its own")
	c.hush(2.0)
	eq(e.heard.size(), 0, "and nobody to hush")
	run.call(2.0)
	for i in 110:
		var b := Stander.new()
		b.pos = Vector3(3.0 + i % 11, 0, i / 11.0)
		f.mass.people.append(b)
	var before: float = run.call(3.0)
	check(before > 0.3 and before < 0.5, "a full square that is not sure yet: %.2f" % before)
	c.hush(2.0)
	check(run.call(1.5) < 0.15, "quiet for a letter")
	eq(e.heard, ["crowd_hush"], "somebody says shh")
	c.cheer(Vector3.ZERO, 2)
	var half: float = run.call(3.0)
	check(half > before + 0.2, "louder after two letters: %.2f" % half)
	c.cheer(Vector3.ZERO, 4)
	eq(e.heard.back(), "crowd_cheer_all", "all four quarters")
	check(run.call(3.0) > half + 0.2, "and it stays")
	f.free()
	near(run.call(4.0), 0.0, 0.01, "gone with the people")


func test_reading_aloud_is_told_from_talk() -> void:
	var j := JobCues.new()
	j.pool = _ear()
	var told: Array[float] = []
	j.reads.connect(func(s: float) -> void: told.append(s))
	for line: String in ["\"Dear Joss.\"", "Good luck."]:
		var t := MissionThing.make({"id": "x", "seconds": 2.0, "lines": [["Ilo", line]]})
		add_child(t)
		j.enter(t, &"MissionThing")
		t.interact(null)
	eq(told, [3.0] as Array[float], "only the letter")


func _run_cues() -> RunCues:
	var r := RunCues.new()
	r.pool = _ear()
	r.box = MusicBox.new()
	add_child(r.box)
	r.box.play("yellow")
	var t0 := Time.get_ticks_msec() # by the clock: the files load in a thread, and frames can be very short
	while (r.box.deck == null or r.box.deck.gain <= 0.9) and Time.get_ticks_msec() - t0 < 8000:
		r.box.advance(STEP)
		await get_tree().process_frame
	return r


func test_a_clean_run_climbs_the_chord() -> void:
	var r: RunCues = await _run_cues()
	var e: Ear = r.pool
	r.jumped(&"run")
	eq(r.notes.size(), 0, "one hop is not a run")
	for k in 6:
		for i in 45:
			r.advance(STEP, 7.0)
		if k % 2 == 0:
			r.state(&"roll", 7.0)
		else:
			r.jumped(&"run")
	eq(r.notes.size(), 6, "a note for every link")
	var bits: int = r.chord()[1]
	for m in r.notes:
		check(bits & (1 << (m % 12)) > 0, "%d is in the chord" % m)
	for i in 3:
		check(r.notes[i + 1] > r.notes[i], "rising: %s" % [r.notes])
	near(r.flow(), 7.0 / 8.0, 0.01, "flow")
	for i in 30:
		r.advance(STEP, 7.0)
	eq(e.heard.count("run_note"), 6, "all of them played")
	r.landed(9.0)
	for i in 30:
		r.advance(STEP, 7.0)
	eq(e.heard.back(), "run_low", "closed on the bass")
	var trips := [0]
	r.tripped.connect(func() -> void: trips[0] += 1)
	r.state(&"stumble", 1.0)
	eq(trips[0], 1, "a stumble breaks it")
	eq(e.heard.back(), "run_trip", "and is heard")
	eq(r.links, 0, "from the bottom again")
	r.state(&"stumble", 1.0)
	eq(trips[0], 1, "nothing left to break")
	r.jumped(&"run")
	r.jumped(&"run")
	for i in 60:
		r.advance(STEP, 0.5)
	r.state(&"ground", 0.5)
	for i in 60:
		r.advance(STEP, 0.5)
	eq(r.links, 0, "standing still ends it")
	eq(e.heard.count("run_trip"), 1, "without a sound")
	r.box.play("")


func test_notes_turn_at_the_top_and_fit_every_chord() -> void:
	var r := RunCues.new()
	for t: String in AudioManifest.MUSIC:
		for c: Array in AudioManifest.MUSIC[t].chords:
			var m := -1
			for i in 14:
				m = r.next_note(m, c[2])
				check(m >= RunCues.FIRST - 5 and m <= RunCues.TOP and c[2] & (1 << (m % 12)) > 0, "%s: %d" % [t, m])


func test_a_trip_drops_the_running_layer() -> void:
	var b := MusicBox.new()
	b.speed = 7.0
	check(b.layers().speed > 0.9, "at a sprint")
	b.trip()
	b.speed = 7.0
	near(b.layers().speed, 0.0, 0.01, "gone though still fast")
	b.free()


func test_lines_that_matter_have_a_bus_that_others_yield_to() -> void:
	var i := AudioServer.get_bus_index(&"Speech")
	eq(i, AudioServer.bus_count - 1, "mixed before the rest, or they would yield late")
	eq(AudioServer.get_bus_send(i), &"Voice", "and still under the voice volume")
	for b: StringName in [&"Music", &"Ambience", &"Sfx", &"Reverb"]:
		var k := AudioServer.get_bus_index(b)
		var found := 0
		for e in AudioServer.get_bus_effect_count(k):
			var c := AudioServer.get_bus_effect(k, e) as AudioEffectCompressor
			found += int(c != null and c.sidechain == &"Speech")
		eq(found, 1, "%s gives way once" % b)
	var v := VoiceCast.new()
	v.pool = _ear()
	var n := Node3D.new()
	add_child(n)
	v.say(n, "lemons", "talk")
	v.say(n, "stop", "shout", true)
	var buses := []
	for p: AudioStreamPlayer3D in v.pool._near:
		if p.stream != null:
			buses.append(p.bus)
	eq(buses, [&"Voice", &"Speech"], "small talk is only talk")


func test_notes_wear_off_and_come_back() -> void:
	var r: RunCues = await _run_cues()
	var e: Ear = r.pool
	var go := func(count: int) -> void:
		for k in count:
			r.jumped(&"run")
			for i in 60:
				r.advance(STEP, 7.0)
	go.call(8)
	near(r.worn(), 0.0, 0.01, "full at the height of a chain")
	go.call(22)
	check(r.worn() < -8.0, "a long chain fades: %.1f" % r.worn())
	r.state(&"stumble", 0.0)
	near(r.worn(), 0.0, 0.1, "and a new one starts afresh")
	for c in 25:
		go.call(12)
		r.state(&"stumble", 0.0)
	check(r.worn() < -5.0, "a long evening fades too: %.1f" % r.worn())
	for i in 1200:
		r.advance(1.0, 0.0)
	near(r.worn(), 0.0, 0.01, "rested")
	e.heard.clear()
	r.on = false
	go.call(8)
	r.landed(9.0)
	go.call(1)
	eq(e.heard.size(), 0, "off is silent")
	r.state(&"stumble", 0.0)
	eq(e.heard, ["run_trip"], "but a stumble is still told")
	r.box.play("")


func test_the_setting_is_obeyed() -> void:
	var before: Variant = Settings.values.get("run_notes")
	Settings.set_v("run_notes", false)
	check(not Audio.run.on, "off")
	Settings.set_v("run_notes", true)
	check(Audio.run.on, "on")
	if before == null:
		Settings.values.erase("run_notes")
	else:
		Settings.set_v("run_notes", before)


class FakeChain:
	signal changed(links: int, why: StringName)
	var links := 0
	var level := 0.0

	func to(n: int, why: StringName) -> void:
		links = n
		level = minf(1.0, n / 6.0)
		changed.emit(n, why)


class FakeRunner extends Node3D:
	signal timed(kind: StringName)
	var chain := FakeChain.new()


func test_a_well_timed_move_has_its_own_sound() -> void:
	var r: RunCues = await _run_cues()
	var e: Ear = r.pool
	var p := FakeRunner.new()
	add_child(p)
	r.follow(p)
	p.chain.to(2, &"roll")
	for i in 60:
		r.advance(STEP, 6.0)
	e.heard.clear()
	p.timed.emit(&"swing") # all in one tick, as the player sends them
	p.chain.to(3, &"timed")
	r.jumped(&"swing")
	eq(e.heard, ["run_timed"] as Array[String], "heard at once")
	for i in 60:
		r.advance(STEP, 6.0)
	eq(e.heard, ["run_timed", "run_note"] as Array[String], "and the take-off keeps its note")
	r.on = false
	p.timed.emit(&"landing")
	eq(e.heard.count("run_timed"), 2, "it teaches, so it stays with the notes off")
	r.follow(null)
	p.timed.emit(&"landing")
	eq(e.heard.count("run_timed"), 2, "nobody to follow")
	p.free()


func test_the_players_own_chain_leads() -> void:
	var r: RunCues = await _run_cues()
	var e: Ear = r.pool
	var p := FakeRunner.new()
	add_child(p)
	r.follow(p)
	var c := p.chain
	var wait := func() -> void:
		for i in 60:
			r.advance(STEP, 0.0)
	r.jumped(&"run")
	c.to(1, &"jump")
	wait.call()
	eq(e.heard.size(), 0, "one hop is not a run")
	for i in 3: # hops along a flat street: the chain does not count them
		r.jumped(&"run")
		wait.call()
	eq(e.heard.count("run_note"), 1, "one try, one note")
	c.to(2, &"roll")
	wait.call()
	r.jumped(&"run")
	wait.call()
	r.landed(6.0)
	c.to(3, &"jump")
	wait.call()
	eq(e.heard.count("run_note"), 3, "roll and take-off, not the landing as well")
	eq(e.heard.count("run_low"), 1, "which has the bass")
	near(r.flow(), 0.5, 0.01, "as firm as the chain says")
	r.state(&"vault", 6.0)
	r.link()
	eq(r.links, 3, "nothing is counted twice")
	c.to(0, &"faded")
	eq(e.heard.count("run_trip"), 0, "fades quietly")
	c.to(4, &"vault")
	c.to(0, &"stumble")
	eq(e.heard.back(), "run_trip", "breaks aloud")
	r.follow(null)
	c.to(5, &"vault")
	eq(r.links, 0, "and is let go with its player")
	r.box.play("")
