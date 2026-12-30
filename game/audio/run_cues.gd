class_name RunCues
extends RefCounted
## A clean run as music. Every move that carries on plucks a note of the chord the music is on,
## higher each time and on its beat; a landing closes the phrase on a low one; a stumble stops the
## string dead. A player with a `chain` says what counts; for any other, this counts the
## player's signals itself.

signal tripped ## a chain of two or more broke on a stumble

const PATIENCE := 0.7 ## seconds under SLOW that end a chain
const SLOW := 2.0 ## m/s
const LAPSE := 4.0 ## seconds without a new link that end it even at a run
const FULL := 8 ## links that make a full flow
const GAP := 0.14 ## seconds between notes
const FIRST := 62 ## midi: about where a phrase begins
const TOP := 84
## A reward, not a habit: notes fade over one long chain and over an evening of running, and
## come back with rest.
const CHAIN_FADE := [10.0, 28.0, -9.0] ## links from, to, dB
const LONG_FADE := [40.0, 240.0, -8.0] ## notes not yet rested off, from, to, dB
const REST := 0.25 ## notes forgotten a second
const LINKS: Array[StringName] = [&"roll", &"vault", &"mantle", &"slide", &"banner", &"swing", &"wallrun"] ## states
const BREAKS: Array[StringName] = [&"stumble", &"caught", &"fallen"]
const LEAPS: Array[StringName] = [&"jump", &"wall", &"awning"] ## links the chain counts on landing; their note was at take-off
const FEET: Array[StringName] = [&"ground", &"bow", &"cut", &"balance", &"hang"] ## where slowness counts; a swing is slow at its ends

const TIMED := 86 ## midi of the lower of the two notes that mark a well-timed move

var pool: SoundPool
var box: MusicBox
var links := 0 ## in the chain now
var best := 0
var notes: Array[int] = [] ## of this chain, midi, for tests
var on := true ## the setting "Notes while running"
var tired := 0.0 ## notes heard lately
var chain: Object ## the player's own, or null
var _who: Object ## the player followed
var _leapt := -1 ## links when the last take-off had its note
var _state: StringName = &""
var _last := -1 ## midi of the note before
var _up := 1
var _slow := 0.0
var _since := 0.0
var _quiet := 0.0
var _due: Array[Array] = [] ## [seconds to go, sample, index, dB, pitch]


## 0 standing about, 1 in full flow.
func flow() -> float:
	if is_instance_valid(chain):
		return chain.get("level")
	return clampf(links / float(FULL), 0.0, 1.0)


## Call for every new player, and with null when there is none.
func follow(player: Object) -> void:
	if is_instance_valid(chain) and chain.is_connected(&"changed", _on_chain):
		chain.disconnect(&"changed", _on_chain)
	if is_instance_valid(_who) and _who.has_signal(&"timed") and _who.is_connected(&"timed", _on_timed):
		_who.disconnect(&"timed", _on_timed)
	_who = player
	if _who and _who.has_signal(&"timed"):
		_who.connect(&"timed", _on_timed)
	_end()
	_due.clear()
	var c: Variant = player.get("chain") if player else null
	chain = c if c is Object and c.has_signal(&"changed") else null
	if chain:
		chain.connect(&"changed", _on_chain)
		links = chain.get("links")


func _on_chain(count: int, why: StringName) -> void:
	if count <= 0:
		if why in BREAKS:
			_trip()
		else:
			_end()
		return
	links = count
	best = maxi(best, links)
	if not why in LEAPS and why != &"timed": # that has a sound of its own
		_sing()


## A line let go or a fall rolled out at the best moment. It teaches, so it is heard at once, off the
## beat, and with the notes turned off as well; only its pitch bends to the chord.
func _on_timed(_kind: StringName) -> void:
	var h := chord()
	var bend := 0
	if not h.is_empty():
		for k: int in [0, 1, -1, 2, -2, 3, -3]:
			if int(h[1]) & (1 << posmod(TIMED + k, 12)):
				bend = k
				break
	pool.flat("run_timed", -4.0, pow(2.0, bend / 12.0), &"Sfx", -1, false)


