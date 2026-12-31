class_name Weather
extends Node3D
## Sun, sky, haze, rain and lanterns. City owns one; missions may call change().

## amb: how much of the sky's light gets into the shade, 0..1. sky: how bright it is.
const LOOKS := {
	"clear": {"sun": "ffdcc0", "energy": 3.7, "elev": 41.0, "azim": 302.0, "amb": 0.36, "zen": "86a0b8", "hor": "efe6d6", "haze": "d9cdba", "fog": 0.74, "near": 48.0, "far": 420.0,
		"cloud": 0.2, "dark": 0.0, "wet": 0.0, "rain": 0.0, "night": 0.0, "exposure": 0.67, "sky": 1.45},
	"overcast": {"sun": "fff4e2", "energy": 0.9, "elev": 55.0, "azim": 302.0, "amb": 0.8, "zen": "8294a8", "hor": "d5d8d8", "haze": "c2c8cb", "fog": 0.85, "near": 18.0, "far": 330.0,
		"cloud": 0.85, "dark": 0.55, "wet": 0.12, "rain": 0.0, "night": 0.0, "exposure": 1.05, "sky": 0.95},
	"rain": {"sun": "dfe9f4", "energy": 0.55, "elev": 58.0, "azim": 302.0, "amb": 0.85, "zen": "5f7387", "hor": "b4c1ca", "haze": "93a3af", "fog": 0.96, "near": 6.0, "far": 210.0,
		"cloud": 0.95, "dark": 0.85, "wet": 1.0, "rain": 1.0, "night": 0.4, "exposure": 1.2, "sky": 0.85},
	"dusk": {"sun": "ffb273", "energy": 2.0, "elev": 11.0, "azim": 236.0, "amb": 0.9, "zen": "4f66a0", "hor": "f2c69e", "haze": "cfa58c", "fog": 0.8, "near": 25.0, "far": 380.0,
		"cloud": 0.45, "dark": 0.1, "wet": 0.0, "rain": 0.0, "night": 0.55, "exposure": 1.05, "sky": 0.8},
	"night": {"sun": "a8c0ee", "energy": 0.4, "elev": 38.0, "azim": 205.0, "amb": 0.6, "zen": "0f1a30", "hor": "2b3a59", "haze": "1f2b44", "fog": 0.88, "near": 15.0, "far": 300.0,
		"cloud": 0.35, "dark": 0.3, "wet": 0.05, "rain": 0.0, "night": 1.0, "exposure": 1.3, "sky": 0.85},
}
const LANTERN := 5.0
const BOUNCE := 0.1 ## of the sun's light, from the lit side of a street to the other
const AIR := 0.12 ## light from everywhere, where the sky's is held back
const NIGHT_AIR := Color(0.55, 0.68, 1.0) ## moonlight that has wandered: enough to see where a dark lane goes
const NIGHT_GLOW := 0.34 ## how bright that is; lamps must stay far brighter, because dark means safe
const ROOM_AIR := Color(0.72, 0.62, 0.53) ## what the walls of a room throw back

var look := "clear"
var wind := 0.35
var env: Environment
var sun: DirectionalLight3D

var _now := {} ## current numbers, eased towards the look
var _from := {}
var _kept := {} ## the real numbers while show_look shows others
var _to := {}
var _t := 1.0
var _dur := 1.0
var _sky: ShaderMaterial
var _rain: MeshInstance3D
var _rain_mat: ShaderMaterial
var _look_in := 0.0
var _inside := -1.0 ## 0 outdoors .. 1 in a room; below 0 until first known
var _inside_to := 0.0
var _high := false ## the camera looks down on the streets


func setup(day: Dictionary) -> void:
	name = "Weather"
	look = day.weather if LOOKS.has(day.weather) else "clear"
	wind = day.wind
	_now = _resolve(look)
	_from = _now
	_to = _now
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 0.5
	add_child(sun)
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://world/shaders/sky.gdshader")
	_sky.set_shader_parameter(&"t_noise", CityMaterials.noise())
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH # clear up close, so that each row of roofs stands off the next
	env.fog_depth_curve = 0.8
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.03
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(FrameKeeper.new())
	_make_rain()


