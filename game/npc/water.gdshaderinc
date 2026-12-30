// Shared by the water shaders: cheap noise, and how thin water looks in the sun.

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}

// repeats after `n` in x, so that rings close
float ring_noise(vec2 p, float n) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, n);
	float b = mod(i.x + 1.0, n);
	return mix(mix(hash1(vec2(a, i.y)), hash1(vec2(b, i.y)), f.x), mix(hash1(vec2(a, i.y + 1.0)), hash1(vec2(b, i.y + 1.0)), f.x), f.y);
}

const vec3 WATER_THIN = vec3(0.50, 0.60, 0.63);
const vec3 WATER_TORN = vec3(0.88, 0.92, 0.94);

// Clear water, for `blend_premul_alpha` with PREMUL_ALPHA_FACTOR = 1: what is
// behind shows through, and sky and sun mirror in it at full strength. `left` is
// 0 at a torn edge, `foam` how much air is in it. Returns albedo and alpha.
vec4 clear_water(float left, float foam) {
	float rim = smoothstep(0.0, 0.03, left) * smoothstep(0.11, 0.04, left); // an edge gathers into a bead
	float a = 0.10 + 0.10 * smoothstep(0.0, 0.4, left) + 0.20 * rim + 0.42 * foam;
	return vec4(mix(WATER_THIN * 0.55, WATER_TORN, clamp(rim * 0.55 + foam, 0.0, 1.0)), a);
}
