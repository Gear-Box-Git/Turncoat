// Waves shared by both waters. Each wave fades out before it gets smaller than a
// pixel, and what it would have added goes into roughness, so nothing smears or
// sparkles seen from high up.
uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wind = 0.3;
uniform float rain = 0.0;
uniform float quay_x = -68.0; // the harbour wall runs along this line
varying vec3 wpos;

const int WAVES = 7;
// direction, length in metres, steepness
const vec4 WAVE[WAVES] = vec4[](vec4(0.93, 0.37, 11.0, 0.045), vec4(0.26, 0.97, 7.3, 0.045), vec4(0.91, -0.41, 4.6, 0.050), vec4(0.57, 0.82, 2.9, 0.045),
	vec4(0.42, -0.91, 1.9, 0.040), vec4(0.99, 0.12, 1.25, 0.040), vec4(-0.31, 0.95, 0.8, 0.035));

float strength() {
	return 0.45 + 0.9 * wind;
}

// Height of the long waves only; the mesh is about a metre fine.
float swell(vec2 p, float t) {
	float h = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = TAU / WAVE[i].z;
		h += sin(dot(WAVE[i].xy, p) * k + t * sqrt(9.8 * k)) * WAVE[i].w / k;
	}
	return h * strength();
}

// xy: slope of the surface. z: slope variance lost to distance.
vec3 waves(vec2 p, float t, float px, int count) {
	vec2 warp = textureLod(t_noise, p / 90.0, 4.5).rg - 0.5;
	float gust = 0.55 + 0.9 * textureLod(t_noise, p / 70.0 + vec2(t * 0.006, t * 0.004), 4.0).g;
	p += warp * 7.0;
	vec3 o = vec3(0.0);
	for (int i = 0; i < count; i++) {
		vec4 w = WAVE[i];
		float k = TAU / w.z;
		float seen = 1.0 - smoothstep(0.18, 0.5, px / w.z);
		float a = w.w * strength() * (i > 2 ? gust : 1.0);
		float s = sin(dot(w.xy, p) * k + t * sqrt(9.8 * k) + warp.x * float(i) * 4.0);
		// sharpened crests, flat troughs
		o.xy += w.xy * a * (s + 0.35 * s * abs(s)) * seen;
		o.z += a * a * (1.0 - seen);
	}
	// chop: two sheets of ripples sliding over each other
	float a = strength() * gust;
	for (int i = 0; i < 2; i++) {
		float size = i == 0 ? 5.2 : 1.9; // metres per repeat; its ripples are about a fifth of that
		float seen = 1.0 - smoothstep(0.03, 0.12, px / size);
		if (seen > 0.0) {
			vec2 q = p.yx / size + (i == 0 ? vec2(t * 0.045, -t * 0.03) : vec2(-t * 0.09, t * 0.07));
			const float e = 0.012;
			float c = texture(t_noise, q).g;
			vec2 g = vec2(texture(t_noise, q + vec2(0.0, e)).g, texture(t_noise, q + vec2(e, 0.0)).g) - c;
			o.xy += clamp(g * (i == 0 ? 1.15 : 0.8), vec2(-0.25), vec2(0.25)) * a * seen;
		}
		o.z += 0.004 * a * a * (1.0 - seen);
	}
	return o;
}

vec2 rings(vec2 p, float t) {
	vec2 g = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (2.2 + float(i) * 1.3) + float(i) * 3.3;
		vec3 h3 = fract(vec3(floor(q).xyx) * 0.1031);
		h3 += dot(h3, h3.yzx + 33.33);
		float h = fract((h3.x + h3.y) * h3.z);
		float a = fract(t * 0.9 + h);
		vec2 d = fract(q) - vec2(0.3 + 0.4 * h, 0.3 + 0.4 * fract(h * 7.0));
		float r = length(d);
		g += normalize(d + 0.0001) * sin((r - a * 0.45) * 50.0) * smoothstep(0.08, 0.0, abs(r - a * 0.45)) * (1.0 - a);
	}
	return g;
}

// Lacy foam: `near` is 1 at the edge it laps against, 0 where it ends.
float lace(vec2 p, float near, float t) {
	float n = texture(t_noise, p / 1.9 + vec2(t * 0.012, -t * 0.009)).g * 0.6 + texture(t_noise, p / 0.63 - vec2(t * 0.02, t * 0.014)).a * 0.4;
	return smoothstep(0.98 - near * 0.62, 1.10 - near * 0.5, n + near * 0.36) * step(0.001, near);
}

const vec3 DEEP = vec3(0.006, 0.036, 0.048);
const vec3 SHOAL = vec3(0.022, 0.105, 0.105);
const vec3 FOAM = vec3(0.62, 0.68, 0.66);
