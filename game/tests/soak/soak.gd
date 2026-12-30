extends SceneTree
## Hours of play in one process, for leaks and crashes. Not part of the normal
## checks; tools/soak/soak.py starts it, watches it and reads what it wrote.
##   godot --headless --fixed-fps 60 --path game -s res://tests/soak/soak.gd -- --seconds=7200 --seed=1 --out=/tmp/soak


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	## a script given with -s is read before the game's classes, so the work is done by a node
	var what := "soak_player"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--node="):
			what = a.trim_prefix("--node=")
	root.add_child((load("res://tests/soak/%s.gd" % what) as GDScript).new())
