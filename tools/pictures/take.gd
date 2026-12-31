extends Node
## One picture for the README, straight from the running game: a fixed job, day and seed, a player
## moved by a script through the same controls as a person, and a camera that stands still.
## Run by take.py, which has the list of names. Nothing is drawn until the moment of the picture.
##   godot --path game --fixed-fps 60 -s tools/characters/preview/late.gd -- tools/pictures/take.gd <name> <out.jpg>

const LARGEST := 390 * 1024 ## bytes

## job, day, crowd, wardens: who is there. coat: what Ilo starts in. from, way: where they start and run to.
## go: seconds the town lives before Ilo sets off. jump: metres run before the leap. at: seconds after that, or
## the state of the player, when the picture is taken, then `more` seconds. after: wardens, metres behind. eye, to, fov: the camera; none is the player's own, with the HUD.
const SHOTS := {
	"cloth": {"job": "running_orange", "from": Vector3(-28.8, 9.7, 55.2), "way": Vector3(0, 0, 1), "at": "coat", "more": 0.22,
		"eye": Vector3(-31.2, 11.4, 64.5), "to": Vector3(-28.0, 10.7, 59.0), "fov": 60.0},
	"swing": {"job": "running_orange", "from": Vector3(-28.9, 9.7, 60.0), "way": Vector3(0, 0, -1), "jump": 5.5, "at": "swing", "more": 0.5,
		"eye": Vector3(-34.4, 11.5, 50.6), "to": Vector3(-28.6, 10.6, 48.9), "fov": 58.0},
	"harbour": {"job": "swinging_crane", "from": Vector3(-64.0, 9.7, -46.4), "look": Vector3(-90, 9, -30), "at": 1.0,
		"eye": Vector3(-61.0, 11.5, -49.5), "to": Vector3(-84, 3, -30), "fov": 65.0},
	"dome": {"job": "before_noon", "from": Vector3(3.4, 9.7, 40.6), "look": Vector3(-8, 9, 8), "at": 1.0,
		"eye": Vector3(5.0, 11.4, 44.5), "to": Vector3(-8, 10, 8), "fov": 55.0},
	"stares": {"job": "first_wash", "coat": Dye.BLUE, "from": Vector3(50.0, 0.1, 40.0), "look": Vector3(50, 0, 30), "go": 7.0, "at": 2.0,
		"eye": Vector3(50.0, 2.6, 34.5), "to": Vector3(50.0, 1.0, 42.0), "fov": 60.0},
	"hunt": {"job": "running_orange", "coat": Dye.BLUE, "from": Vector3(-30.6, 0.1, 50.0), "way": Vector3(-1, 0, 0), "after": [3.0, 3.6, 4.8], "at": 0.9,
		"eye": Vector3(-40.5, 1.5, 48.3), "to": Vector3(-33.0, 1.1, 49.7), "fov": 44.0},
	"finale": {"job": "everyones_colours", "stages": ["first", "rest", "end"], "from": Vector3(-2.5, 0.1, 25.0), "look": Vector3(-7, 0, 17), "at": 0.5,
		"eye": Vector3(-1.3, 3.1, 28.7), "to": Vector3(-4.4, 1.5, 17), "fov": 62.0},
	"play": {"job": "running_orange", "route": "messenger", "at": 20.0},
}

var play: Play
var spec := {}
var _start := Vector3.ZERO
var _going := false
var _leapt := false


func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	RenderingServer.render_loop_enabled = false # drawn only for the picture; needs --fixed-fps
	Settings.values.quality = int(OS.get_environment("QUALITY")) if OS.has_environment("QUALITY") else 3
	Settings.call(&"_apply_display")
	get_window().disable_3d = true
	if a[0] == "laundry":
		await _laundry()
	else:
		spec = SHOTS[a[0]]
		await _city()
	await _take(a[1])
	for i in range(2, a.size()): # other cameras for the same moment, to choose from
		var n := a[i].split_floats(",")
		play.rig.camera.fov = n[6]
		play.rig.camera.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]))
		await _take(a[1].replace(".jpg", "_%d.jpg" % (i - 1)))
	get_tree().quit()


func _laundry() -> void:
	Save.data.coat = Dye.ORANGE
	add_child(load("res://hub/laundry.tscn").instantiate())
	await _wait(3.0)


