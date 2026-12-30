class_name MusicDeck
extends AudioStreamPlayer
## One track: all its stems running sample-locked, each with its own level.

const SILENT := -60.0

var track := ""
var stems: PackedStringArray = []
var bar := 2.0 ## seconds
var beat := 0.5
var length := 1.0
var clock := 0.0 ## position in the loop, seconds
var gain := 0.0 ## whole deck, 0..1, for cross-fades
var gain_to := 0.0
var gain_time := 1.0
var trim_db := 0.0 ## set by MusicBox when something speaks over the score
var ended := false
var on_bar := false ## the last frame crossed a bar line
var _sync: AudioStreamSynchronized
var _now: Dictionary = {} ## stem: level heard, 0..1
var _goal: Dictionary = {} ## stem: level being faded to
var _want: Dictionary = {} ## stem: level asked for, taken up on the next beat or bar
var _rate: Dictionary = {}
var _free_clock := false


static func paths(name_: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for s: String in AudioManifest.MUSIC.get(name_, {}).get("stems", []):
		out.append("res://assets/audio/music/%s.ogg" % (name_ if s == "" else name_ + "_" + s))
	return out


func open(name_: String, streams: Array) -> void:
	track = name_
	var info: Dictionary = AudioManifest.MUSIC[name_]
	stems = PackedStringArray(info.stems)
	beat = info.beat
	bar = beat * float(info.beats)
	length = float(info.samples) / 44100.0
	_sync = AudioStreamSynchronized.new()
	_sync.stream_count = streams.size()
	for i in streams.size():
		var s := streams[i] as AudioStreamOggVorbis
		s.loop = info.loop
		_sync.set_sync_stream(i, s)
		_now[stems[i]] = 0.0
		_goal[stems[i]] = 0.0
		_want[stems[i]] = 0.0
		_sync.set_sync_stream_volume(i, SILENT)
	stream = _sync
	bus = &"Music"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_free_clock = DisplayServer.get_name() == "headless"


## Levels before the first note, so a track starts already in the right shape.
func preset(levels: Dictionary) -> void:
	for s: String in stems:
		_want[s] = float(levels.get(s, 1.0))
		_goal[s] = _want[s]
		_now[s] = _want[s]
	_push()


func start(at := 0.0) -> void:
	clock = fposmod(at, length)
	ended = false
	volume_db = linear_to_db(maxf(gain, 0.001))
	play(clock)


## Ask for a stem level; it is taken up on the beat grid. `seconds` is the time for a full fade.
func want(stem: String, level: float, seconds: float) -> void:
	if _want.has(stem):
		_want[stem] = level
		_rate[stem] = 1.0 / maxf(seconds, 0.01)


## Fade a stem out now, without waiting for the bar.
func drop(stem: String, seconds: float) -> void:
	if _want.has(stem):
		_want[stem] = 0.0
		_goal[stem] = 0.0
		_rate[stem] = 1.0 / maxf(seconds, 0.01)


func level(stem: String) -> float:
	return _now.get(stem, 0.0)


func fade_deck(to: float, seconds: float) -> void:
	gain_to = to
	gain_time = maxf(seconds, 0.01)


## True in the frame that crosses a multiple of `unit` seconds.
func crossed(unit: float, dt: float) -> bool:
	return int(floorf((clock + dt) / unit + 0.0001)) != int(floorf(clock / unit + 0.0001))


func advance(dt: float) -> void:
	if ended:
		return
	on_bar = crossed(bar, dt)
	var on_beat := crossed(beat, dt)
	for s: String in stems:
		# the chase cannot wait for a bar; colour changes can
		if on_bar or (on_beat and (s == "chase" or s == "suspicion")):
			_goal[s] = _want[s]
		_now[s] = move_toward(_now[s], _goal[s], dt * float(_rate.get(s, 0.5)))
	_push()
	gain = move_toward(gain, gain_to, dt / gain_time)
	volume_db = linear_to_db(maxf(sin(gain * PI * 0.5), 0.001)) + trim_db
	clock += dt
	if clock >= length:
		if AudioManifest.MUSIC[track].loop:
			clock -= length
		else:
			ended = true
	if not _free_clock and playing and not stream_paused:
		var real := fposmod(get_playback_position() + AudioServer.get_time_since_last_mix(), length)
		if absf(wrapf(real - clock, -length * 0.5, length * 0.5)) > 0.04:
			clock = real


func _push() -> void:
	for i in stems.size():
		var v: float = _now[stems[i]]
		_sync.set_sync_stream_volume(i, linear_to_db(v) if v > 0.001 else SILENT)
