shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Walls, roofs, ground: merged per chunk. COLOR.rgb sRGB tint, COLOR.a wear,
// UV2 = (layer + 32 * pattern, seed).
#include "city_common.gdshaderinc"

varying vec3 wpos;
varying vec3 wnorm;
varying flat int layer;
varying flat int pat;
varying flat float seed;
varying flat vec4 tint;

void vertex() {
	int code = int(UV2.x + 0.5);
	layer = code % 32;
	pat = code / 32;
	seed = UV2.y;
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	Surf o;
	vec3 wn = normalize(wnorm);
	if (layer == L_PLASTER) {
		o = wall_surf(UV, tint.rgb, tint.a, seed);
	} else if (layer < 16) {
		o = layer_surf(layer, UV, tint.rgb);
		float big = texture(t_noise, wpos.xz / 23.0 + wpos.y * 0.05).r;
		o.col *= mix(0.78, 1.12, big);
		if (layer == 12 && pat > 0) { // turf: the soil's relief under a grass colour
			float bl = texture(t_noise, UV * 1.7).a * 0.5 + texture(t_noise, UV / 1.3).g * 0.5;
			o.col = mix(tint.rgb * 0.55, vec3(0.30, 0.27, 0.11), smoothstep(0.55, 0.85, big)) * (0.35 + 1.1 * bl);
			o.rough = 0.95;
		} else if (layer == L_STONE) {
			float s = texture(t_noise, vec2(UV.x / 2.6 + seed, UV.y / 6.0)).a;
			o.col *= 1.0 - 0.32 * smoothstep(0.45, 0.85, s);
		} else if (layer == L_COBBLE || layer == L_FLAGS) {
			// trodden dirt lies in the joints and along the walls (alpha = nearness)
			float d = smoothstep(0.35, 0.8, texture(t_noise, wpos.xz / 5.0).g * 0.6 + tint.a * 0.6);
			o.col = mix(o.col, vec3(0.20, 0.155, 0.105), d * 0.5);
			o.col *= 1.0 - 0.35 * corners * smoothstep(0.35, 1.0, tint.a);
		}
	} else if (layer == L_TILEFAR) {
		o = tile_surf(UV, floor(UV / TILE), vec3(0.48, 0.17, 0.075), pat, tint.a, 1.0);
	} else {
		o = special_surf(layer, UV, UV, tint.rgb, seed, pat, wpos);
	}
	if (wetness > 0.0) {
		wet_surf(o, wpos, wn.y);
	}
	NORMAL = normalize(cotangent(normalize(NORMAL), VERTEX, UV) * o.n);
	ALBEDO = o.col;
	ROUGHNESS = clamp(o.rough, 0.03, 1.0);
	METALLIC = layer == L_BRASS ? 1.0 : 0.0;
	AO = o.ao;
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = o.emit;
}
