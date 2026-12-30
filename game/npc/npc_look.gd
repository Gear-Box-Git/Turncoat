class_name NpcLook
extends Node3D
## What a person looks like. Uses CharacterVisual and a real model when they
## exist, and a plain stand-in figure until then.

const VISUAL := "res://player/character_visual.gd"
const MODELS := "res://assets/characters/%s.glb"
const FOLK: Array[String] = ["folk_a", "folk_b", "folk_c", "folk_d", "folk_e", "folk_f"]
const SKIN: Array[String] = ["f1c9a5", "d9a066", "a86b3c", "6f4425", "e6b48c", "8a5630"]
const BRASS := Color("c79a3a")
const WARDEN_COAT := Color("1c1d22")
const STORY: Array[String] = ["oda", "mordant", "judge"] ## met face to face: the full figure
const BODY_AFTER := 0.35 ## seconds from the eyes to the body when someone turns
## Clips that look where the hands are, or up and down the street.
const OWN_EYES: Array[StringName] = [&"browse", &"call", &"fold", &"sweep", &"sit", &"shade_eyes", &"look_about"]

static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}

var actor: Node3D ## CharacterVisual, or null for the stand-in
var helmet: Node3D
var basket: Node3D
var _arm: Node3D
var _now: StringName = &""
var _speed := 1.0
var _helmet_vel := Vector3.ZERO
var _rolling := false
var _helmet_rest := Transform3D.IDENTITY
var _wobble := 0.0
var _gaze := Vector3.INF
var _body_in := 0.0


func build(model: String, dye: int, seed_id: int) -> void:
	if ResourceLoader.exists(VISUAL) and ResourceLoader.exists(MODELS % model):
		_build_actor(model, dye, seed_id)
	if actor == null:
		_build_stand_in(model, dye, seed_id)


func play(anim: StringName, speed := 1.0) -> void:
	if anim == _now and absf(speed - _speed) < 0.15:
		return
	_now = anim
	_speed = speed
	if actor:
		if anim in [&"walk", &"jog", &"sprint"]:
			actor.call(&"play", anim, 0.25, speed)
		else:
			actor.call(&"act", anim, speed)
		_aim()
	elif _arm:
		_arm.visible = anim in [&"point", &"throw", &"shout"]


## Look at a point near someone's feet, or INF for nothing: eyes, then head. True
## once the body should follow.
func turns_to(at: Vector3, dt: float) -> bool:
	if at == Vector3.INF:
		if _gaze != at:
			_gaze = at
			_aim()
		return false
	if _gaze == Vector3.INF or _gaze.distance_squared_to(at) > 4.0:
		_body_in = BODY_AFTER
	_body_in -= dt
	if _gaze != at:
		_gaze = at
		_aim()
	return _body_in <= 0.0


func _aim() -> void:
	if actor:
		actor.call(&"look_towards", null if _gaze == Vector3.INF or _now in OWN_EYES else _gaze + Vector3.UP * 1.45)


## An expression that stays: see Acting.MOODS.
func mood(m: StringName) -> void:
	if actor:
		actor.call(&"mood", m)


func walk(speed: float) -> void:
	if speed < 2.4:
		play(&"walk", speed / 1.4)
	elif speed < 6.6:
		play(&"jog", speed / 4.6)
	else:
		play(&"sprint", speed / 7.4)


func carry(on: bool) -> void:
	if on and basket == null:
		basket = _part("basket", CylinderMesh.new(), _flat(Color("9a6b3a")), Vector3(0, 1.0, -0.36))
	if basket:
		basket.visible = on


func helmet_off() -> void:
	if helmet == null:
		return
	_rolling = true
	_helmet_rest = helmet.transform
	helmet.top_level = true
	helmet.global_position = global_position + Vector3.UP * 1.7
	_helmet_vel = (global_basis * Vector3(randf_range(-1.0, 1.0), 0, -1.6)) + Vector3.UP * 1.5


func helmet_on() -> void:
	if helmet == null or not _rolling:
		return
	_rolling = false
	helmet.top_level = false
	helmet.transform = _helmet_rest


## Under a sheet: a struggling lump. Returns to normal with on = false.
func lump(on: bool) -> void:
	if actor == null:
		scale = Vector3(1.25, 0.6, 1.25) if on else Vector3.ONE
	play(&"struggle" if on else &"idle")


