extends Node
## Rides along with an exported game while the bot plays one job, and writes down
## what every frame cost the processor. Everything a player would have is there
## (people, figures, HUD, sound), but nothing is drawn. jobs.py starts it by putting an
## override.cfg beside the game, as tools/release/smoke.py does.
##   --out=<file>  --seconds=<of the job, at most>
## One line a frame: [ms, physics scripts, physics engine and signals, frame scripts,
## the rest, crowd, bot, x, y, z, seconds, stage, what happened, pace]. The bot's thinking
## is no part of the game, so it is taken out of the first two. The pace is how long a
## fixed piece of work took, once a second: it tells a busy machine from a slow game.

const LIMIT := 900.0


## First or last of everybody in a frame.
class Post extends Node:
	var told: Callable
	var last := false

	func _init(is_last: bool, to: Callable) -> void:
		last = is_last
		told = to
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 1 << 20 if last else -(1 << 20)
		process_physics_priority = process_priority

	func _physics_process(_dt: float) -> void:
		told.call(1 if last else 0)

	func _process(_dt: float) -> void:
		told.call(3 if last else 2)


## The bot with a stopwatch.
class Timed extends RefCounted:
	var bot: Object
	var took := 0

	func fill(i: Object, p: Node3D, dt: float) -> void:
		var t := Time.get_ticks_usec()
		bot.call(&"fill", i, p, dt)
		took += Time.get_ticks_usec() - t


var play: Node3D
var driver := Timed.new()
var at := PackedInt64Array([0, 0, 0, 0])
var rows: PackedStringArray = []
var events: PackedStringArray = []
var live := false
var pace := 0.0 ## ms


func _init() -> void:
	load("res://npc/crowd_figures.gd").on = true # without a window they are left out
	load("res://player/player_visual.gd").on = true


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var limit := LIMIT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--seconds="):
			limit = float(a.trim_prefix("--seconds="))
	while get_tree().current_scene == null:
		await get_tree().process_frame
	play = get_tree().current_scene
	while not play.ready_to_play:
		await get_tree().process_frame
	_listen()
	driver.bot = play.bot
	play.player.driver = driver
	get_tree().root.add_child(Post.new(false, _mark))
	get_tree().root.add_child(Post.new(true, _mark))
	for i in 5: # the first frames still belong to the loading screen
		await get_tree().physics_frame
	live = true
	var runner: Node = play.runner
	while not runner.finished and play.bot.gave_up == "" and runner.time < limit:
		await get_tree().physics_frame
	live = false
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(rows))
	f.close()
	print("DONE %s day %d: %d frames, %.0f s, finished %s, caught %d, debug %s %s" % [play.def.id, get_node(^"/root/Game").day_index + 1, rows.size(), runner.time, runner.finished, runner.caught, OS.is_debug_build(), play.bot.gave_up])
	get_tree().quit()


## Whatever the game announces goes beside the frame it happened in.
func _listen() -> void:
	var bus := get_node(^"/root/Events")
	for s in bus.get_script().get_script_signal_list():
		var n: String = s.name
		var argc: int = s.args.size()
		var note := func() -> void: events.append(n)
		bus.connect(n, note.unbind(argc) if argc > 0 else note)
	get_tree().node_added.connect(func(n: Node) -> void:
		if live and events.size() < 40:
			events.append("+" + (n.get_script().resource_path.get_file().get_basename() if n.get_script() else n.get_class())))


func _mark(which: int) -> void:
	var now := Time.get_ticks_usec()
	if which == 0:
		if live and at[0] > 0:
			_write(now)
		driver.took = 0
		events.clear()
		pace = 0.0
		if rows.size() % 60 == 30:
			var sum := 0
			for i in 5000:
				sum += i % 7
			pace = (Time.get_ticks_usec() - now) / 1000.0
			now = Time.get_ticks_usec()
	at[which] = now


func _write(now: int) -> void:
	var bot := driver.took / 1000.0
	var ms := (now - at[0]) / 1000.0 - bot
	var p: Vector3 = play.player.global_position
	var seen := {}
	for e in events:
		seen[e] = seen.get(e, 0) + 1
	var stage: String = play.runner.stage().get("id", "end")
	rows.append(JSON.stringify([snappedf(ms, 0.001), snappedf((at[1] - at[0]) / 1000.0 - bot, 0.001), (at[2] - at[1]) / 1000.0,
			(at[3] - at[2]) / 1000.0, (now - at[3]) / 1000.0, snappedf(play.crowd.last_ms, 0.001), snappedf(bot, 0.001),
			snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1), snappedf(play.runner.time, 0.01), stage, seen, pace]))
