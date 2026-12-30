shader_type spatial;
render_mode cull_disabled;
// A sheet held up by two corners. It sags as the hands come together.

instance uniform vec3 colour = vec3(0.8);
instance uniform float sag = 0.1; // metres, at the middle of the top edge
instance uniform float drop = 0.6; // metres, top to hem

varying vec3 at;

float hang(float x) { return -sag * (1.0 - x * x * 4.0); }

void vertex() {
	float x = VERTEX.x; // -0.5 .. 0.5 between the hands
	float down = 0.5 - VERTEX.y; // 0 at the top edge, 1 at the hem
	at = vec3(x, down, 0.0);
	VERTEX.y = hang(x) - down * drop;
	float loose = down * (0.35 + 0.65 * smoothstep(0.05, 0.3, sag));
	VERTEX.z = (sin(x * 17.0 + down * 2.0) * 0.022 + sin(x * 31.0 - down) * 0.007 + sin(TIME * 2.1 + down * 3.0) * 0.012) * loose;
	NORMAL = normalize(vec3(-cos(x * 17.0 + down * 2.0) * 0.37 * loose, 0.0, 1.0));
}

void fragment() {
	float hem = step(0.93, at.y) * step(at.y, 0.945);
	ALBEDO = colour * (1.0 - hem * 0.25);
	ROUGHNESS = 0.92;
	BACKLIGHT = colour * 0.25;
}
