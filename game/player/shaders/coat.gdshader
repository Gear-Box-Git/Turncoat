shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Every garment. Texture alpha marks what takes dye: 0 none, 0.5 cloth,
// up to 1.0 at the patterned trim. COLOR.r is the height above the hem.

#include "dye.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D weave_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float weave_scale = 38.0;
uniform float patterns_boost = 0.0;
uniform bool far_model = false;

instance uniform vec4 dye_from : source_color, instance_index(1) = vec4(0.941, 0.902, 0.812, 1.0);
instance uniform vec4 dye_to : source_color, instance_index(2) = vec4(0.941, 0.902, 0.812, 1.0);
instance uniform int pattern_from : instance_index(3) = 0;
instance uniform int pattern_to : instance_index(4) = 0;
instance uniform float soak : hint_range(0.0, 1.0), instance_index(5) = 0.0;
instance uniform float wetness : hint_range(0.0, 1.0), instance_index(0) = 0.0;
instance uniform float fade_seed : instance_index(6) = 0.0;

varying float hem_h;

void vertex() {
	hem_h = COLOR.r;
}

void fragment() {
	vec4 a = texture(albedo_tex, UV);
	vec3 orm = texture(orm_tex, UV).rgb;
	float takes = smoothstep(0.15, 0.4, a.a);
	vec3 col = a.rgb;
	float rough = orm.g;
	float wet = 0.0;
	vec2 m = UV2;
	if (takes > 0.01) {
		// The wet front climbs the cloth in tongues, faster along the threads.
		float tongues = dye_noise(vec2(m.x * 26.0 + fade_seed, m.y * 5.0)) * 0.6 + dye_noise(vec2(m.x * 90.0, m.y * 16.0 + fade_seed)) * 0.4;
		float slow = dye_noise(m * 5.5 + fade_seed);
		float front = soak * 1.34 - 0.04;
		float lead = front - hem_h - (tongues * 0.15 + slow * 0.13) * smoothstep(0.0, 0.1, soak);
		float in_dye = soak <= 0.0 ? 0.0 : (soak >= 1.0 ? 1.0 : smoothstep(-0.012, 0.018, lead));
		vec3 c0 = dye_from.rgb;
		vec3 c1 = dye_to.rgb;
		int id = in_dye > 0.5 ? pattern_to : pattern_from;
		vec3 dye = mix(c0, c1, in_dye);
		// Pigment gathers in a darker tide line at the front.
		float tide = exp(-pow((lead - 0.004) / 0.020, 2.0)) * step(0.001, soak) * step(soak, 0.999);
		dye *= 1.0 - 0.38 * tide;
		dye *= 0.90 + 0.18 * dye_noise(m * 9.0 + 3.0);

		float trim = clamp((a.a - 0.5) * 2.0, 0.0, 1.0);
		float d = (1.0 - trim) * 0.1; // metres from the hem or cuff
		float cell = 0.044;
		float band = smoothstep(0.004, 0.006, d) * smoothstep(0.066, 0.064, d) * step(0.02, trim);
		float mark = dye_pattern(id, vec2(m.x / cell, (d - 0.013) / cell)) * smoothstep(0.012, 0.014, d) * smoothstep(0.058, 0.056, d);
		mark = max(mark, dye_aa(abs(d - 0.0085) - 0.0016));
		mark = max(mark, dye_aa(abs(d - 0.0615) - 0.0016));
		mark *= band * (id == 0 ? 0.0 : 1.0);
		float big = id == 0 ? 0.0 : dye_pattern(id, m / 0.13) * patterns_boost * (1.0 - band);
		float faint = id == 0 ? 0.0 : dye_pattern(id, m / 0.075) * 0.045 * (1.0 - patterns_boost) * (1.0 - band);
		dye = mix(dye, dye_thread(dye), clamp(mark * 0.9 + big * 0.8 + faint, 0.0, 1.0));
		col = mix(col, a.rgb * dye, takes);
		wet = wetness * takes * (soak > 0.0 && soak < 1.0 ? mix(0.25, 1.0, in_dye) : 1.0);
	} else {
		wet = wetness * 0.45;
	}
	vec3 n = texture(normal_tex, UV).rgb;
	if (!far_model) {
		// Weave shows only on rough, non-metal cloth, and flattens when soaked.
		float cloth = smoothstep(0.62, 0.78, orm.g) * (1.0 - orm.b) * (1.0 - 0.75 * wet);
		vec3 w = texture(weave_tex, m * weave_scale).rgb;
		n.xy += (w.xy - 0.5) * 0.85 * cloth;
		col *= 1.0 - (1.0 - w.z) * 0.55 * cloth;
	}
	float runs = dye_noise(vec2(m.x * 60.0, m.y * 7.0));
	col *= mix(1.0, 0.50, wet);
	ALBEDO = col;
	ROUGHNESS = mix(rough, mix(0.16, 0.42, runs), wet * 0.92);
	METALLIC = orm.b;
	SPECULAR = mix(0.28, 0.62, wet);
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.35;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(1.0, 1.25, wet);
	// A soft nap catches light at grazing angles on dry wool.
	float nap = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5) * (1.0 - wet) * (1.0 - orm.b) * smoothstep(0.6, 0.85, orm.g);
	ALBEDO += col * nap * 0.35;
}
