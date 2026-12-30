shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_schlick_ggx;
uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap;
uniform float wetness = 0.0;
uniform float night = 0.0;

void fragment() {
	float n = texture(t_noise, UV * 0.4).g;
	float f = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 3.0);
	ALBEDO = vec3(0.62, 0.74, 0.70) * (0.5 + 0.5 * n);
	ALPHA = clamp(0.16 + 0.5 * f + 0.22 * smoothstep(0.55, 0.9, n), 0.0, 0.85);
	ROUGHNESS = 0.06 + 0.2 * n;
	METALLIC = 0.0;
	EMISSION = vec3(1.0, 0.6, 0.25) * night * 0.12;
}
