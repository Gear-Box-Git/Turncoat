// Dye patterns and the wicking front, shared by coats, townsfolk and anything
// else that must read as "red" without relying on red.

float dye_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float dye_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dye_hash(i), dye_hash(i + vec2(1.0, 0.0)), f.x),
			mix(dye_hash(i + vec2(0.0, 1.0)), dye_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float dye_aa(float d) {
	float w = max(fwidth(d), 1e-4);
	return smoothstep(w, -w, d);
}

// Coverage of the woven motif at p (one motif per unit square).
// Ids follow Dye: 1 diamonds, 2 dots, 3 waves, 4 chevrons, 5 stripes, 6 rings.
float dye_pattern(int id, vec2 p) {
	vec2 c = fract(p) - 0.5;
	if (id == 1) {
		float d = abs(c.x) + abs(c.y) * 0.72;
		return max(dye_aa(d - 0.17), dye_aa(abs(d - 0.36) - 0.045));
	}
	if (id == 2) {
		vec2 q = vec2(p.x + 0.5 * mod(floor(p.y), 2.0), p.y);
		return dye_aa(length(fract(q) - 0.5) - 0.27);
	}
	if (id == 3) {
		return dye_aa(abs(c.y - 0.20 * sin(p.x * 6.2832)) - 0.13);
	}
	if (id == 4) {
		return dye_aa(abs(fract(p.y * 1.6 - abs(fract(p.x) - 0.5) * 1.5) - 0.5) - 0.18);
	}
	if (id == 5) {
		return dye_aa(abs(c.x) - 0.17);
	}
	if (id == 6) {
		return dye_aa(abs(length(c) - 0.30) - 0.07);
	}
	return 0.0;
}

// The poster-bright dye colours of the interface, as wool holds them outdoors.
float dye_wool(int id) {
	return id == 0 ? 0.92 : (id == 2 ? 0.68 : 0.62);
}

// Thread colour that shows on the dye in shade as well as sun. Light or dark thread
// goes by the plain dye: by the shaded one, a deep fold turned single dots white.
vec3 dye_thread(vec3 dye, vec3 plain) {
	float l = dot(plain, vec3(0.3, 0.59, 0.11));
	return mix(mix(dye, vec3(0.88, 0.80, 0.62), 0.78), dye * vec3(0.30, 0.22, 0.20), step(0.30, l));
}
