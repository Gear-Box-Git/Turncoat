// What is seen through a window from the street: curtains, something on the sill, and a
// furnished room, all found by following the eye's ray through the pane. No geometry, no
// textures, so a window costs what its pane costs. Past ROOM_FAR only the flat look is left.
// q: 0..1 over the opening. eye: from the camera to the pane, world space. n: out of the wall.

const vec2 PANE_SIZE = vec2(1.0, 1.6);
const float ROOM_NEAR = 20.0, ROOM_FAR = 26.0;

float box_in(vec2 p, vec2 c, vec2 h, float soft) {
	vec2 d = abs(p - c) - h;
	return smoothstep(soft, -soft, max(d.x, d.y));
}

float disc_in(vec2 p, vec2 c, vec2 r, float soft) {
	return smoothstep(1.0 + soft, 1.0 - soft, length((p - c) / r));
}

// Curtain at p (metres from the middle of the sill): colour, and how much of the view it covers.
vec4 curtain_at(vec2 p, float seed) {
	float kind = fract(seed * 17.31), w = 0.14 + 0.24 * fract(seed * 5.7);
	float sway = 0.03 * sin(p.y * 2.3 + seed * 40.0);
	vec2 e = vec2(p.x + 0.5, 0.5 - p.x);
	float tied = 1.0 - 0.45 * smoothstep(0.75, 0.0, abs(p.y - 0.62)) * step(0.5, fract(seed * 23.9));
	float m = 0.0, fold = sin(p.x * 78.0 + sin(p.y * 2.7 + seed * 9.0) * 1.2);
	if (kind < 0.42) { // one to each side
		m = max(step(e.x, w * tied + sway), step(e.y, w * tied - sway));
	} else if (kind < 0.58) { // both pushed to one side
		m = step(kind < 0.5 ? e.x : e.y, w * 1.5 + sway);
	} else if (kind < 0.74) { // a short one on a rod, over the lower half
		m = step(p.y, 0.68 + 0.012 * fold) * step(0.012, p.y);
		m = max(m, step(abs(p.y - 0.7), 0.012));
	} else if (kind < 0.84) { // a blind, part of the way down
		m = step(1.6 - 0.35 - 0.5 * fract(seed * 7.7), p.y);
		fold = sin(p.y * 60.0) * 0.3;
	}
	float hue = fract(seed * 41.3);
	vec3 c = hue < 0.5 ? vec3(0.66, 0.60, 0.49) : hue < 0.66 ? vec3(0.52, 0.30, 0.25) : hue < 0.82 ? vec3(0.33, 0.42, 0.33) : vec3(0.34, 0.42, 0.52);
	return vec4(c * (0.72 + 0.28 * fold), m);
}

// A pot, a cat or a jug standing just inside.
vec4 sill_at(vec2 p, float seed) {
	float kind = fract(seed * 29.17);
	p.x -= (fract(seed * 13.7) - 0.5) * 0.44;
	if (kind < 0.26) {
		float pot = box_in(p, vec2(0.0, 0.08), vec2(0.075 + p.y * 0.2, 0.08), 0.006);
		float a = atan(p.x, p.y - 0.27);
		float leaf = smoothstep(0.02, -0.02, length((p - vec2(0.0, 0.28)) * vec2(1.0, 0.85)) - 0.10 - 0.055 * sin(a * 7.0 + seed * 30.0));
		vec3 bloom = step(0.62, sin(p.x * 95.0 + seed * 11.0) * sin(p.y * 88.0)) * vec3(0.55, 0.10, 0.09);
		return pot > 0.5 ? vec4(0.42, 0.19, 0.11, 1.0) : vec4(vec3(0.09, 0.17, 0.05) + bloom, leaf);
	}
	if (kind < 0.34) {
		float ears = max(disc_in(p, vec2(-0.035, 0.375), vec2(0.018, 0.04), 0.2), disc_in(p, vec2(0.035, 0.375), vec2(0.018, 0.04), 0.2));
		float m = max(max(disc_in(p, vec2(0.0, 0.12), vec2(0.105, 0.14), 0.05), disc_in(p, vec2(0.0, 0.23), vec2(0.07, 0.11), 0.05)), max(disc_in(p, vec2(0.0, 0.32), vec2(0.062, 0.055), 0.06), ears));
		m = max(m, disc_in(p, vec2(0.13, 0.025), vec2(0.11, 0.022), 0.1));
		vec3 fur = fract(seed * 3.3) < 0.5 ? vec3(0.36, 0.19, 0.08) : vec3(0.07, 0.065, 0.06);
		return vec4(fur * (0.8 + 0.3 * sin(p.y * 90.0)), m);
	}
	if (kind < 0.46) {
		float m = max(disc_in(p, vec2(0.0, 0.10), vec2(0.075, 0.10), 0.05), box_in(p, vec2(0.0, 0.20), vec2(0.032, 0.06), 0.006));
		return vec4(mix(vec3(0.52, 0.48, 0.40), vec3(0.12, 0.22, 0.38), step(abs(p.y - 0.1), 0.03)), m);
	}
	return vec4(0.0);
}

