// Shared by every hard surface. Materials live in a 16 layer array; UVs are in metres,
// so one texture density holds everywhere. UV2.x is the layer.
#include "patterns.gdshaderinc"

uniform sampler2DArray t_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray t_surface : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap;
uniform float wetness = 0.0;
uniform float rain = 0.0;
uniform float night = 0.0;
uniform float boost = 0.0;
uniform float corners = 0.0; // 1 at those levels: corners are painted dark, as they have no SSAO
uniform float rings = 1.0; // 0 at the two lower quality levels

uniform sampler2D t_shade : repeat_disable, filter_linear, hint_default_black; // see street_shade.gd
uniform float street = 1.0; // 0 indoors
uniform vec3 sun_way = vec3(0.0, 1.0, 0.0);
uniform vec3 bounce = vec3(0.0); // what sunlit walls and paving throw back

const int L_PLASTER = 0, L_BRICK = 1, L_STONE = 2, L_COBBLE = 3, L_CLAY = 4, L_SLATE = 5, L_PAINT = 7, L_LINEN = 8, L_BRASS = 10, L_IRON = 11, L_SCREED = 13, L_FLAGS = 14;
const int L_GLASS = 16, L_LIQUID = 17, L_FRIEZE = 19, L_TILEFAR = 20, L_PANE = 18, L_PLAIN = 21, L_LAMP = 22, L_CLEAN = 24;
const float LSCALE[16] = float[](0.333, 0.833, 0.5, 0.52, 1.0, 0.4167, 0.625, 1.0, 2.0, 5.0, 2.0, 2.0, 1.0, 0.333, 0.333, 2.5);
const vec2 TILE = vec2(0.2, 0.4);

struct Surf { vec3 col; vec3 n; float rough; float ao; float metal; vec3 emit; float porous; };

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec3 unpack_n(vec4 s, float k) {
	vec2 xy = (s.rg * 2.0 - 1.0) * k;
	return vec3(xy, sqrt(max(0.05, 1.0 - dot(xy, xy))));
}

Surf layer_surf(int l, vec2 uv, vec3 tint) {
	vec3 c = vec3(uv.x * LSCALE[l], -uv.y * LSCALE[l], float(l));
	vec4 a = texture(t_albedo, c);
	vec4 s = texture(t_surface, c);
	Surf o;
	o.col = a.rgb * tint;
	o.n = unpack_n(s, 1.0);
	o.rough = s.b;
	o.ao = s.a;
	o.metal = 0.0;
	o.emit = vec3(0.0);
	o.porous = 1.0;
	return o;
}