func _ready() -> void:
	_quality()
	_patterns()
	Settings.changed.connect(_on_setting)
	_apply()


func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_setting):
		Settings.changed.disconnect(_on_setting)


func _on_setting(key: String) -> void:
	if key == "quality":
		_quality()
	elif key == "patterns_boost":
		_patterns()


func _patterns() -> void:
	CityMaterials.set_env("boost", 1.0 if Settings.get_v("patterns_boost") else 0.0)


## Eases to another look over some seconds.
func change(to: String, seconds := 8.0, p_wind := -1.0) -> void:
	if not LOOKS.has(to):
		return
	look = to
	_from = _now.duplicate()
	_to = _resolve(to)
	_t = 0.0
	_dur = maxf(0.01, seconds)
	if p_wind >= 0.0:
		wind = p_wind
	Events.weather_changed.emit(to == "rain", wind)


## Straight to a look without telling anybody, to have it drawn; "" goes back to the real one.
func show_look(n: String) -> void:
	var real := _now
	_now = _resolve(n) if n != "" else real
	if n != "" and _kept.is_empty():
		_kept = real
	elif n == "" and not _kept.is_empty():
		_now = _kept
		_kept = {}
	_apply()


func is_raining() -> bool:
	return _now.rain > 0.3


## Quality.LEVELS says what each level spends.
func _quality() -> void:
	var l := Quality.now()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if l.splits == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = l.roofs if _high else l.reach
	sun.directional_shadow_fade_start = 0.8 if l.ssao else 0.65
	sun.light_angular_distance = 0.6 if l.ultra else 0.0 # edges that soften with distance cost a second set of samples
	sun.directional_shadow_blend_splits = l.splits > 2
	env.ssao_enabled = l.ssao
	env.ssao_radius = 1.1
	env.ssao_intensity = 3.0
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.2
	env.ssil_enabled = l.ultra
	env.ssr_max_steps = maxi(1, l.ssr)
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 1.6
	_reflect()
	env.glow_enabled = l.glow
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.volumetric_fog_enabled = l.ultra
	env.volumetric_fog_density = 0.002
	env.volumetric_fog_length = 120.0
	_rain.mesh = _streaks(l.streaks)
	CityMaterials.set_env("corners", 0.0 if l.ssao else 1.0)
	CityMaterials.set_env("rings", 1.0 if l.rings else 0.0)
	if is_inside_tree():
		for lamp: Light3D in get_tree().get_nodes_in_group(&"city_room_lamp"):
			lamp.shadow_enabled = l.lamps > 0
			lamp.shadow_blur = 1.5
		get_viewport().use_occlusion_culling = true
	CityMaterials.set_env("wind", wind)


func _reflect() -> void:
	var l := Quality.now()
	env.ssr_enabled = l.ultra or l.ssr > 0 and float(_now.wet) > 0.3


func _process(dt: float) -> void:
	if _t < 1.0:
		_t = minf(1.0, _t + dt / _dur)
		var k := smoothstep(0.0, 1.0, _t)
		for key: String in _to:
			_now[key] = lerp(_from[key], _to[key], k)
		_apply()
	_look_in -= dt
	if _look_in < 0.0:
		_look_in = 0.1
		var cam := get_viewport().get_camera_3d()
		var room := cam != null and Game.city is City and (Game.city as City).indoors(cam.global_position)
		_inside_to = 1.0 if room else 0.0
		var up := cam != null and cam.global_position.y > Quality.HIGH_UP - (2.0 if _high else 0.0)
		if up != _high:
			_high = up
			sun.directional_shadow_max_distance = Quality.now().roofs if up else Quality.now().reach
		_rain.visible = _now.rain > 0.01 and not room
	if _inside != _inside_to:
		# eyes take a moment to get used to a room; the open sky does not light it
		_inside = _inside_to if _inside < 0.0 else move_toward(_inside, _inside_to, dt * 2.0)
		_air()


