extends SceneTree
## Runs a Node script once the autoloads exist, so it may name game classes that
## use them:  godot ... -s late.gd -- script.gd [its arguments]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var n: Node = (load(a[0]) as GDScript).new()
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(n)
