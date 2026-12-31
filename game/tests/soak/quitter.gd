extends Node
## Starts the game as shipped, goes somewhere, and leaves at a given frame.
## tools/soak/edges.py runs it many times and looks at how each one ended.
##   ... -s res://tests/soak/soak.gd -- --node=quitter <title|hub|play|yard|results|pause|busy> <frames>


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_go.call_deferred()


func _go() -> void:
	var tree := get_tree()
	var root := tree.root
	await tree.process_frame
	var args := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	Settings.set_v("set_up", true)
	match args[0]:
		"title": tree.change_scene_to_file("res://ui/title.tscn")
		"hub": Loading.go("res://hub/laundry.tscn", "The laundry")
		"play", "pause", "results":
			Game.job_id = "before_noon"
			Game.mode = 0
			Loading.go("res://missions/play.tscn", "A job")
		"yard":
			Game.mode = 3
			Loading.go("res://missions/play.tscn", "The yard")
	if args[0] in ["pause", "results"]:
		while tree.current_scene == null or not tree.current_scene.get("ready_to_play"):
			await tree.process_frame
		if args[0] == "pause":
			PauseMenu.open(root)
		else:
			tree.current_scene.runner.enter(99)
	for i in int(args[1]):
		await tree.process_frame
	if args[0] == "busy": # as a graphics card's driver is when it meets new materials
		for i in 6:
			WorkerThreadPool.add_task(OS.delay_msec.bind(60), false)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	print("LEAVING")
	tree.quit()
