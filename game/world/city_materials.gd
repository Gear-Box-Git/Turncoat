class_name CityMaterials
extends RefCounted
## One shared copy of each city material, and the weather knobs on all of them.

const TEX := "res://assets/city/tex/"
const SH := "res://world/shaders/"

static var _all := {} ## StringName -> ShaderMaterial
static var _env := {"wetness": 0.0, "rain": 0.0, "night": 0.0, "wind": 0.3, "boost": 0.0, "rings": 1.0, "corners": 0.0, "street": 1.0, "sun_way": Vector3.UP, "bounce": Vector3.ZERO, "t_shade": null}


static func get_mat(n: StringName) -> ShaderMaterial:
	if _all.has(n):
		return _all[n]
	var m := ShaderMaterial.new()
	var file := {&"city": "city", &"kit": "kit", &"tiles": "tiles", &"tiles_far": "tiles", &"foliage": "foliage",
		&"glass": "glass", &"water": "water", &"water_low": "water_low", &"boat": "kit", &"boat_out": "kit", &"cloth": "cloth", &"contact": "contact", &"eye": "eye",
		&"life": "life", &"smoke": "smoke", &"grime": "grime", &"foot": "foot"}[n] as String
	m.shader = load(SH + file + ".gdshader")
	match n:
		&"contact", &"eye", &"life", &"foot":
			pass
		&"foliage":
			m.set_shader_parameter(&"t_leaf", load(TEX + "foliage.png"))
			m.set_shader_parameter(&"t_leaf_n", load(TEX + "foliage_normal.png"))
		&"glass", &"water", &"water_low", &"smoke", &"grime":
			m.set_shader_parameter(&"t_noise", load(TEX + "city_noise.png"))
			m.render_priority = 1 if n == &"smoke" else 0 # smoke is drawn after the water behind it
		_:
			m.set_shader_parameter(&"t_albedo", load(TEX + "city_albedo.png"))
			m.set_shader_parameter(&"t_surface", load(TEX + "city_surface.png"))
			m.set_shader_parameter(&"t_noise", load(TEX + "city_noise.png"))
	if n == &"tiles_far":
		m.set_shader_parameter(&"far_mesh", true)
	if n == &"boat" or n == &"boat_out": # rowing boats roll more than ships
		m.set_shader_parameter(&"rock", 0.035 if n == &"boat" else 0.02)
	for k: String in _env:
		m.set_shader_parameter(k, _env[k])
	_all[n] = m
	return m


## Weather and time of day: wetness, rain, night (0..1) and wind (0..1); boost, the bold patterns; rings, those where drops land;
## corners, painted dark corners for the levels without SSAO.
static func set_env(key: String, v: Variant) -> void:
	_env[key] = v
	for n: StringName in _all:
		(_all[n] as ShaderMaterial).set_shader_parameter(key, v)


static func env(key: String) -> float:
	return _env[key]


static func noise() -> Texture2D:
	return load(TEX + "city_noise.png")


## The water that suits the quality setting.
static func water() -> ShaderMaterial:
	return get_mat(&"water" if int(Settings.get_v("quality")) >= 2 else &"water_low")
