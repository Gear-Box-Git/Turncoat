class_name SaveNotice
extends RefCounted
## Tells the player, once per start, when a save had to be rescued.

static var _told := {}


## `then` runs when the player has read it.
static func dialog(then := Callable()) -> UiDialog:
	if _told.has(Save.slot):
		return null
	var ok := [["Good", then]]
	var d: UiDialog
	if Save.recovered_from_backup:
		d = UiDialog.make("Your save was repaired", "The newest save could not be read, so the one before it was used. You may have to redo the last few minutes.", ok)
	elif Save.lost:
		d = UiDialog.make("A save could not be read", "Neither copy in this slot can be opened. %s The other slots are not touched." % (
			"What is left is kept beside the new one." if Save.kept else "If another program is using them, leave the game, close it and try again."), ok)
	elif Save.from_newer:
		d = UiDialog.make("This save is from a newer version", "Some of it may be missing here. %s" % (
			"A copy was kept, so the newer version can still use it." if Save.kept else "It could not be copied. Leave the game now if you want to go on in the newer version."), ok)
	if d != null:
		_told[Save.slot] = true
	return d


static func reset() -> void:
	_told = {}
