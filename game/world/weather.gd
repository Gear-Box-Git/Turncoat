class_name Weather
extends Node3D
## Sun, sky, haze, rain and lanterns. City owns one; missions may call change().

const LOOKS := {
	"clear": {"sun": "ffe9c4", "energy": 2.5, "elev": 41.0, "azim": 302.0, "amb": 0.42, "zen": "3f76b8", "hor": "d8dcd8", "haze": "cfd3d2", "fog": 0.0017,
		"cloud": 0.16, "dark": 0.0, "wet": 0.0, "rain": 0.0, "night": 0.0, "exposure": 1.0, "sky": 1.3},
	"overcast": {"sun": "f2f0ea", "energy": 0.55, "elev": 55.0, "azim": 302.0, "amb": 1.05, "zen": "8d9cab", "hor": "d5d8d8", "haze": "c6cbcd", "fog": 0.0038,
		"cloud": 0.85, "dark": 0.55, "wet": 0.12, "rain": 0.0, "night": 0.0, "exposure": 1.05, "sky": 0.95},
	"rain": {"sun": "dfe6ee", "energy": 0.32, "elev": 58.0, "azim": 302.0, "amb": 1.05, "zen": "74828f", "hor": "b9c2c8", "haze": "9aa6ae", "fog": 0.0048,
		"cloud": 0.95, "dark": 0.85, "wet": 1.0, "rain": 1.0, "night": 0.12, "exposure": 1.12, "sky": 0.9},
	"dusk": {"sun": "ffa35c", "energy": 1.25, "elev": 11.0, "azim": 236.0, "amb": 0.6, "zen": "566a9c", "hor": "f0caa6", "haze": "d2b09a", "fog": 0.0022,
		"cloud": 0.45, "dark": 0.1, "wet": 0.0, "rain": 0.0, "night": 0.55, "exposure": 1.08, "sky": 0.8},
	"night": {"sun": "a8c0ee", "energy": 0.42, "elev": 38.0, "azim": 205.0, "amb": 0.75, "zen": "16233f", "hor": "34456a", "haze": "26344f", "fog": 0.0036,
		"cloud": 0.35, "dark": 0.3, "wet": 0.05, "rain": 0.0, "night": 1.0, "exposure": 1.35, "sky": 0.9},
}

var look := "clear"
var wind := 0.35
var env: Environment
var sun: DirectionalLight3D

var _now := {} ## current numbers, eased towards the look
var _from := {}
var _to := {}
var _t := 1.0
var _dur := 1.0
var _sky: ShaderMaterial
var _rain: GPUParticles3D
var _splash: GPUParticles3D
var _shelter := 0.0


func setup(day: Dictionary) -> void:
	name = "Weather"
	look = day.weather if LOOKS.has(day.weather) else "clear"
	wind = day.wind
	_now = _resolve(look)
	_from = _now
	_to = _now
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_angular_distance = 0.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.0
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
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.03
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_make_rain()


func _ready() -> void:
	_quality()
	Settings.changed.connect(_on_setting)
	_apply()


func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_setting):
		Settings.changed.disconnect(_on_setting)


func _on_setting(key: String) -> void:
	if key == "quality":
		_quality()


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


func is_raining() -> bool:
	return _now.rain > 0.3


## 0 low: near shadows only. 1 medium: AO. 2 high: longer shadows, glow. 3 ultra: volumetric haze, reflections.
func _quality() -> void:
	var q := clampi(int(Settings.get_v("quality")), 0, 3)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = [45.0, 75.0, 110.0, 160.0][q]
	sun.directional_shadow_blend_splits = q >= 2
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 6144][q], q < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	env.ssao_enabled = q >= 1
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.12
	env.ssil_enabled = q >= 3
	env.ssr_enabled = q >= 3
	env.glow_enabled = q >= 2
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.volumetric_fog_enabled = q >= 3
	env.volumetric_fog_density = 0.002
	env.volumetric_fog_length = 120.0
	_rain.amount = [900, 1800, 3000, 4800][q]
	_splash.amount = [120, 260, 460, 700][q]
	if is_inside_tree():
		var vp := get_viewport()
		vp.use_occlusion_culling = true
		vp.mesh_lod_threshold = [4.0, 2.0, 1.2, 1.0][q]
	CityMaterials.set_env("wind", wind)


