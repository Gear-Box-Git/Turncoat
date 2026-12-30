class_name Loading
extends CanvasLayer
## A cloth soaking up dye while the next scene gets ready. Lives on the root so
## that it survives the change of scene.
##   Loading.go("res://missions/play.tscn", "The Purple Room")
## Any scene with `var loading_progress: float` keeps it up until that reaches 1.
## Files are read on threads before the change of scene, and `await
## Loading.city(day)` builds a city on one, so the cloth keeps moving.

const GIVE_UP := 90.0
const READ := 0.15 ## share of the bar for reading files
const MARKS := [READ, 0.2, 0.55, 0.65, 0.85, 0.95, 1.0] ## where Play reports in; between two of them the bar only creeps
const CREEP := 0.7 ## how fast, per second, and never past NEARLY of the way to the next
const NEARLY := 0.85
const HUB := "res://hub/laundry.tscn"
const PLAY := "res://missions/play.tscn"
const PEOPLE := "res://assets/characters/"
const ROOM_TILES := [0, 1, 2, 3, 6, 7, 8, 11, 15] ## RoomKit.Tile, those the laundry uses

static var instance: Loading
static var maker := City.build ## tests put something quicker here
static var _trip := 0 ## only the last go() counts

var title := ""
var line := ""
var shown := 0.0
var target := 0.0
var _bar: DyeSwatch
var _from := 0
var _to := 0
var _kept: Array[Resource] = [] ## read ahead, held until the scene has taken them
var _old_scene: Node
var _waiting := false
var _age := 0.0
var _frames := 0
var _root: Control


static func begin(t: String, l := "") -> Loading:
	if is_instance_valid(instance):
		instance.title = t
		return instance
	var tree := Engine.get_main_loop() as SceneTree
	var s: Loading = load("res://ui/loading.tscn").instantiate()
	s.title = t
	s.line = l
	instance = s
	tree.root.add_child(s)
	return s


static func progress(f: float) -> void:
	if is_instance_valid(instance):
		instance.target = maxf(instance.target, clampf(f, 0.0, 1.0))


static func done() -> void:
	if is_instance_valid(instance):
		instance.target = 1.0
		instance._waiting = false


## Show the cloth, let it reach the screen, then change scene.
static func go(path: String, t := "", l := "") -> void:
	if not ResourceLoader.exists(path):
		push_error("Loading: no scene at " + path)
		if UiOverlays.instance != null:
			UiOverlays.instance.notice("That place could not be opened.", "danger")
		return
	if is_instance_valid(instance) and instance.target >= 1.0: # on its way out: it would be gone before the scene is there
		instance.queue_free()
		instance = null
	var s := begin(t, l)
	_trip += 1
	var trip := _trip
	var tree := s.get_tree()
	s._old_scene = tree.current_scene
	s._waiting = true
	await tree.process_frame
	await tree.process_frame
	if _trip != trip or not is_instance_valid(s): # another trip has begun, or the cloth was taken away
		return
	tree.paused = true # nothing goes on behind the cloth
	await s._read_ahead(path)
	## Play may build its city on this thread, and two at once share caches
	while _trip == trip and is_instance_valid(s) and path == PLAY and Builder.busy() and s._age < GIVE_UP:
		await tree.process_frame
	if _trip == trip and is_instance_valid(s):
		Game.goto_scene(path)


## What the scene is known to need, read on threads. Whatever is missing here
## is simply read later, by the scene itself.
func _read_ahead(path: String) -> void:
	var want: Array[String] = [path]
	if path == HUB:
		want.append_array([PEOPLE + "ilo.glb", PEOPLE + "oda.glb", PEOPLE + "anims.res"])
		for id: String in MissionDef.IDS: # the room shows the jobs
			want.append("res://missions/defs/%s.gd" % id)
	elif path == PLAY:
		want.append_array([PEOPLE + "ilo.glb", PEOPLE + "warden.glb", PEOPLE + "anims.res", "res://ui/hud.tscn"])
	var asked: Array[String] = []
	for p in want:
		if not Builder.on_thread and ResourceLoader.exists(p):
			_kept.append(load(p))
		elif ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			asked.append(p)
	var total := asked.size()
	while not asked.is_empty():
		for p: String in asked.duplicate():
			var st := ResourceLoader.load_threaded_get_status(p)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				asked.erase(p)
				if st == ResourceLoader.THREAD_LOAD_LOADED:
					_kept.append(ResourceLoader.load_threaded_get(p))
		target = maxf(target, READ * (1.0 - float(asked.size()) / total))
		await get_tree().process_frame
	if path == HUB: # cut from big sheets the first time, which has to happen on this thread
		for t: int in ROOM_TILES:
			for sheet: String in ["albedo", "surface"]:
				if not RoomKit._tex.has(sheet + str(t)):
					RoomKit.cut(sheet, t)
					await get_tree().process_frame


