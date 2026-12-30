shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Where the water went: stone gone dark and shining, drying from the edges in.
// +X (UV.x) is the way it was thrown, or down the wall when `runs` is 1.
#include "water.gdshaderinc"
uniform float life = 20.0;
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform float runs = 0.0;

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.7 + 5.0) * 0.3 + vnoise(p * 7.1 + 9.0) * 0.15;
}

float wet_at(vec2 uv) {
	vec2 p = (uv * 2.0 - 1.0) * vec2(1.0, 1.05);
	vec2 q = p + (vec2(fbm(p * 2.2 + seed), fbm(p * 2.2 + seed + 20.0)) - 0.5) * 0.55;
	q.x += mix(0.12, 0.16, runs);
	float grow = smoothstep(0.0, 0.3, age);
	float d = mix(0.2, mix(0.58, 0.40, runs), grow) - length(q * vec2(0.86, 1.15));
	// flung spots of all sizes, fewer the further out
	vec2 mid = vec2(mix(0.15, -0.12, runs), 0.0);
	float far = length(p - mid);
	for (int k = 0; k < 2; k++) {
		vec2 c = p * (k == 0 ? 6.0 : 13.0) + seed + float(k) * 4.7;
		vec2 id = floor(c);
		float h = hash1(id);
		vec2 o = vec2(hash1(id + 3.1), hash1(id + 7.7)) * 0.44 + 0.28;
		vec2 e = fract(c) - o;
		e += (vec2(vnoise(c * 3.0), vnoise(c * 3.0 + 8.0)) - 0.5) * 0.2;
		float r = (0.09 + 0.16 * hash1(id + 1.7)) * step(0.35 + far * 0.62, h);
		float spot = (r - length(e * vec2(0.72, 1.0))) * (k == 0 ? 0.6 : 0.3);
		if (r > 0.0 && far < 0.8) {
			d = max(d, min(spot, grow - 0.6));
		}
	}
	// water finding its way down a wall
	if (runs > 0.5) {
		float y = p.y + (vnoise(vec2(p.x * 3.0, seed)) - 0.5) * 0.10;
		float lane = vnoise(vec2(y * 12.0 + seed, 2.0));
		float down = mix(-0.4, 0.95, smoothstep(0.0, 2.8, age) * smoothstep(0.52, 0.8, lane));
		float run = min((lane - 0.62) * 0.9, (down - p.x) * 0.3);
		run = min(run, min((0.34 - abs(p.y)) * 0.6, (p.x + 0.12) * 0.5));
		d = max(d, run);
	}
	return d;
}

void fragment() {
	float d = wet_at(UV);
	float t = age / life;
	float grain = fbm(UV * 9.0 + seed * 1.3);
	// thin edges dry first, then the high spots in the middle
	float left = d + 0.02 - smoothstep(0.12, 1.0, t) * (0.50 + grain * 0.5) * 0.56;
	float wet = smoothstep(0.0, mix(0.03, 0.16, smoothstep(0.1, 0.6, t)), left);
	if (wet < 0.004) {
		discard;
	}
	float pool = smoothstep(0.10, 0.34, d) * (1.0 - smoothstep(0.05, 0.45, t)) * (1.0 - runs) * smoothstep(0.35, 0.6, grain + 0.1);
	ALBEDO = vec3(0.045, 0.040, 0.034);
	ALPHA = wet * mix(0.62, 0.36, smoothstep(0.1, 0.9, t)) * (0.85 + 0.3 * grain) * (1.0 - smoothstep(0.85, 1.0, t)) + pool * 0.12;
	ROUGHNESS = mix(mix(0.32, 0.8, smoothstep(0.0, 0.5, t)), 0.04, pool);
	SPECULAR = 0.55;
}
