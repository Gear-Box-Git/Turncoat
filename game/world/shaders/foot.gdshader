shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// The dark patch under somebody's feet: see FootShadows. INSTANCE_CUSTOM.r is how strong.
varying flat float k;

void vertex() {
	k = INSTANCE_CUSTOM.r;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.03, 0.025, 0.02);
	ALPHA = k * pow(max(0.0, 1.0 - r), 1.6);
}
