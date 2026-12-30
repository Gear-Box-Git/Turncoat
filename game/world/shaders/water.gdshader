shader_type spatial;
render_mode specular_schlick_ggx;
// Harbour water: slow swell, crossing chop, foam against the quay.
uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap;
uniform float wind = 0.3;
uniform float rain = 0.0;
varying vec3 wpos;

float h(vec2 p, float t) {
	return sin(p.x * 0.5 + p.y * 0.32 + t) * 0.06 + sin(p.x * -0.27 + p.y * 0.81 - t * 1.3) * 0.045;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += h(wpos.xz, TIME * 0.9) * (0.5 + wind);
}

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * 0.035;
	vec2 a = texture(t_noise, p / 7.0 + vec2(t, t * 0.6)).rg;
	vec2 b = texture(t_noise, p / 2.3 - vec2(t * 1.7, -t)).gr;
	vec2 c = texture(t_noise, p.yx / 17.0 + vec2(t * 0.5, -t * 0.4)).rg;
	vec2 s = (a + b * 0.6 + c * 0.8 - 1.2) * (0.16 + 0.26 * wind);
	float far = clamp(-VERTEX.z / 160.0, 0.0, 1.0);
	vec3 n = normalize(vec3(s.x, 1.0, s.y) * vec3(1.0 - far * 0.7, 1.0, 1.0 - far * 0.7));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float crest = smoothstep(1.16, 1.45, a.x + b.x * 0.6) * (1.0 - far);
	vec3 deep = vec3(0.010, 0.040, 0.058), shoal = vec3(0.018, 0.082, 0.095);
	ALBEDO = mix(mix(deep, shoal, c.x), vec3(0.55, 0.62, 0.62), crest * 0.22 * (0.4 + wind));
	ROUGHNESS = mix(0.07, 0.22, far) + 0.15 * rain;
	SPECULAR = 0.6;
}