## City.build(day), beside the running game when a loading screen is up and
## at once when there is none, as in tests. If `who` asked leaves the tree
## first, the city is thrown away and this never returns.
static func city(day: Dictionary, who: Node) -> City:
	if not is_instance_valid(instance):
		return City.build(day)
	var b := Builder.begin(maker, day)
	who.tree_exiting.connect(b.abandon, CONNECT_ONE_SHOT)
	await b.finished
	who.tree_exiting.disconnect(b.abandon)
	var c := b.take() as City
	return c if c != null else City.build(day)


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_from = Dye.PRIMARIES.pick_random()
	_to = Dye.PRIMARIES[(Dye.PRIMARIES.find(_from) + 1) % 3]
	_root = Control.new()
	_root.theme = UiKit.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = UiKit.NAVY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var m := UiKit.margin(200, 80, 200, 80)
	_root.add_child(m)
	var v := UiKit.vbox(28)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(v)
	var l := UiKit.label(title, "Huge")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	if line != "":
		var s := UiKit.label(line, "Sub")
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	_bar = DyeSwatch.new(_from, Vector2(900, 74))
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.radius = 16.0
	_bar.border = 6.0
	_bar.ragged = 7.0
	_bar.wet = 1.0
	v.add_child(_bar)
	var mix := Dye.mix(_from, _to)
	var tip := UiKit.label("%s, then %s while it is still wet: %s." % [UiKit.cap(Dye.label(_from)), Dye.label(_to), Dye.label(mix)], "Sub")
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tip)
	_to = mix


func _process(dt: float) -> void:
	_age += dt
	if _waiting:
		var now := get_tree().current_scene
		if now != null and now != _old_scene and now.is_node_ready():
			var p: Variant = now.get("loading_progress")
			_frames += 1
			if p is float:
				target = maxf(target, p)
				_waiting = p < 1.0
			elif _frames > 3:
				_waiting = false
		else:
			target = maxf(target, 0.15)
		if _age > GIVE_UP:
			_waiting = false
	if not _waiting and _frames > 0:
		target = 1.0
	shown = _step(shown, target, dt)
	_bar.turning(_from, _to, shown)
	if shown >= 1.0:
		_root.modulate.a -= dt * 4.0
		if _root.modulate.a <= 0.0:
			instance = null
			queue_free()


## On to what has been reported, then ever slower towards the next mark.
static func _step(at: float, to: float, dt: float) -> float:
	if at < to:
		return move_toward(at, to, dt * (2.5 if to >= 1.0 else 0.8))
	for m: float in MARKS:
		if m > to:
			var most := lerpf(to, m, NEARLY)
			return maxf(at, lerpf(at, most, 1.0 - exp(-CREEP * dt)))
	return at


func _input(_e: InputEvent) -> void:
	if shown < 1.0:
		get_viewport().set_input_as_handled()


