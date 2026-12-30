extends SceneTree
## Starts the game as shipped, goes somewhere, and leaves at a given frame.
## tools/soak/edges.py runs it many times and looks at how each one ended.
##   ... -s res://tests/soak/quitter.gd -- <title|hub|play|yard|results|pause|busy> <frames>


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var game := root.get_node("Game")
	var loading: GDScript = load("res://ui/loading.gd")
	root.get_node("Settings").set_v("set_up", true)
	match args[0]:
		"title": change_scene_to_file("res://ui/title.tscn")
		"hub": loading.go("res://hub/laundry.tscn", "The laundry")
		"play", "pause", "results":
			game.job_id = "before_noon"
			game.mode = 0
			loading.go("res://missions/play.tscn", "A job")
		"yard":
			game.mode = 3
			loading.go("res://missions/play.tscn", "The yard")
	if args[0] in ["pause", "results"]:
		while current_scene == null or not current_scene.get("ready_to_play"):
			await process_frame
		if args[0] == "pause":
			(load("res://ui/pause.gd") as GDScript).open(root)
		else:
			current_scene.runner.enter(99)
	for i in int(args[1]):
		await process_frame
	if args[0] == "busy": # as a graphics card's driver is when it meets new materials
		for i in 6:
			WorkerThreadPool.add_task(OS.delay_msec.bind(60), false)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	print("LEAVING")
	quit()
