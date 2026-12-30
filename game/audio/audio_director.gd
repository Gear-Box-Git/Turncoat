extends Node
## Autoload "Audio": music, effects, voices and ambience. It listens to Events and needs nobody
## else: with no game running it still answers play_ui(), music() and stinger().

const BUSES: Array[StringName] = [&"Music", &"Sfx", &"Voice", &"Ambience", &"Reverb", &"Speech"] ## Speech last: the mixer goes from the last to the first
## settings key: buses it moves
const VOLUMES := {"vol_master": [&"Master"], "vol_music": [&"Music"], "vol_sfx": [&"Sfx", &"Ambience"], "vol_voice": [&"Voice"]}
## size, damping, wet for each place
const ROOF := 7.0 ## metres above the head at which a roof still keeps the rain off
const ROOMS := {"yellow": [0.35, 0.6, 0.20], "red": [0.65, 0.45, 0.32], "blue": [0.5, 0.65, 0.22], "green": [0.4, 0.7, 0.16],
	"attic": [0.25, 0.75, 0.14], "dome": [0.95, 0.3, 0.55]}
const UI_NAMES := {"accept": "confirm", "ok": "confirm", "select": "confirm", "no": "error", "cancel": "back", "change": "toggle",
	"focus": "move", "hover": "move", "open": "page", "close": "back", "dip": "soak", "done": "stamp", "finish": "stamp", "splash": "splash"}
## scene: [track, place, how loud the vats simmer]. A job sets its own.
const SCENES := {"res://ui/title.tscn": ["title", "none", 0.0], "res://hub/laundry.tscn": ["hub", "attic", 0.45]}
const SPEECH_DB := 5.0
## bus: how hard it gives way while a line that matters is spoken, as the ratio of a compressor
## that listens to Speech
const YIELDS := {&"Music": 1.7, &"Ambience": 1.7, &"Sfx": 1.35, &"Reverb": 1.5}
const QUICK := 8000 ## microseconds: frames shorter than this can overtake the mixer
const LAST_MIX := 500 ## milliseconds to wait for the mixer when the game ends
## mission_event ids that make a sound. Others are ignored.
const MISSION_STINGS := {&"job_complete": "complete", &"complete": "complete", &"job_failed": "failure", &"failed": "failure",
	&"letter_taken": "letter", &"letter_delivered": "letter", &"delivered": "letter"}

var box := MusicBox.new()
var pool := SoundPool.new()
var air := AmbienceMix.new()
var cast := VoiceCast.new()
var coat := CoatCues.new()
var jobs := JobCues.new()
var crowd := CrowdCues.new()
var danger := DangerCues.new()
var life := LifeCues.new()
var run := RunCues.new()
var trail: Array[String] = [] ## last few cues, for tests and the debug overlay
var _echo := Node3D.new()
var _said := {"text": "", "at": -9.0}
var _clock := 0.0
var _cool: Dictionary = {}
var _called: Dictionary = {} ## hint: when it was last sent
var _state: StringName = &""
var _settings: Node
var _game: Node
var _player: Node3D
var _paused := false
var _roof_in := 0.0
var _speed := 0.0
var _tick := 0
var _scene := 0 ## instance id
var _fountains: PackedVector3Array = []
var _city: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	pool.process_mode = Node.PROCESS_MODE_PAUSABLE
	for n: Node in [box, pool, air]:
		add_child(n)
	air.pool = pool
	cast.pool = pool
	coat.pool = pool
	jobs.pool = pool
	crowd.pool = pool
	danger.pool = pool
	life.pool = pool
	run.pool = pool
	run.box = box
	run.tripped.connect(box.trip)
	jobs.reads.connect(crowd.hush)
	get_tree().process_frame.connect(wait_for_mixer)
	get_tree().node_added.connect(_on_node_added)
	_make_echo_areas()
	_settings = get_node_or_null(^"/root/Settings")
	_game = get_node_or_null(^"/root/Game")
	if _settings:
		_settings.connect(&"changed", _on_setting)
	_run_notes()
	_apply_volumes()
	var ev := get_node_or_null(^"/root/Events")
	if ev:
		for s: String in ["coat_changed", "coat_expired", "change_witnessed", "suspicion_changed", "rumour_heard", "bark", "player_caught",
				"player_thrown_out", "player_fell", "player_state", "player_landed", "footstep", "cloth_touched", "line_cut", "cloth_marked",
				"quarter_entered", "objective_changed", "mission_event", "callout", "subtitle", "weather_changed", "checkpoint"]:
			if ev.has_signal(s):
				ev.connect(s, Callable(self, "_on_" + s))


