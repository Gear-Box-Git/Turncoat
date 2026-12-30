class_name SaveNotice
extends RefCounted
## Tells the player, once per start, when a save had to be rescued.

static var _told := {}


static func dialog() -> UiDialog:
	if _told.has(Save.slot):
		return null
	var ok := [["Good", Callable()]]
	var d: UiDialog
	if Save.recovered_from_backup:
		d = UiDialog.make("Your save was repaired", "The newest save could not be read, so the one before it was used. You may have to redo the last few minutes.", ok)
	elif Save.lost:
		d = UiDialog.make("A save could not be read", "Both copies in this slot are damaged. The damaged file is kept beside the new one, and the other slots are not touched.", ok)
	elif Save.from_newer:
		d = UiDialog.make("This save is from a newer version", "Some of it may be missing here. A copy was kept, so the newer version can still use it.", ok)
	if d != null:
		_told[Save.slot] = true
	return d


static func reset() -> void:
	_told = {}
