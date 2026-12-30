extends TestCase
## Sounds of jobs, crowds and scenes: things used, loads that swing, feet, water, murmur.

const STEP := 1.0 / 60.0


class FakeCrowd extends Node3D:
	signal splashed(pos: Vector3, hit: bool)
	var people: Array[Node3D] = []

	func add(at: Vector3, warden := false) -> Node3D:
		var n := Node3D.new()
		add_child(n)
		n.position = at
		if warden:
			n.add_to_group(&"warden")
		people.append(n)
		return n


class FakeLoad extends Node3D:
	var still := true


class FakePlayer extends Node3D:
	var carrying: StringName = &""


## Hears what is asked for instead of playing it.
class Ear extends SoundPool:
	var heard: Array[String] = []

	func at(sound: String, pos: Vector3, db := 0.0, pitch := 1.0, bus: StringName = &"Sfx", index := -1, reach := "") -> AudioStreamPlayer3D:
		heard.append(sound)
		if resolve(sound) == "":
			heard.append("MISSING " + sound)
		return super(sound, pos, db, pitch, bus, index, reach)


func _ear() -> Ear:
	var e := Ear.new()
	add_child(e)
	return e


func test_every_thing_of_every_job_has_a_known_sound() -> void:
	var said := 0
	for def: Dictionary in MissionDef.all():
		for t: Dictionary in def.get("things", []):
			var s := JobCues.sound_of(t)
			check(s == "" or SoundPool.resolve(s) != "", "%s/%s: %s" % [def.id, t.id, s])
			said += int(s != "")
		for s: Dictionary in def.stages:
			for t: Dictionary in def.things:
				if t.id == s.get("thing", "") and s.type in ["take", "swap"] and not t.has("carry"):
					check(JobCues.sound_of(t) != "", "the goal %s/%s is silent" % [def.id, t.id])
	check(said > 25, "%d things are heard" % said)


func test_using_and_carrying() -> void:
	var j := JobCues.new()
	var e := _ear()
	j.pool = e
	var t := MissionThing.make({"id": "seal", "look": "letter", "text": "Swap the sealed letter"})
	add_child(t)
	j.enter(t, &"MissionThing")
	j.enter(t, &"MissionThing")
	t.interact(null)
	eq(e.heard, ["seal"], "once, however often it is announced")
	var p := FakePlayer.new()
	add_child(p)
	e.heard.clear()
	for c: StringName in [&"", &"basket", &"basket", &"", &"papers", &""]:
		p.carrying = c
		j.advance(STEP, p)
	eq(e.heard, ["basket", "basket_down", "letter", "letter"], "picked up and put down")


func test_crane_moves_and_stops() -> void:
	var j := JobCues.new()
	var e := _ear()
	j.pool = e
	var l := FakeLoad.new()
	add_child(l)
	j.enter(l, &"SwingLoad")
	j.advance(STEP, null)
	eq(e.heard.size(), 0, "a hanging load is quiet")
	l.still = false
	for i in 240:
		j.advance(STEP, null)
	eq(e.heard.count("crane"), 1, "winds once")
	check(e.heard.count("rope_creak") >= 2, "creaks on the way")
	l.free()
	j.advance(STEP, null)
	check(true, "and may vanish")


func test_feet_murmur_and_water() -> void:
	var c := CrowdCues.new()
	var e := _ear()
	c.pool = e
	var f := FakeCrowd.new()
	add_child(f)
	c.enter(f)
	for i in 20:
		f.add(Vector3(i % 5, 0, 3.0 + i / 5.0))
	var w := f.add(Vector3(20, 0, 0), true)
	for i in 120:
		w.position.x -= 5.0 * STEP
		c.advance(STEP, Vector3.ZERO, 0)
		e.advance(STEP)
	check(e.heard.count("step_stone_run") >= 7 and e.heard.count("step_stone_run") <= 10, "boots at a run: %d" % e.heard.count("step_stone_run"))
	eq(e.heard.size(), e.heard.count("step_stone_run"), "people standing still make no steps")
	check(e.loop_level("murmur") > 0.6, "murmur: %.2f" % e.loop_level("murmur"))
	near(e.loop_level("murmur_tense"), 0.0, 0.01, "calm")
	for i in 120:
		c.advance(STEP, Vector3.ZERO, 2)
		e.advance(STEP)
	check(e.loop_level("murmur_tense") > 0.7 and e.loop_level("murmur") < 0.3, "the street is frightened")
	w.position = Vector3(5, 0, 30)
	c.advance(STEP, Vector3.ZERO, 0)
	f.splashed.emit(Vector3.ZERO, true)
	f.splashed.emit(Vector3.ZERO, false)
	eq(e.heard.count("bucket_land"), 1, "a miss lands on the stones")
	eq(e.heard.count("bucket_hit"), 1, "and a hit on the coat")
	f.free()
	for i in 200:
		c.advance(STEP, Vector3.ZERO, 0)
		e.advance(STEP)
	near(e.loop_level("murmur"), 0.0, 0.01, "nobody left")


