shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Hanging cloth. Everything that differs from sheet to sheet is an instance uniform, so
// the renderer draws all sheets of one mesh together. mode 0 sheet on a line, 1 banner on a wall, 2 awning canvas.
#include "patterns.gdshaderinc"

uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray t_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray t_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sim_tex : filter_linear, repeat_disable;
instance uniform float sim_mix = 0.0;
instance uniform vec2 size = vec2(3.0, 2.6);
instance uniform int mode = 0;
instance uniform int dye = 1;
instance uniform float wet = 0.0;
instance uniform float seed = 0.0;
uniform float wind = 0.3;
uniform float boost = 0.0;
uniform vec3 bounce = vec3(0.0);
instance uniform bool striped = false;
instance uniform vec2 swing = vec2(0.0);
instance uniform vec3 rope = vec3(0.0); // height of the line at the left edge, middle and right edge
instance uniform vec3 part = vec3(0.5, 0.5, 0.0);
varying float v_fold;
varying vec3 v_across; // along the line and off the face, in view space, before the pleats
varying vec3 v_off;
varying vec3 wpos;

float n3(float x, float s) {
	return textureLod(t_noise, vec2(x * 0.11 + s, s * 3.7), 0.0).g - 0.5;
}

// Pleats between the big folds: how far out the cloth stands, in metres, and `rise` from crease (-0.6)
// to ridge (0.4). The simulation is too coarse for them, so they go on top of it and of the resting sheet alike.
float pleat(vec2 uv, out float rise) {
	float x = uv.x * size.x * 4.3 + seed * 5.0 + n3(uv.x * 5.0, seed + 0.31) * 1.5 + 0.13 * sin(uv.y * 2.3 + seed * 9.0);
	float w = sin(x * 3.14159);
	rise = (sqrt(w * w + 0.015) - 0.62) * (0.55 + 0.9 * (n3(uv.x * 11.0, seed + 0.67) + 0.5));
	return rise * mix(0.03, 0.055, uv.y) * (mode == 1 ? 0.6 : 1.0) * float(mode != 2);
}

vec3 hang(vec2 uv, out float fold) {
	float t = TIME;
	float s = seed * 7.0;
	float wd = wind * mix(1.0, 0.42, wet);
	vec3 p = vec3((uv.x - 0.5) * size.x, -uv.y * size.y, 0.0);
	if (mode == 2) {
		// taut between frame bars, sagging a hand's breadth in each bay
		float bay = abs(sin(uv.x * 3.14159 * max(1.0, floor(size.x / 1.2))));
		p.z -= 0.055 * bay * sin(uv.y * 3.14159) + 0.012 * sin(uv.y * 9.0 + t * 2.2 + s) * wd; // +z is up
		p.z += swing.x * exp(-6.0 * dot(uv - part.xy, uv - part.xy)) * smoothstep(0.0, 0.25, uv.y) * smoothstep(1.0, 0.75, uv.y);
		fold = bay;
		return p;
	}
	float v = max(uv.y, 0.0); // slopes are taken a little past the top edge, where pow() has no answer
	float n = max(3.0, floor(size.x * 1.9 + 0.5));
	float drift = n3(uv.x * 6.0, seed) * 0.9 + 0.22 * sin(v * 2.4 + s);
	float ph = uv.x * n + s + drift * (0.35 + v * 0.5);
	float a = sin(ph * 6.28318);
	float b = sin(ph * 12.9 + 1.7 + v * 1.5);
	float amp = (mode == 1 ? 0.018 + 0.03 * v : 0.014 + 0.1 * pow(v, 0.7)) * min(1.0, size.x * 0.5);
	float lift = (mode == 1 ? 0.35 : 1.0);
	// a slow belly, a travelling ripple and a snapping hem
	float gust = 0.55 + 0.45 * sin(t * 0.43 + s + wpos.x * 0.05);
	float belly = (sin(t * 0.9 + s) * 0.35 + 0.65 * gust) * v * v * 0.42 * wd * lift * min(size.y, 3.0) * 0.5;
	float run = sin(uv.x * 5.0 + v * 6.5 - t * (2.2 + 2.0 * wd) + s) * 0.075 * v * wd * lift;
	float hem = sin(uv.x * 17.0 - t * 7.0 + s) * 0.022 * pow(v, 5.0) * wd * lift;
	p.z += (a * 0.8 + b * 0.28) * amp + belly + run + hem;
	p.x += cos(ph * 6.28318) * amp * 0.45 - (uv.x - 0.5) * size.x * 0.05 * v;
	// scallops between the pegs
	if (mode == 0) {
		float pegs = max(2.0, floor(size.x / 0.55));
		float sc = abs(sin(uv.x * 3.14159 * pegs));
		p.y -= 0.055 * sc * exp(-v * 5.0);
		p.y += 0.02;
	}
	// the whole sheet swings from its line
	float q = v * v * 0.35 + v * 0.65;
	p.z += swing.x * q;
	p.x += swing.y * q * 0.6;
	p.y += (abs(swing.x) * 0.16 + swing.x * swing.x / max(size.y, 1.0) * 0.35) * v;
	// and is parted where somebody goes through
	vec2 d = (uv - part.xy) * size;
	d.y *= 0.45;
	float hole = exp(-dot(d, d) * 2.4);
	p.z += part.z * 0.75 * hole * v;
	p.x += sign(d.x) * abs(part.z) * 0.38 * exp(-dot(d, d) * 1.2) * v;
	p.y += abs(part.z) * 0.2 * hole * v;
	fold = a * 0.8 + b * 0.28;
	return p;
}

