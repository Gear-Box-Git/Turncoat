shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Every garment. Texture alpha marks what takes dye: 0 none, 0.5 cloth,
// up to 1.0 at the patterned trim. COLOR.r is the height above the hem.

#include "dye.gdshaderinc"
#include "drape.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D weave_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float weave_scale = 38.0;
uniform float patterns_boost = 0.0;
uniform bool far_model = false;
uniform float split_front = 0.0; // see drape()
uniform bool cuts = false; // the model holds two lengths of coat, and its sleeves can be left off

instance uniform vec4 dye_from : source_color, instance_index(1) = vec4(0.941, 0.902, 0.812, 1.0);
instance uniform vec4 dye_to : source_color, instance_index(2) = vec4(0.941, 0.902, 0.812, 1.0);
instance uniform int pattern_from : instance_index(3) = 0;
instance uniform int pattern_to : instance_index(4) = 0;
instance uniform float soak : hint_range(0.0, 1.0), instance_index(5) = 0.0;
instance uniform float wetness : hint_range(0.0, 1.0), instance_index(0) = 0.0;
instance uniform float fade_seed : instance_index(6) = 0.0;

// Who this is among those who share the model; see CharacterVisual.vary().
instance uniform vec4 look_skin : instance_index(13) = vec4(1.0, 1.0, 1.0, 255.0); // a: bits of what is worn
instance uniform vec4 look_hair : instance_index(14) = vec4(1.0); // a: 1 plain cloth, up to 2 the sign of the dye woven all over
instance uniform vec4 look_cloth : instance_index(15) = vec4(1.0, 1.0, 1.0, 0.0); // undyed things; a: apron takes the dye

varying float hem_h;
varying flat vec4 tint; // a: apron that takes the dye
varying float sleeve; // over 0.5: a shirt sleeve, on people in a waistcoat

void vertex() {
	hem_h = COLOR.r;
	tint = vec4(look_cloth.rgb, 0.0);
	sleeve = 0.0;
	vec4 fall = COLOR;
	float split = split_front;
	bool worn = true;
	float back = 0.0; // metres an underskirt is drawn further off where a coat covers it, or it comes through at a stride
	int bits = int(look_skin.a + 0.5);
	if (COLOR.a <= 0.95 && abs(COLOR.g - 0.592) < 0.002) {
		back = -0.04; // the ends of a judge's stole, over the robe
	}
	if (cuts && COLOR.a <= 0.95) {
		// four ranges: worn by all, first cut, second, second and closed in front
		int cut = int(COLOR.b * 4.0);
		fall.b = clamp((COLOR.b * 4.0 - float(cut) - 0.05) / 0.9, 0.0, 1.0);
		split = cut == 3 ? 0.0 : split_front;
		back = cut >= 2 && abs(COLOR.g - 0.2) < 0.03 ? 0.07 * (1.0 - COLOR.r) : 0.0; // see tools/characters/tuck.py
		worn = cut == 0 || (bits >> (7 + min(cut, 2)) & 1) == 1;
	} else if (cuts && COLOR.g > 0.05 && (bits >> 10 & 1) == 1) {
		sleeve = COLOR.g;
	}
	if (COLOR.a > 0.95) {
		int option = int(COLOR.b * 255.0 + 0.5);
		if (option > 0 && option < 10 && (bits >> option & 1) == 0) {
			VERTEX = vec3(0.0); // not worn: no triangle has any area
		}
		if (option > 0 && option < 5) {
			// hat and shawl: white, brown or grey, whatever the rest is
			float pick = fract(dot(look_cloth.rgb, vec3(3.7, 1.9, 5.3)));
			tint.rgb = pick < 0.4 ? vec3(1.42, 1.38, 1.30) : (pick < 0.75 ? vec3(0.80, 0.56, 0.38) : vec3(0.60, 0.61, 0.64));
		}
		int kind = int(COLOR.g * 255.0 + 0.5);
		if (far_model && kind == 1) {
			tint.rgb = look_skin.rgb;
		} else if (far_model && kind == 2) {
			tint.rgb = look_hair.rgb;
		}
		tint.a = option == 5 ? look_cloth.a : 0.0;
	} else if (COLOR.g > 0.6) {
		tint.a = look_cloth.a;
	}
	if (!worn) {
		VERTEX = vec3(0.0);
	} else if (!far_model) {
		drape(VERTEX, NORMAL, fall, split);
		if (COLOR.a <= 0.95 && split_front > 0.5) {
			// With both thighs raised, to slide or squat, the tails seen from behind lie over the seat, however tight.
			float turn = (COLOR.a / 0.9 - 0.5) * TAU;
			float low = min(-normalize(leg_knee_l - leg_hip_l + vec3(0.0, -1e-4, 0.0)).z, -normalize(leg_knee_r - leg_hip_r + vec3(0.0, -1e-4, 0.0)).z);
			vec3 out_way = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * vec3(sin(turn), 0.0, -cos(turn)));
			back -= 0.11 * fall.b * smoothstep(0.45, 0.7, low) * smoothstep(0.1, 0.5, -cos(turn)) * smoothstep(0.1, 0.5, out_way.z);
			// Sliding, the hips are close to the ground and one leg lies out: the same from the belt down, but not over the bag on the right.
			float slid = smoothstep(0.42, 0.34, max(leg_hip_l.y, leg_hip_r.y)) * step(0.05, leg_hip_l.y);
			back -= 0.11 * smoothstep(0.0, 0.2, fall.b) * slid * smoothstep(0.35, 0.1, sin(turn)) * smoothstep(0.0, 0.35, out_way.z);
		}
	}
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * seen;
	vec4 behind = PROJECTION_MATRIX * (seen - vec4(0.0, 0.0, back, 0.0));
	POSITION.z = behind.z / behind.w * POSITION.w;
}

