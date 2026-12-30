class_name SafeFile
extends RefCounted
## Writes that either fully happen or leave the old file alone.

const MAX_BYTES := 4 * 1024 * 1024
const KEEPS := 9 ## copies put aside before the last one is used again
const STALE := 3600 ## seconds after which nobody is still writing a temporary file


## "" when missing, empty, absurdly large or not text.
static func read(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return ""
	var n := f.get_length()
	if n <= 0 or n > MAX_BYTES:
		return ""
	var raw := f.get_buffer(n)
	if raw.has(0):
		return ""
	return raw.get_string_from_utf8()


## Write to a temporary file, read it back, keep the old good copy as .bak,
## then rename into place. `valid` judges text; the backup is only replaced by
## a file that passes it, so a corrupt file can never overwrite a good backup.
static func write(p: String, text: String, valid: Callable) -> bool:
	## what cannot be opened may still be good: move it out of the way, or stop
	for q: String in [p, p + ".bak"]:
		if locked(q) and keep(q, ".locked") == "":
			return false
	var tmp := temp(p)
	if not _put(tmp, text):
		DirAccess.remove_absolute(tmp)
		return false
	var old := read(p)
	if old != "" and valid.call(old):
		var btmp := temp(p + ".bak")
		if not _put(btmp, old) or DirAccess.rename_absolute(btmp, p + ".bak") != OK:
			DirAccess.remove_absolute(btmp)
			DirAccess.remove_absolute(tmp)
			return false
	if DirAccess.rename_absolute(tmp, p) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true


## Each running copy of the game writes to a file of its own.
static func temp(p: String) -> String:
	return "%s.%d.tmp" % [p, OS.get_process_id()]


## Is there, but cannot be opened.
static func locked(p: String) -> bool:
	return FileAccess.file_exists(p) and FileAccess.open(p, FileAccess.READ) == null


## Puts `p` aside as `p` + `kind`, or with a number after it when another one is
## there. Copies it, or moves it if it cannot be read. Returns the name, or "".
static func keep(p: String, kind: String) -> String:
	var shut := locked(p)
	var raw := PackedByteArray() if shut else FileAccess.get_file_as_bytes(p)
	for i in KEEPS:
		var to := p + kind + ("" if i == 0 else "_%d" % (i + 1))
		if FileAccess.file_exists(to) and i < KEEPS - 1:
			if shut or FileAccess.get_file_as_bytes(to) != raw:
				continue
			return to
		if shut:
			return to if DirAccess.rename_absolute(p, to) == OK else ""
		if DirAccess.copy_absolute(p, to) == OK and FileAccess.get_file_as_bytes(to) == raw:
			return to
		DirAccess.remove_absolute(to)
		return ""
	return ""


## Clears away what a game that was killed while writing `p` left behind.
static func tidy(p: String) -> void:
	for f in DirAccess.get_files_at(p.get_base_dir()):
		var q := p.get_base_dir().path_join(f)
		if f.begins_with(p.get_file() + ".") and f.ends_with(".tmp") \
				and Time.get_unix_time_from_system() - FileAccess.get_modified_time(q) > STALE:
			DirAccess.remove_absolute(q)


static func _put(p: String, text: String) -> bool:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(text)
	f.flush()
	ok = ok and f.get_error() == OK
	f.close()
	return ok and read(p) == text
