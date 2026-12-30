class_name SafeFile
extends RefCounted
## Writes that either fully happen or leave the old file alone.

const MAX_BYTES := 4 * 1024 * 1024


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
	var tmp := p + ".tmp"
	if not _put(tmp, text):
		DirAccess.remove_absolute(tmp)
		return false
	var old := read(p)
	if old != "" and valid.call(old):
		var btmp := p + ".bak.tmp"
		if not _put(btmp, old) or DirAccess.rename_absolute(btmp, p + ".bak") != OK:
			DirAccess.remove_absolute(btmp)
			DirAccess.remove_absolute(tmp)
			return false
	if DirAccess.rename_absolute(tmp, p) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true


static func _put(p: String, text: String) -> bool:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(text)
	f.flush()
	ok = ok and f.get_error() == OK
	f.close()
	return ok and read(p) == text