## The mixer lets go of a stopped sound only in its next mix. Leaving sooner strands what was
## playing, and Godot reports "resources still in use at exit".
func _exit_tree() -> void:
	var sounding := false
	for p in find_children("*", "", true, false):
		if p is AudioStreamPlayer or p is AudioStreamPlayer3D:
			sounding = sounding or p.call("has_stream_playback")
			p.call("stop")
			p.set("stream", null)
	if sounding:
		_wait_for_mixes(2) # the first may have begun before the stop


## Blocks. Returns how many mixes began.
func _wait_for_mixes(count: int) -> int:
	var give_up := Time.get_ticks_msec() + LAST_MIX
	var seen := 0
	var last := AudioServer.get_time_since_last_mix()
	while seen < count and Time.get_ticks_msec() < give_up:
		OS.delay_msec(1)
		var now := AudioServer.get_time_since_last_mix()
		seen += int(now < last)
		last = now
	return seen


# --- public ----------------------------------------------------------------

## Interface sound by name: move, confirm, back, error, toggle, slider, page, pause, stamp, record...
func play_ui(sound: String) -> void:
	var n: String = UI_NAMES.get(sound, sound)
	if AudioManifest.SOUNDS.has("ui/" + n) or SoundPool.resolve(n) != "":
		_note("ui/" + n)
		pool.flat("ui/" + n if AudioManifest.SOUNDS.has("ui/" + n) else n, -2.0)


## Effect by name, at a place in the world or, without one, straight to the ears.
func play(sound: String, pos: Variant = null, db := 0.0, pitch := 1.0) -> void:
	_note(sound)
	if pos is Vector3:
		pool.at(sound, pos, db, pitch)
	else:
		pool.flat(sound, db, pitch)


## Named loop: call with level 0 to fade it out. Pass a position to place it.
func loop(id: String, sound: String, level: float, pos: Variant = null, pitch := 1.0) -> void:
	pool.loop(id, sound, level, pos, pitch)


## Track: title, hub, city (follows the quarter), purple_room, rain_escape, finale, credits,
## a quarter by name, or "" for silence.
func music(track: String, fade := MusicBox.CROSS) -> void:
	_note("music:" + track)
	box.play(track, fade)


## Short cue over a dipped score: complete, failure, letter, caught, checkpoint...
func stinger(cue: String, db := 0.0) -> void:
	if not AudioManifest.SOUNDS.has("music/sting_" + cue):
		push_warning("Audio: no stinger called " + cue)
		return
	_note("sting:" + cue)
	var p := pool.flat("music/sting_" + cue, db, 1.0, &"Music" if cue in ["complete", "failure"] else &"Sfx", -1, false)
	if p:
		box.duck(-14.0 if cue in ["complete", "failure"] else -5.0, minf(p.stream.get_length() * 0.7, 4.5))


## none, city, attic (the laundry), dome (sealed rooms). Sets ambience and echo.
func set_place(place: String) -> void:
	air.place = place
	_room(place if ROOMS.has(place) else MusicBox.QUARTER_TRACKS[clampi(box.quarter, 0, 3)])


## Finale: a quarter's instrument joins the tune. Quarter.YELLOW and so on.
func finale_join(quarter: int) -> void:
	var q: String = MusicBox.QUARTER_TRACKS[clampi(quarter, 0, 3)]
	if not box.joined.has(q):
		box.joined.append(q)


func finale_reset() -> void:
	box.joined.clear()


# --- every frame -----------------------------------------------------------

## Godot replaces a sound's bus volumes whenever they change and frees the old ones two
## frames later, trusting that no mix lasts that long. At thousands of frames a second one
## does: the mixer thread is still copying them, and the game crashes. The mixer holds this
## lock while it mixes, so taking it once a frame lets a mix that saw the old ones finish.
func wait_for_mixer() -> void:
	var now := Time.get_ticks_usec()
	if now - _tick < QUICK:
		AudioServer.lock()
		AudioServer.unlock()
	_tick = now