func _city() -> void:
	play = Play.new()
	play.process_mode = Node.PROCESS_MODE_PAUSABLE
	play.cfg = {"job": spec.job, "day": spec.get("day", 0), "quiet": true, "fresh": true, "bot": spec.has("route"), "route": spec.get("route", "")}
	add_child(play)
	while not play.ready_to_play:
		await get_tree().process_frame
	if spec.has("route"):
		await _wait(spec.at)
		return
	play.hud.visible = false
	play.coach.process_mode = Node.PROCESS_MODE_DISABLED
	var p := play.player
	var way: Vector3 = spec.get("way", (spec.get("look", spec.from + Vector3.FORWARD) - spec.from) * Vector3(1, 0, 1)).normalized()
	p.driver = Mover.new(self, way)
	p.warp(Transform3D(Basis.looking_at(way), spec.from))
	p.coat.set_dry(spec.get("coat", Dye.NONE))
	play.rig.set_process(false)
	play.rig.set_physics_process(false)
	play.rig.camera.top_level = true
	play.rig.camera.fov = spec.fov
	play.rig.camera.look_at_from_position(spec.eye, spec.to)
	await _wait(spec.get("go", 3.0))
	for id: String in spec.get("stages", []): # the town answers each letter in turn
		play.runner.enter(play.def.stages.find_custom(func(e: Dictionary) -> bool: return e.id == id))
		await _wait(14.0)
	if spec.has("stages"): # by now a warden has walked him out of the quarter
		play.crowd.hunt.give_up()
		play.crowd.immune_until = INF
		p.warp(Transform3D(Basis.looking_at(way), spec.from))
		await _wait(3.0)
	if spec.has("after"):
		_chase(p, way)
		await _wait(0.6)
	_start = p.global_position
	_going = spec.has("way")
	if spec.at is String:
		var dye := p.coat.dye
		for i in 600:
			await get_tree().physics_frame
			if p.state == spec.at or (spec.at == "coat" and p.coat.dye != dye):
				break
		await _wait(spec.more)
	else:
		await _wait(spec.at)
	print("%s: Ilo %s at %s in %s" % [spec.job, p.state, p.global_position.snappedf(0.1), Dye.label(p.coat.dye)])


## Wardens on Ilo's heels, this many metres behind, two abreast.
func _chase(p: Player, way: Vector3) -> void:
	var first: Warden = null
	for i in spec.after.size():
		var w: Warden = play.crowd.wardens[i]
		w.home = null
		w.yaw = atan2(-way.x, -way.z)
		w.place(p.global_position - way * float(spec.after[i]) + way.cross(Vector3.UP) * (0.9 if i % 2 else -0.7))
		first = w if first == null else first
	play.crowd.raise_hunt(first, p.coat.dye)


func _wait(s: float) -> void:
	for i in roundi(s * 60.0):
		await get_tree().physics_frame


func _take(path: String) -> void:
	get_tree().paused = true
	if spec.has("route"): # the HUD hides itself in a pause
		play.hud.process_mode = Node.PROCESS_MODE_DISABLED
		play.hud.root.visible = true
	get_window().disable_3d = false
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	for q: float in [0.92, 0.88, 0.84, 0.8, 0.75, 0.7]:
		var jpg := img.save_jpg_to_buffer(q)
		if jpg.size() < LARGEST or q == 0.7:
			FileAccess.open(path, FileAccess.WRITE).store_buffer(jpg)
			print("%s %dx%d, %d KB at %.2f" % [path.get_file(), img.get_width(), img.get_height(), jpg.size() / 1024, q])
			return


## Runs one way, and leaps once.
class Mover:
	var who: Node
	var way: Vector3

	func _init(p_who: Node, p_way: Vector3) -> void:
		who = p_who
		way = p_way

	func fill(i: PlayerIntent, p: Node3D, _dt: float) -> void:
		i.look = way
		i.dir = way if who._going else Vector3.ZERO
		i.run = who._going
		i.jump = who._going and not who._leapt and who.spec.has("jump") and (p.global_position - who._start).dot(way) > who.spec.jump
		who._leapt = who._leapt or i.jump
		i.jump_held = who._leapt
