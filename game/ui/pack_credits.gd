extends SceneTree
## Copies CREDITS.md from the repository root into the game, because an
## exported game cannot see outside its own folder.


func _initialize() -> void:
	var src := ProjectSettings.globalize_path("res://").path_join("../CREDITS.md")
	var f := FileAccess.open("res://assets/ui/credits.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"text": FileAccess.get_file_as_string(src)}, "\t") + "\n")
	f.close()
	quit()