func _process(dt: float) -> void:
	_clock += dt
	_paused = get_tree().paused
	_follow_scene()
	_follow_player(dt)
	box.advance(dt)
	cast.advance(dt)
	pool.warm_up(3)
	if not _paused:
		pool.advance(dt)
	var cam := get_viewport().get_camera_3d()
	var ear := cam.global_position if cam else (_player.global_position if _player else Vector3.ZERO)
	_echo.global_position = ear
	air.advance(dt, ear)
	if not _paused:
		jobs.advance(dt, _player)
		crowd.advance(dt, ear, box.alarm)
		danger.advance(dt, crowd.city_folk(), box.alarm)
		_water(ear)
		life.advance(dt, ear, air.raining, air.wind, _still_picture())
	var i := AudioServer.get_bus_index(&"Music")
	var goal := _volume("vol_music") + (-7.0 if _paused else 0.0)
	AudioServer.set_bus_volume_db(i, move_toward(AudioServer.get_bus_volume_db(i), goal, dt * 30.0))
	var f := AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter
	f.cutoff_hz = lerpf(f.cutoff_hz, 900.0 if _paused else 20000.0, minf(1.0, dt * 6.0))


## Is there a roof over the player's head? Only asked while it rains.
func _look_up(dt: float) -> void:
	_roof_in -= dt
	if _roof_in > 0.0:
		return
	_roof_in = 0.15
	air.covered = false
	if air.raining and air.place == "city":
		var from := _player.global_position + Vector3.UP
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * ROOF, 1)
		air.covered = not _player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## The title and the laundry have music of their own, and nobody to ask for it.
func _follow_scene() -> void:
	var s := get_tree().current_scene
	if s == null or s.get_instance_id() == _scene:
		return
	_scene = s.get_instance_id()
	var v: Array = SCENES.get(s.scene_file_path, ["", "none", 0.0])
	if box.mode != v[0]:
		music(v[0]) # none for a job: the first quarter_entered starts the city
	set_place(v[1])
	pool.loop("room", "dyes_loop", v[2])


## Runs for every node that enters the tree, so it looks no further than it must.
func _on_node_added(n: Node) -> void:
	var s := n.get_script() as Script
	if s == null:
		return
	match s.get_global_name():
		&"MissionThing", &"SwingLoad":
			jobs.enter(n, s.get_global_name())
		&"Crowd":
			crowd.enter(n)
		&"Bucket":
			crowd.bucket.call_deferred(n)
		&"City":
			_city = n
			life.enter(n.get("layouts"))
			_fountains.clear()
			for l: Dictionary in n.get("layouts"):
				for p: Dictionary in l.get("props", []):
					if p.get("kind") == "fountain":
						_fountains.append(p.pos)
		&"Credits":
			var before := box.mode
			music("credits")
			n.tree_exited.connect(func() -> void:
				if is_inside_tree() and box.mode == "credits":
					music(before))


func _water(ear: Vector3) -> void:
	var there := is_instance_valid(_city) and _city.is_inside_tree()
	for i in _fountains.size():
		var on := there and _fountains[i].distance_to(ear) < 48.0
		pool.loop("fountain%d" % i, "fountain_loop", 0.9 if on else 0.0, _fountains[i] + Vector3.UP * 1.4)


