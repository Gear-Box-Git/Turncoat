extends TestCase
## The director answers every signal, alone and with a stand-in player.

const STEP := 1.0 / 60.0


class FakePlayer extends CharacterBody3D:
	signal jumped(kind: StringName)
	var coat := CoatState.new()

	func hop() -> void:
		jumped.emit(&"run")


func _audio() -> Node:
	var a: Node = load("res://audio/audio_director.gd").new()
	add_child(a)
	a.set_process(false)
	a.air.place = "city"
	return a


func _run(a: Node, seconds: float) -> void:
	for i in int(seconds / STEP):
		a._process(STEP)


func _wait_track(a: Node, track: String) -> void:
	var t0 := Time.get_ticks_msec()
	while (a.box.deck == null or a.box.deck.track != track) and Time.get_ticks_msec() - t0 < 8000:
		_run(a, 0.25)
		await get_tree().process_frame


func test_buses_and_volumes() -> void:
	var a := _audio()
	for b in ["Master", "Music", "Sfx", "Voice", "Ambience", "Reverb"]:
		check(AudioServer.get_bus_index(b) >= 0, "bus " + b)
	var old: Variant = Settings.get_v("vol_sfx")
	Settings.set_v("vol_sfx", 0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Sfx")), "zero is silent")
	Settings.set_v("vol_sfx", 0.5)
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Sfx")), "and back")
	near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Sfx")), linear_to_db(0.25), 0.1, "half")
	Settings.set_v("vol_sfx", old)


func test_every_signal() -> void:
	var a := _audio()
	var n := Node3D.new()
	add_child(n)
	Events.coat_changed.emit(0, Dye.RED, false, Vector3.ZERO)
	Events.coat_changed.emit(Dye.RED, Dye.PURPLE, true, Vector3.ZERO)
	Events.coat_changed.emit(Dye.PURPLE, Dye.NONE, false, Vector3.ZERO)
	Events.coat_expired.emit(Dye.RED)
	Events.change_witnessed.emit(n, Dye.RED)
	for l in [[0, 1], [1, 2], [2, 3], [3, 0]]:
		Events.suspicion_changed.emit(l[0], l[1])
	Events.wanted_changed.emit(Dye.RED)
	Events.rumour_heard.emit(n, Dye.RED)
	for k in ["talk", "whisper", "shout", "odd"]:
		Events.bark.emit(n, "There! A red coat on the roof!", k)
	Events.bark.emit(null, "Hello", "shout")
	Events.player_caught.emit()
	Events.player_thrown_out.emit(Vector3.ONE)
	Events.player_fell.emit(Vector3.ONE)
	for s in ["ground", "air", "roll", "vault", "mantle", "hang", "climb", "wallrun", "bow", "stumble", "swing", "banner", "slide", "caught", "fallen", "path"]:
		Events.player_state.emit(StringName(s))
	for s in ["stone", "tile", "wood", "cloth", "earth", "metal", "grass", "water", "", "marble"]:
		Events.footstep.emit(Vector3.ZERO, StringName(s), 0.2)
		Events.footstep.emit(Vector3.ZERO, StringName(s), 1.0)
		Events.player_landed.emit(9.0, StringName(s))
	Events.cloth_touched.emit(n, true)
	Events.cloth_touched.emit(null, false)
	Events.line_cut.emit(n)
	Events.cloth_marked.emit(n, true)
	Events.cloth_marked.emit(null, false)
	for q in 4:
		Events.quarter_entered.emit(q)
	Events.objective_changed.emit("Job", "Do it")
	for id: StringName in [&"job_complete", &"job_failed", &"letter_taken", &"nothing_we_know"]:
		Events.mission_event.emit(id, {})
	Events.mission_event.emit(&"ui", {"sound": "accept"})
	Events.mission_event.emit(&"ui", {"sound": "never_heard_of_it"})
	Events.mission_event.emit(&"sound", {"name": "door_open", "pos": Vector3.ZERO})
	Events.prompt.emit([])
	Events.callout.emit(n, "Look", "danger", 1.0)
	Events.subtitle.emit("Oda", "Mind the vats.", 2.0)
	Events.weather_changed.emit(true, 0.8)
	Events.checkpoint.emit({})
	_run(a, 0.5)
	check(a.trail.has("subtitle:oda"), "named speaker")
	check(a.trail.has("sting:checkpoint"), "checkpoint cue")
	check(a.trail.has("ui/confirm"), "interface sound by alias")
	check(a.pool.playing_count() > 0, "something is sounding")
	check(a.air.raining, "rain noted")
	await get_tree().create_timer(0.3).timeout


func test_cues() -> void:
	var a := _audio()
	Events.coat_changed.emit(0, Dye.RED, false, Vector3.ZERO)
	check(a.trail.has("sting:change"), "colour change")
	Events.suspicion_changed.emit(1, 2)
	check(a.trail.has("sting:wanted"), "wanted")
	Events.suspicion_changed.emit(2, 0)
	check(a.trail.has("sting:hunt_lost"), "hunt lost")
	Events.mission_event.emit(&"job_complete", {})
	check(a.trail.has("sting:complete"), "job complete")
	a.play_ui("confirm")
	a.stinger("letter")
	check(a.trail.has("sting:letter"), "stinger by name")


func test_layers_follow_speed_and_suspicion() -> void:
	var a := _audio()
	Events.quarter_entered.emit(Quarter.YELLOW)
	await _wait_track(a, "yellow")
	check(a.box.deck != null and a.box.deck.track == "yellow", "yellow plays")
	if a.box.deck == null:
		return
	_run(a, 4.0)
	near(a.box.deck.level("chase"), 0.0, 0.01, "calm")
	near(a.box.deck.level("speed"), 0.0, 0.01, "standing")
	a.box.speed = 7.4
	for i in 300:
		a.box.speed = 7.4
		a.box.advance(STEP)
	check(a.box.deck.level("speed") > 0.9, "sprint adds the fast layer")
	Game.suspicion.raise(Dye.RED)
	_run(a, 0.05)
	var early: float = a.box.deck.level("chase")
	_run(a, 2.0)
	check(early < 0.2 and a.box.deck.level("chase") > 0.95, "chase enters on the beat")
	Game.suspicion.reset()
	_run(a, 12.0)
	check(a.box.deck.level("chase") < 0.01, "and leaves")


func test_quarters_cross_fade() -> void:
	var a := _audio()
	Events.quarter_entered.emit(Quarter.YELLOW)
	await _wait_track(a, "yellow")
	Events.quarter_entered.emit(Quarter.BLUE)
	await _wait_track(a, "blue")
	eq(a.box.current(), "blue")
	eq(a.box.old.size(), 1, "the old quarter is still fading")
	_run(a, 6.0)
	eq(a.box.old.size(), 0, "then it is gone")
	near(a.air.level("harbour"), 1.0, 0.01, "harbour air")
	near(a.air.level("market"), 0.0, 0.01, "market air left behind")
	a.music("purple_room")
	await _wait_track(a, "purple_room")
	eq(a.box.current(), "purple_room", "asked-for track wins over the quarter")
	Events.quarter_entered.emit(Quarter.RED)
	eq(a.box.current(), "purple_room", "and is kept")
	a.music("")
	_run(a, 4.0)
	eq(a.box.current(), "", "silence")


## The complete and failure cues play on the Music bus, so only the score under them may dip.
func test_stinger_dips_score_not_itself() -> void:
	var a := _audio()
	a.music("yellow")
	await _wait_track(a, "yellow")
	_run(a, 3.0)
	var bus := AudioServer.get_bus_index("Music")
	var before := AudioServer.get_bus_volume_db(bus)
	a.stinger("complete")
	_run(a, 1.0)
	near(AudioServer.get_bus_volume_db(bus), before, 0.1, "bus untouched")
	near(a.box.deck.trim_db, -14.0, 0.1, "score dips")
	_run(a, 7.0)
	near(a.box.deck.trim_db, 0.0, 0.1, "score returns")


## Stems must still be together, and gapless, after the loop comes round.
func test_stems_loop_together() -> void:
	var info: Dictionary = AudioManifest.MUSIC["green"]
	var both := AudioStreamSynchronized.new()
	both.stream_count = 2
	for i in 2:
		var s := load(MusicDeck.paths("green")[info.stems.find(["rhythm", "speed"][i])]) as AudioStreamOggVorbis
		s.loop = true
		both.set_sync_stream(i, s)
	var rate := AudioServer.get_mix_rate()
	var length := float(info.samples) / 44100.0
	var pb := both.instantiate_playback()
	pb.start(length - 1.0)
	var got := pb.mix_audio(1.0, int(rate * 3.0))
	var ref := both.instantiate_playback()
	ref.start(0.0)
	var head := ref.mix_audio(1.0, int(rate * 2.0))
	# best alignment of the audio after the loop point with the start of the track
	var best := 0
	var score := -1.0
	for lag in range(-200, 201):
		var sum := 0.0
		for k in range(0, 40000, 7):
			sum += got[int(rate) + lag + 2000 + k].x * head[2000 + k].x
		if sum > score:
			score = sum
			best = lag
	var self_score := 0.0
	for k in range(0, 40000, 7):
		self_score += head[2000 + k].x * head[2000 + k].x
	check(absi(best) < 100, "loop comes round on time (%d samples)" % best)
	check(score > self_score * 0.9, "both stems line up after the loop: %.2f" % (score / maxf(self_score, 0.0001)))


func test_finale_joins() -> void:
	var a := _audio()
	a.music("finale")
	await _wait_track(a, "finale")
	a.finale_join(Quarter.GREEN)
	_run(a, 8.0)
	near(a.box.deck.level("green"), 1.0, 0.01, "green joined")
	near(a.box.deck.level("red"), 0.0, 0.01, "red has not")


func test_coat_cues() -> void:
	var a := _audio()
	var p := FakePlayer.new()
	add_child(p)
	var before: Variant = Game.player
	Game.player = p
	p.coat.touch(Dye.RED)
	_run(a, 0.2)
	eq(a.coat.beats, 0, "fresh dye is quiet")
	p.coat.wet_left = 1.5
	_run(a, 0.1)
	check(a.coat.warned, "drying is announced")
	p.coat.wet_left = 0.0
	p.coat.dye_left = CoatState.DYE_TIME * 0.05
	_run(a, 4.0)
	check(a.coat.beats >= 4 and a.coat.beats <= 9, "heartbeat of drops: %d" % a.coat.beats)
	p.velocity = Vector3(9, 0, 0)
	p.hop()
	Events.player_state.emit(&"slide")
	_run(a, 1.0)
	check(a.pool.loop_level("slide") > 0.5, "sliding sounds")
	Events.player_state.emit(&"ground")
	_run(a, 1.0)
	near(a.pool.loop_level("slide"), 0.0, 0.01, "and stops")
	Game.player = before


func test_voices_fit_the_line() -> void:
	eq(VoiceCast.take_for("Good morning", "talk"), 1)
	eq(VoiceCast.take_for("They say a man in a red coat was seen on the roof of the glasshouse", "talk"), 6)
	eq(VoiceCast.of_name("Oda"), "oda")
	var w := Node3D.new()
	add_child(w)
	w.add_to_group(&"warden")
	eq(VoiceCast.of_node(w), "warden")
	check(VoiceCast.of_node(self) in VoiceCast.FOLK, "everyone else is a neighbour")


func test_alone() -> void:
	var a := _audio()
	a.play_ui("move")
	a.play("coins", Vector3.ZERO)
	a.loop("vat", "dyes_loop", 0.6, Vector3.ZERO)
	a.set_place("dome")
	_run(a, 4.0)
	check(a.pool.loop_level("vat") > 0.5, "named loop")
	near(a.air.level("dome"), 1.0, 0.01, "dome air")
	a.loop("vat", "dyes_loop", 0.0)
	_run(a, 1.0)
	near(a.pool.loop_level("vat"), 0.0, 0.01, "loop ends")
	get_tree().paused = true
	_run(a, 0.5)
	get_tree().paused = false
	check(true)
