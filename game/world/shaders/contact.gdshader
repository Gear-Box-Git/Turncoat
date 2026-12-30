shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// The dark under something that stands on the ground, where neither sun nor sky gets in.
// UV = metres from the middle, UV2 = half extents of the thing.
void fragment() {
	vec2 q = max(abs(UV) - UV2 * 0.92, 0.0);
	float d = clamp(1.0 - length(q) / 0.32, 0.0, 1.0);
	ALBEDO = vec3(0.012, 0.012, 0.016);
	ALPHA = 0.62 * d * d;
}