// The simulation is coarse; a cubic B-spline over it (four linear taps) rounds the folds.
vec3 simulated(vec2 uv) {
	vec2 grid = vec2(textureSize(sim_tex, 0));
	vec2 x = uv * (grid - 1.0);
	vec2 i = floor(x), f = x - i;
	vec2 f2 = f * f, f3 = f2 * f;
	vec2 w0 = (1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0, w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0, w2 = 1.0 - w0 - w1 - w3;
	vec2 g0 = w0 + w1, g1 = w2 + w3;
	vec2 a = (i - 0.5 + w1 / g0) / grid, b = (i + 1.5 + w3 / g1) / grid;
	return (textureLod(sim_tex, a, 0.0).xyz * g0.x + textureLod(sim_tex, vec2(b.x, a.y), 0.0).xyz * g1.x) * g0.y
		+ (textureLod(sim_tex, vec2(a.x, b.y), 0.0).xyz * g0.x + textureLod(sim_tex, b, 0.0).xyz * g1.x) * g1.y;
}

vec3 place(vec2 uv, out float fold) {
	vec3 p = hang(uv, fold);
	if (sim_mix > 0.0) {
		vec3 q = simulated(uv);
		p = mix(p, q, sim_mix);
	}
	float k = uv.x * 2.0 - 1.0;
	p.y += rope.y + k * 0.5 * (rope.z - rope.x) + k * k * (0.5 * (rope.x + rope.z) - rope.y);
	return p;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float f, g;
	vec3 p = place(UV, f);
	vec2 e = vec2(0.012, 0.02);
	vec3 px = place(UV + vec2(e.x, 0.0), g) - place(UV - vec2(e.x, 0.0), g);
	vec3 py = place(UV - vec2(0.0, e.y), g) - place(UV + vec2(0.0, e.y), g);
	NORMAL = normalize(cross(px, py));
	VERTEX = p + NORMAL * pleat(UV, g);
	v_across = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * normalize(px);
	v_off = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * NORMAL;
	v_fold = f;
}

void fragment() {
	vec2 m = UV * size;
	vec3 base = DYE_COL[dye];
	vec4 weave = texture(t_albedo, vec3(m * 2.0, 8.0));
	vec4 surf = texture(t_surface, vec3(m * 2.0, 8.0));
	float n = texture(t_noise, m / 3.3 + seed).r;
	float n2 = texture(t_noise, m / 1.1 + seed * 2.0).g;
	// print: deep dye and a paler resist
	vec3 deep = base * mix(0.8, 1.08, n);
	vec3 pale = dye_figure(dye, boost);
	float fig = dye_pattern(dye, vec2(m.x, m.y) * (mode == 0 ? 1.15 : 0.85));
	float inside = smoothstep(0.05, 0.07, min(min(m.x, size.x - m.x), min(m.y, size.y - m.y)));
	vec3 c = mix(deep, pale, fig * inside);
	if (mode == 2) {
		if (striped) {
			float w = fwidth(m.x) + 0.004;
			float s = smoothstep(-w, w, 0.25 - abs(fract(m.x / 0.72) - 0.5));
			c = mix(vec3(0.82, 0.74, 0.58), base, s);
		} else {
			c = mix(deep, pale, fig * 0.9);
		}
	}
	// dry cloth is chalky and sun-bleached on the folds; wet is deep, glossy, darkest at the hem
	float grey = dot(c, vec3(0.3, 0.6, 0.1));
	vec3 dry = mix(vec3(grey), c, 0.90) * 0.80 + vec3(0.055, 0.05, 0.042);
	dry = mix(dry, dry * 1.14 + 0.02, smoothstep(0.2, 1.0, v_fold) * 0.5);
	dry *= mix(0.86, 1.06, n2);
	float hang_down = smoothstep(0.35, 1.0, UV.y + (n2 - 0.5) * 0.35);
	float runs = smoothstep(0.45, 0.8, texture(t_noise, vec2(m.x * 0.5 + seed, m.y * 0.12)).a);
	vec3 wetc = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.12) * mix(0.98, 0.56, hang_down * 0.8 + runs * 0.2);
	vec3 col = mix(dry, max(wetc, vec3(0.0)), wet) * mix(vec3(1.0), weave.rgb, mix(0.6, 0.25, wet));
	float hem = smoothstep(0.035, 0.02, abs(min(m.x, size.x - m.x) - 0.045)) + smoothstep(0.035, 0.02, abs(size.y - m.y - 0.045));
	col *= 1.0 - 0.14 * clamp(hem, 0.0, 1.0);
	vec3 nn = normalize(NORMAL);
	if (!FRONT_FACING) {
		nn = -nn;
	}
	// the slope of the pleats, drawn here so that a coarse mesh far off has them too
	float rise, other;
	pleat(UV, rise);
	float e = 0.012 / size.x;
	float slope = (pleat(UV + vec2(e, 0.0), other) - pleat(UV - vec2(e, 0.0), other)) / 0.024;
	float seen = 1.0 - smoothstep(0.12, 0.45, fwidth(m.x) * 4.3); // too small to draw
	nn = normalize(nn - normalize(v_across) * slope * seen * sign(dot(nn, v_off)));
	float crease = rise * seen * sign(dot(v_off, VIEW)); // a ridge on one face is a crease on the other
	col *= 1.0 + 0.22 * crease * float(mode != 2);
	// fine creases
	float cr = texture(t_noise, vec2(m.x * 0.9 + seed, m.y * 0.35)).g - texture(t_noise, vec2(m.x * 0.9 + 0.012 + seed, m.y * 0.35)).g;
	vec2 wv = (surf.rg - 0.5) * mix(0.35, 0.12, wet) + vec2(cr * 1.1, 0.0);
	vec3 tx = normalize(cross(vec3(0.0, 1.0, 0.0), nn) + 0.0001);
	NORMAL = normalize(nn + tx * wv.x + cross(nn, tx) * wv.y);
	col *= mode == 1 ? 0.78 : 1.0;
	ALBEDO = col;
	ROUGHNESS = mix(0.93, mix(0.4, 0.2, hang_down), wet);
	SPECULAR = mix(0.08, 0.24, wet);
	AO = mix(1.0, clamp(0.70 + v_fold * 0.4 + crease * 0.5, 0.4, 1.0), 0.8 * float(mode != 2));
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = col * dot(bounce, vec3(0.2)); // from the walls about it, without their colour: dyes must be told apart in the shade
	BACKLIGHT = col * mix(0.32, 0.22, wet);
}