void fragment() {
	vec4 a = texture(albedo_tex, UV);
	vec3 orm = texture(orm_tex, UV).rgb;
	float takes = max(smoothstep(0.15, 0.4, a.a), tint.a);
	float bare = smoothstep(0.50, 0.52, sleeve);
	takes *= 1.0 - bare;
	a.rgb *= mix(mix(tint.rgb, vec3(1.0), max(takes, orm.b)), vec3(1.45), tint.a);
	vec3 col = a.rgb;
	if (sleeve > 0.0) { // linen, in the shadow of the armhole at the top
		col *= mix(vec3(1.0), vec3(0.74, 0.66, 0.53) * mix(vec3(1.0), 1.0 / max(tint.rgb, vec3(0.4)), 0.6), bare) * (1.0 - 0.45 * smoothstep(0.06, 0.0, abs(sleeve - 0.51)));
	}
	float rough = orm.g;
	float wet = 0.0;
	vec2 m = UV2;
	if (takes > 0.01) {
		// The wet front wicks up the cloth: broad lobes, tongues, then single threads.
		float lobes = dye_noise(vec2(m.x * 7.0 + fade_seed, m.y * 2.6 + 1.7));
		float tongues = dye_noise(vec2(m.x * 23.0, m.y * 4.0 + fade_seed));
		float threads = dye_noise(vec2(m.x * 170.0, m.y * 11.0 + fade_seed));
		float rag = lobes * 0.17 + tongues * 0.09 + threads * 0.05;
		float front = soak * 1.46 - 0.05;
		float lead = front - hem_h - rag * smoothstep(0.0, 0.1, soak);
		// Full strength behind the front, a thinning stain ahead of it.
		float body = smoothstep(0.0, 0.07, lead);
		float stain = smoothstep(-0.13, 0.03, lead) * mix(0.35, 0.75, threads);
		float in_dye = soak <= 0.0 ? 0.0 : (soak >= 1.0 ? 1.0 : max(body, stain));
		vec3 c0 = dye_from.rgb;
		vec3 c1 = dye_to.rgb;
		int id = in_dye > 0.5 ? pattern_to : pattern_from;
		// Where they meet the two dyes lie over each other, so it goes deeper, not paler.
		vec3 dye = mix(c0, c1, in_dye) * (1.0 - 0.45 * in_dye * (1.0 - in_dye));
		// Wool drinks unevenly: richer at the hem and in the folds, worn on the shoulders.
		dye *= dye_wool(id) * (0.86 + 0.20 * dye_noise(m * 6.0 + 3.0) + 0.10 * dye_noise(m * 31.0));
		dye *= mix(0.90, 1.06, smoothstep(0.0, 0.9, hem_h)) * mix(0.80, 1.0, orm.r);

		float trim = clamp((a.a - 0.5) * 2.0, 0.0, 1.0);
		float d = (1.0 - trim) * 0.1; // metres from the hem or cuff
		float cell = 0.044;
		float band = smoothstep(0.004, 0.006, d) * smoothstep(0.066, 0.064, d) * step(0.02, trim);
		float mark = dye_pattern(id, vec2(m.x / cell, (d - 0.013) / cell)) * smoothstep(0.012, 0.014, d) * smoothstep(0.058, 0.056, d);
		mark = max(mark, dye_aa(abs(d - 0.0085) - 0.0016));
		mark = max(mark, dye_aa(abs(d - 0.0615) - 0.0016));
		mark *= band * (id == 0 ? 0.0 : 1.0);
		float all_over = max(patterns_boost, look_hair.a - 1.0);
		float big = id == 0 ? 0.0 : dye_pattern(id, m / 0.13) * all_over * (1.0 - band);
		float faint = id == 0 ? 0.0 : dye_pattern(id, m / 0.075) * 0.022 * (1.0 - all_over) * (1.0 - band);
		dye = mix(dye, dye_thread(dye, mix(c0, c1, in_dye) * dye_wool(id)), clamp(mark * 0.9 + big * 0.8 + faint, 0.0, 1.0));
		col = mix(col, a.rgb * dye, takes);
		// Dries from the shoulders down; the tails stay dark and shining longest.
		wet = clamp(wetness * 1.7 - hem_h * 0.7, 0.0, 1.0) * takes * (soak > 0.0 && soak < 1.0 ? mix(0.15, 1.0, in_dye) : 1.0);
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
	ALBEDO += col * nap * 0.16;
}