func _follow_player(dt: float) -> void:
	var p: Variant = _game.get("player") if _game else null
	var now: Node3D = p if is_instance_valid(p) and p is Node3D and (p as Node3D).is_inside_tree() else null
	if not is_instance_valid(_player): # a freed player compares equal to none
		_player = null
	if now != _player:
		_player = now
		_state = &""
		run.follow(_player)
		if _player and _player.has_signal(&"jumped") and not _player.is_connected(&"jumped", _on_jumped):
			_player.connect(&"jumped", _on_jumped)
	if _game:
		var s: Object = _game.get("suspicion")
		if s:
			box.alarm = int(s.get("level"))
			box.notice = float(s.get("notice"))
	if _player == null or _paused:
		box.speed = move_toward(box.speed, 0.0, dt * 3.0)
		for id in ["air", "coat", "slide"]:
			pool.loop(id, "air_loop", 0.0)
		return
	run.advance(dt, _speed)
	var v := Vector3.ZERO
	if _player.get("velocity") is Vector3:
		v = _player.get("velocity")
	_speed = v.length()
	# rises in a second, holds through a landing or a corner
	box.speed = lerpf(box.speed, _speed, 1.0 - exp(-dt * (1.6 if _speed > box.speed else 0.45)))
	air.height = maxf(0.0, _player.global_position.y)
	_look_up(dt)
	var pos := _player.global_position
	pool.loop("air", "air_loop", smoothstep(6.0, 16.0, _speed) * 0.9, null, 0.85 + _speed * 0.025)
	pool.loop("coat", "coat_loop", smoothstep(4.5, 8.0, _speed) * 0.7, null, 0.8 + _speed * 0.03)
	pool.loop("slide", "banner_slide_loop" if _state == &"banner" else "slide_loop",
			clampf(_speed / 6.0, 0.0, 1.0) if _state in [&"banner", &"slide"] else 0.0, pos, 0.8 + _speed * 0.04, &"Sfx", 0.1)
	var c: Variant = _player.get("coat")
	if c is Object:
		coat.advance(dt, c, pos)


# --- Events ----------------------------------------------------------------

func _on_coat_changed(from: int, to: int, mixed: bool, pos: Vector3) -> void:
	if from == to: # a job showing the coat it starts with
		return
	if to == Dye.NONE:
		if not crowd.just_soaked():
			play("splash", pos, -4.0)
		return
	play("soak", pos)
	if _ready_again("change", 0.8):
		stinger("mix" if mixed else "change", -3.0)


func _on_coat_expired(_old: int) -> void:
	play("ui/expired")


func _on_change_witnessed(npc: Node3D, _dye: int) -> void:
	if is_instance_valid(npc) and npc.is_inside_tree():
		play("ui/danger", npc.global_position)
		if _ready_again("gasp", 3.0):
			crowd.gasp(npc.global_position)


func _on_suspicion_changed(from: int, to: int) -> void:
	box.alarm = to
	if to == 3:
		stinger("washed")
	elif to == 2 and from < 2 and _ready_again("wanted", 4.0): # seen, lost and seen again is one fright
		stinger("wanted")
	elif to == 1 and from == 0 and _ready_again("noticed", 15.0):
		stinger("noticed", -2.0)
	elif to == 0 and from >= 2 and _ready_again("hunt_lost", 4.0):
		stinger("hunt_lost", -1.0)


func _on_rumour_heard(npc: Node3D, _dye: int) -> void:
	if _ready_again("rumour", 0.45):
		cast.say(npc, "have you heard", "whisper", true)


func _on_bark(npc: Node3D, text: String, kind: String) -> void:
	_said = {"text": text, "at": _clock}
	_note("bark:" + kind)
	cast.say(npc, text, kind, kind != "talk" or box.alarm > 0 or box.notice > 0.15 or VoiceCast.of_node(npc) == "warden")


func _on_subtitle(speaker: String, text: String, seconds: float) -> void:
	# barks are subtitled too; one voice is enough
	if speaker != "" and not (_said.text == text and _clock - float(_said.at) < 1.0):
		_note("subtitle:" + VoiceCast.of_name(speaker))
		cast.narrate(speaker, text)
		if JobCues.aloud(text):
			crowd.hush(seconds)
		elif VoiceCast.of_name(speaker) == "mordant":
			crowd.stir()


func _on_player_caught() -> void:
	stinger("caught")
	if not crowd.here(): # otherwise the bucket itself is heard
		play("bucket_throw", _here())


func _on_player_thrown_out(pos: Vector3) -> void:
	play("door_close", pos)
	play("land_stone", pos, 0.0)


func _on_player_fell(pos: Vector3) -> void:
	pool.flat("voice/ilo_fall", 0.0, 1.0, &"Voice")
	play("sheet_wind", pos, 4.0)


func _on_player_state(state: StringName) -> void:
	var was := _state
	_state = state
	if state == was:
		return
	run.state(state, _speed)
	match state:
		&"roll": play("roll", _here())
		&"vault": play("vault", _here())
		&"mantle": play("mantle", _here())
		&"hang": play("grab", _here())
		&"climb", &"wallrun": play("climb", _here())
		&"bow": play("bow_rustle", _here())
		&"stumble": pool.flat("voice/ilo_land", 0.0, 1.0, &"Voice")
		&"swing":
			play("swing", _here())
			play("rope_creak", _here())
		&"banner":
			play("grab", _here())
			play("cloth_whoosh", _here())
		&"caught": play("cloth_whoosh", _here())


