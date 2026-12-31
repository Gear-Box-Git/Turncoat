extends Node
## The same tests on a finished download, which has no tests in it and takes no
## -s: how.py starts this beside the game as one more autoload. It waits until
## the game has started by itself, clears the screen and sets the test to work.


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var tree := get_tree()
	while tree.current_scene == null or not tree.current_scene.scene_file_path in ["res://ui/title.tscn", "res://ui/first_run.tscn"]:
		await tree.process_frame
	tree.current_scene.queue_free()
	for i in 3:
		await tree.process_frame
	print("RIDING %s, template %s" % [ProjectSettings.get_setting("application/config/version"), OS.has_feature("template")])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--node="):
			var its: GDScript = load("%s/%s.gd" % [(get_script() as Script).resource_path.get_base_dir(), a.trim_prefix("--node=")])
			tree.root.add_child(its.new())
