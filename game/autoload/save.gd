extends Node
## Progress, in three slots. Written atomically with a checksum and a backup,
## so a corrupt or half-written file falls back to the previous good one.

signal save_failed(reason: String)

const VERSION := 3
const SLOTS := 3
const JOBS := 10
const FRESH := {
	"version": VERSION, "unlocked": 1, "seen_intro": false, "delivered": [],
	"tools": [], "mixes": [], "jobs": {}, "checkpoint": {}, "coat_lesson": false,
	"played": 0.0, "stamp": 0, "started": false, "heard": [],
	"coat": Dye.YELLOW, "flask": Dye.YELLOW, ## what was last chosen at the vats
}
const TOOLS := ["flask", "hook", "wax"]

var dir := "user://"
var slot := 0
var data := FRESH.duplicate(true)
var recovered_from_backup := false
var lost := false ## a save was there but neither copy could be read
var from_newer := false ## written by a later version of the game
var kept := false ## the file that could not be used was put aside
var overtaken := false ## another running copy has saved here since; only loading helps
var last_error := ""
var _known := {} ## path -> what this process last read or wrote there


func _ready() -> void:
	slot = int(Settings.get_v("save_slot"))
	load_game()


func _process(dt: float) -> void:
	if not get_tree().paused and is_instance_valid(Game.player):
		data.played += dt


## Closing the window keeps what was learned since the last safe point.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or not data.started:
		return
	var here := get_tree().current_scene
	if here != null and (here.scene_file_path.begins_with("res://hub/") or here.scene_file_path.begins_with("res://missions/")):
		save_game()


func _path(s := -1) -> String:
	s = slot if s < 0 else s
	return dir.path_join("save.json" if s == 0 else "save_%d.json" % (s + 1))


func use_slot(s: int) -> void:
	slot = clampi(s, 0, SLOTS - 1)
	Settings.set_v("save_slot", slot)
	Settings.save_file()
	load_game()


func load_game() -> void:
	SafeFile.tidy(_path())
	_known[_path()] = SafeFile.read(_path()).sha256_text()
	var r := _load(_path())
	data = r.data
	recovered_from_backup = r.recovered
	lost = r.lost
	from_newer = r.newer
	kept = false
	overtaken = false
	if r.newer:
		var from := _path() + (".bak" if r.recovered else "")
		kept = SafeFile.keep(from, ".newer") != ""
	if r.recovered or r.lost:
		## one that cannot be opened is moved aside by the next save instead
		if FileAccess.file_exists(_path()) and not SafeFile.locked(_path()):
			kept = SafeFile.keep(_path(), ".corrupt") != ""


## What a slot holds, without loading it.
func slot_info(s: int) -> Dictionary:
	var r := _load(_path(s))
	var d: Dictionary = r.data
	return {"slot": s, "used": d.started or d.jobs.size() > 0, "jobs_done": count_done(d),
		"unlocked": d.unlocked, "played": d.played, "stamp": d.stamp,
		"recovered": r.recovered, "lost": r.lost}


## `over`: whatever is in the slot was meant to go.
func save_game(over := false) -> bool:
	last_error = ""
	overtaken = not over and _others()
	if overtaken:
		last_error = "Another copy of the game has saved in this slot. Nothing was saved here, so its progress is safe. Close one copy. To go on with the saved progress, go to the title and choose Carry on."
		save_failed.emit(last_error)
		return false
	data.version = VERSION
	data.started = true
	data.stamp = int(Time.get_unix_time_from_system())
	var out := data.duplicate(true)
	## A checkpoint may hold vectors and transforms, which plain JSON would
	## flatten into strings.
	out.checkpoint = JSON.from_native(data.checkpoint)
	var body := JSON.stringify(out)
	var text := JSON.stringify({"sum": body.sha256_text(), "body": body})
	if not SafeFile.write(_path(), text, func(t: String) -> bool: return _parse(t) != null):
		last_error = "The game could not be saved. Check that the disk is not full or locked."
		save_failed.emit(last_error)
		return false
	_known[_path()] = text.sha256_text()
	return true


## A good save is there that this process has neither read nor written.
func _others() -> bool:
	var p := _path()
	if not _known.has(p):
		return false
	var there := SafeFile.read(p)
	return there != "" and there.sha256_text() != _known[p] and _parse(there) != null


## Start this slot again. The old file stays on as the backup.
func wipe() -> void:
	data = FRESH.duplicate(true)
	if save_game(true):
		_drop("ghost_%d_" % slot)


func erase_slot(s: int) -> void:
	_drop(_path(s).get_file())
	_drop("ghost_%d_" % s)
	_known.erase(_path(s))
	if s == slot:
		data = FRESH.duplicate(true)