// Returns how much the pane mirrors on its own: little, for what it mirrors is drawn here, and the
// engine would show open sky even deep in a lane.
float window_surf(inout Surf o, vec2 q, vec3 eye, vec3 n, float seed, vec3 at, float away) {
	vec3 right = normalize(vec3(n.z, 0.0, -n.x));
	vec3 d = vec3(dot(eye, right), eye.y, max(-dot(eye, n), 0.08));
	vec3 p = vec3((q.x - 0.5) * PANE_SIZE.x, q.y * PANE_SIZE.y, 0.0);
	vec2 slope = d.xy / d.z;
	float day = (1.0 - night) * (1.0 - night) * (1.0 - 0.35 * rain);
	// a room gets its daylight from the street, and the glass has only the street to mirror
	float shut = smoothstep(0.10, 0.6, shut_in(at, n));
	day *= mix(0.85, 0.16, shut);
	// at night a third of the rooms are lit, by lamps of different strength and warmth
	float who = fract(seed * 31.7);
	float lit = step(0.64, who) * night * (0.35 + 1.1 * fract(seed * 53.1));
	vec3 lamp = mix(vec3(1.0, 0.40, 0.11), vec3(1.0, 0.62, 0.30), fract(seed * 61.9)) * lit;
	float near = 1.0 - smoothstep(ROOM_NEAR, ROOM_FAR, away);

	vec3 seen = vec3(0.060, 0.050, 0.040) * day + lamp * 0.55;
	if (near > 0.0) {
		float wide = 1.2 + fract(seed * 11.9), deep = 2.4 + 1.8 * fract(seed * 19.3), top = 2.15;
		float shift = (fract(seed * 47.7) - 0.5) * 1.1;
		vec3 lo = vec3(-wide + shift, -0.85, -1.0), hi = vec3(wide + shift, top, deep);
		vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-4);
		vec3 far_t = max((lo - p) * inv, (hi - p) * inv);
		float t = min(far_t.x, min(far_t.y, far_t.z));
		vec3 h = p + d * t;
		float hue = fract(seed * 37.1);
		vec3 wall = hue < 0.4 ? vec3(0.62, 0.50, 0.36) : hue < 0.65 ? vec3(0.44, 0.50, 0.44) : hue < 0.85 ? vec3(0.58, 0.36, 0.28) : vec3(0.40, 0.46, 0.55);
		vec3 c = wall;
		float sun = 0.0;
		if (t == far_t.y) {
			c = d.y < 0.0 ? vec3(0.30, 0.18, 0.10) * (0.8 + 0.2 * step(0.06, fract(h.x * 5.0))) : vec3(0.60, 0.55, 0.47) * (0.75 + 0.25 * step(0.16, fract(h.z * 1.6)));
			sun = d.y < 0.0 ? 1.6 * box_in(h.xz, vec2(0.0, 1.0), vec2(0.42, 0.6), 0.12) * (0.4 + 0.6 * step(0.06, abs(h.x))) : 0.0;
		} else if (t == far_t.z) { // the wall one looks at: a door, a picture or two, a shelf of crockery
			c *= mix(0.62, 1.0, step(0.05, h.y + 0.02 * sin(h.x * 3.0)));
			float what = fract(seed * 71.3);
			vec2 g = vec2(h.x - shift, h.y);
			if (what < 0.35) {
				c = mix(c, vec3(0.16, 0.10, 0.06), box_in(g, vec2(0.5, 0.1), vec2(0.46, 1.0), 0.01));
				c = mix(c, vec3(0.50, 0.43, 0.32), box_in(g, vec2(0.5, 0.05), vec2(0.36, 0.95), 0.01) * step(0.5, what * 2.857));
			} else if (what < 0.7) {
				c = mix(c, vec3(0.20, 0.12, 0.05), box_in(g, vec2(-0.3, 0.85), vec2(0.3, 0.24), 0.01));
				c = mix(c, mix(vec3(0.42, 0.48, 0.46), vec3(0.20, 0.26, 0.14), step(g.y, 0.82 + 0.05 * sin(g.x * 9.0))), box_in(g, vec2(-0.3, 0.85), vec2(0.25, 0.19), 0.01));
				c = mix(c, vec3(0.22, 0.13, 0.06), box_in(g, vec2(0.45, 0.95), vec2(0.13, 0.17), 0.01));
			} else {
				float row = fract(g.y * 2.6);
				float cup = step(row, 0.45) * step(0.32, fract(g.x * 5.5 + floor(g.y * 2.6) * 0.4));
				vec3 shelf = mix(vec3(0.14, 0.085, 0.045), vec3(0.55, 0.52, 0.46) * (0.6 + 0.5 * hash12(floor(vec2(g.x * 5.5 + floor(g.y * 2.6) * 0.4, g.y * 2.6)) + seed)), cup);
				c = mix(c, shelf, box_in(g, vec2(0.0, 0.55), vec2(0.75, 0.85), 0.01));
			}
		}
		// a table with something on it stands in the way
		float tz = deep * 0.55;
		vec2 f = p.xy + slope * tz - vec2(shift * 0.6, 0.0);
		float table = max(box_in(f, vec2(0.0, -0.13), vec2(0.62, 0.03), 0.008), box_in(vec2(abs(f.x), f.y), vec2(0.54, -0.5), vec2(0.035, 0.36), 0.008));
		float jug = max(disc_in(f, vec2(0.22, 0.0), vec2(0.08, 0.11), 0.06), box_in(f, vec2(-0.2, -0.06), vec2(0.13, 0.035), 0.01));
		if (tz < h.z || t == far_t.z) {
			if (table > 0.5 || jug > 0.5) {
				c = jug > 0.5 ? vec3(0.46, 0.42, 0.36) : vec3(0.22, 0.13, 0.07);
				h = vec3(f, tz);
				sun = 0.0;
			}
		}
		// daylight comes from the window, lamplight from the middle of the ceiling
		vec3 bulb = vec3(shift, 1.25, deep * 0.5);
		float from_pane = 1.0 / (1.0 + 0.55 * dot(h - vec3(0.0, 0.8, 0.0), h - vec3(0.0, 0.8, 0.0)));
		float from_bulb = 0.75 / (0.35 + dot(h - bulb, h - bulb));
		vec3 to = bulb - p;
		float miss = length(cross(to, normalize(d)));
		vec3 inside = c * ((from_pane + sun * 0.6) * 0.72 * day * vec3(1.06, 1.0, 0.88) + from_bulb * lamp * 1.5) + lamp * 1.6 * exp(-miss * miss * 90.0);
		vec4 s = sill_at(p.xy + slope * 0.16, seed);
		inside = mix(inside, s.rgb * (0.85 * day + lamp * 0.18), s.a);
		seen = mix(seen, inside, near);
	}
	vec4 veil = curtain_at(p.xy + slope * 0.07 * near, seed);
	seen = mix(seen, veil.rgb * (0.55 * day + lamp * 0.75), veil.a);

	// old glass: the sky lies in the upper panes and wherever the eye meets it aslant
	float wave = texture(t_noise, at.xy * 0.45 + at.z * 0.31).g - 0.5;
	vec3 r = reflect(eye, normalize(n + vec3(0.0, wave * 0.06, 0.0)));
	float aslant = pow(1.0 - clamp(-dot(eye, n), 0.0, 1.0), 4.0);
	float sky = smoothstep(-0.02, 0.30, r.y + wave * 0.10 + (q.y - 0.5) * 0.22);
	vec3 above = mix(vec3(0.62, 0.66, 0.68), vec3(0.34, 0.50, 0.70), clamp(r.y * 1.6, 0.0, 1.0));
	float mirror = clamp(0.04 + 0.13 * smoothstep(0.35, 1.0, q.y) + 0.55 * aslant, 0.0, 0.7);
	vec3 back = mix(vec3(0.16, 0.13, 0.10), above * 0.62, sky) * day + vec3(0.020, 0.034, 0.075) * night * (0.4 + sky);
	o.emit = mix(seen, back, mirror);
	o.col = veil.rgb * veil.a * 0.22;
	o.rough = 0.06 + 0.12 * (wave + 0.5);
	return mix(0.22, 0.04, shut);
}
