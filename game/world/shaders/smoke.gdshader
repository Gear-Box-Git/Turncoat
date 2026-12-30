shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap;
// Puffs that rise from a stovepipe, lean with the wind, spread and thin out. INSTANCE_CUSTOM.x: seed.
uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap;
uniform float wind = 0.3;
uniform float move = 1.0;
varying float age;
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	age = fract(TIME * move * 0.11 + seed);
	float size = 0.32 + 1.9 * age;
	vec3 at = vec3(age * age * (1.0 + 7.0 * wind), age * 5.0, age * 0.8 * sin(seed * 40.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3] + vec4(at, 0.0));
	VERTEX *= size;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(0.0, 0.0, 0.6));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(t_noise, UV * 0.35 + vec2(seed * 7.0, age * 0.4)).g;
	float body = 1.0 - smoothstep(0.15, 0.95, length(p) + (n - 0.5) * 0.5);
	ALBEDO = vec3(0.13, 0.13, 0.14);
	ALPHA = body * 0.85 * smoothstep(0.0, 0.02, age) * (1.0 - age);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
