extends TestCase
## A shader that FirstShaders misses can freeze a player's first run: see docs/PERFORMANCE.md.

const SKIP: Array[String] = ["res://addons", "res://.godot"]


func test_every_3d_shader_is_shown_first() -> void:
	var shown := FirstShaders.paths()
	var all := _shaders("res://")
	check(all.size() > 20, "the search finds the shaders")
	for path in all:
		if (load(path) as Shader).get_mode() == Shader.MODE_SPATIAL:
			check(path in shown, path + " lies in one of FirstShaders.FOLDERS")


func _shaders(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in ResourceLoader.list_directory(folder):
		var path := folder.path_join(f)
		if f.ends_with("/"):
			if path.trim_suffix("/") not in SKIP:
				out.append_array(_shaders(path.trim_suffix("/")))
		elif f.ends_with(".gdshader"):
			out.append(path)
	return out
