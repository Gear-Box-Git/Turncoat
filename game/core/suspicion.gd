class_name Suspicion
extends RefCounted
## What the quarter believes. Wardens hunt a *description*, never the player.
## Knowledge itself lives per person in RumourNet; this holds the overall state.

signal level_changed(from_level: int, to_level: int)
signal wanted_changed(dye: int)

enum Level { CALM, NOTICED, WANTED, WASHED }

const SEEN_CHANGES_LIMIT := 3
const NOTICE_FILL := 1.0
const COOL_RATE := 0.12

var level: int = Level.CALM
var wanted_dye := -1 ## -1 nobody; a Dye value otherwise (undyed can be wanted)
var seen_changes := 0
var notice := 0.0 ## 0..1, locals staring; at 1 a warden who sees you shouts
var washed_quarter := -1
var fill_scale := 1.0


func reset() -> void:
	var old := level
	level = Level.CALM
	wanted_dye = -1
	seen_changes = 0
	notice = 0.0
	washed_quarter = -1
	if old != level:
		level_changed.emit(old, level)
	wanted_changed.emit(wanted_dye)


## How conspicuous the player is right now, per second of being watched.
## `quarter_dye` is the colour that belongs here.
static func conspicuousness(dye: int, quarter_dye: int, running: bool, climbing: bool, blending: bool, sealed := false) -> float:
	var v := 0.0
	if sealed:
		return 0.0 if dye == Dye.PURPLE and not climbing else 1.4
	var right := dye == quarter_dye
	if dye == Dye.ORANGE:
		right = true
		running = false ## messengers may run
	elif dye == Dye.PURPLE:
		right = true
	if not right:
		v += 0.22
	if running:
		v += 0.10 if right else 0.2
	if climbing:
		v += 0.35
	if blending:
		v *= 0.35
	return v


## Call each tick with the summed attention from people who can see the player.
func observe(amount: float, dt: float) -> void:
	if level >= Level.WANTED:
		return
	if amount > 0.0:
		notice = minf(NOTICE_FILL, notice + amount * dt * fill_scale)
	else:
		notice = maxf(0.0, notice - COOL_RATE * dt)
	if notice > 0.25 and level == Level.CALM:
		_set_level(Level.NOTICED)
	elif notice <= 0.05 and level == Level.NOTICED:
		_set_level(Level.CALM)


## A warden shouts a description.
func raise(dye: int) -> void:
	if level == Level.WASHED:
		return
	if wanted_dye != dye:
		wanted_dye = dye
		wanted_changed.emit(dye)
	_set_level(Level.WANTED)


## Somebody watched the coat change. Returns true if this washed the player out.
func witnessed_change(new_dye: int, quarter: int, limit := SEEN_CHANGES_LIMIT) -> bool:
	seen_changes += 1
	if seen_changes >= limit:
		washed_quarter = quarter
		_set_level(Level.WASHED)
		return true
	raise(new_dye)
	return false


## True when wardens would act on seeing this coat.
func matches(dye: int) -> bool:
	return level == Level.WASHED or (level == Level.WANTED and dye == wanted_dye)


## The wanted coat ran dry while somebody watched: they now look for the bare
## coat. The player did not choose it, so it isn't one of the counted changes.
func witnessed_fade(new_dye: int) -> void:
	if level == Level.WANTED:
		raise(new_dye)


## The hunt went cold (nobody who knows the description has seen it for a while).
func hunt_lost() -> void:
	if level != Level.WANTED:
		return
	wanted_dye = -1
	notice = 0.0
	wanted_changed.emit(-1)
	_set_level(Level.CALM)


func entered_quarter(quarter: int) -> void:
	if level == Level.WASHED and quarter != washed_quarter:
		reset()


func to_dict() -> Dictionary:
	return {"level": level, "wanted": wanted_dye, "seen": seen_changes, "washed_q": washed_quarter}


func from_dict(d: Dictionary) -> void:
	level = clampi(int(d.get("level", 0)), 0, 3)
	wanted_dye = int(d.get("wanted", -1))
	seen_changes = int(d.get("seen", 0))
	washed_quarter = int(d.get("washed_q", -1))
	notice = 0.0
	wanted_changed.emit(wanted_dye)


func _set_level(l: int) -> void:
	if l == level:
		return
	var old := level
	level = l
	level_changed.emit(old, l)
