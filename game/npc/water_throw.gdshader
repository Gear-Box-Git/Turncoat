shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled;
// A bucketful in the air. Every part of it flies on its own path, so the mass
// draws out into a tongue, thins, tears into ropes and is gone.
// UV.x 0 head .. 1 tail, UV.y once round.
#include "water.gdshaderinc"
instance uniform float age = 0.0;
instance uniform float seed = 0.0;

vec3 shape(float u, float a) {
	float ang = a * TAU;
	float body = u < 0.36 ? sqrt(clamp(u / 0.36, 0.0, 1.0)) : mix(1.0, 0.15, smoothstep(0.36, 1.0, u));
	float fold = ring_noise(vec2(a * 16.0, u * 9.0 + seed * 2.0), 16.0) - 0.5;
	float lump = ring_noise(vec2(a * 5.0, u * 3.0 + seed), 5.0) - 0.5;
	float rope = ring_noise(vec2(a * 9.0, u * 2.0 + seed + 7.0), 9.0) - 0.5;
	float loose = min(age * 2.2, 1.6);
	float r = body * (0.12 + 0.07 * loose) * (1.0 + lump * (0.6 + 0.9 * loose) + rope * (0.3 + loose) + fold * (0.35 + 0.35 * loose));
	vec3 p = vec3(cos(ang) * r * (1.25 + 0.35 * loose), sin(ang) * r * mix(0.85, 0.55, min(loose, 1.0)), 0.0);
	// the tail left the bucket last and slowest; the head runs out in fingers
	p.z = (u - 0.3) * (0.30 + 3.0 * age * (0.6 + 0.4 * u));
	p.z -= (1.0 - smoothstep(0.0, 0.45, u)) * age * 1.5 * (rope * 1.5 + lump * 0.8 + fold * 0.6);
	p.y += sin(u * 7.0 + seed * 3.0) * 0.05 * loose + lump * 0.05 * loose;
	p.x += sin(u * 5.0 + seed * 5.0) * 0.07 * loose;
	return p;
}

void vertex() {
	vec3 p = shape(UV.x, UV.y);
	vec3 du = shape(UV.x + 0.02, UV.y) - p;
	vec3 da = shape(UV.x, UV.y + 0.02) - p;
	vec3 n = cross(da, du);
	NORMAL = length(n) > 1e-7 ? normalize(n) : vec3(0.0, 0.0, -1.0);
	VERTEX = p;
}

float film(vec2 uv) {
	// ropes: long the way it flies, narrow across, wandering a little
	float w = (vnoise(vec2(uv.x * 6.0, seed)) - 0.5) * 0.12;
	float n = ring_noise(vec2((uv.y + w) * 13.0, uv.x * 6.0 + seed), 13.0) * 0.42;
	n += ring_noise(vec2((uv.y + w) * 31.0, uv.x * 12.0 + seed * 2.0), 31.0) * 0.36;
	return n + ring_noise(vec2(uv.y * 57.0, uv.x * 44.0 + seed), 57.0) * 0.22;
}

void fragment() {
	float f = film(UV);
	float tear = mix(0.10, 0.50, smoothstep(0.0, 1.0, age)) + 0.12 * smoothstep(0.5, 1.0, UV.x) + 0.18 * smoothstep(0.1, 0.0, UV.x) * min(age * 3.0, 1.0);
	// the outline goes first: thrown water has no smooth edge
	float graze = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	tear += graze * graze * (0.12 + 0.22 * min(age * 3.0, 1.0));
	float left = f - tear;
	if (left < 0.0) {
		discard;
	}
	vec2 g = vec2(film(UV + vec2(0.012, 0.0)) - f, film(UV + vec2(0.0, 0.006)) - f);
	NORMAL = normalize(NORMAL + vec3(g.y, g.x, 0.0) * 6.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float torn = smoothstep(0.10, 0.0, left);
	float white = clamp(torn * 0.7 + rim * 0.5 + smoothstep(0.52, 0.72, f) * 0.75, 0.0, 1.0);
	ALBEDO = mix(WATER_THIN, WATER_TORN, white);
	ALPHA = clamp(0.17 + 0.58 * white, 0.0, 0.92) * smoothstep(0.0, 0.03, left) * (1.0 - 0.6 * smoothstep(0.8, 1.4, age));
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
	BACKLIGHT = vec3(0.45, 0.5, 0.5);
}