func _process(dt: float) -> void:
	if _t < 1.0:
		_t = minf(1.0, _t + dt / _dur)
		var k := smoothstep(0.0, 1.0, _t)
		for key: String in _to:
			_now[key] = lerp(_from[key], _to[key], k)
		_apply()
	var cam := get_viewport().get_camera_3d()
	if cam != null and _now.rain > 0.01:
		var c := cam.global_position
		_rain.global_position = c + Vector3(0, 9, 0) - cam.global_basis.z * 5.0
		_splash.global_position = Vector3(c.x, 0, c.z) - cam.global_basis.z * Vector3(7, 0, 7)
		_splash.global_position.y = _ground_under(_splash.global_position, c.y)


func _ground_under(p: Vector3, top: float) -> float:
	var w := get_world_3d()
	if w == null or not Engine.is_in_physics_frame() and get_tree() == null:
		return 0.0
	var h := w.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, top + 1.0, p.z), Vector3(p.x, -2, p.z), 1))
	return h.position.y if h else 0.0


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
	env.ambient_light_energy = _now.amb
	env.fog_light_color = _now.haze
	env.fog_density = _now.fog
	env.fog_aerial_perspective = 0.5
	env.tonemap_exposure = _now.exposure
	CityMaterials.set_env("wetness", _now.wet)
	CityMaterials.set_env("rain", _now.rain)
	CityMaterials.set_env("night", _now.night)
	CityMaterials.set_env("wind", wind)
	Game.raining = _now.rain > 0.3
	Game.wind = wind
	_rain.emitting = _now.rain > 0.05
	_rain.visible = _rain.emitting
	_rain.amount_ratio = clampf(_now.rain, 0.05, 1.0)
	_splash.emitting = _rain.emitting
	_splash.visible = _rain.emitting
	if is_inside_tree():
		for l in get_tree().get_nodes_in_group(&"city_lantern"):
			(l as Light3D).light_energy = _now.night * 2.4
			(l as Light3D).visible = _now.night > 0.05


func _make_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.lifetime = 1.0
	_rain.preprocess = 1.0
	_rain.local_coords = false
	_rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	_rain.visibility_aabb = AABB(Vector3(-16, -24, -16), Vector3(32, 34, 32))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(14, 3, 14)
	m.direction = Vector3(0.12, -1, 0.05)
	m.spread = 2.0
	m.initial_velocity_min = 16.0
	m.initial_velocity_max = 21.0
	m.gravity = Vector3(0.6, -4, 0.2)
	m.scale_min = 0.6
	m.scale_max = 1.2
	_rain.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.011, 0.55)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.82, 0.88, 0.94, 0.26)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.2
	mat.distance_fade_max_distance = 4.5
	q.material = mat
	_rain.draw_pass_1 = q
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain)
	# crowns where drops hit
	_splash = GPUParticles3D.new()
	_splash.lifetime = 0.28
	_splash.local_coords = false
	_splash.visibility_aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 8, 24))
	var s := ParticleProcessMaterial.new()
	s.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(9, 0.01, 9)
	s.direction = Vector3.UP
	s.spread = 55.0
	s.initial_velocity_min = 0.5
	s.initial_velocity_max = 1.3
	s.gravity = Vector3(0, -8, 0)
	s.scale_min = 0.5
	s.scale_max = 1.4
	_splash.process_material = s
	var b := QuadMesh.new()
	b.size = Vector2(0.009, 0.013)
	var bm := mat.duplicate() as StandardMaterial3D
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm.albedo_color = Color(0.9, 0.94, 0.98, 0.38)
	b.material = bm
	_splash.draw_pass_1 = b
	_splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_splash)
