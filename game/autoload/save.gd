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
var last_error := ""


func _ready() -> void:
	slot = int(Settings.get_v("save_slot"))
	load_game()


func _process(dt: float) -> void:
	if not get_tree().paused and is_instance_valid(Game.player):
		data.played += dt


func _path(s := -1) -> String:
	s = slot if s < 0 else s
	return dir.path_join("save.json" if s == 0 else "save_%d.json" % (s + 1))


func use_slot(s: int) -> void:
	slot = clampi(s, 0, SLOTS - 1)
	Settings.set_v("save_slot", slot)
	Settings.save_file()
	load_game()


func load_game() -> void:
	var r := _load(_path())
	data = r.data
	recovered_from_backup = r.recovered
	lost = r.lost
	from_newer = r.newer
	if (r.recovered or r.lost) and FileAccess.file_exists(_path()):
		_keep(_path() + ".corrupt")
	if r.newer:
		_keep(_path() + ".newer")


## What a slot holds, without loading it.
func slot_info(s: int) -> Dictionary:
	var r := _load(_path(s))
	var d: Dictionary = r.data
	return {"slot": s, "used": d.started or d.jobs.size() > 0, "jobs_done": count_done(d),
		"unlocked": d.unlocked, "played": d.played, "stamp": d.stamp,
		"recovered": r.recovered, "lost": r.lost}


func save_game() -> bool:
	last_error = ""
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
	return true


## Start this slot again. The old file stays on as the backup.
func wipe() -> void:
	_drop_ghosts(slot)
	data = FRESH.duplicate(true)
	save_game()


func erase_slot(s: int) -> void:
	_drop_ghosts(s)
	for ext: String in ["", ".bak", ".tmp", ".corrupt", ".newer"]:
		if FileAccess.file_exists(_path(s) + ext):
			DirAccess.remove_absolute(_path(s) + ext)
	if s == slot:
		data = FRESH.duplicate(true)


## The runs kept for time trials (Ghost) belong to the game in the slot.
func _drop_ghosts(s: int) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("ghost_%d_" % s) and f.ends_with(".dat"):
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


func _keep(to: String) -> void:
	if not FileAccess.file_exists(to):
		DirAccess.copy_absolute(_path(), to)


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
