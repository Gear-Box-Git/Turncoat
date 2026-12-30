class_name HubFigure
extends Node3D
## Somebody standing in the laundry. Uses the real character when its model is
## there, and a turned wooden-doll stand-in when it is not.

const VISUAL := "res://player/character_visual.gd"

var visual: Node3D
var _coat: Array[StandardMaterial3D] = []


static func make(who: String, dye: Color, height: float) -> HubFigure:
	var f := HubFigure.new()
	if ResourceLoader.exists("res://assets/characters/%s.glb" % who) \
			and ResourceLoader.exists("res://assets/characters/anims.res") and ResourceLoader.exists(VISUAL):
		f._real(who)
	if f.visual == null:
		f._doll(who, dye, height)
	return f


func _real(who: String) -> void:
	var s: GDScript = load(VISUAL)
	if s == null or not s.can_instantiate():
		return
	var v: Variant = s.call("create", who) if _has_static(s, "create") else s.new()
	if not v is Node3D:
		return
	if v.has_method("setup"):
		v.call("setup", who)
	visual = v
	add_child(visual)
	if visual.has_method("play"):
		visual.call_deferred("play", &"idle", 0.2, 1.0)


func _has_static(s: GDScript, m: String) -> bool:
	for d in s.get_script_method_list():
		if d.name == m:
			return true
	return false


func set_dye(d: int, from := -1) -> void:
	if visual != null and visual.has_method("set_dye"):
		if from < 0 or not is_inside_tree():
			visual.call("set_dye", d, d, 1.0)
		else:
			var t := create_tween()
			t.tween_method(func(k: float) -> void: visual.call("set_dye", from, d, k), 0.0, 1.0, 1.0)
		return
	for m in _coat:
		if is_inside_tree():
			create_tween().tween_property(m, "albedo_color", Dye.color(d), 0.6)
		else:
			m.albedo_color = Dye.color(d)


func _doll(who: String, dye: Color, h: float) -> void:
	var k := h / 1.7
	var coat := RoomKit.plain(dye, 0.85)
	_coat.append(coat)
	var skin := RoomKit.plain(Color("7a4a30") if who == "ilo" else Color("9a6a4c"), 0.6)
	var hair := RoomKit.plain(Color("1d1512") if who == "ilo" else Color("e9e4dc"), 0.95)
	var dark := RoomKit.plain(Color("3a2418"), 0.7)
	var body := Node3D.new()
	body.scale = Vector3.ONE * k
	add_child(body)
	var hem := 0.34 if who == "ilo" else 0.16
	var skirt := RoomKit.add(body, RoomKit.lathe([[0.0, 0.93], [0.31, hem], [0.30, hem + 0.02], [0.24, 0.55], [0.17, 0.85], [0.155, 0.95], [0.165, 1.05], [0.19, 1.22], [0.18, 1.33], [0.12, 1.41], [0.06, 1.44]]), coat, Vector3.ZERO)
	skirt.scale = Vector3(1, 1, 0.74)
	RoomKit.add(body, RoomKit.lathe([[0.162, 0.93], [0.17, 0.94], [0.17, 0.98], [0.162, 0.99]]), dark, Vector3.ZERO).scale = Vector3(1, 1, 0.76)
	for s: float in [-1.0, 1.0]:
		RoomKit.add(body, RoomKit.lathe([[0.0, 0.0], [0.055, 0.01], [0.05, 0.3], [0.06, 0.5], [0.05, 0.7]]), dark, Vector3(s * 0.09, 0, 0))
		RoomKit.add(body, RoomKit.block(Vector3(0.1, 0.07, 0.24), 0.03), dark, Vector3(s * 0.09, 0.035, -0.05))
		RoomKit.add(body, RoomKit.lathe([[0.0, -0.62], [0.035, -0.6], [0.04, -0.35], [0.05, -0.05], [0.0, 0.0]]), coat, Vector3(s * 0.2, 1.36, 0), Vector3(0, 0, s * 9))
		RoomKit.add(body, RoomKit.ball(0.042), skin, Vector3(s * 0.3, 0.72, -0.01))
	RoomKit.add(body, RoomKit.lathe([[0.05, 1.4], [0.048, 1.5]]), skin, Vector3.ZERO)
	var head := RoomKit.add(body, RoomKit.ball(0.105), skin, Vector3(0, 1.6, 0))
	head.scale = Vector3(0.88, 1.12, 1.0)
	if who == "ilo":
		for i in 26:
			var a := i * 2.399
			var y := lerpf(1.0, -0.35, i / 25.0)
			var r := sqrt(maxf(0.0, 1.0 - y * y))
			var at := Vector3(cos(a) * r, y, sin(a) * r)
			if at.z < -0.45 and at.y < 0.45:
				continue
			RoomKit.add(body, RoomKit.ball(0.055), hair, Vector3(0, 1.63, 0.01) + at * 0.1)
		RoomKit.add(body, RoomKit.lathe([[0.075, 1.40], [0.105, 1.42], [0.1, 1.47], [0.07, 1.49]]), RoomKit.plain(Color("f0e6cf"), 0.9), Vector3.ZERO)
	else:
		var cap := RoomKit.add(body, RoomKit.ball(0.112), hair, Vector3(0, 1.625, 0.022))
		cap.scale = Vector3(0.92, 1.05, 1.0)
		RoomKit.add(body, RoomKit.ball(0.06), hair, Vector3(0, 1.78, 0.03))
		RoomKit.add(body, RoomKit.lathe([[0.08, 1.38], [0.12, 1.40], [0.1, 1.46], [0.07, 1.47]]), RoomKit.plain(Dye.color(Dye.YELLOW), 0.9), Vector3.ZERO)
