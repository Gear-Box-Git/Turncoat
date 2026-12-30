extends SceneTree
## Writes the notices the engine asks to travel with every copy of the game.
##   godot --headless -s notices.gd -- <out file>


func _initialize() -> void:
	var out := PackedStringArray(["TURNCOAT is made with Godot Engine %s." % Engine.get_version_info().string,
		"", Engine.get_license_text(), "", "Parts used by the engine", "========================", ""])
	for c: Dictionary in Engine.get_copyright_info():
		out.append(c.name)
		for p: Dictionary in c.parts:
			for who: String in p.copyright:
				out.append("  (c) " + who)
			out.append("  Licence: " + p.license)
		out.append("")
	var full := Engine.get_license_info()
	for id: String in full:
		out.append_array([id, "-".repeat(id.length()), "", full[id], ""])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	quit()
