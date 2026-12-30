class_name SoundPool
extends Node
## Pooled one-shots and named loops. Sounds are named by their path under assets/audio.

const ROOT := "res://assets/audio/"
const SHORT := 1.5 ## seconds up to which a sound is unpacked
const IDLE := 60.0 ## seconds a faded loop waits to be wanted again; starting one costs a decoder
const BATCH := 12 ## sounds unpacked in one go
const VOICES_3D := 28
const VOICES_2D := 10
## metres at which a sound is at its own level, and where it stops
const REACH := {
	"sfx/step": [2.2, 22.0], "voice": [5.0, 32.0], "whisper": [3.2, 16.0], "shout": [16.0, 95.0], "sfx/noon_bell": [60.0, 600.0],
	"sfx/courts_bell": [30.0, 300.0], "sfx/gull": [18.0, 140.0], "sfx/drip": [2.0, 12.0],
	"feet": [3.4, 26.0], "boots": [3.6, 36.0], "bucket": [8.0, 50.0], "look": [7.0, 40.0], "sfx/gust": [30.0, 120.0], "sfx/goose_honk": [22.0, 110.0], "sfx/flag_hoist": [12.0, 70.0], "crane": [14.0, 80.0], "loop": [5.0, 45.0], "paper": [13.0, 90.0],
	"sfx/bee": [1.8, 14.0], "sfx/galley": [3.0, 26.0], "sfx/helmet": [5.0, 40.0], "sfx/sweep": [2.6, 18.0], "sfx/fold": [3.0, 18.0], "sfx/pat": [2.2, 14.0],
	"call": [9.0, 50.0], "square": [30.0, 120.0], "sfx/square": [24.0, 90.0], "": [6.0, 60.0],
}
## Physics layer of the echo area for each bus with placed sounds. In Godot 4.7.2 a sound inside a
## reverb area reaches its own bus only if that area names the bus, so every bus has an area.
const ECHO := {&"Sfx": 1 << 19, &"Voice": 1 << 20, &"Speech": 1 << 21, &"Ambience": 1 << 22}

var _cache: Dictionary = {}
var _last: Dictionary = {}
var _packed: PackedStringArray = [] ## loaded, short and still to be unpacked
var _task := -1 ## the worker that unpacks
var _unpacked: Dictionary = {} ## what it has made; touched by one side at a time
var _leaving := false
var _near: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _loops: Dictionary = {} ## id: {node, gain, to, rate}
var _queue: PackedStringArray = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	for i in VOICES_3D:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_filter_cutoff_hz = 9000.0
		p.attenuation_filter_db = -14.0
		p.max_db = 3.0
		p.panning_strength = 0.8
		add_child(p)
		_near.append(p)
	for i in VOICES_2D:
		var q := AudioStreamPlayer.new()
		add_child(q)
		_flat.append(q)
	for s: String in AudioManifest.SOUNDS:
		if not s.begins_with("music/") and not s.begins_with("amb/"):
			for i in maxi(1, AudioManifest.SOUNDS[s]):
				_queue.append(_path(s, i + 1))


func _exit_tree() -> void:
	_leaving = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Load a few files a frame so that the first step on a new surface never hitches.
## Every start of an Ogg sets up a new decoder, which takes half a millisecond, so the short
## ones, steps above all, are unpacked by a worker. Until then the packed one is played.
func warm_up(count: int) -> void:
	while count > 0 and not _queue.is_empty():
		var path := _queue[_queue.size() - 1]
		var s := _stream(path)
		_queue.remove_at(_queue.size() - 1)
		if s is AudioStreamOggVorbis and s.get_length() <= SHORT and not path.contains("_loop"):
			_packed.append(path)
		count -= 1
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_cache.merge(_unpacked, true)
		_unpacked = {}
	if _task < 0 and (_packed.size() >= BATCH or _queue.is_empty() and not _packed.is_empty()):
		var some := {}
		for path in _packed.slice(0, BATCH):
			some[path] = _cache[path]
		_packed = _packed.slice(BATCH)
		_task = WorkerThreadPool.add_task(_unpack_all.bind(some, AudioServer.get_mix_rate()), false, "Unpack short sounds")


## Everything short is ready to be played for next to nothing.
func is_warm() -> bool:
	return _queue.is_empty() and _packed.is_empty() and _task < 0


func _unpack_all(some: Dictionary, rate: float) -> void:
	for path: String in some:
		if _leaving:
			return
		var w := unpack(some[path], rate)
		if w:
			w.resource_name = path
			_unpacked[path] = w


