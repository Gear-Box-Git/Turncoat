class_name CardNotice
extends RefCounted
## Tells the player, once per start, that the graphics driver cannot do what the
## game is made for. Godot then draws with an older renderer: it runs, but
## colours come out wrong, and here colours are what one plays by.

static var _told := false


## `then` runs when the player has read it.
static func dialog(method := RenderingServer.get_current_rendering_method(), then := Callable()) -> UiDialog:
	if _told or method != "gl_compatibility":
		return null
	_told = true
	return UiDialog.make("Your graphics driver is too old for Turncoat",
		"The game runs, but its colours will look wrong, and you need them to play. A newer driver from the maker of your graphics card usually puts this right.",
		[["Go on anyway", then]])


static func reset() -> void:
	_told = false
