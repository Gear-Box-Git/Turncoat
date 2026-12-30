extends TestCase
## Every sound the manifest names is there, loads, matches its siblings and stays under full scale.


func _peak(s: AudioStream, from: float, seconds: float) -> float:
	var pb := s.instantiate_playback()
	pb.start(from)
	var top := 0.0
	for v: Vector2 in pb.mix_audio(1.0, int(seconds * AudioServer.get_mix_rate())):
		top = maxf(top, maxf(absf(v.x), absf(v.y)))
	pb.stop()
	return top


func test_effects_load_and_do_not_clip() -> void:
	var made := 0
	for sound: String in AudioManifest.SOUNDS:
		var n: int = AudioManifest.SOUNDS[sound]
		for i in maxi(1, n):
			var path := SoundPool._path(sound, i + 1)
			if not ResourceLoader.exists(path):
				check(false, "missing " + path)
				continue
			var s := load(path) as AudioStreamOggVorbis
			check(s != null and s.get_length() > 0.02, "loads " + path)
			if s and i < 2 and s.get_length() < 4.0:
				var top := _peak(s, 0.0, s.get_length())
				check(top < 1.0, "%s peaks at %.2f" % [path, top])
				check(top > 0.02, "%s is silent (%.3f)" % [path, top])
			made += 1
	check(made > 350, "%d sounds" % made)


func test_stems_match() -> void:
	for track: String in AudioManifest.MUSIC:
		var info: Dictionary = AudioManifest.MUSIC[track]
		var want := float(info.samples) / 44100.0
		for p in MusicDeck.paths(track):
			var s := load(p) as AudioStreamOggVorbis
			check(s != null, "loads " + p)
			if s:
				near(s.get_length(), want, 0.0005, p + " length")
				check(_peak(s, want * 0.4, 0.5) < 1.0, p + " clips")
		if info.loop:
			var bars: float = want / (float(info.beat) * float(info.beats))
			near(bars, roundf(bars), 0.001, track + " is a whole number of bars")


func test_every_quarter_has_its_layers() -> void:
	for q in MusicBox.QUARTER_TRACKS:
		var info: Dictionary = AudioManifest.MUSIC.get(q, {})
		for s in ["bed", "rhythm", "lead", "speed", "suspicion", "chase"]:
			check(info.get("stems", []).has(s), "%s has %s" % [q, s])
		check(float(info.samples) / 44100.0 >= 90.0, q + " lasts 90 s")
		check(info.loop, q + " loops")
	for t in ["title", "hub", "purple_room", "rain_escape", "finale", "credits"]:
		check(AudioManifest.MUSIC.has(t), "track " + t)


func test_every_surface_has_steps() -> void:
	for s in ["stone", "tile", "wood", "cloth", "earth", "metal", "grass", "water"]:
		eq(AudioManifest.SOUNDS.get("sfx/step_%s_walk" % s), 5, s + " walk")
		eq(AudioManifest.SOUNDS.get("sfx/step_%s_run" % s), 5, s + " run")
		check(AudioManifest.SOUNDS.has("sfx/land_" + s), s + " landing")


func test_total_size() -> void:
	var total := 0
	for sound: String in AudioManifest.SOUNDS:
		for i in maxi(1, AudioManifest.SOUNDS[sound]):
			total += FileAccess.get_file_as_bytes(SoundPool._path(sound, i + 1)).size() if FileAccess.file_exists(SoundPool._path(sound, i + 1)) else 0
	for t: String in AudioManifest.MUSIC:
		for p in MusicDeck.paths(t):
			total += FileAccess.get_file_as_bytes(p).size() if FileAccess.file_exists(p) else 0
	check(total > 1000000 and total < 60 * 1000 * 1000, "%.1f MB" % (total / 1e6))