## A mono Ogg as plain samples. `rate` is that of the mixer, which the decoder already speaks.
static func unpack(s: AudioStreamOggVorbis, rate: float) -> AudioStreamWAV:
	var p := s.instantiate_playback()
	p.start()
	var got := p.mix_audio(1.0, ceili(s.get_length() * rate))
	p.stop()
	if got.is_empty():
		return null
	var bytes := PackedByteArray()
	bytes.resize(got.size() * 2)
	for i in got.size():
		bytes.encode_s16(i * 2, int(clampf(got[i].x, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = roundi(rate)
	w.data = bytes
	return w


## Full name for a short one: "roll" -> "sfx/roll". Empty if there is no such sound.
static func resolve(sound: String) -> String:
	for prefix: String in ["", "sfx/", "ui/", "voice/", "music/"]:
		if AudioManifest.SOUNDS.has(prefix + sound):
			return prefix + sound
	return ""


func pick(sound: String, index := -1) -> AudioStream:
	var full := resolve(sound)
	if full == "":
		push_warning("Audio: no sound called " + sound)
		return null
	var n: int = AudioManifest.SOUNDS[full]
	var i := index
	if i < 0:
		i = rng.randi_range(1, maxi(1, n))
		if n > 1 and i == _last.get(full, 0):
			i = i % n + 1
		_last[full] = i
	return _stream(_path(full, clampi(i, 1, maxi(1, n))))


## Silence, for runs that nobody listens to. Only to save time: the mixer crash that
## it once hid is dealt with in audio_director.gd, wait_for_mixer().
static var muted := false


func at(sound: String, pos: Vector3, db := 0.0, pitch := 1.0, bus: StringName = &"Sfx", index := -1, reach := "") -> AudioStreamPlayer3D:
	if muted:
		return null
	var s := pick(sound, index)
	if s == null:
		return null
	var p := _free_3d()
	var r: Array = _reach(resolve(sound) if reach == "" else reach)
	p.stream = s
	p.bus = bus
	p.area_mask = ECHO[bus]
	p.unit_size = r[0]
	p.max_distance = r[1]
	p.volume_db = db + rng.randf_range(-1.2, 1.2)
	p.pitch_scale = pitch * rng.randf_range(0.96, 1.04)
	p.global_position = pos
	p.play()
	return p


func flat(sound: String, db := 0.0, pitch := 1.0, bus: StringName = &"Sfx", index := -1, vary := true) -> AudioStreamPlayer:
	if muted:
		return null
	var s := pick(sound, index)
	if s == null:
		return null
	var p: AudioStreamPlayer = _flat[0]
	for q in _flat:
		if not q.playing:
			p = q
			break
		if q.get_playback_position() > p.get_playback_position():
			p = q
	p.stream = s
	p.bus = bus
	p.volume_db = db
	p.pitch_scale = pitch * (rng.randf_range(0.97, 1.03) if vary else 1.0)
	p.process_mode = Node.PROCESS_MODE_ALWAYS if resolve(sound).begins_with("ui/") or resolve(sound).begins_with("music/") else Node.PROCESS_MODE_INHERIT
	p.play()
	return p


## A named loop. Call every frame or once; level 0 fades it out and frees it.
func loop(id: String, sound: String, level: float, pos: Variant = null, pitch := 1.0, bus: StringName = &"Sfx", seconds := 0.25, reach := "loop") -> void:
	if muted:
		return
	if _loops.has(id) and _loops[id].idle > 0.0 and level > 0.001:
		if _loops[id].sound == sound:
			_loops[id].idle = 0.0
			_loops[id].node.set("stream_paused", false)
		else:
			_loops[id].node.queue_free()
			_loops.erase(id)
	if not _loops.has(id):
		if level <= 0.001:
			return
		var s := pick(sound)
		if s == null:
			return
		s = s.duplicate()
		(s as AudioStreamOggVorbis).loop = true
		var node: Node
		if pos is Vector3:
			var p := AudioStreamPlayer3D.new()
			p.area_mask = ECHO[bus]
			p.unit_size = REACH[reach][0]
			p.max_distance = REACH[reach][1]
			if reach != "loop": # meant to be followed: distance dulls it less
				p.attenuation_filter_cutoff_hz = 9000.0
				p.attenuation_filter_db = -8.0
			node = p
		else:
			node = AudioStreamPlayer.new()
		node.set("stream", s)
		node.set("bus", bus)
		node.set("volume_db", -60.0)
		add_child(node)
		if pos is Vector3:
			(node as AudioStreamPlayer3D).global_position = pos
		node.call("play", rng.randf_range(0.0, s.get_length() * 0.9))
		_loops[id] = {"node": node, "gain": 0.0, "sound": sound, "idle": 0.0}
	var l: Dictionary = _loops[id]
	l.to = level
	l.rate = 1.0 / maxf(seconds, 0.01)
	l.node.set("pitch_scale", pitch)
	if pos is Vector3 and l.node is AudioStreamPlayer3D:
		(l.node as AudioStreamPlayer3D).global_position = pos


func loop_level(id: String) -> float:
	return _loops[id].gain if _loops.has(id) else 0.0


func advance(dt: float) -> void:
	for id: String in _loops.keys():
		var l: Dictionary = _loops[id]
		if l.idle > 0.0:
			l.idle += dt
			if l.idle > IDLE:
				l.node.queue_free()
				_loops.erase(id)
			continue
		l.gain = move_toward(l.gain, l.to, dt * l.rate)
		l.node.set("volume_db", linear_to_db(maxf(l.gain, 0.001)))
		if l.gain <= 0.001 and l.to <= 0.001:
			l.gain = 0.0
			l.idle = 0.0001
			l.node.set("stream_paused", true)


func playing_count() -> int:
	var n := 0
	for p in _near:
		n += int(p.playing)
	for q in _flat:
		n += int(q.playing)
	return n


func _free_3d() -> AudioStreamPlayer3D:
	var best := _near[0]
	var score := -1.0
	for p in _near:
		if not p.playing:
			return p
		var s := p.get_playback_position() - (0.0 if p.bus not in [&"Voice", &"Speech"] else 5.0) # keep people talking
		if s > score:
			score = s
			best = p
	return best


func _reach(full: String) -> Array:
	var best := ""
	for k: String in REACH:
		if full.begins_with(k) and k.length() > best.length():
			best = k
	return REACH[best]


static func _path(full: String, i: int) -> String:
	var n: int = AudioManifest.SOUNDS[full]
	return ROOT + (full if n == 0 else "%s_%d" % [full, i]) + ".ogg"


func _stream(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]