## Only needed while buried.
func tick(dt: float, floor_y: float) -> void:
	_wobble += dt
	rotation.z = sin(_wobble * 11.0) * 0.12 if _rolling else 0.0
	if not _rolling:
		return
	_helmet_vel.y -= 9.8 * dt
	var p := helmet.global_position + _helmet_vel * dt
	if p.y < floor_y + 0.12:
		p.y = floor_y + 0.12
		_helmet_vel = Vector3(_helmet_vel.x * (1.0 - dt * 0.8), absf(_helmet_vel.y) * 0.35, _helmet_vel.z * (1.0 - dt * 0.8))
	helmet.global_position = p
	helmet.rotate_x(-_helmet_vel.length() * dt * 4.0)


func _build_actor(model: String, dye: int, seed_id: int) -> void:
	var script: GDScript = load(VISUAL)
	if script == null or not script.can_instantiate():
		return
	var cast: Variant = script.get_script_constant_map().get("CastData")
	if cast is GDScript and not (cast as GDScript).get_script_constant_map().get("CAST", {}).has(model):
		return
	var v: Node3D = script.call(&"create", model, model not in STORY)
	if not v.has_method(&"play"):
		v.free() ## the model is there but can't move yet
		return
	add_child(v)
	if model not in STORY:
		v.call(&"vary", seed_id) ## a witness looks the same whenever you meet them
	if model != "warden":
		v.call(&"set_dye", maxi(dye, 0), maxi(dye, 0), 1.0)
	actor = v
	helmet = v.find_child("*elmet*", true, false) as Node3D


func _build_stand_in(model: String, dye: int, seed_id: int) -> void:
	var stiff := model in ["warden", "judge", "mordant"]
	var coat := CylinderMesh.new()
	coat.top_radius = 0.2
	coat.bottom_radius = 0.33
	coat.height = 1.15
	coat.radial_segments = 14
	coat.rings = 1
	var body := _part("coat", coat, _cloth(), Vector3(0, 0.87, 0))
	var c := Dye.color(maxi(dye, 0))
	if model == "warden":
		c = WARDEN_COAT
	elif model == "judge" or model == "mordant":
		c = Dye.color(Dye.PURPLE)
	body.set_instance_shader_parameter(&"cloth_colour", c)
	body.set_instance_shader_parameter(&"pattern", 0 if model == "warden" else maxi(dye, 0))
	_part("legs", _cylinder(0.13, 0.42), _flat(Color("3a3029")), Vector3(0, 0.21, 0))
	var head := SphereMesh.new()
	head.radius = 0.125
	head.height = 0.29
	_part("head", head, _flat(Color(SKIN[seed_id % SKIN.size()])), Vector3(0, 1.6, 0))
	if model == "warden":
		_part("belt", _cylinder(0.27, 0.07), _flat(Color("5b3b22")), Vector3(0, 0.98, 0))
		helmet = Node3D.new()
		add_child(helmet)
		helmet.position = Vector3(0, 1.76, 0)
		var dome := SphereMesh.new()
		dome.radius = 0.155
		dome.height = 0.2
		dome.is_hemisphere = true
		_part("dome", dome, _brass(), Vector3(0, -0.07, 0), helmet)
		_part("brim", _cylinder(0.215, 0.018), _brass(), Vector3(0, -0.07, 0), helmet)
	elif not stiff:
		var hair := SphereMesh.new()
		hair.radius = 0.14
		hair.height = 0.2
		_part("hair", hair, _flat(Color("2a1c14") if seed_id % 3 else Color("8d8178")), Vector3(0, 1.68, 0.03))
	_arm = _part("arm", _cylinder(0.05, 0.62), _flat(WARDEN_COAT if model == "warden" else c), Vector3(0.18, 1.32, -0.34))
	_arm.rotation.x = PI / 2
	_arm.visible = false


func _part(key: String, mesh: Mesh, mat: Material, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	if not _meshes.has(key):
		_meshes[key] = mesh
	if key == "basket":
		mesh.top_radius = 0.24
		mesh.bottom_radius = 0.17
		mesh.height = 0.2
	var m := MeshInstance3D.new()
	m.mesh = _meshes[key]
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m


static func _cylinder(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 0
	return c


static func _cloth() -> Material:
	if not _mats.has("cloth"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://npc/person.gdshader")
		_mats["cloth"] = m
	return _mats["cloth"]


static func _flat(c: Color) -> Material:
	if not _mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		_mats[c] = m
	return _mats[c]


static func _brass() -> Material:
	var m: StandardMaterial3D = _flat(BRASS)
	m.metallic = 0.85
	m.roughness = 0.32
	return m
