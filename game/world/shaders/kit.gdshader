shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Kit pieces in MultiMeshes. INSTANCE_CUSTOM = linear paint colour, seed.
// COLOR.a says how much of the paint a face takes; UV2.x is the layer.
#include "city_common.gdshaderinc"
#include "shore.gdshaderinc"

uniform int pattern_id = 0;
uniform float rock = 0.0; // boats: how far they roll, in radians
varying vec3 wpos;
varying vec3 wnorm;
varying flat int layer;
varying flat vec4 inst;

void vertex() {
	if (rock > 0.0) {
		vec3 o = MODEL_MATRIX[3].xyz;
		float at = TIME + o.x * 1.7 + o.z * 0.9;
		float r = sin(at * 1.05) * rock, q = sin(at * 0.71 + 1.3) * rock * 0.45;
		mat3 m = mat3(vec3(cos(r), sin(r), 0.0), vec3(-sin(r), cos(r), 0.0), vec3(0.0, 0.0, 1.0)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(q), sin(q)), vec3(0.0, -sin(q), cos(q)));
		VERTEX = m * VERTEX + vec3(0.0, sin(at * 0.83) * 0.035, 0.0);
		NORMAL = m * NORMAL;
	}
	layer = int(UV2.x + 0.5);
	inst = INSTANCE_CUSTOM;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec3 tint = COLOR.rgb * mix(vec3(1.0), inst.rgb, COLOR.a);
	Surf o;
	vec2 off = vec2(inst.a * 3.7, inst.a * 1.9);
	if (layer == L_PLASTER) {
		o = wall_surf(uv, tint, 0.42, inst.a);
	} else if (layer < 16) {
		o = layer_surf(layer, uv + off, tint);
		if (layer == L_PAINT) {
			// bare wood under the peeled paint keeps its own colour
			float peeled = 1.0 - smoothstep(0.42, 0.5, texture(t_albedo, vec3((uv.x + off.x), -(uv.y + off.y), 7.0)).a);
			o.col = mix(o.col, o.col / max(tint, vec3(0.04)) * 0.8, peeled);
			o.col *= mix(0.72, 1.12, texture(t_noise, wpos.xy / 3.0 + wpos.z * 0.2).g);
		}
	} else if (layer == L_TILEFAR) {
		vec2 q = uv / vec2(0.45, 0.62);
		vec2 cell = floor(q + vec2(0.5 * mod(floor(q.y), 2.0), 0.0));
		o = tile_surf(uv, cell, vec3(0.48, 0.17, 0.075), 1, 0.97, 1.0);
		vec2 f = fract(q + vec2(0.5 * mod(floor(q.y), 2.0), 0.0)) - 0.5;
		o.n = normalize(vec3(f.x * 0.9, -0.25 + f.y * 0.3, 1.0));
		o.ao = mix(0.45, 1.0, smoothstep(0.5, 0.4, abs(f.x)) * smoothstep(-0.5, -0.36, f.y));
		o.col *= mix(0.6, 1.0, o.ao);
		o.rough = 0.3;
	} else {
		o = special_surf(layer, uv, uv, tint, inst.a, 1, wpos);
	}
	if (rock == 0.0) {
		tide(o, wpos);
	}
	if (wetness > 0.0) {
		wet_surf(o, wpos, normalize(wnorm).y);
	}
	NORMAL = normalize(cotangent(normalize(NORMAL), VERTEX, uv) * o.n);
	ALBEDO = o.col;
	ROUGHNESS = clamp(o.rough, 0.03, 1.0);
	METALLIC = layer == L_BRASS ? 0.95 : 0.0;
	AO = o.ao;
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = o.emit;
}
