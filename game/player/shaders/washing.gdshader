shader_type spatial;
render_mode cull_disabled;
// A sheet held up by two corners, dyed like the quarter. It swags between the
// hands as they come together, and falls in pleats below them.
#include "dye.gdshaderinc"

instance uniform vec3 colour : source_color = vec3(0.8);
instance uniform int pattern = 0; // as Dye
instance uniform float linen = 0.0; // 1: undyed, with bands of the dye near the hem
instance uniform float sag = 0.1; // metres, at the middle of the top edge
instance uniform float drop = 0.6; // metres, top to hem
instance uniform float wide = 0.6; // metres between the hands

varying vec2 at;
varying float out_by;

float hang(float x) { return -sag * (1.0 - x * x * 4.0); }

// How far the cloth stands out. x -0.5 .. 0.5 between the hands, d 0 at the top.
float relief(float x, float d) {
	float slack = smoothstep(0.03, 0.30, sag);
	// swags hang from both hands and flatten out further down
	float s = d * drop + hang(x) * -0.55;
	float swag = sin(s * 38.0 + sin(x * 9.0) * 0.5) * 0.016 * slack * (1.0 - smoothstep(0.25, 0.8, d)) * (1.0 - 3.2 * x * x);
	// pleats run down from the hands, deeper towards the hem
	float p = x * 19.0 + sin(d * 2.3 + x * 5.0) * 0.8;
	float pleat = (sin(p) + 0.4 * sin(p * 1.9 + 1.0)) * 0.026 * (0.12 + d) * (0.4 + 0.6 * slack);
	return swag + pleat + sin(TIME * 2.1 + d * 3.0 + x * 2.0) * 0.012 * d;
}

vec3 place(float x, float d) {
	float skirt = 0.018 * sin(x * 13.0 + 0.7) * d; // the hem never hangs level
	return vec3(x, hang(x) - d * drop + skirt, relief(x, d));
}

void vertex() {
	float x = VERTEX.x;
	float d = 0.5 - VERTEX.y;
	at = vec2(x + 0.5, d);
	VERTEX = place(x, d);
	out_by = VERTEX.z / 0.03;
	vec3 a = place(x + 0.01, d) - VERTEX;
	vec3 b = place(x, d + 0.02) - VERTEX;
	a.x *= wide; // the node is stretched to the width between the hands
	vec3 n = normalize(cross(b, a));
	NORMAL = vec3(n.x * wide, n.yz);
}

void fragment() {
	const float W = 0.72; // metres of cloth across, whatever the hands do
	vec2 m = vec2(at.x * W, at.y * 0.62);
	float edge = min(min(m.x, W - m.x), min(m.y, 0.62 - m.y));
	vec3 dye = colour * dye_wool(pattern);
	float motif = dye_pattern(pattern, m * 9.0);
	vec3 dyed = mix(dye, dye_thread(dye, dye), motif * 0.8);
	float from_hem = 0.62 - m.y;
	float band = max(step(0.07, from_hem) * step(from_hem, 0.15), step(0.17, from_hem) * step(from_hem, 0.18));
	vec3 c = mix(dyed, mix(vec3(0.72, 0.69, 0.61), dyed, band), linen);
	float weave = 0.5 + 0.25 * sin(m.x * 1900.0) + 0.25 * sin(m.y * 1900.0);
	c *= 0.95 + 0.05 * mix(weave, 0.5, clamp(fwidth(m.x) * 900.0, 0.0, 1.0));
	c *= 0.93 + 0.14 * dye_noise(m * 14.0); // takes the dye a little unevenly
	// turned over twice and stitched
	c *= 1.0 - 0.30 * smoothstep(0.004, 0.0, abs(edge - 0.018));
	c *= mix(1.0, 0.9, step(edge, 0.018));
	c *= 1.0 - 0.25 * smoothstep(0.0018, 0.0, abs(edge - 0.014)) * step(0.45, fract((m.x + m.y) * 110.0));
	// the hollows between folds see less of the sky
	c *= 0.62 + 0.42 * smoothstep(-0.9, 0.5, FRONT_FACING ? out_by : -out_by);
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.35;
}
