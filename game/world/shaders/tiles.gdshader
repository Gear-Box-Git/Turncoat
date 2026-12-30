shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Clay tile patches. INSTANCE_CUSTOM = (u, v offset of the patch on its roof in metres,
// dye + 8 * cover step 0..7, seed). UV2 = tile index in the patch (near mesh).
#include "city_common.gdshaderinc"

uniform bool far_mesh = false;
varying vec3 wpos;
varying vec3 wnorm;
varying flat vec4 inst;
varying flat vec2 idx;

void vertex() {
	inst = INSTANCE_CUSTOM;
	idx = floor(UV2 + 0.5);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	int code = int(inst.z + 0.5);
	vec2 at = uv + vec2(0.6, 0.0) + inst.xy;
	vec2 cell = far_mesh ? floor(at / TILE + vec2(0.0, 0.001)) : idx + floor(inst.xy / TILE + 0.5);
	vec3 clay = COLOR.rgb;
	float detail = 1.0;
	vec3 n = vec3(0.0, 0.0, 1.0);
	float ao = 1.0;
	if (far_mesh) {
		vec2 fw = fwidth(at / TILE);
		detail = 1.0 - smoothstep(0.35, 0.9, max(fw.x, fw.y));
		clay = mix(vec3(0.36, 0.13, 0.065), vec3(0.56, 0.24, 0.12), hash12(cell)) ;
		clay = mix(vec3(0.46, 0.175, 0.085), clay, detail);
		float x = fract(at.x / TILE.x) - 0.5;
		n = normalize(vec3(x * 2.4 * step(abs(x), 0.4), 0.0, 1.0));
		n = mix(vec3(0.0, 0.0, 1.0), n, detail);
		ao = mix(0.8, mix(0.35, 1.0, smoothstep(0.5, 0.36, abs(x))), detail);
	}
	int id = code % 8;
	Surf o = tile_surf(at, cell, clay, id, float(code / 8) / 7.0, detail);
	o.col *= mix(0.8, 1.08, texture(t_noise, wpos.xz / 9.0).r) * mix(0.55, 1.0, ao);
	if (far_mesh) {
		o.n = n;
	}
	if (wetness > 0.0) {
		o.porous = 0.75;
		wet_surf(o, wpos, normalize(wnorm).y);
	}
	NORMAL = normalize(cotangent(normalize(NORMAL), VERTEX, uv) * o.n);
	ALBEDO = o.col;
	ROUGHNESS = mix(0.85, o.rough, detail);
	SPECULAR = mix(0.08, 0.28, detail);
	AO = o.ao * ao;
	AO_LIGHT_AFFECT = 0.3;
}
