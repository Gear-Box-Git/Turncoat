class_name Loading
extends CanvasLayer
## A cloth soaking up dye while the next scene gets ready. Lives on the root so
## that it survives the change of scene.
##   Loading.go("res://missions/play.tscn", "The Purple Room")
## Any scene with `var loading_progress: float` keeps it up until that reaches 1.

const GIVE_UP := 90.0

static var instance: Loading

var title := ""
var line := ""
var shown := 0.0
var target := 0.0
var _bar: DyeSwatch
var _from := 0
var _to := 0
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
	var s := begin(t, l)
	s._old_scene = s.get_tree().current_scene
	s._waiting = true
	await s.get_tree().process_frame
	await s.get_tree().process_frame
	Game.goto_scene(path)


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
	shown = move_toward(shown, target, dt * (2.5 if target >= 1.0 else 0.8))
	_bar.turning(_from, _to, shown)
	if shown >= 1.0:
		_root.modulate.a -= dt * 4.0
		if _root.modulate.a <= 0.0:
			instance = null
			queue_free()


func _input(_e: InputEvent) -> void:
	if shown < 1.0:
		get_viewport().set_input_as_handled()
