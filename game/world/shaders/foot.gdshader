shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// The dark patch under somebody's feet: see FootShadows. INSTANCE_CUSTOM.r is how strong.
varying flat float k;

void vertex() {
	k = INSTANCE_CUSTOM.r;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.0); // at dusk even 0.03 is as bright as the street
	ALPHA = k * smoothstep(1.0, 0.1, r);
}
