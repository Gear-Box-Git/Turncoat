extends Node
## A real window (Xvfb will do) resized, unfocused and minimised, and a pad
## pulled out, in the title, while loading, in play and in the pause menu.
##   xvfb-run -a godot --path game -s res://tests/soak/soak.gd -- --node=window_probe

const SIZES := [Vector2i(640, 360), Vector2i(1280, 720), Vector2i(400, 900), Vector2i(1600, 300), Vector2i(64, 64), Vector2i(1, 1), Vector2i(960, 540)]
var bad := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_go.call_deferred()


func say(ok: bool, what: String) -> void:
	bad += 0 if ok else 1
	print("ok    " if ok else "FAIL  ", what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func shapes(where: String) -> void:
	for s: Vector2i in SIZES:
		get_tree().root.size = s
		await frames(2)
	get_tree().root.mode = Window.MODE_MINIMIZED
	await frames(3)
	get_tree().root.mode = Window.MODE_WINDOWED
	get_tree().root.size = Vector2i(320, 180) # software drawing is slow
	await frames(3)
	say(get_tree().root.size.x > 0, "%s: every size, and minimised" % where)


func _go() -> void:
	await get_tree().process_frame
	Settings.set_v("set_up", true)
	Settings.set_v("quality", 0)
	Settings.set_v("render_scale", 0.5)
	get_tree().root.size = Vector2i(320, 180)
	get_tree().change_scene_to_file("res://ui/title.tscn")
	await frames(4)
	await shapes("title")
	Game.job_id = "before_noon"
	Loading.go("res://missions/play.tscn", "A job")
	await frames(6)
	await shapes("loading")
	## the pad goes while the city is being built
	Settings._set_device(1)
	var over := UiOverlays.instance
	over._joy(Settings.pad_id, false)
	while get_tree().current_scene == null or not get_tree().current_scene.get("ready_to_play"):
		await get_tree().process_frame
	await frames(5)
	say(get_tree().paused and over._lost != null, "pad lost while loading: the job waits")
	over._joy(0, true)
	await frames(2)
	say(not get_tree().paused, "and goes on with the pad back")
	Settings._set_device(0)
	await shapes("play")
	for i in 600:
		if not is_instance_valid(Loading.instance):
			break
		await get_tree().process_frame
	Input.action_press(&"move_forward")
	get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	get_tree().root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await frames(3)
	if not get_tree().paused:
		print("  loading %s, driver %s, modal %s, hud %s, menu %s" % [Loading.instance, Game.player.driver is HumanDriver, UiScreen.modal, get_tree().current_scene.hud._somebody_plays(), PauseMenu.instance])
	say(get_tree().paused, "play waits while the window is not in front")
	if not get_tree().paused:
		PauseMenu.open(self)
		await frames(3)
	await shapes("pause")
	Input.action_release(&"move_forward")
	print("%d bad" % bad)
	get_tree().quit(1 if bad > 0 else 0)