// Plaster that has come away from the brick behind it. wear 0..1.
Surf wall_surf(vec2 uv, vec3 tint, float wear, float seed) {
	vec2 nuv = uv / 7.0 + vec2(seed * 7.13, seed * 3.77);
	vec4 n = texture(t_noise, nuv);
	float fine = texture(t_noise, nuv * 5.0).g;
	float low = smoothstep(1.5, 0.0, uv.y);
	float m = n.r * 0.7 + n.g * 0.24 + fine * 0.1 + low * 0.16;
	float t = mix(1.02, 0.52, wear);
	float bare = smoothstep(t, t + 0.012, m);
	Surf p = layer_surf(L_PLASTER, uv + vec2(seed * 13.0, 0.0), tint);
	// weather: rain streaks from each ledge, damp rising from the street, uneven limewash
	float s = texture(t_noise, vec2(uv.x / 3.1 + seed * 5.0, uv.y / 9.0)).a;
	float under = fract(uv.y / 3.2);
	float streak = smoothstep(0.48, 0.85, s) * (0.25 + 0.75 * under * under);
	p.col *= 1.0 - streak * vec3(0.30, 0.34, 0.38);
	p.col *= mix(vec3(1.0), vec3(0.66, 0.60, 0.52), low * smoothstep(0.25, 0.7, n.g));
	float white = smoothstep(0.42, 0.68, min(tint.r, min(tint.g, tint.b))); // fresh limewash stays bright
	p.col *= mix(0.68, 0.92, n.r) * mix(1.0, 1.24, white);
	float ledge = max(smoothstep(0.55, 0.0, uv.y), smoothstep(0.86, 1.0, under) * 0.5);
	p.ao *= 1.0 - 0.45 * corners * ledge;
	p.col *= 1.0 - 0.28 * corners * ledge;
	p.col = mix(p.col, p.col * vec3(1.05, 0.98, 0.88), n.g);
	// soot and shade gather beneath each ledge and the eaves
	float below = smoothstep(0.55, 0.0, 3.2 - fract(uv.y / 3.2 - 0.005) * 3.2 + (n.g - 0.5) * 0.25);
	p.col *= 1.0 - 0.28 * below;
	p.ao *= 1.0 - 0.5 * below;
	// hairline cracks run out from every bare patch
	float near = smoothstep(t - 0.16, t - 0.02, m);
	float crack = smoothstep(0.75, 1.0, texture(t_noise, uv / 2.3 + seed).b) * near;
	p.col *= 1.0 - 0.35 * crack;
	float lip = smoothstep(t - 0.03, t - 0.004, m) * (1.0 - bare);
	p.col = mix(p.col, vec3(0.62, 0.55, 0.45) * mix(vec3(1.0), tint, 0.3), lip * 0.6);
	if (bare < 0.001) {
		return p;
	}
	Surf b = layer_surf(L_BRICK, uv, vec3(0.86, 0.84, 0.82));
	float shade = 1.0 - 0.5 * smoothstep(t + 0.045, t, m);
	b.col *= shade;
	b.ao *= shade;
	vec2 e = vec2(0.02, 0.0);
	vec2 g = vec2(texture(t_noise, nuv + e.xy * 0.143).r, texture(t_noise, nuv + e.yx * 0.143).r) - n.r;
	b.n.xy += g * 26.0 * smoothstep(t + 0.05, t, m);
	Surf o;
	o.col = mix(p.col, b.col, bare);
	o.n = normalize(mix(p.n, b.n, bare));
	o.rough = mix(p.rough, b.rough, bare);
	o.ao = mix(p.ao, b.ao, bare);
	o.metal = 0.0;
	o.emit = vec3(0.0);
	o.porous = 1.0;
	return o;
}

// Clay with worn dye glaze. cell is the tile's index, id the dye, cover 0..1.
Surf tile_surf(vec2 uv, vec2 cell, vec3 clay, int id, float cover, float detail) {
	Surf o = layer_surf(L_CLAY, uv + cell * vec2(0.37, 0.61), clay * 1.1);
	float h = hash12(cell + 17.0);
	float h2 = hash12(cell.yx + 5.0);
	vec2 at = (cell + 0.5) * TILE * vec2(0.42, 0.42);
	const float MEAN[7] = float[](0.0, 0.3, 0.21, 0.4, 0.3, 0.4, 0.3);
	float fig = mix(MEAN[id], dye_pattern(id, at), detail);
	h = mix(0.55, h, detail);
	h2 = mix(0.5, h2, detail);
	// kiln glaze is duller than dye and never even
	vec3 g = mix(DYE_COL[id], vec3(dot(DYE_COL[id], vec3(0.3, 0.6, 0.1))), 0.24) * 0.78;
	vec3 d = g * mix(0.6, 1.1, h);
	vec3 pale = mix(g, id == 3 ? vec3(0.28, 0.46, 0.60) : vec3(0.52, 0.42, 0.30), 0.42) * mix(0.78, 1.04, h2);
	pale = mix(pale, dye_figure(id, 1.0), boost);
	vec3 glaze = mix(d, pale, fig * mix(0.85, 1.0, boost));
	float worn = texture(t_noise, uv * 0.9 + cell * 0.13).g * 0.6 + texture(t_noise, uv * 0.13).r * 0.5;
	float on = step(hash12(cell.yx + 5.0), cover * 1.08) * (1.0 - smoothstep(0.66, 0.82, worn) * 0.55) * float(id > 0);
	on = mix(cover * float(id > 0), on, detail);
	o.col = mix(o.col, glaze * dot(o.col / max(clay * 1.1, vec3(0.05)), vec3(0.333)), on * 0.94);
	o.rough = mix(o.rough, 0.5, on);
	return o;
}

