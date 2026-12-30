shader_type canvas_item;
// The job map: ink and dye printed on linen. Vertices are metres on the
// ground, so the weave, the patterns and the wear stay with the city at any
// size. UV.x is the pattern of the dye (0 to 6, as in core/dye.gd) or one of
// 10 linen, 11 sea; UV.y is how much of the print has worn away.

varying vec2 ground;

void vertex() {
	ground = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 57.31);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float mark(int id, vec2 g, float aa) {
	vec2 f = fract(g) - 0.5;
	if (id == 1) { // diamonds
		return 1.0 - smoothstep(0.30 - aa, 0.30 + aa, abs(f.x) + abs(f.y));
	} else if (id == 2) { // dots
		return 1.0 - smoothstep(0.23 - aa, 0.23 + aa, length(f));
	} else if (id == 3) { // waves
		return 1.0 - smoothstep(0.14 - aa, 0.14 + aa, abs(fract(g.y + 0.17 * sin(g.x * 6.2832)) - 0.5));
	} else if (id == 5) { // stripes
		return 1.0 - smoothstep(0.20 - aa, 0.20 + aa, abs(f.x));
	}
	return 0.0;
}

void fragment() {
	int id = int(UV.x + 0.5);
	vec4 c = COLOR;
	float px = fwidth(ground.x);
	float blot = noise(ground * 0.11 + 7.0);
	if (id == 10) {
		// slubs along both threads, then old stains
		float weft = noise(vec2(ground.x * 0.16, ground.y * 2.1));
		float warp = noise(vec2(ground.x * 2.1, ground.y * 0.16) + 40.0);
		c.rgb *= 0.955 + 0.05 * weft + 0.04 * warp;
		c.rgb = mix(c.rgb, c.rgb * vec3(0.93, 0.87, 0.76), smoothstep(0.55, 0.95, noise(ground * 0.035 + 3.0)) * 0.7);
	} else if (id == 11) {
		float swell = noise(ground * 0.09);
		float y = ground.y / 3.4 + 0.20 * sin(ground.x * 1.1 + swell * 5.0);
		float line = 1.0 - smoothstep(0.045, 0.045 + px / 3.4, abs(fract(y) - 0.5));
		line *= smoothstep(0.42, 0.55, noise(ground * vec2(0.17, 0.42) + 11.0));
		c.rgb = mix(c.rgb, vec3(0.96, 0.92, 0.81), line * 0.75);
		c.a *= 0.86 + 0.14 * blot;
	} else {
		if (id > 0) {
			float cell = 3.1;
			float m = mark(id, ground / cell, 0.7 * px / cell);
			float light = dot(c.rgb, vec3(0.3, 0.59, 0.11));
			vec3 to = light > 0.6 ? c.rgb * vec3(0.62, 0.50, 0.42) : mix(c.rgb, vec3(0.98, 0.94, 0.84), 0.62);
			c.rgb = mix(c.rgb, to, m * 0.8);
		}
		// where the block pressed lightly the linen shows
		float grain = noise(ground * 1.9) * 0.6 + blot * 0.4;
		c.a *= 1.0 - UV.y * smoothstep(0.50, 0.82, grain);
	}
	COLOR = c;
}
