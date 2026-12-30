extends Node
## Progress. Written atomically with a checksum and one backup, so a corrupt
## or half-written file falls back to the previous good one.

const VERSION := 1
const FRESH := {
	"version": VERSION, "unlocked": 1, "seen_intro": false, "delivered": [],
	"tools": [], "mixes": [], "jobs": {}, "checkpoint": {}, "coat_lesson": false,
}
var dir := "user://"
var data := FRESH.duplicate(true)
var recovered_from_backup := false


func _ready() -> void:
	load_game()


func _path() -> String:
	return dir.path_join("save.json")


func load_game() -> void:
	recovered_from_backup = false
	var d: Variant = _read(_path())
	if d == null and FileAccess.file_exists(_path()):
		d = _read(_path() + ".bak")
		recovered_from_backup = d != null
	elif d == null:
		d = _read(_path() + ".bak")
	data = FRESH.duplicate(true)
	if d is Dictionary:
		for k: String in FRESH:
			if d.has(k) and (typeof(d[k]) == typeof(FRESH[k]) or (d[k] is float and FRESH[k] is int)):
				data[k] = int(d[k]) if FRESH[k] is int else d[k]


func save_game() -> bool:
	var body := JSON.stringify(data)
	var tmp := _path() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"sum": body.sha256_text(), "body": body}))
	f.close()
	if _read(tmp) == null:
		return false
	if _read(_path()) != null:
		DirAccess.copy_absolute(_path(), _path() + ".bak")
	return DirAccess.rename_absolute(tmp, _path()) == OK


func wipe() -> void:
	data = FRESH.duplicate(true)
	save_game()


func _read(p: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(p)) != OK or not (j.data is Dictionary):
		return null
	var body: Variant = j.data.get("body")
	if not (body is String) or body.sha256_text() != j.data.get("sum"):
		return null
	var k := JSON.new()
	if k.parse(body) != OK or not (k.data is Dictionary):
		return null
	return k.data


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