// Rain rings on standing water: two layers of cells, each firing at its own time.
vec2 ripples(vec2 p) {
	vec2 g = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (3.0 + float(i) * 1.7) + float(i) * 3.3;
		vec2 c = floor(q);
		float h = hash12(c);
		float t = fract(TIME * 0.9 + h);
		vec2 d = fract(q) - vec2(0.3 + 0.4 * h, 0.3 + 0.4 * fract(h * 7.0));
		float r = length(d);
		g += normalize(d + 0.0001) * sin((r - t * 0.45) * 60.0) * smoothstep(0.07, 0.0, abs(r - t * 0.45)) * (1.0 - t);
	}
	return g;
}

void wet_surf(inout Surf o, vec3 wpos, float up) {
	float pool = smoothstep(0.52, 0.66, texture(t_noise, wpos.xz / 11.0).g) * smoothstep(0.93, 0.99, up) * wetness;
	float w = wetness * mix(0.6, 1.0, clamp(up, 0.0, 1.0));
	o.col *= mix(1.0, 0.58, w * o.porous);
	o.rough = mix(o.rough, min(o.rough, mix(0.42, 0.16, clamp(up, 0.0, 1.0))), w);
	vec2 r = vec2(0.0);
	float flat_up = smoothstep(0.6, 0.85, up) * rain;
	if (flat_up > 0.01 && rings > 0.5) {
		// every drop lands: a ring in the puddles, a bright crown for an instant on stone
		vec2 fw = fwidth(wpos.xz);
		float near = smoothstep(0.09, 0.02, max(fw.x, fw.y));
		if (near > 0.0) {
			r = ripples(wpos.xz) * near;
			vec2 q = wpos.xz * 4.3;
			float h = hash12(floor(q));
			float t = fract(TIME * 1.7 + h * 9.0);
			float d = length(fract(q) - vec2(0.3 + 0.4 * h, 0.3 + 0.4 * fract(h * 7.0)));
			o.col += vec3(0.30, 0.34, 0.38) * smoothstep(0.035, 0.0, abs(d - t * 0.5)) * smoothstep(0.35, 0.0, t) * near * flat_up;
			o.n = normalize(o.n + vec3(r.x, -r.y, 0.0) * 0.14 * flat_up);
		}
	}
	if (flat_up > 0.01) {
		// from further off the splashes run together into a pale mist that drifts over roofs and stone
		vec2 m = wpos.xz * 0.45 + vec2(TIME * 0.35, TIME * 0.11);
		float mist = texture(t_noise, m).g * texture(t_noise, m * 2.3 - TIME * 0.4).g;
		o.col += vec3(0.22, 0.25, 0.28) * smoothstep(0.2, 0.55, mist) * flat_up * 0.7;
	}
	if (pool > 0.01) {
		r *= rain * 0.35;
		o.n = normalize(mix(o.n, vec3(r.x, -r.y, 1.0), pool));
		o.rough = mix(o.rough, 0.06, pool);
		o.col *= mix(1.0, 0.6, pool);
		o.ao = mix(o.ao, 0.6, pool);
	}
}