func _on_jumped(kind: StringName) -> void:
	run.jumped(kind)
	if kind == &"awning":
		play("awning_boing", _here())
		return
	play("jump", _here())
	if kind in [&"run", &"wall", &"swing"] and _ready_again("effort", 1.6):
		pool.flat("voice/ilo_jump", -5.0, 1.0, &"Voice")


func _on_player_landed(speed: float, surface: StringName) -> void:
	run.landed(speed)
	if speed < 2.5:
		return
	play("land_" + _surface(surface), _here(), lerpf(-12.0, 1.0, clampf(speed / 14.0, 0.0, 1.0)))
	if speed > 8.5 and _state != &"roll":
		pool.flat("voice/ilo_land", -4.0, 1.0, &"Voice")


func _on_footstep(pos: Vector3, surface: StringName, loud: float) -> void:
	var fast := loud > 0.4
	pool.at("step_%s_%s" % [_surface(surface), "run" if fast else "walk"], pos, lerpf(-7.0, 0.0, clampf(loud, 0.0, 1.0)) + 2.0 * run.flow() * float(fast))
	if air.raining and air.place == "city" and surface != &"water":
		pool.at("step_water_walk", pos, -9.0)
	if surface == &"tile" and fast and pool.rng.randf() < 0.03:
		pool.at("tile_clatter", pos, -10.0)


func _on_cloth_touched(cloth: Node3D, wet: bool) -> void:
	var id := cloth.get_instance_id() if is_instance_valid(cloth) else 0
	if _ready_again("cloth%d" % id, 0.35):
		if _speed > 3.0:
			run.link()
		play("wet_slap" if wet else "dry_flap", _place_of(cloth))


func _on_line_cut(cloth: Node3D) -> void:
	var pos := _place_of(cloth)
	play("line_cut", pos)
	get_tree().create_timer(0.22, false).timeout.connect(func() -> void: play("sheet_fall", pos))


func _on_cloth_marked(_cloth: Node3D, on: bool) -> void:
	play_ui("mark_on" if on else "mark_off")


func _on_quarter_entered(q: int) -> void:
	var first := box.quarter != q
	air.quarter = q
	if air.place == "none":
		air.place = "city"
	box.set_quarter(q)
	if box.mode == "":
		music(MusicBox.CITY)
	if air.place == "city":
		_room(MusicBox.QUARTER_TRACKS[clampi(q, 0, 3)])
	if first and box.mode == MusicBox.CITY and box.alarm < 2 and _ready_again("arrive%d" % q, 60.0):
		stinger("quarter_" + MusicBox.QUARTER_TRACKS[clampi(q, 0, 3)], -5.0)


func _on_objective_changed(_title: String, _text: String) -> void:
	if _ready_again("objective", 2.0):
		stinger("objective", -4.0)


func _on_mission_event(id: StringName, data: Dictionary) -> void:
	if id == &"ui":
		play_ui(str(data.get("sound", "")))
	elif id == &"sound":
		play(str(data.get("name", "")), data.get("pos"))
	elif MISSION_STINGS.has(id):
		stinger(MISSION_STINGS[id])
		if data.has("quarter"):
			finale_join(int(data.quarter))
			if box.mode == "finale":
				crowd.cheer(_here(), box.joined.size())


## A hint may be sent again and again to keep it up; it is announced once.
func _on_callout(node: Node3D, text: String, kind: String, _seconds: float) -> void:
	if text == "":
		return
	var key := "%d:%s" % [node.get_instance_id() if is_instance_valid(node) else 0, text]
	var fresh := _clock - float(_called.get(key, -99.0)) > 4.0
	if _called.size() > 60:
		_called.clear()
	_called[key] = _clock
	if fresh and _ready_again("callout", 0.5):
		play_ui("danger" if kind == "danger" else "callout")


func _on_weather_changed(raining: bool, wind: float) -> void:
	air.raining = raining
	air.wind = wind


func _on_checkpoint(_data: Dictionary) -> void:
	stinger("checkpoint", -4.0)


