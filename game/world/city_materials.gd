class_name CityMaterials
extends RefCounted
## One shared copy of each city material, and the weather knobs on all of them.

const TEX := "res://assets/city/tex/"
const SH := "res://world/shaders/"

static var _all := {} ## StringName -> ShaderMaterial
static var _env := {"wetness": 0.0, "rain": 0.0, "night": 0.0, "wind": 0.3, "boost": 0.0, "rings": 1.0, "corners": 0.0}


static func get_mat(n: StringName) -> ShaderMaterial:
	if _all.has(n):
		return _all[n]
	var m := ShaderMaterial.new()
	var file := {&"city": "city", &"kit": "kit", &"tiles": "tiles", &"tiles_far": "tiles", &"foliage": "foliage",
		&"glass": "glass", &"water": "water", &"cloth": "cloth", &"contact": "contact", &"eye": "eye", &"foot": "foot"}[n] as String
	m.shader = load(SH + file + ".gdshader")
	match n:
		&"contact", &"eye", &"foot":
			pass
		&"foliage":
			m.set_shader_parameter(&"t_leaf", load(TEX + "foliage.png"))
			m.set_shader_parameter(&"t_leaf_n", load(TEX + "foliage_normal.png"))
		&"glass", &"water":
			m.set_shader_parameter(&"t_noise", load(TEX + "city_noise.png"))
		_:
			m.set_shader_parameter(&"t_albedo", load(TEX + "city_albedo.png"))
			m.set_shader_parameter(&"t_surface", load(TEX + "city_surface.png"))
			m.set_shader_parameter(&"t_noise", load(TEX + "city_noise.png"))
	if n == &"tiles_far":
		m.set_shader_parameter(&"far_mesh", true)
	for k: String in _env:
		m.set_shader_parameter(k, _env[k])
	_all[n] = m
	return m


## Weather and time of day: wetness, rain, night (0..1) and wind (0..1); boost, the bold patterns; rings, those where drops land;
## corners, painted dark corners for the levels without SSAO.
static func set_env(key: String, v: float) -> void:
	_env[key] = v
	for n: StringName in _all:
		(_all[n] as ShaderMaterial).set_shader_parameter(key, v)


static func env(key: String) -> float:
	return _env[key]


static func noise() -> Texture2D:
	return load(TEX + "city_noise.png")