## Makes one city on a thread. It lives on the root, so whoever asked may leave
## at any moment: abandon() returns at once and the city is thrown away when it
## is done. The builders share caches (materials, kit pieces, bare meshes), so
## they take turns. Textures first read on the thread wait for the main one to
## draw; the shared materials are therefore fetched here first, one a frame.
class Builder extends Node:
	signal finished

	const MATERIALS: Array[StringName] = [&"city", &"kit", &"tiles", &"tiles_far", &"foliage", &"glass", &"grime", &"water",
		&"water_low", &"boat", &"boat_out", &"cloth", &"contact", &"eye", &"foot", &"life", &"smoke"] ## all of them: a shader with an #include, first read on a thread, waits for the next frame, and when the game closes there is none
	const FEED := 8 ## ms of each frame spent answering the thread; one answer a frame would make a build take ten times as long
	const PATIENCE := 30000 ## ms to wait for the thread when the game is closed: it must not close under it
	const ANSWER := 2000 ## us of answering the thread without a break
	const NAP := 50 ## us between; some systems make this many times longer

	## The renderer that stands in when there is no window crashes when two threads
	## make textures or meshes at once, so there everything stays on this one.
	static var on_thread := DisplayServer.get_name() != "headless"
	static var line: Array[Builder] = []
	static var quitting := false
	static var stuck: Array[Thread] = [] ## never came back; kept so that they are not freed while running

	var maker: Callable
	var day := {}
	var made: Node
	var over := false
	var _thread: Thread
	var _warm := 0
	var _dropped := false

	static func begin(p_maker: Callable, p_day: Dictionary) -> Builder:
		var b := Builder.new()
		b.maker = p_maker
		b.day = p_day
		b.process_mode = Node.PROCESS_MODE_ALWAYS
		line.append(b)
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(b)
		return b

	## Leave the game: at once, or when the thread is done. The game runs on until
	## then, because whatever the thread waits for comes with the next frame.
	static func quit() -> void:
		quitting = busy() and line[0].at_work()
		if not quitting:
			(Engine.get_main_loop() as SceneTree).quit()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_CLOSE_REQUEST and at_work():
			quit()

	static func busy() -> bool:
		return not line.is_empty()

	func at_work() -> bool:
		return _thread != null and _thread.is_started()

	func _process(_dt: float) -> void:
		if over or line[0] != self:
			return
		if at_work():
			var t0 := Time.get_ticks_msec()
			while _thread.is_alive() and Time.get_ticks_msec() - t0 < FEED:
				RenderingServer.force_sync()
				OS.delay_usec(50)
			if not _thread.is_alive():
				made = _thread.wait_to_finish() as Node
				get_tree().auto_accept_quit = true
				if quitting:
					quitting = false
					_dropped = true
					get_tree().quit()
				_end()
		elif _dropped:
			_end()
		elif _warm < MATERIALS.size():
			CityMaterials.get_mat(MATERIALS[_warm])
			_warm += 1
		elif not on_thread:
			made = maker.call(day) as Node
			_end()
		else:
			_thread = Thread.new()
			_thread.start(_make)
			get_tree().auto_accept_quit = false # closing the window waits as well

	func _make() -> Node:
		var n: Variant = maker.call(day)
		if _dropped and n is Node: # freeing a city takes a while too
			n.free()
			return null
		return n as Node

	func _end() -> void:
		over = true
		line.erase(self)
		if _dropped:
			_discard()
			queue_free()
		else:
			finished.emit()

	func _discard() -> void:
		if made != null:
			made.free()
			made = null

	## The finished city. The builder is done with after this.
	func take() -> Node:
		var n := made
		made = null
		queue_free()
		return n

	func abandon() -> void:
		_dropped = true
		if over:
			_discard()
			queue_free()

	## Wait for a thread. It stops some two thousand times to have this one draw
	## something, so a nap after every answer would add up: at 5 ms each, which a
	## Mac may well make of one, to 9 seconds. False if it is still not done.
	static func answer(thread: Thread, nap: int) -> bool:
		var t0 := Time.get_ticks_msec()
		while thread.is_alive() and Time.get_ticks_msec() - t0 < PATIENCE:
			var till := Time.get_ticks_usec() + ANSWER
			while thread.is_alive() and Time.get_ticks_usec() < till:
				RenderingServer.force_sync()
			OS.delay_usec(nap)
		return not thread.is_alive()

	## Only when the game closes with a build still going.
	func _exit_tree() -> void:
		line.erase(self)
		if at_work():
			_dropped = true
			get_tree().auto_accept_quit = true
			var t0 := Time.get_ticks_msec()
			var done := answer(_thread, NAP)
			print_verbose("Loading: waited %d ms for the builder" % (Time.get_ticks_msec() - t0))
			if not done:
				push_warning("Loading: a city was still being built")
				stuck.append(_thread)
			else:
				made = _thread.wait_to_finish() as Node
		_discard()