Surf special_surf(int l, vec2 uv, vec2 raw, vec3 tint, float seed, int pat, vec3 wpos) {
	Surf o;
	o.n = vec3(0.0, 0.0, 1.0);
	o.ao = 1.0;
	o.metal = 0.0;
	o.emit = vec3(0.0);
	o.porous = 0.0;
	o.col = tint;
	o.rough = 0.6;
	if (l == L_GLASS) {
		float h = fract(seed * 17.31);
		vec2 q = raw;
		float cw = 0.16 + 0.2 * fract(seed * 5.7);
		float fold = 0.75 + 0.25 * sin(q.x * 70.0);
		float curtain = step(0.35, h) * max(step(q.x, cw), step(1.0 - cw, q.x));
		o.col = mix(vec3(0.012, 0.016, 0.02), vec3(0.34, 0.31, 0.26) * fold, curtain * 0.75);
		o.rough = 0.1 + 0.12 * texture(t_noise, wpos.xy * 0.7).g;
		float lit = step(0.52, fract(seed * 31.7));
		o.emit = vec3(1.0, 0.44, 0.13) * lit * night * (0.8 + 0.6 * curtain) * (0.6 + 0.4 * q.y);
	} else if (l == L_LIQUID) {
		vec2 w = wpos.xz;
		float a = texture(t_noise, w * 0.35 + TIME * 0.02).g - texture(t_noise, w * 0.31 - TIME * 0.017).g;
		o.n = normalize(vec3(a * 0.5, a * 0.4, 1.0));
		o.col = tint * 0.75;
		o.rough = 0.05;
	} else if (l == L_FRIEZE) {
		o = layer_surf(L_PLASTER, uv + seed * 9.0, vec3(1.0));
		float f = dye_pattern(pat, uv * 1.9);
		float worn = smoothstep(0.55, 0.75, texture(t_noise, uv / 2.7 + seed).r * 0.6 + texture(t_noise, uv * 0.8).g * 0.4);
		o.col *= mix(mix(tint * 0.9, mix(vec3(0.86, 0.78, 0.62), dye_figure(pat, 1.0), boost), f), vec3(0.72, 0.64, 0.52), worn * 0.8);
	} else if (l == L_CLEAN) {
		o = layer_surf(L_PLASTER, uv, tint);
		o.col = mix(tint, o.col, 0.45) * mix(0.9, 1.05, texture(t_noise, uv / 4.0).r);
		o.rough = 0.6;
	} else if (l == L_PANE) {
		// a window from indoors: old glass, brighter towards the sky
		float day = 1.0 - night;
		float grime = texture(t_noise, uv * 0.8 + seed).g;
		o.col = vec3(0.05, 0.055, 0.06);
		o.rough = 0.15;
		o.emit = mix(vec3(0.95, 0.74, 0.46), vec3(0.78, 0.86, 0.95), clamp(uv.y * 0.6, 0.0, 1.0)) * mix(1.0, 0.62, grime) * (1.35 * day * day + 0.02);
	} else if (l == L_LAMP) {
		// by day a dim old pane with the lamp just showing behind it
		float smear = texture(t_noise, raw * 1.3 + seed * 3.0).g;
		o.col = mix(vec3(0.022, 0.030, 0.030), vec3(0.085, 0.090, 0.078), smear) * mix(vec3(1.0), tint, 0.5);
		o.rough = 0.07 + 0.22 * smear;
		o.emit = tint * vec3(1.0, 0.62, 0.27) * (night * 5.0 + 0.05);
	}
	return o;
}

// How shut in by houses the air in front of a wall is: 0 open, towards 1 deep between them.
float shut_in(vec3 p, vec3 n) {
	vec4 s = texture(t_shade, (p.xz + n.xz * 1.3) / 256.0 + 0.5);
	return dot(s, clamp(1.0 - abs(vec4(0.0, 1.0, 2.0, 3.0) - max(p.y / 3.2, 0.0)), 0.0, 1.0)) * street;
}

// The sky is a narrow strip between tall houses, so little of its light gets down there.
// The upper walls that look away from the sun face lit ones, and take some warmth from them.
void street_light(inout Surf o, vec3 p, vec3 n) {
	float shut = shut_in(p, n);
	o.ao *= mix(1.0, 0.14, smoothstep(0.12, 0.6, shut));
	float back = max(0.0, 0.15 - dot(n.xz, normalize(sun_way.xz + 0.0001)));
	o.emit += o.col * bounce * back * smoothstep(0.5, 7.5, p.y) * smoothstep(0.08, 0.4, shut);
}

mat3 cotangent(vec3 n, vec3 p, vec2 uv) {
	vec3 d1 = dFdx(p), d2 = dFdy(p);
	vec2 u1 = dFdx(uv), u2 = dFdy(uv);
	vec3 p2 = cross(d2, n), p1 = cross(n, d1);
	vec3 t = p2 * u1.x + p1 * u2.x;
	vec3 b = p2 * u1.y + p1 * u2.y;
	float s = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-20));
	return mat3(t * s, b * s, n);
}