func _air() -> void:
	var k := smoothstep(0.0, 1.0, _inside)
	CityMaterials.set_env("street", (1.0 - k) * (1.0 - 0.8 * _now.night)) # at night the lanterns do the lighting; the map knows nothing of rooms
	env.ambient_light_color = ROOM_AIR.lerp(NIGHT_AIR, _now.night * (1.0 - k))
	env.ambient_light_sky_contribution = lerpf(_now.amb, 0.2, k)
	env.ambient_light_energy = lerpf(lerpf(AIR, NIGHT_GLOW, _now.night), lerpf(0.4, 0.24, _now.night), k)


func _resolve(n: String) -> Dictionary:
	var out := {}
	for k: String in LOOKS[n]:
		var v: Variant = LOOKS[n][k]
		out[k] = Color.html(v) if v is String else v
	return out


func _apply() -> void:
	sun.light_color = _now.sun
	sun.light_energy = _now.energy
	sun.rotation_degrees = Vector3(-_now.elev, _now.azim, 0)
	_sky.set_shader_parameter(&"zenith", _now.zen)
	_sky.set_shader_parameter(&"horizon", _now.hor)
	_sky.set_shader_parameter(&"ground", (_now.haze as Color).darkened(0.08))
	_sky.set_shader_parameter(&"sun_col", _now.sun)
	_sky.set_shader_parameter(&"cloud", _now.cloud)
	_sky.set_shader_parameter(&"cloud_dark", _now.dark)
	_sky.set_shader_parameter(&"night", _now.night)
	env.background_energy_multiplier = _now.sky
	_air()
	env.fog_light_color = _now.haze
	env.fog_density = _now.fog
	env.fog_depth_begin = _now.near
	env.fog_depth_end = _now.far
	env.fog_aerial_perspective = 0.5
	env.tonemap_exposure = _now.exposure
	CityMaterials.set_env("wetness", _now.wet)
	CityMaterials.set_env("rain", _now.rain)
	CityMaterials.set_env("night", _now.night)
	var way := Basis.from_euler(sun.rotation).z # towards the sun
	CityMaterials.set_env("sun_way", way)
	var warm: Color = _now.sun * float(_now.energy) * BOUNCE * smoothstep(0.1, 0.5, way.y)
	CityMaterials.set_env("bounce", Vector3(warm.r, warm.g * 0.9, warm.b * 0.74))
	CityMaterials.set_env("wind", wind)
	Game.raining = _now.rain > 0.3
	Game.wind = wind
	_look_in = 0.0
	_rain_mat.set_shader_parameter(&"rain", minf(1.0, _now.rain * 2.0)) # streaks come before the sky has turned
	_rain_mat.set_shader_parameter(&"lean", 0.05 + 0.3 * wind)
	_reflect()
	if is_inside_tree():
		var day: float = clampf(_now.energy / LOOKS.clear.energy, 0.0, 1.0) * (1.0 - _now.night)
		for l: Light3D in get_tree().get_nodes_in_group(&"city_day_lamp"):
			var power: Vector2 = l.get_meta(&"power")
			l.light_energy = lerpf(power.x, power.y, day)
			l.visible = l.light_energy > 0.03
		for l in get_tree().get_nodes_in_group(&"city_lantern"):
			(l as Light3D).light_energy = _now.night * LANTERN
			(l as Light3D).visible = _now.night > 0.05


func _make_rain() -> void:
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = load("res://world/shaders/rain.gdshader")
	_rain = MeshInstance3D.new()
	_rain.name = "Rain"
	_rain.material_override = _rain_mat
	_rain.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rain.visible = false
	add_child(_rain)


static func _streaks(n: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n:
		var at := Vector3(rng.randf(), rng.randf(), rng.randf())
		var rank := Color(1, 1, 1, (i + 0.5) / n)
		v.append_array([at, at, at, at])
		c.append_array([rank, rank, rank, rank])
		uv.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		idx.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
