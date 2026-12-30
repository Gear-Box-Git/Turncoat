class_name MusicBox
extends Node
## Chooses the track, cross-fades between tracks on the bar, and sets the layers.

const QUARTER_TRACKS: Array[String] = ["yellow", "red", "blue", "green"]
const CITY := "city" ## follow the quarter the player is in
const CROSS := 2.6

var mode := "" ## what was asked for: a track name, CITY or ""
var quarter := 0
var speed := 0.0 ## player, m/s, smoothed
var alarm := 0 ## Suspicion.Level
var notice := 0.0
var joined: Array[String] = [] ## finale: quarters that have come into the square
var deck: MusicDeck
var old: Array[MusicDeck] = []
var _loading := ""
var _streams: Dictionary = {} ## track: Array of streams
var _place: Dictionary = {} ## track: where it was left, so returning does not restart it
var _still := 0.0
var _duck := 0.0 ## dB, negative
var _trim := 0.0
var _duck_left := 0.0
var _tripped := 0.0


func play(track: String, fade := CROSS) -> void:
	mode = track
	_switch(_track_for(track), fade)


func set_quarter(q: int) -> void:
	quarter = q
	if mode == CITY:
		_switch(_track_for(CITY), CROSS)


func current() -> String:
	return _loading if _loading != "" else (deck.track if deck else "")


## Dip the music under something that has to be heard.
func duck(db: float, seconds: float) -> void:
	if _duck_left <= 0.0 or db <= _duck:
		_duck = db
	_duck_left = maxf(_duck_left, seconds)


## Ilo has stumbled: the running layer goes at once and has to be earned again.
func trip() -> void:
	_tripped = 1.6
	speed = 0.0
	duck(-4.0, 0.35)


func layers() -> Dictionary:
	var run := smoothstep(3.0, 6.6, speed) if _tripped <= 0.0 else 0.0
	var hunted := alarm >= 2
	var out := {
		"bed": 0.8 if hunted else 1.0,
		"rhythm": 0.35 if _still > 5.0 and not hunted else (0.75 if hunted else 1.0),
		"lead": 0.55 if hunted else (0.8 if alarm == 1 else 1.0),
		"speed": run * (0.75 if hunted else 1.0),
		"suspicion": 0.8 if hunted else (0.55 + 0.45 * notice if alarm == 1 else 0.0),
		"chase": 1.0 if hunted else 0.0,
		"": 1.0,
	}
	for q in QUARTER_TRACKS:
		out[q] = 1.0 if joined.has(q) else 0.0
	return out


func advance(dt: float) -> void:
	_still = _still + dt if speed < 0.4 else 0.0
	_duck_left -= dt
	_tripped -= dt
	_trim = move_toward(_trim, _duck if _duck_left > 0.0 else 0.0, dt * (60.0 if _duck_left > 0.0 else 9.0))
	for d: MusicDeck in old + ([deck] if deck else []):
		d.trim_db = _trim
	if deck:
		var l := layers()
		for s in deck.stems:
			var up: bool = float(l.get(s, 1.0)) > deck.level(s)
			var t := {"chase": 0.5, "suspicion": 1.2, "speed": 1.0}.get(s, 2.0) as float
			deck.want(s, l.get(s, 1.0), t if up else t * 2.5)
		if _tripped > 0.0:
			deck.drop("speed", 0.3)
		deck.advance(dt)
	if _loading != "" and _ready_to_open(_loading):
		_open(_loading)
	for d: MusicDeck in old.duplicate():
		d.advance(dt)
		if d.gain <= 0.001:
			_place[d.track] = floorf(d.clock / (d.bar * 8.0)) * d.bar * 8.0
			old.erase(d)
			d.stop()
			d.queue_free()


func _track_for(track: String) -> String:
	return QUARTER_TRACKS[clampi(quarter, 0, 3)] if track == CITY else track


func _switch(track: String, fade: float) -> void:
	if track == current():
		return
	_loading = ""
	if track == "" or not AudioManifest.MUSIC.has(track):
		if track != "":
			push_warning("Audio: no track called " + track)
		_retire(fade)
		return
	_loading = track
	if not _streams.has(track):
		for p in MusicDeck.paths(track):
			ResourceLoader.load_threaded_request(p)


func _ready_to_open(track: String) -> bool:
	if not _streams.has(track):
		for p in MusicDeck.paths(track):
			if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
		var got := []
		for p in MusicDeck.paths(track):
			var s := ResourceLoader.load_threaded_get(p) as AudioStream
			if s == null:
				push_warning("Audio: cannot load " + p)
				_loading = ""
				return false
			got.append(s)
		_streams[track] = got
	return true


func _open(track: String) -> void:
	# leave on a bar line of whatever is playing
	if deck and not deck.ended and not deck.on_bar and deck.gain > 0.05:
		return
	_loading = ""
	var first := deck == null
	_retire(CROSS)
	deck = MusicDeck.new()
	add_child(deck)
	deck.open(track, _streams[track])
	deck.preset(layers())
	deck.gain = 1.0 if first else 0.0
	deck.fade_deck(1.0, CROSS * 0.8)
	deck.start(_place.get(track, 0.0) if AudioManifest.MUSIC[track].loop else 0.0)


func _retire(fade: float) -> void:
	if deck:
		deck.fade_deck(0.0, fade)
		old.append(deck)
		deck = null
