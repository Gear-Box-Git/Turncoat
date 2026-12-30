shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// The crown a bucketful throws up where it lands. +Y is off the surface, +X the
// way it was thrown. UV.x once round, UV.y 0 at the surface .. 1 at the lip.
#include "water.gdshaderinc"
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform vec3 pull = vec3(0.0, -9.8, 0.0);
instance uniform vec3 drift = vec3(0.0); // what is left of the throw

vec3 shape(float a, float h) {
	float ang = a * TAU;
	vec3 out_way = vec3(cos(ang), 0.0, sin(ang));
	float finger = ring_noise(vec2(a * 17.0, seed), 17.0);
	float big = ring_noise(vec2(a * 5.0, seed + 3.0), 5.0);
	float spike = h * h * smoothstep(0.35, 0.95, finger);
	float ahead = 1.0 + 0.55 * dot(out_way, normalize(drift + vec3(1e-4, 0.0, 0.0))) * min(length(drift), 1.0);
	vec3 v = out_way * (1.15 + 0.75 * h + 0.8 * big + spike) * ahead;
	v.y = h * (1.2 + 1.3 * big) * (0.75 + 0.25 * ahead) + spike * 1.5;
	v += drift * (0.35 + 0.4 * h);
	vec3 p = out_way * (0.10 + 0.05 * big) + v * age + 0.5 * pull * age * age * vec3(h, 1.0, h);
	p.y = max(p.y, 0.012 + 0.02 * h);
	return p;
}

void vertex() {
	vec3 p = shape(UV.x, UV.y);
	vec3 n = cross(shape(UV.x + 0.01, UV.y) - p, shape(UV.x, UV.y + 0.05) - p);
	NORMAL = length(n) > 1e-7 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	VERTEX = p;
}

float film(vec2 uv) {
	return ring_noise(vec2(uv.x * 34.0, uv.y * 2.4 + seed), 34.0) * 0.5 + ring_noise(vec2(uv.x * 90.0, uv.y * 7.0 + seed), 90.0) * 0.5;
}

void fragment() {
	float f = film(UV);
	float tear = mix(0.12, 0.80, smoothstep(0.0, 0.48, age)) + 0.22 * smoothstep(0.55, 1.0, UV.y) - 0.10 * (1.0 - UV.y);
	float left = f - tear;
	if (left < 0.0) {
		discard;
	}
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	n = normalize(n + vec3(film(UV + vec2(0.004, 0.0)) - f, film(UV + vec2(0.0, 0.05)) - f, 0.0) * 3.0);
	NORMAL = n;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.0);
	float white = clamp(smoothstep(0.12, 0.0, left) * 0.7 + rim * 0.4 + smoothstep(0.5, 0.75, f) * 0.6 + smoothstep(0.6, 1.0, UV.y) * 0.3, 0.0, 1.0);
	ALBEDO = mix(WATER_THIN, WATER_TORN, white);
	ALPHA = (0.16 + 0.55 * white) * smoothstep(0.0, 0.04, left) * (1.0 - smoothstep(0.40, 0.62, age));
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	BACKLIGHT = vec3(0.45, 0.5, 0.5);
}
