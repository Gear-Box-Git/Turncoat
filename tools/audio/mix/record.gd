extends SceneTree
## Records every audio bus while a scene plays in real time. Use mix.sh; report.py reads the result.
## args: scene, output prefix, seconds
var au: Node; var play: Node; var caps := {}; var files := {}; var t := -1.0
var a: PackedStringArray; var said := 0.0; var k := 0; var count := {}; var log_: FileAccess; var here: Vector3
const LINES := [["Ilo", "\"We, the clerks of the courts, will not sort our neighbours. Nineteen names.\""], ["Justice Corvin", "Twenty. Give me that pen."], ["Mordant", "Arrest them! Arrest... which ones?"]]
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	a = OS.get_cmdline_user_args()
	seed(4)
	var cfg := {"market": ["first_wash", "roofs"], "rain": ["first_wash", "roofs"], "chase": ["first_wash", "roofs"], "run": ["first_wash", "roofs"], "reading": ["everyones_colours", "roofs"]}[a[0]] as Array
	play = load("res://missions/play.tscn").instantiate()
	play.set("cfg", {"job": cfg[0], "day": 0, "bot": a[0] in ["chase", "run"], "route": cfg[1], "quiet": true, "fresh": true})
	root.add_child(play); current_scene = play
	au = root.get_node("Audio")
	for b in ["Music", "Sfx", "Voice", "Ambience", "Reverb", "Speech", "Master"]:
		var c := AudioEffectCapture.new(); c.buffer_length = 2.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), c)
		caps[b] = c
		files[b] = FileAccess.open(a[1] + "." + b + ".f32", FileAccess.WRITE)
func _process(dt: float) -> bool:
	if play == null or not play.get("ready_to_play"): return false
	var r: Node = play.get("runner"); var pl: Node3D = play.get("player")
	if t < 0.0:
		t = 0.0
		for b in caps: caps[b].clear_buffer()
		if a[0] == "market" or a[0] == "rain":
			here = r.crowd.people.filter(func(n): return not n.is_in_group('warden') and n.get('act') == 1).front().position
			pl.warp(Transform3D(Basis(), here + Vector3(1.5, 0.1, 1.5)))
		if a[0] == "reading":
			pl.warp(Transform3D(Basis(), r.place("step_red")))
			r.crowd.gather(r.place("step_red") * Vector3(1, 0, 1), 16.0, 110, [0, 1, 2, 3])
			au.finale_reset(); au.music("finale"); au.finale_join(0); au.finale_join(1); au.crowd.heat = 0.5
			r.crowd.immune_until = INF
	t += dt; said -= dt
	for p in au.pool._near + au.pool._flat:
		if p.playing and p.get_playback_position() < 0.03 and p.stream:
			var kk: String = (p.stream.resource_path if p.stream.resource_path != "" else p.stream.resource_name).get_file().get_basename().rstrip("_0123456789"); count[kk] = count.get(kk, 0) + 1
	if a[0] == "rain": Engine.get_main_loop().root.get_node("Events").weather_changed.emit(true, 0.6)
	if a[0] == "chase" and k == 0 and t > 2.0:
		k = 1; r.crowd.raise_hunt(r.crowd.wardens[0], pl.coat.dye)
	if a[0] == "chase" and int(t / 9.0) != int((t - dt) / 9.0) and root.get_node("Game").suspicion.level < 2: root.get_node("Game").suspicion.raise(pl.coat.dye)
	if said < 0.0 and t > 6.0:
		said = 4.0
		var ev := root.get_node("Events")
		var near: Array = r.crowd.people.filter(func(n): return not n.is_in_group('warden'))
		if a[0] == "chase": near = r.crowd.wardens.duplicate()
		near.sort_custom(func(x, y): return x.position.distance_squared_to(pl.global_position) < y.position.distance_squared_to(pl.global_position))
		if a[0] == "reading":
			var l: Array = LINES[k % 3]; ev.subtitle.emit(l[0], l[1], 3.5)
		elif a[0] == "chase":
			var w: Node3D = Node3D.new(); w.add_to_group("warden"); root.add_child(w); w.global_position = pl.global_position + Vector3(9, 0, 6)
			ev.bark.emit(w, "Stop that coat, stop there!", "shout")
		else:
			var w: Node3D = Node3D.new(); root.add_child(w); w.global_position = pl.global_position + Vector3(3, 0, 2)
			if k % 2: ev.bark.emit(w, "Did you hear, a yellow coat, over the roofs", "whisper")
			else: ev.subtitle.emit("Oda", "Take the letter to the clerk and mind the wardens.", 3.0)
		k += 1
	for b in caps:
		var n: int = caps[b].get_frames_available()
		if n > 0: files[b].store_buffer(caps[b].get_buffer(n).to_byte_array())
	if t > float(a[2]):
		var g := {}
		for b in caps: g[b] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b)); files[b].close()
		g["cam"] = str(root.get_camera_3d().global_position.distance_to(pl.global_position)); g["disc"] = caps.Master.get_discarded_frames(); g["track"] = au.box.current(); g["count"] = count; g["loops"] = str(au.pool._loops.keys())
		FileAccess.open(a[1] + ".json", FileAccess.WRITE).store_string(JSON.stringify(g))
		quit()
	return false