func _drop(prefix: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(prefix):
			DirAccess.remove_absolute(dir.path_join(f))


static func count_done(d: Dictionary) -> int:
	var n := 0
	for id: String in d.jobs:
		if d.jobs[id].done:
			n += 1
	return n


## Record a finished job; returns which bests improved.
func record_job(id: String, day: String, time_s: float, unseen: bool, route: String) -> Dictionary:
	var j: Dictionary = data.jobs.get(id, {"best": {}, "unseen": false, "routes": [], "done": false})
	var out := {"best": false, "unseen": false, "route": false}
	if not j.best.has(day) or time_s < float(j.best[day]):
		j.best[day] = time_s
		out.best = true
	if unseen and not j.unseen:
		j.unseen = true
		out.unseen = true
	if route != "" and not j.routes.has(route):
		j.routes.append(route)
		out.route = true
	j.done = true
	data.jobs[id] = j
	return out


# --- Reading -----------------------------------------------------------------

func _load(p: String) -> Dictionary:
	var out := {"data": FRESH.duplicate(true), "recovered": false, "lost": false, "newer": false}
	var there := FileAccess.file_exists(p)
	var d: Variant = _read(p)
	if d == null:
		d = _read(p + ".bak")
		out.recovered = d != null
		out.lost = d == null and (there or FileAccess.file_exists(p + ".bak"))
	if d is Dictionary:
		var v := _int(d.get("version"), 1)
		out.newer = v > VERSION
		out.data = sanitise(migrate(d, v))
	return out


func _read(p: String) -> Variant:
	return _parse(SafeFile.read(p))


static func _parse(text: String) -> Variant:
	if text == "":
		return null
	var j := JSON.new()
	if j.parse(text) != OK or not (j.data is Dictionary):
		return null
	var body: Variant = j.data.get("body")
	if not (body is String) or not (j.data.get("sum") is String) or body.sha256_text() != j.data.sum:
		return null
	var k := JSON.new()
	if k.parse(body) != OK or not (k.data is Dictionary):
		return null
	return k.data


## Bring an older file up to date, one version at a time.
static func migrate(d: Dictionary, from: int) -> Dictionary:
	d = d.duplicate(true)
	if from < 2:
		## v1 kept checkpoints as plain JSON and had no play time or start flag.
		d.checkpoint = JSON.from_native(d.checkpoint) if d.get("checkpoint") is Dictionary else {}
		var jobs: Variant = d.get("jobs")
		d.started = (jobs is Dictionary and not jobs.is_empty()) or _yes(d.get("seen_intro")) \
				or _int(d.get("unlocked"), 1) > 1
	## v2 had no `coat` or `flask`; sanitise() gives both their first value.
	d.version = VERSION
	return d


## Every field forced to its type and range, whatever the file said.
static func sanitise(d: Dictionary) -> Dictionary:
	var out := FRESH.duplicate(true)
	out.unlocked = clampi(_int(d.get("unlocked"), 1), 1, JOBS)
	for k: String in ["seen_intro", "coat_lesson", "started"]:
		out[k] = _yes(d.get(k))
	out.played = maxf(0.0, _num(d.get("played"), 0.0))
	out.stamp = maxi(0, _int(d.get("stamp"), 0))
	var coat := _int(d.get("coat"), Dye.YELLOW)
	out.coat = coat if coat == Dye.NONE or Dye.is_primary(coat) else Dye.YELLOW
	var flask := _int(d.get("flask"), Dye.YELLOW)
	out.flask = flask if Dye.is_primary(flask) else Dye.YELLOW
	out.delivered = _strings(d.get("delivered"))
	out.heard = _strings(d.get("heard"))
	for t in _strings(d.get("tools")):
		if t in TOOLS:
			out.tools.append(t)
	var mixes: Variant = d.get("mixes")
	if mixes is Array:
		for m: Variant in mixes:
			var v := Dye.from_name(m) if m is String else _int(m, 0)
			if v in [Dye.ORANGE, Dye.GREEN, Dye.PURPLE] and not out.mixes.has(v):
				out.mixes.append(v)
	var cp: Variant = d.get("checkpoint")
	if cp is Dictionary and not cp.is_empty():
		var native: Variant = JSON.to_native(cp)
		if native is Dictionary:
			out.checkpoint = native
	var jobs: Variant = d.get("jobs")
	if jobs is Dictionary:
		for id: Variant in jobs:
			var j: Variant = jobs[id]
			if not (id is String and j is Dictionary):
				continue
			var best := {}
			if j.get("best") is Dictionary:
				for day: Variant in j.best:
					var t := _num(j.best[day], -1.0)
					if t > 0.0:
						best[str(day)] = t
			out.jobs[id] = {"best": best, "unseen": _yes(j.get("unseen")),
				"routes": _strings(j.get("routes")), "done": _yes(j.get("done"))}
	return out


static func _yes(v: Variant) -> bool:
	return v is bool and v


static func _num(v: Variant, fallback: float) -> float:
	return float(v) if (v is float or v is int) and is_finite(float(v)) else fallback


static func _int(v: Variant, fallback: int) -> int:
	return int(clampf(_num(v, fallback), -2e9, 4e9))


static func _strings(v: Variant) -> Array:
	var out := []
	if v is Array:
		for x: Variant in v:
			if x is String and not out.has(x):
				out.append(x)
	return out
