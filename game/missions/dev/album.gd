extends SceneTree
## Pictures of many jobs from one run, because starting the renderer is the slow
## part where there is no graphics card. Needs a window and --fixed-fps 60:
##   godot --path game --fixed-fps 60 -s res://missions/dev/album.gd -- <folder> <what> [<what> ...]
## what: job:day:route:when+when...[:key=value...]  when is seconds, or the id
##       of a stage (as it begins) with seconds after it, e.g. seal~4
## keys: dye=<name>  stage=<n>  difficulty=<0..2>  crowd=<n>  newcomer=1  look=x,y,z,x,y,z

const LIMIT := 1500.0
const FRAMES := 6 ## drawn before each picture, for what builds up over frames


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var game := root.get_node("Game")
	var save := root.get_node("Save")
	save.dir = "user://album_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(save.dir)
	for a in args.slice(1):
		var f := a.split(":")
		game.mode = 0
		save.data = save.FRESH.duplicate(true)
		game.suspicion.reset()
		var cfg := {"job": f[0], "day": int(f[1]), "bot": f[2] != "", "route": f[2], "quiet": true, "fresh": true}
		for kv in f.slice(4):
			var k := kv.get_slice("=", 0)
			var v := kv.get_slice("=", 1)
			match k:
				"dye": game.start_dye = load("res://core/dye.gd").from_name(v)
				"difficulty": root.get_node("Settings").values["difficulty"] = int(v)
				"look":
					var n := v.split_floats(",")
					cfg.view = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])]
				_: cfg[k] = int(v)
		await _play(cfg, f[3].split("+"), "%s/%s_%s_%s" % [args[0], f[0], f[1], f[2]])
	for f in DirAccess.get_files_at(save.dir):
		DirAccess.remove_absolute(save.dir.path_join(f))
	DirAccess.remove_absolute(save.dir)
	quit()


func _play(cfg: Dictionary, whens: PackedStringArray, name: String) -> void:
	RenderingServer.render_loop_enabled = false # nothing is drawn until a picture is due
	var p: Node3D = load("res://missions/play.gd").new()
	p.cfg = cfg
	root.add_child(p)
	current_scene = p
	while not p.ready_to_play:
		await process_frame
	var began := {}
	p.runner.stage_begun.connect(func(i: int) -> void:
		if i < p.def.stages.size():
			began[p.def.stages[i].id] = p.runner.time)
	began[p.runner.stage().get("id", "")] = 0.0
	for w in whens:
		var id := w.get_slice("~", 0)
		var after := float(w.get_slice("~", 1)) if w.contains("~") else 0.0
		while p.runner.time < LIMIT and not p.runner.finished:
			if id.is_valid_float() and p.runner.time >= float(id):
				break
			if began.has(id) and p.runner.time >= began[id] + after:
				break
			await physics_frame
		RenderingServer.render_loop_enabled = true
		for i in FRAMES:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%s.png" % [name, w.replace("~", "_")])
		RenderingServer.render_loop_enabled = false
		print("%s %s_%s at %.0f s, stage %s, coat %s, %s" % [Time.get_time_string_from_system(), name, w, p.runner.time, p.runner.stage().get("id", "end"), p.player.coat.dye, p.player.global_position.snappedf(0.1)])
	if p.bot != null and p.bot.gave_up != "":
		print("\n".join(p.bot.trace))
	p.queue_free()
	await process_frame
	await process_frame
