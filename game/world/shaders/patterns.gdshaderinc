// The pattern that goes with each dye, so colour is never the only cue.
// Ids follow Dye: 0 plain 1 diamonds 2 dots 3 waves 4 chevrons 5 stripes 6 rings.
// Returns 1 on the printed figure. p is in metres, period about one metre.
const vec3 DYE_COL[7] = vec3[](vec3(0.871, 0.791, 0.624), vec3(0.686, 0.017, 0.028), vec3(1.0, 0.479, 0.014),
	vec3(0.008, 0.138, 0.672), vec3(0.888, 0.195, 0.023), vec3(0.009, 0.352, 0.144), vec3(0.195, 0.036, 0.479));

float edge_aa(float d, float w) {
	return smoothstep(-w, w, d);
}

float dye_pattern(int id, vec2 p) {
	vec2 fw = fwidth(p);
	float w = clamp(max(fw.x, fw.y), 0.004, 0.5);
	float v = 0.0;
	float mean = 0.3;
	if (id == 1) {
		vec2 q = abs(fract(p * vec2(1.25, 0.85)) - 0.5);
		float d = q.x + q.y;
		v = edge_aa(0.27 - d, w) + edge_aa(d - 0.41, w) * edge_aa(0.455 - d, w);
	} else if (id == 2) {
		vec2 q = p * 1.5;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		v = edge_aa(0.26 - length(fract(q) - 0.5), w);
		mean = 0.21;
	} else if (id == 3) {
		float y = p.y * 1.7 + 0.16 * sin(p.x * 6.2832);
		v = edge_aa(0.2 - abs(fract(y) - 0.5), w);
		mean = 0.4;
	} else if (id == 4) {
		float y = p.y * 1.6 + abs(fract(p.x * 1.1) - 0.5) * 1.3;
		v = edge_aa(0.17 - abs(fract(y) - 0.5), w);
	} else if (id == 5) {
		v = edge_aa(0.2 - abs(fract(p.x * 1.8) - 0.5), w);
		mean = 0.4;
	} else if (id == 6) {
		float d = length(fract(p * 1.2) - 0.5);
		v = edge_aa(0.085 - abs(d - 0.28), w);
	}
	return mix(v, mean, smoothstep(0.25, 0.5, w)) * float(id > 0);
}

// Colour of the printed figure on a dyed ground, picked so the figure can be made out in sun
// and shade with any of the three kinds of colour blindness: pale resist, except on yellow,
// where only something darker shows. boost 0..1 is the "Bold patterns" setting.
const float FIG_PALE[7] = float[](0.0, 0.38, 0.0, 0.34, 0.4, 0.6, 0.4);

vec3 dye_figure(int id, float boost) {
	if (id == 2) {
		return DYE_COL[2] * vec3(0.62, 0.40, 0.6) * (1.0 - 0.45 * boost);
	}
	return mix(DYE_COL[id], vec3(0.88, 0.77, 0.57), mix(FIG_PALE[id], 0.92, boost));
}
