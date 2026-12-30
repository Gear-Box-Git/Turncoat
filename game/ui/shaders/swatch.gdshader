shader_type canvas_item;
// A rounded bar or chip showing one dye, or two while a coat turns, each with
// its pattern so that colour is never the only cue.

uniform vec2 size = vec2(100.0, 24.0);
uniform float radius = 12.0;
uniform float border = 4.0;
uniform vec4 border_color : source_color = vec4(1.0, 0.97, 0.91, 1.0);
uniform vec4 track : source_color = vec4(0.435, 0.482, 0.576, 1.0);
uniform vec4 col_a : source_color = vec4(1.0);
uniform vec4 col_b : source_color = vec4(1.0);
uniform int pat_a = 0;
uniform int pat_b = 0;
uniform float split = 0.0;   // share from the left already showing b
uniform float fill = 1.0;
uniform float cell = 22.0;
uniform float ink = 0.35;    // pattern strength
uniform float wet = 0.0;
uniform float ragged = 0.0;  // px, uneven edge of the soaking front

float rrect(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float mark(int id, vec2 p) {
	float aa = 1.2 / cell;
	vec2 g = p / cell;
	vec2 f = fract(g) - 0.5;
	if (id == 1) { // diamonds
		return 1.0 - smoothstep(0.30 - aa, 0.30 + aa, abs(f.x) + abs(f.y));
	} else if (id == 2) { // dots
		return 1.0 - smoothstep(0.22 - aa, 0.22 + aa, length(f));
	} else if (id == 3) { // waves
		float y = abs(fract(g.y + 0.16 * sin(g.x * 6.2832)) - 0.5);
		return 1.0 - smoothstep(0.13 - aa, 0.13 + aa, y);
	} else if (id == 4) { // chevrons
		float y = abs(fract(g.x + abs(f.y)) - 0.5);
		return 1.0 - smoothstep(0.17 - aa, 0.17 + aa, y);
	} else if (id == 5) { // stripes
		return 1.0 - smoothstep(0.22 - aa, 0.22 + aa, abs(f.x));
	} else if (id == 6) { // rings
		return 1.0 - smoothstep(0.08 - aa, 0.08 + aa, abs(length(f) - 0.28));
	}
	return 0.0;
}

vec3 dyed(vec4 c, int id, vec2 p) {
	float light = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 to = light > 0.45 ? c.rgb * 0.45 : mix(c.rgb, vec3(1.0), 0.75);
	return mix(c.rgb, to, mark(id, p) * ink);
}

void fragment() {
	vec2 p = UV * size;
	float d = rrect(p - size * 0.5, size * 0.5, min(radius, size.y * 0.5));
	float inner = d + border;
	float w = size.x - border * 2.0;
	float x = (p.x - border) / max(w, 1.0);
	float edge = (sin(p.y * 0.31) + sin(p.y * 0.73 + 1.0) * 0.6 + sin(p.y * 1.7) * 0.3) * ragged / max(w, 1.0);
	vec2 centred = p - vec2(0.0, size.y * 0.5 - cell * 0.5);
	vec3 a = dyed(col_a, pat_a, centred);
	vec3 b = dyed(col_b, pat_b, centred);
	float s = split >= 1.0 ? 1.0 : (split <= 0.0 ? 0.0 : 1.0 - smoothstep(split - 0.004, split + 0.004, x + edge));
	vec3 c = mix(a, b, s);
	if (wet > 0.0) {
		float shine = smoothstep(0.16, 0.0, abs(p.y / size.y - 0.32)) * (0.75 + 0.25 * sin(p.x * 0.07 - TIME * 3.0));
		c = mix(c, vec3(1.0), shine * 0.5 * wet);
	}
	float f = fill >= 1.0 ? 1.0 : 1.0 - smoothstep(fill - 0.003, fill + 0.003, x);
	c = mix(track.rgb, c, fill <= 0.0 ? 0.0 : f);
	c = mix(c, border_color.rgb, smoothstep(-0.7, 0.7, inner) * step(0.01, border));
	COLOR = vec4(c, (1.0 - smoothstep(-0.7, 0.7, d)) * COLOR.a);
}