## What the autoload does by itself when people, water and screens come and go.
func test_found_without_being_told() -> void:
	var a: Node = load("res://audio/audio_director.gd").new()
	add_child(a)
	a.set_process(false)
	var t := MissionThing.make({"id": "x", "look": "letter"})
	add_child(t)
	check(t.used.get_connections().size() >= 1, "a thing is noticed as it appears")
	var before: String = a.box.mode
	var c := Credits.new()
	add_child(c)
	eq(a.box.mode, "credits", "the credits have their music")
	remove_child(c)
	c.queue_free()
	eq(a.box.mode, before, "and give it back")


func test_a_hint_is_announced_once() -> void:
	var a: Node = load("res://audio/audio_director.gd").new()
	add_child(a)
	a.set_process(false)
	var sign_at := Node3D.new()
	add_child(sign_at)
	for i in 300: # five seconds of a coach repeating itself
		a._clock += STEP
		Events.callout.emit(sign_at, "Hold run", "gold", 0.6)
		Events.callout.emit(sign_at, "", "gold", 0.0)
	eq(a.trail.count("ui/callout"), 1, "one sound")
	a._clock += 6.0
	Events.callout.emit(sign_at, "Hold run", "gold", 0.6)
	eq(a.trail.count("ui/callout"), 2, "again after a rest")


func test_scene_music() -> void:
	var a: Node = load("res://audio/audio_director.gd").new()
	add_child(a)
	a.set_process(false)
	var tree := get_tree()
	var old := tree.current_scene
	for e: Array in [["res://ui/title.tscn", "title", "none"], ["res://hub/laundry.tscn", "hub", "attic"], ["res://missions/play.tscn", "", "none"]]:
		check(ResourceLoader.exists(e[0]), "%s is still there" % e[0])
		var s := Node.new()
		s.scene_file_path = e[0]
		tree.root.add_child(s)
		tree.current_scene = s
		a._follow_scene()
		eq(a.box.mode, e[1], e[0])
		eq(a.air.place, e[2], e[0])
		tree.current_scene = old
		s.free()
	Events.quarter_entered.emit(Quarter.BLUE)
	eq(a.box.mode, "city", "a job starts the city by itself")


## Frames far faster than the mixer, volumes changing in every one: this used to crash.
func test_mixer_keeps_up_with_fast_frames() -> void:
	check(get_tree().process_frame.is_connected(Audio.wait_for_mixer), "the mixer is waited for")
	var e := _ear()
	for i in 1500:
		if i % 30 == 0:
			e.flat("murmur_loop", -30.0)
		for q in e._flat:
			q.volume_db = -30.0 + sin(i * 0.1)
		await get_tree().process_frame
	check(true, "still here")


## A playback still held by the mixer when the game ends is reported as a leak.
func test_nothing_is_left_playing_when_the_game_ends() -> void:
	var a: Node = load("res://audio/audio_director.gd").new()
	add_child(a)
	var p: AudioStreamPlayer = a.pool.flat("murmur_loop")
	var held: WeakRef = weakref(p.get_stream_playback())
	check(held.get_ref() != null, "playing")
	eq(a._wait_for_mixes(2), 2, "the mixer is seen to work")
	remove_child(a)
	await get_tree().process_frame # Godot frees what the mixer let go of once a frame
	await get_tree().process_frame
	check(held.get_ref() == null, "let go")
	a.free()
