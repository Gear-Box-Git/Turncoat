shader_type spatial;
render_mode depth_draw_never, cull_disabled, specular_schlick_ggx, shadows_disabled;
// A splash of dye on stone. INSTANCE_CUSTOM = dye, seed, birth, stretch.
#include "patterns.gdshaderinc"
uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;
uniform float life = 45.0;
uniform float rain = 0.0;
varying flat vec4 inst;

void vertex() {
	inst = INSTANCE_CUSTOM;
}

float blob(vec2 p, float r, float s) {
	float a = atan(p.y, p.x);
	float w = texture(t_noise, vec2(cos(a), sin(a)) * 0.09 + s).g - 0.5;
	float w2 = texture(t_noise, vec2(cos(a), sin(a)) * 0.33 + s * 3.0).g - 0.5;
	return r * (1.0 + w * 0.9 + w2 * 0.5) - length(p);
}

void fragment() {
	float s = inst.y;
	vec2 p = UV * 2.0 - 1.0;
	float d = blob(p, 0.55, s);
	// satellites fly on ahead of the main drop
	for (int i = 0; i < 4; i++) {
		float h = fract(s * 13.7 + float(i) * 0.381);
		float k = fract(s * 5.3 + float(i) * 0.617);
		vec2 c = vec2(0.35 + 0.5 * h, (k - 0.5) * 1.1);
		c = mix(vec2(cos(h * 6.28), sin(h * 6.28)) * (0.6 + 0.25 * k), c, clamp(inst.w * 2.0, 0.0, 1.0));
		d = max(d, (0.05 + 0.09 * k) - length((p - c) * vec2(mix(1.0, 0.6, min(inst.w, 1.0)), 1.0)));
	}
	float age = (clock - inst.z) / life;
	float dry = smoothstep(0.02, 0.35, age);
	float a = smoothstep(0.0, 0.05, d);
	float rim = smoothstep(0.14, 0.0, d);
	vec3 c = DYE_COL[int(inst.x + 0.5)];
	ALBEDO = c * mix(0.62, 0.85, dry) * mix(1.0, 0.6, rim);
	ALPHA = a * mix(0.93, 0.62 + 0.3 * rim, dry) * (1.0 - smoothstep(0.7, 1.0, age * (1.0 + rain)));
	ROUGHNESS = mix(0.06, 0.8, dry);
	SPECULAR = 0.6;
	float e = clamp(1.0 - d * 6.0, 0.0, 1.0) * (1.0 - dry);
	vec2 g = vec2(dFdx(d), dFdy(d));
	NORMAL = normalize(NORMAL - vec3(g.x, -g.y, 0.0) / (length(g) + 0.0001) * e * 0.5);
}
