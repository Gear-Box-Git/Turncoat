extends TestCase
## Dangers heard by ear alone, and placed sounds that arrive on their own bus.

const STEP := 1.0 / 60.0


class Ear extends SoundPool:
	var heard: Array[String] = []

	func at(sound: String, pos: Vector3, db := 0.0, pitch := 1.0, bus: StringName = &"Sfx", index := -1, reach := "") -> AudioStreamPlayer3D:
		heard.append(sound if resolve(sound) != "" else "MISSING " + sound)
		return super(sound, pos, db, pitch, bus, index, reach)


class FakePerson extends Node3D:
	var attention := 0.0
	var gesture: StringName = &""


class FakeCrowd extends Node3D:
	var people: Array = []
	var wardens: Array = []


func _street() -> Array:
	var e := Ear.new()
	add_child(e)
	var c := FakeCrowd.new()
	add_child(c)
	var local := FakePerson.new()
	var w := FakePerson.new()
	w.add_to_group(&"warden")
	for n: Node3D in [local, w]:
		c.add_child(n)
	local.position = Vector3(6, 0, 0)
	w.position = Vector3(0, 0, -9)
	c.people = [local, w]
	c.wardens = [w]
	var d := DangerCues.new()
	d.pool = e
	return [d, e, c, local, w]


func _run(d: DangerCues, e: Ear, c: Node, seconds: float, alarm := 0) -> void:
	for i in int(seconds / STEP):
		d.advance(STEP, c, alarm)
		e.advance(STEP)


func test_a_stare_rings_from_where_it_comes() -> void:
	var s := _street()
	var d: DangerCues = s[0]
	var e: Ear = s[1]
	_run(d, e, s[2], 1.0)
	near(e.loop_level("stare"), 0.0, 0.001, "nobody looks")
	s[3].attention = 0.3
	_run(d, e, s[2], 1.0)
	var soft := e.loop_level("stare")
	check(soft > 0.2, "a stare is heard: %.2f" % soft)
	var from: Vector3 = e._loops["stare"].node.global_position
	check(from.distance_to(s[3].global_position) < 2.0, "from the one who stares")
	s[3].attention = 1.0
	_run(d, e, s[2], 1.0)
	check(e.loop_level("stare") > soft + 0.2, "louder the surer")
	near(e._loops["stare"].node.pitch_scale, 1.5, 0.01, "and higher")
	_run(d, e, s[2], 2.0, 2)
	near(e.loop_level("stare"), 0.0, 0.001, "a hunt has sounds of its own")


func test_a_warden_is_told_apart() -> void:
	var s := _street()
	var d: DangerCues = s[0]
	s[4].attention = 0.2
	_run(d, s[1], s[2], 3.0)
	eq(d.looks, 1, "one knock for one look")
	s[4].attention = 0.0
	_run(d, s[1], s[2], 2.0)
	s[4].attention = 0.2
	_run(d, s[1], s[2], 1.0)
	eq(d.looks, 1, "a glance away is not a new look")
	s[4].attention = 0.0
	_run(d, s[1], s[2], DangerCues.FORGET + 1.0)
	s[4].attention = 0.2
	_run(d, s[1], s[2], 1.0)
	eq(d.looks, 2, "after a while it is news again")
	eq(s[1].heard, ["warden_look", "warden_look"] as Array[String], "and every sound exists")


func test_a_bucket_is_heard_coming_up() -> void:
	var s := _street()
	var d: DangerCues = s[0]
	s[4].gesture = &"throw"
	_run(d, s[1], s[2], 0.4, 3)
	eq(d.raised, 1, "once for one bucket")
	eq(s[1].heard, ["bucket_raise"] as Array[String], "before it is thrown")
	s[4].gesture = &""
	_run(d, s[1], s[2], 0.2, 3)
	s[4].gesture = &"throw"
	_run(d, s[1], s[2], 0.2, 3)
	eq(d.raised, 2, "and again for the next")
	s[2].free()
	d.advance(STEP, null, 0)
	check(SoundPool.resolve("gust") != "", "a gust has a sound")


## In Godot 4.7.2 a sound in a reverb area reaches its own bus only if the area names that bus.
## Without that every placed sound was heard only through its echo.
func test_placed_sounds_arrive_on_their_own_bus() -> void:
	var was := SoundPool.muted
	SoundPool.muted = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for bus: StringName in SoundPool.ECHO:
		var inside := await _level(bus, true)
		var outside := await _level(bus, false)
		check(outside > 0.01, "%s: heard with no area" % bus)
		near(linear_to_db(maxf(inside, 0.0001)), linear_to_db(maxf(outside, 0.0001)), 1.0, "%s: as loud inside the echo area" % bus)
	cam.free()
	SoundPool.muted = was


## By the clock: the mixer keeps its own time however fast the frames go.
func _wait(ms: int) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		await get_tree().process_frame


## How loud a placed 440 Hz tone is on its bus once the physics has seen the area.
func _level(bus: StringName, area: bool) -> float:
	var i := AudioServer.get_bus_index(bus)
	var tap := AudioEffectCapture.new()
	AudioServer.add_bus_effect(i, tap, 0)
	var p := AudioStreamPlayer3D.new()
	var tone := AudioStreamWAV.new()
	var data := PackedByteArray()
	data.resize(8820)
	for k in 4410:
		data.encode_s16(k * 2, int(9000.0 * sin(TAU * 440.0 * k / 44100.0)))
	tone.data = data
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 44100
	tone.loop_mode = AudioStreamWAV.LOOP_FORWARD
	tone.loop_end = 4410
	p.stream = tone
	p.bus = bus
	p.area_mask = SoundPool.ECHO[bus] if area else 0
	add_child(p)
	p.global_position = Vector3(2, 0, -3)
	p.play()
	await _wait(350)
	tap.clear_buffer()
	await _wait(250)
	var most := _tone_in(tap.get_buffer(tap.get_frames_available()))
	p.free()
	for k in AudioServer.get_bus_effect_count(i):
		if AudioServer.get_bus_effect(i, k) == tap:
			AudioServer.remove_bus_effect(i, k)
			break
	return most


## Only the 440 Hz in it: whatever else is still playing on the bus must not count.
func _tone_in(heard: PackedVector2Array) -> float:
	var sum := Vector2.ZERO
	var whole := 0.0
	for k in heard.size():
		var w := 1.0 - cos(TAU * k / heard.size())
		sum += Vector2.from_angle(TAU * 440.0 * k / AudioServer.get_mix_rate()) * heard[k].x * w
		whole += w
	return 2.0 * sum.length() / maxf(whole, 1.0)