## dB the notes have given up by now.
func worn() -> float:
	return CHAIN_FADE[2] * smoothstep(CHAIN_FADE[0], CHAIN_FADE[1], links) + LONG_FADE[2] * smoothstep(LONG_FADE[0], LONG_FADE[1], tired)


func advance(dt: float, speed: float) -> void:
	tired = maxf(0.0, tired - REST * dt)
	_since += dt
	_quiet -= dt
	for d: Array in _due.duplicate():
		d[0] -= dt
		if d[0] <= 0.0:
			_due.erase(d)
			pool.flat(d[1], d[3], d[4], &"Music", d[2], false)
	if is_instance_valid(chain):
		return
	_slow = _slow + dt if speed < SLOW and _state in FEET else 0.0
	if links > 0 and (_slow > PATIENCE or _since > LAPSE):
		_end()


func state(s: StringName, speed: float) -> void:
	_state = s
	if is_instance_valid(chain):
		return
	if s in BREAKS:
		_trip()
	elif s in LINKS and speed > SLOW:
		link()


func jumped(kind: StringName) -> void:
	if not is_instance_valid(chain):
		if kind != &"stand":
			link()
	elif links >= 1 and links != _leapt: # hopping on the spot adds no links, so no more notes
		_leapt = links
		_sing()


func landed(speed: float) -> void:
	if on and speed > 4.5 and links >= 2:
		var h := chord()
		if h.is_empty():
			return
		var m := 36 + posmod(int(h[0]) - 36, 12)
		_pluck("run_low", m, 36, -7.0 + 4.0 * flow() + worn())


## One more move that carried on from the last. A player's own chain needs no telling.
func link() -> void:
	if is_instance_valid(chain):
		return
	_since = 0.0
	_slow = 0.0
	links += 1
	best = maxi(best, links)
	if links >= 2: # one hop is not a run
		_sing()


func _sing() -> void:
	if not on or _quiet > 0.0:
		return
	var h := chord()
	if h.is_empty():
		return
	_quiet = GAP
	_last = next_note(_last, int(h[1]))
	notes.append(_last)
	tired += 1.0
	_pluck("run_note", _last, 57, -8.0 + 5.0 * flow() + worn())


## [bass pitch class, notes as bits] of the music now, or empty when none is playing.
func chord() -> Array:
	if box == null or box.deck == null or box.deck.gain < 0.3:
		return []
	var list: Array = AudioManifest.MUSIC[box.deck.track].get("chords", [])
	var at := box.deck.clock / box.deck.beat
	for i in range(list.size() - 1, -1, -1):
		if float(list[i][0]) <= at + 0.05:
			return [list[i][1], list[i][2]]
	return []


## The next chord note up from `from`; past the top the tune turns and comes down again.
func next_note(from: int, bits: int) -> int:
	if from < 0:
		_up = 1
		from = FIRST - 1
	for k in 24:
		var m := from + _up * (k + 1)
		if m > TOP or m < FIRST - 5:
			_up = -_up
			return next_note(from, bits)
		if bits & (1 << (m % 12)):
			return m
	return from


## Samples lie three half-steps apart. The note waits for the music's next small beat, at most a
## seventh of a second: the move itself is heard at once, the string answers in time.
func _pluck(sound: String, m: int, low: int, db: float) -> void:
	var n: int = AudioManifest.SOUNDS["sfx/" + sound]
	var i := clampi(roundi((m - low) / 3.0), 0, n - 1)
	var grid := box.deck.beat
	while grid > 0.17:
		grid *= 0.5
	_due.append([grid - fposmod(box.deck.clock, grid), sound, i + 1, db, pow(2.0, (m - low - 3 * i) / 12.0)])


func _trip() -> void:
	var was := links
	_end()
	_due.clear()
	if was < 2:
		return
	pool.flat("run_trip", -9.0 + 6.0 * clampf(was / float(FULL), 0.0, 1.0), 1.0, &"Sfx")
	tripped.emit()


func _end() -> void:
	links = 0
	_leapt = -1
	_last = -1
	notes.clear()
