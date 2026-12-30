shader_type spatial;
render_mode cull_disabled;
// Washing for the menus and the laundry: woven, in soft folds, with its dye's
// pattern printed faintly and its lower edge darker where the water gathers.

uniform vec4 dye : source_color = vec4(1.0);
uniform int pattern = 0;
uniform float ink = 0.22;
uniform float wet = 0.0;
uniform float wind = 0.3;
uniform float phase = 0.0;
uniform float depth = 1.0; // fold depth, less for small pieces
uniform vec2 size = vec2(1.4, 2.4);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying vec2 q;

float mark(int id, vec2 g) {
	vec2 f = fract(g) - 0.5;
	if (id == 1) return 1.0 - smoothstep(0.27, 0.33, abs(f.x) + abs(f.y));
	if (id == 2) return 1.0 - smoothstep(0.19, 0.24, length(f));
	if (id == 3) return 1.0 - smoothstep(0.10, 0.16, abs(fract(g.y + 0.16 * sin(g.x * 6.2832)) - 0.5));
	if (id == 4) return 1.0 - smoothstep(0.14, 0.20, abs(fract(g.y + abs(f.x)) - 0.5));
	if (id == 5) return 1.0 - smoothstep(0.19, 0.25, abs(f.x));
	if (id == 6) return 1.0 - smoothstep(0.05, 0.10, abs(length(f) - 0.28));
	return 0.0;
}

float fold(vec2 u, float t) {
	float down = 1.0 - u.y;
	float x = u.x * size.x + phase * 7.0;
	float hang = 0.35 + 0.65 * down;
	float f = sin(x * 8.0 + sin(down * 2.0 + phase) * 1.1) * 0.052 + sin(x * 19.0 + phase * 3.0 + down * 1.4) * 0.016 + sin(x * 3.1 - down * 1.2 + phase) * 0.05;
	float sway = sin(t * 1.3 + x * 1.1 + down * 1.6) * 0.09 + sin(t * 2.7 + x * 2.3) * 0.03;
	return f * depth * hang + depth * sway * wind * down * down;
}

void vertex() {
	vec2 u = vec2(UV.x, 1.0 - UV.y);
	q = u * size;
	float e = 0.012;
	float z = fold(u, TIME);
	float zx = (fold(u + vec2(e, 0.0), TIME) - z) / (e * size.x);
	float zy = (fold(u + vec2(0.0, e), TIME) - z) / (e * size.y);
	VERTEX.z += z;
	VERTEX.y += sin(u.x * 3.1416) * -0.03 * u.y + sin(u.x * 9.0 + phase) * 0.012 * (1.0 - u.y);
	NORMAL = normalize(vec3(-zx, -zy, 1.0));
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float weave = texture(noise, q * vec2(0.9, 6.0)).r * 0.5 + texture(noise, q * vec2(6.0, 0.9)).r * 0.5;
	float blot = texture(noise, q * 0.21 + phase).r;
	float light = dot(dye.rgb, vec3(0.3, 0.59, 0.11));
	vec3 to = light > 0.45 ? dye.rgb * 0.55 : mix(dye.rgb, vec3(1.0), 0.5);
	vec3 c = mix(dye.rgb, to, mark(pattern, q / 0.17) * ink);
	c *= mix(0.80, 1.10, blot) * mix(0.90, 1.06, weave);
	float low = 1.0 - q.y / size.y;
	c *= 1.0 - wet * 0.30 * smoothstep(0.2, 1.0, low);
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.38, wet * (0.6 + 0.4 * low));
	SPECULAR = mix(0.25, 0.6, wet);
	BACKLIGHT = dye.rgb * 0.28;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
