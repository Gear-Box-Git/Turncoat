shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Falling rain. The streaks fill a box that travels with the camera; where each one is
// depends only on the clock, so rain is all there in the first frame and costs no simulation.
// VERTEX = three random numbers, COLOR.a = rank, UV = corner of the streak.
uniform float rain = 1.0; // share of the streaks that fall
uniform float lean = 0.1;
uniform vec3 tint : source_color = vec3(0.86, 0.91, 0.96);
const vec3 BOX = vec3(26.0, 18.0, 26.0);
varying float v_a;

void vertex() {
	vec3 fall = vec3(lean * 9.0, -17.0 - 5.0 * COLOR.a, lean * 3.0);
	vec3 low = CAMERA_POSITION_WORLD - BOX * 0.5 + CAMERA_DIRECTION_WORLD * 6.0;
	vec3 at = low + mod(VERTEX * BOX + fall * TIME - low, BOX);
	vec3 to = at - CAMERA_POSITION_WORLD;
	float d = length(to);
	vec3 way = normalize(fall);
	vec3 side = normalize(cross(way, to));
	// far drops are hairlines; the few that pass close are wide, short and out of focus
	float close = smoothstep(3.0, 1.0, d);
	float w = max(0.0034, d * 0.00095) + close * 0.006;
	VERTEX = at + way * (UV.y - 0.5) * mix(0.28, 0.6, COLOR.a) * (1.0 - 0.4 * close) + side * (UV.x - 0.5) * w * 2.0;
	v_a = step(COLOR.a, rain) * smoothstep(0.5, 1.2, d) * smoothstep(15.0, 7.0, d) * mix(1.0, 0.28, close);
	if (v_a <= 0.0) {
		VERTEX = low - vec3(0.0, 900.0, 0.0);
	}
}

void fragment() {
	ALBEDO = tint;
	ALPHA = v_a * 0.6 * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.85, UV.y) * (1.0 - abs(UV.x - 0.5) * 1.4);
}
