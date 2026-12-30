class_name CoatState
extends RefCounted
## The rules of the coat. Pure logic: no nodes, fully unit tested.

signal changed(from_dye: int, to_dye: int, mixed: bool)
signal expired(old_dye: int)
signal dried()

enum Pace { STILL, WALK, RUN, SPRINT }

const WET_TIME := 10.0
const DYE_TIME := 120.0
const DRAIN := [0.25, 0.25, 1.0, 2.0]
const RAIN_DRAIN := 3.0
const WAX_TIME := 60.0
const CONTACT_GAP := 0.35 ## re-touching the same sheet inside this gap is one contact

var dye: int = Dye.NONE
var dye_left := 0.0
var wet_left := 0.0
var wax_left := 0.0
var wet_time := WET_TIME ## difficulty may stretch this
var drain_scale := 1.0
var _last_source := 0
var _last_source_age := 99.0


func is_wet() -> bool:
	return wet_left > 0.0


func fraction() -> float:
	return clampf(dye_left / DYE_TIME, 0.0, 1.0)


func wet_fraction() -> float:
	return clampf(wet_left / wet_time, 0.0, 1.0)


## A wet cloth touched the coat. Returns true when the visible colour changed.
## `source` identifies the cloth so one pass through a sheet counts once.
func touch(added: int, source := 0) -> bool:
	if added == Dye.NONE:
		return false
	if source != 0 and source == _last_source and _last_source_age < CONTACT_GAP:
		_last_source_age = 0.0
		return false
	_last_source = source
	_last_source_age = 0.0
	var before := dye
	var after := Dye.mix(dye, added) if is_wet() else added
	dye = after
	dye_left = DYE_TIME
	wet_left = wet_time
	if after == before:
		return false
	changed.emit(before, after, after != added)
	return true


## Set a colour directly, dry (used by the hub vats and checkpoints).
func set_dry(d: int, left := DYE_TIME) -> void:
	dye = d
	dye_left = left if d != Dye.NONE else 0.0
	wet_left = 0.0


## Thrown water: everything washes out.
func douse() -> void:
	var before := dye
	dye = Dye.NONE
	dye_left = 0.0
	wet_left = 0.0
	if before != Dye.NONE:
		changed.emit(before, Dye.NONE, false)


func apply_wax() -> void:
	wax_left = WAX_TIME


func tick(dt: float, pace: int, raining := false) -> void:
	_last_source_age += dt
	var waxed := wax_left > 0.0
	wax_left = maxf(0.0, wax_left - dt)
	if wet_left > 0.0:
		wet_left = maxf(0.0, wet_left - dt)
		if wet_left == 0.0:
			dried.emit()
	if dye == Dye.NONE:
		return
	var rate: float = DRAIN[pace] * drain_scale
	if raining and not waxed:
		rate *= RAIN_DRAIN
	dye_left -= dt * rate
	if dye_left <= 0.0:
		var old := dye
		dye = Dye.NONE
		dye_left = 0.0
		wet_left = 0.0
		expired.emit(old)


func to_dict() -> Dictionary:
	return {"dye": dye, "dye_left": dye_left, "wet_left": wet_left, "wax_left": wax_left}


func from_dict(d: Dictionary) -> void:
	dye = clampi(int(d.get("dye", 0)), 0, 6)
	dye_left = clampf(float(d.get("dye_left", 0.0)), 0.0, DYE_TIME)
	wet_left = clampf(float(d.get("wet_left", 0.0)), 0.0, wet_time)
	wax_left = clampf(float(d.get("wax_left", 0.0)), 0.0, WAX_TIME)
	if dye == Dye.NONE:
		dye_left = 0.0
