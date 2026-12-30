shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Walls, roofs, ground: merged per chunk. COLOR.rgb sRGB tint, COLOR.a wear,
// UV2 = (layer + 32 * pattern, seed).
#include "city_common.gdshaderinc"
#include "shore.gdshaderinc"

varying vec3 wpos;
varying vec3 wnorm;
varying flat int layer;
varying flat int pat;
varying flat float seed;
varying flat vec4 tint;
varying float worn; // turf only: smooth from corner to corner

void vertex() {
	int code = int(UV2.x + 0.5);
	layer = code % 32;
	pat = code / 32;
	seed = UV2.y;
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
	worn = COLOR.a;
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
		if (layer == 12 && pat > 0) {
			o = turf_surf(UV, wpos, tint.rgb, worn);
		} else if (layer == L_STONE) {
			// rain marks are faint: strong ones on a narrow ledge look like the grain of wood
			float s = texture(t_noise, vec2(UV.x / 2.6 + seed, UV.y / 6.0)).a;
			float m = texture(t_noise, UV / 3.1 + seed).g;
			o.col *= (1.0 - 0.1 * smoothstep(0.45, 0.85, s)) * mix(1.06, 0.8, smoothstep(0.3, 0.75, m));
		} else if (layer == L_COBBLE || layer == L_FLAGS) {
			float g = dot(o.col, vec3(0.3, 0.6, 0.1));
			o.col = mix(vec3(g) * vec3(1.03, 1.0, 0.95), o.col, 0.25) * (layer == L_COBBLE ? 0.5 : 0.72); // grey stone, dark with use
			// trodden dirt lies in the joints and along the walls (alpha = nearness)
			float d = smoothstep(0.35, 0.8, texture(t_noise, wpos.xz / 5.0).g * 0.6 + tint.a * 0.6);
			o.col = mix(o.col, vec3(0.105, 0.085, 0.062), d * 0.5);
			o.col *= 1.0 - 0.35 * corners * smoothstep(0.35, 1.0, tint.a);
		}
	} else if (layer == L_TILEFAR) {
		o = tile_surf(UV, floor(UV / TILE), vec3(0.48, 0.17, 0.075), pat, tint.a, 1.0);
	} else {
		o = special_surf(layer, UV, UV, tint.rgb, seed, pat, wpos);
	}
	tide(o, wpos);
	if (wetness > 0.0) {
		wet_surf(o, wpos, wn.y);
	}
	street_light(o, wpos, wn);
	NORMAL = normalize(cotangent(normalize(NORMAL), VERTEX, UV) * o.n);
	ALBEDO = o.col;
	ROUGHNESS = clamp(o.rough, 0.03, 1.0);
	METALLIC = layer == L_BRASS ? 1.0 : 0.0;
	AO = o.ao;
	AO_LIGHT_AFFECT = 0.2;
	if (layer == L_LINEN) { // white cloth catches the moon: it marks what can be climbed
		o.emit += o.col * vec3(0.055, 0.070, 0.105) * night;
	}
	EMISSION = o.emit;
}
