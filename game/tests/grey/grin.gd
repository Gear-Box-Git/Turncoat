class_name GrinStreet
extends MoveBench
## The first playable street: two roofs, a red sheet and a blue one.
##   godot --path game res://tests/grey/grin.tscn            play it
##   godot --path game res://tests/grey/grin.tscn -- --bot   watch the bot
## Red is wet, blue is wet: roof, line, banner, street, and home purple.

const START := Vector3(-7, 6.45, 9)

var rig: CameraRig
var bot: BotDriver
var _hint: Label


func _ready() -> void:
	_street()
	_cloth()
	if visuals:
		light(self)
	spawn(START, Vector3.FORWARD)
	rig = CameraRig.new()
	add_child(rig)
	rig.follow(player)
	rig.camera.make_current()
	if OS.get_cmdline_user_args().has("--bot"):
		bot = BotDriver.along(route())
		player.driver = bot
	else:
		var h := HumanDriver.new(rig)
		add_child(h)
		player.driver = h
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_labels()


## West house x -11..-3, east house x 3..11, street 6 m wide along Z.
func _street() -> void:
	floor_at(0.0, 40.0)
	# west: two roofs with a 3.5 m alley and a parapet
	box(Vector3(-11, 0, 2), Vector3(8, 6.4, 12))
	box(Vector3(-11, 0, -12), Vector3(8, 6.4, 10.5))
	box(Vector3(-11, 6.4, -12), Vector3(8, 0.7, 0.25))
	box(Vector3(-9.5, 6.4, 4), Vector3(1.2, 1.0, 0.6), &"tile") # chimney stub to vault
	# east: one taller house with a pitched top, a sill course and a lean-to
	box(Vector3(3, 0, -12), Vector3(8, 9.0, 16))
	box(Vector3(2.7, 5.0, -12), Vector3(0.3, 0.25, 16)) # cornice
	slope(Vector3(7, 10.05, -4), Vector3(8.4, 0.3, 7.0), Vector3(24, 0, 0))
	box(Vector3(3, 0, 6), Vector3(8, 3.4, 8))
	add_child(ClimbSurface.make("trellis", Vector2(1.8, 5.5), Vector3(7, 3.4, 4.05), Vector3.BACK))
	add_child(Beam.make(Vector3(-3.4, 6.4, -9), Vector3(3.2, 6.4, -9)))
	box(Vector3(-2.2, 0, 10), Vector3(1.4, 0.9, 1.0), &"wood")
	box(Vector3(0.6, 0, -4), Vector3(1.6, 1.1, 0.8), &"wood")
	for k in 6:
		box(Vector3(-11 - 2.2, 0, 13.6 - k * 0.5), Vector3(2.2, 0.2 * (k + 1), 0.5))


func _cloth() -> void:
	var red := SwingLine.make(Vector3(-3, 3.0, 3.5), Vector3(3, 3.0, 3.5))
	add_child(red)
	red.hang(Cloth.make(Dye.RED, true, Vector2(3.2, 2.5)))
	var blue := SwingLine.make(Vector3(-3, 3.0, -3.0), Vector3(3, 3.0, -3.0))
	add_child(blue)
	blue.hang(Cloth.make(Dye.BLUE, true, Vector2(3.2, 2.5)))
	add_child(SwingLine.make(Vector3(-3, 8.6, 0.2), Vector3(3, 9.4, 0.2)))
	add_child(Banner.make_banner(Vector3(2.62, 9.0, -5.6), Vector3(2.62, 1.0, -5.6), Vector3.LEFT, 2.2, Dye.BLUE, true))
	for row: Array in [[Vector3(-3, 3.3, 9), Vector3.RIGHT, true], [Vector3(-3, 3.3, -6), Vector3.RIGHT, false]]:
		var a := Awning.make_awning(3.0, 1.9, Dye.RED, row[2])
		a.transform = Transform3D(Basis.looking_at(-(row[1] as Vector3)), row[0])
		add_child(a)


static func route() -> Array:
	return [
		{"to": Vector3(-8.9, 6.4, 3.0), "via": "vault", "pace": "sprint"},
		{"to": Vector3(-7, 6.4, -4.0), "via": "jump", "pace": "jog"},
		{"to": Vector3(-4.5, 6.4, -9.0)},
		{"to": Vector3(2.0, 6.4, -9.0)},
		{"to": Vector3(5.0, 9.0, -9.0), "via": "climb"},
		{"to": Vector3(0.0, 0, -6.4), "via": "banner", "at": Vector3(2.62, 9, -5.6)},
		{"to": Vector3(-0.8, 0, -5.0), "pace": "sprint"},
		{"to": Vector3(-0.8, 0, 6.5), "pace": "sprint"},
	]


## Plain daylight for a grey stage.
static func light(on: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	on.add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.76, 0.88)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.78, 0.9)
	e.ambient_light_energy = 0.55
	var w := WorldEnvironment.new()
	w.environment = e
	on.add_child(w)


func _labels() -> void:
	var layer := CanvasLayer.new()
	_hint = Label.new()
	_hint.position = Vector2(24, 20)
	_hint.add_theme_font_size_override(&"font_size", 22)
	_hint.add_theme_color_override(&"font_color", Color(0.06, 0.15, 0.3))
	layer.add_child(_hint)
	add_child(layer)


func _process(_dt: float) -> void:
	if _hint == null:
		return
	_hint.text = "%s  %.1f m/s  coat %s %d%%%s\nMove, Run, Jump, Slide, Let go, Use. Esc frees the mouse." % [
		player.state, player.speed(), Dye.label(player.coat.dye), int(player.coat.fraction() * 100),
		"  wet" if player.coat.is_wet() else ""]


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
