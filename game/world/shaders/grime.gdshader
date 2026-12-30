shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
// What gathers where a wall meets the street, laid thinly over both, one mesh a chunk.
// UV2.x says which: 0 dirt on the paving (UV = metres along, metres out), 1 splashes and moss
// on the wall (UV = metres along, metres up), 2 a hollow that holds rain (UV = -1..1).
// UV2.y is a seed. COLOR.r is how damp the side is.
uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap;
uniform float wetness = 0.0;
uniform float rain = 0.0;
varying flat vec2 what;
varying vec3 wpos;
varying float damp;

void vertex() {
	what = UV2;
	damp = COLOR.r;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 fine = texture(t_noise, UV / 1.7 + what.y);
	vec3 col;
	float a;
	float rough = 0.95;
	if (what.x < 0.5) {
		vec4 broad = texture(t_noise, wpos.xz / 6.3);
		float reach = 0.35 + 0.75 * broad.g;
		a = smoothstep(reach, 0.0, UV.y + (fine.r - 0.5) * 0.35);
		a = max(a * 0.72, smoothstep(0.16, 0.0, UV.y + (fine.g - 0.5) * 0.12) * 0.9);
		float moss = smoothstep(0.52, 0.72, fine.g + 0.25 * damp - UV.y * 0.35);
		col = mix(vec3(0.120, 0.095, 0.066), vec3(0.045, 0.058, 0.020), moss * 0.8) * mix(0.75, 1.2, fine.a);
	} else if (what.x < 1.5) {
		float up = 0.12 + 0.42 * texture(t_noise, vec2(UV.x / 4.7, 0.37 + what.y)).g;
		a = smoothstep(up, 0.0, UV.y + (fine.r - 0.5) * 0.28) * 0.8;
		float moss = smoothstep(0.45, 0.7, fine.g + 0.35 * damp - UV.y * 0.8);
		col = mix(vec3(0.135, 0.106, 0.074), vec3(0.070, 0.085, 0.028), moss * 0.85) * mix(0.8, 1.15, fine.a);
	} else {
		float r = length(UV) + (texture(t_noise, wpos.xz / 2.9).g - 0.5) * 0.9;
		float dry = smoothstep(1.0, 0.35, r);
		float water = smoothstep(0.92 - 0.35 * (1.0 - wetness), 0.62 - 0.35 * (1.0 - wetness), r) * max(wetness, 0.42 * damp);
		col = mix(vec3(0.150, 0.122, 0.088) * mix(0.7, 1.15, fine.a), vec3(0.020, 0.022, 0.022), water);
		rough = mix(0.9, 0.04, smoothstep(0.1, 0.4, water));
		a = max(dry * 0.45, water * 0.9);
		if (rain > 0.0) {
			vec2 q = wpos.xz * 5.0;
			vec2 c = floor(q);
			float h = fract(sin(dot(c, vec2(12.99, 78.23))) * 437.58);
			vec2 d = fract(q) - 0.5;
			float ring = length(d) - fract(TIME * 1.1 + h) * 0.45;
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(normalize(vec3(d.x, 0.0, d.y) + 0.0001), 0.0)).xyz * smoothstep(0.06, 0.0, abs(ring)) * 0.2 * rain * water);
		}
	}
	ALBEDO = col * mix(1.0, 0.6, wetness);
	AO = 0.45; // it lies where little of the sky is seen
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = mix(rough, min(rough, 0.35), wetness);
	ALPHA = a * (1.0 - smoothstep(38.0, 52.0, -VERTEX.z));
}
