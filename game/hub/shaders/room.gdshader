shader_type spatial;
// Interior surfaces cut from the shared city sheets, mapped in world space.
// A second layer (brick under plaster) shows where the noise says it is worn.

uniform sampler2D albedo_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_a : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D albedo_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_b : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform bool has_sheets = false;
uniform bool has_under = false;
uniform float worn = 0.0;
uniform float metres = 2.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float checker = 0.0;      // tile size in metres, 0 for none
uniform vec4 tint_b : source_color = vec4(1.0);
uniform float turn = 0.0;         // 1 swaps the axes, for upright planks
uniform bool local_space = false;

varying vec3 p;
varying vec3 n;

void vertex() {
	p = local_space ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = local_space ? NORMAL : normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 a = abs(n);
	vec2 q = a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? vec2(p.z, -p.y) : vec2(p.x, -p.y));
	if (turn > 0.5) { q = q.yx; }
	vec2 uv = q / metres;
	float big = texture(noise, q * 0.09).r;
	float fine = texture(noise, q * 0.47 + 0.3).r;
	vec3 col = vec3(0.86);
	vec4 surf = vec4(0.5, 0.5, 0.85, 1.0);
	if (has_sheets) {
		col = texture(albedo_a, uv).rgb;
		surf = texture(surface_a, uv);
	} else {
		col *= 0.8 + 0.3 * fine;
	}
	vec4 t = tint;
	if (checker > 0.0) {
		vec2 c = floor(p.xz / checker);
		t = mod(c.x + c.y, 2.0) < 0.5 ? tint : tint_b;
		vec2 e = abs(fract(p.xz / checker) - 0.5);
		float line = smoothstep(0.485, 0.497, max(e.x, e.y));
		t.rgb *= 1.0 - 0.55 * line;
	}
	col *= t.rgb;
	if (has_under && has_sheets) {
		float m = smoothstep(1.0 - worn, 1.0 - worn + 0.03, big * 0.75 + fine * 0.35);
		col = mix(col, texture(albedo_b, uv * 1.3).rgb, m);
		surf = mix(surf, texture(surface_b, uv * 1.3), m);
	}
	col *= mix(0.78, 1.08, big);
	ALBEDO = col;
	ROUGHNESS = surf.b;
	AO = mix(1.0, surf.a, 0.8);
	NORMAL_MAP = vec3(surf.r, 1.0 - surf.g, 1.0);
	NORMAL_MAP_DEPTH = 0.7;
}