# --- plumbing --------------------------------------------------------------

func _make_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Voice" if b == &"Speech" else &"Master")
	var m := AudioServer.get_bus_index(&"Music")
	if AudioServer.get_bus_effect_count(m) == 0:
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(m, low)
		var keep := AudioEffectHardLimiter.new()
		keep.ceiling_db = -1.5
		AudioServer.add_bus_effect(m, keep)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Speech"), SPEECH_DB)
	for b: StringName in YIELDS:
		var bus := AudioServer.get_bus_index(b)
		if range(AudioServer.get_bus_effect_count(bus)).any(func(i: int) -> bool: return AudioServer.get_bus_effect(bus, i) is AudioEffectCompressor):
			continue
		var c := AudioEffectCompressor.new()
		c.sidechain = &"Speech"
		c.threshold = -28.0
		c.ratio = YIELDS[b]
		c.attack_us = 2000.0
		c.release_ms = 350.0
		AudioServer.add_bus_effect(bus, c)
	var r := AudioServer.get_bus_index(&"Reverb")
	if not AudioServer.get_bus_effect(r, 0) is AudioEffectReverb:
		var rev := AudioEffectReverb.new()
		rev.dry = 0.0
		rev.hipass = 0.12
		rev.predelay_msec = 25.0
		AudioServer.add_bus_effect(r, rev, 0)
	if AudioServer.get_bus_effect_count(0) == 0:
		var top := AudioEffectHardLimiter.new()
		top.ceiling_db = -0.8
		AudioServer.add_bus_effect(0, top)
	_room("yellow")


## Positional sounds feed the reverb bus through areas that travel with the ear, one for each bus.
func _make_echo_areas() -> void:
	var s := SphereShape3D.new()
	s.radius = 300.0
	for bus: StringName in SoundPool.ECHO:
		var a := Area3D.new()
		a.collision_layer = SoundPool.ECHO[bus]
		a.collision_mask = 0
		a.monitoring = false
		a.audio_bus_override = true
		a.audio_bus_name = bus
		a.reverb_bus_enabled = true
		a.reverb_bus_name = &"Reverb"
		a.reverb_bus_amount = 0.35
		a.reverb_bus_uniformity = 0.4
		var c := CollisionShape3D.new()
		c.shape = s
		a.add_child(c)
		_echo.add_child(a)
	add_child(_echo)


func _room(place: String) -> void:
	var r := AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Reverb"), 0) as AudioEffectReverb
	var v: Array = ROOMS[place]
	r.room_size = v[0]
	r.damping = v[1]
	r.wet = v[2]


func _on_setting(key: String) -> void:
	if VOLUMES.has(key):
		_apply_volumes()
	elif key == "run_notes":
		_run_notes()


func _run_notes() -> void:
	run.on = _settings == null or _settings.call("get_v", "run_notes") != false


func _apply_volumes() -> void:
	for key: String in VOLUMES:
		for b: StringName in VOLUMES[key]:
			var i := AudioServer.get_bus_index(b)
			AudioServer.set_bus_volume_db(i, _volume(key))
			AudioServer.set_bus_mute(i, _volume(key) < -55.0)


func _volume(key: String) -> float:
	var v: Variant = _settings.call("get_v", key) if _settings else null
	var x := float(v) if v != null else 0.9
	return linear_to_db(maxf(x * x, 0.0001)) if x < 0.999 else 0.0


## Reduced motion: loads and nets hang still.
func _still_picture() -> bool:
	var v: Variant = _settings.call("get_v", "shake") if _settings else null
	return v != null and float(v) < 0.05


func _surface(s: StringName) -> String:
	return String(s) if AudioManifest.SOUNDS.has("sfx/land_" + String(s)) else "stone"


func _here() -> Vector3:
	return _player.global_position if _player else Vector3.ZERO


func _place_of(n: Node3D) -> Vector3:
	return n.global_position if is_instance_valid(n) and n.is_inside_tree() else _here()


## True at most once per `gap` seconds for each key.
func _ready_again(key: String, gap: float) -> bool:
	if _clock - float(_cool.get(key, -999.0)) < gap:
		return false
	_cool[key] = _clock
	return true


func _note(what: String) -> void:
	trail.append(what)
	if trail.size() > 40:
		trail.pop_front()
