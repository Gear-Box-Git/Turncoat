shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Kit pieces in MultiMeshes. INSTANCE_CUSTOM = linear paint colour, seed.
// COLOR.a says how much of the paint a face takes; UV2.x is the layer.
#include "city_common.gdshaderinc"
#include "shore.gdshaderinc"
#include "window.gdshaderinc"

uniform int pattern_id = 0;
uniform float rock = 0.0; // boats: how far they roll, in radians
varying vec3 wpos;
varying vec3 wnorm;
varying flat int layer;
varying flat vec4 inst;
varying vec3 room; // height in a round room, and 1 where a wall looks inwards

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
	float out_r = length(VERTEX.xz);
	room = vec3(VERTEX.y, float(out_r > 6.0 && out_r < 8.4 && dot(VERTEX.xz, NORMAL.xz) < -0.5 * out_r
		|| NORMAL.y < -0.9 && VERTEX.y > 9.0 && VERTEX.y < 9.5 && out_r < 8.4), 0.0);
}

// What a pane of the drum shows: a hazy sky, and roofs along the sill. The panes are
// far above the streets, so the roofs sit on the sill and slide along with the look.
vec3 window_view(vec3 dir, float y) {
	float up = clamp(y + dir.y * 0.2 - 0.1, 0.0, 1.0);
	float along = atan(dir.x, dir.z) * 17.0;
	float cloud = texture(t_noise, vec2(along * 0.024, dir.y * 0.8)).r;
	vec3 sky = mix(vec3(0.62, 0.60, 0.54), vec3(0.17, 0.30, 0.52), smoothstep(0.05, 0.95, up));
	sky = mix(sky, vec3(0.66, 0.64, 0.60), smoothstep(0.52, 0.72, cloud) * 0.5);
	sky = mix(sky, vec3(0.016, 0.028, 0.065) * (1.3 - up * 0.6), night);
	float house = floor(along), in_it = abs(fract(along) - 0.5);
	float top = 0.10 + 0.10 * hash12(vec2(house, 3.0)) - in_it * 0.07 * step(0.4, hash12(vec2(house, 7.0)));
	vec3 roofs = mix(mix(vec3(0.36, 0.17, 0.10), vec3(0.46, 0.44, 0.42), 0.4), vec3(0.008, 0.010, 0.018), night);
	return mix(roofs, sky, smoothstep(top - 0.012, top + 0.012, up));
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec3 tint = COLOR.rgb * mix(vec3(1.0), inst.rgb, COLOR.a);
	Surf o;
	vec2 off = vec2(inst.a * 3.7, inst.a * 1.9);
	if (layer == L_PLASTER && room.y > 0.99) {
		// limewashed hall: no weather in here, a painted band at door height, soot under the gallery
		o = layer_surf(L_PLASTER, uv, tint * 0.95);
		o.col *= mix(0.86, 1.06, texture(t_noise, uv / 6.0 + 0.3).r);
		float dado = smoothstep(1.16, 1.14, room.x);
		o.col = mix(o.col, o.col * vec3(0.62, 0.30, 0.27), dado);
		o.col = mix(o.col, vec3(0.60, 0.42, 0.16) * mix(0.8, 1.0, o.col.r), smoothstep(0.035, 0.03, abs(room.x - 1.17)));
		float band = smoothstep(0.24, 0.235, abs(room.x - 7.6));
		float worn = smoothstep(0.5, 0.75, texture(t_noise, uv / 2.1).g);
		vec3 paint = mix(DYE_COL[1] * 0.8, vec3(0.80, 0.70, 0.52), dye_pattern(1, vec2(uv.x, room.x - 7.6) * 1.9));
		o.col = mix(o.col, paint, band * (1.0 - 0.6 * worn));
		o.col *= mix(1.0, 0.42, smoothstep(5.8, 9.3, room.x)) * mix(0.7, 1.0, smoothstep(0.0, 0.5, room.x));
	} else if (layer == L_PLASTER) {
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
		if (layer == L_GLASS && min(COLOR.r, min(COLOR.g, COLOR.b)) > 0.99) { // a window, not a bottle or a lantern
			SPECULAR = window_surf(o, vec2(UV.x, 1.0 - UV.y), normalize(wpos - CAMERA_POSITION_WORLD), normalize(wnorm), inst.a, wpos, -VERTEX.z);
		}
	}
	if (rock == 0.0) {
		tide(o, wpos);
	}
	if (layer == L_CLEAN && room.y > 0.99) { // the Purple Room darkens towards its ceiling and skirting
		o.col *= mix(1.0, 0.5, smoothstep(12.2, 15.2, room.x)) * mix(0.75, 1.0, smoothstep(9.6, 11.2, room.x));
	}
	if (layer == L_LAMP && room.y > 0.99) { // the drum's windows from inside: sky and far roofs, not lamplight
		o.col *= 0.12;
		o.emit = window_view(normalize(wpos - CAMERA_POSITION_WORLD), uv.y);
	}
	if (wetness > 0.0) {
		wet_surf(o, wpos, normalize(wnorm).y);
	}
	street_light(o, wpos, normalize(wnorm));
	NORMAL = normalize(cotangent(normalize(NORMAL), VERTEX, uv) * o.n);
	ALBEDO = o.col;
	ROUGHNESS = clamp(o.rough, 0.03, 1.0);
	METALLIC = layer == L_BRASS ? 0.95 : 0.0;
	AO = o.ao;
	AO_LIGHT_AFFECT = 0.2;
	EMISSION = o.emit;
}
