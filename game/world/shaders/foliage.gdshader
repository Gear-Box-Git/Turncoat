shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
// Leaf cards. COLOR.a > 0 marks blossom that takes the instance colour.
uniform sampler2D t_leaf : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_leaf_n : filter_linear_mipmap_anisotropic;
uniform float wetness = 0.0;
uniform float wind = 0.3;
varying flat vec4 inst;

void vertex() {
	inst = INSTANCE_CUSTOM;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.7 + w.x * 0.9 + w.z * 0.7) * 0.5 + sin(TIME * 4.3 + w.x * 3.1 + w.y * 2.0) * 0.22;
	float free = clamp(VERTEX.y * 0.35, 0.0, 1.2) * 0.5 + 0.25;
	VERTEX += vec3(1.0, 0.15, 0.6) * sway * wind * 0.05 * free;
}

void fragment() {
	vec4 t = texture(t_leaf, UV);
	vec3 c = t.rgb * COLOR.rgb;
	float petal = COLOR.a * smoothstep(0.5, 0.75, min(t.r, min(t.g, t.b)) / max(max(t.r, t.g), 0.05)) * step(0.35, t.b);
	c = mix(c, c * inst.rgb * 1.15, petal);
	c *= mix(0.82, 1.15, inst.a);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALBEDO = c * mix(1.0, 0.75, wetness);
	NORMAL_MAP = texture(t_leaf_n, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = mix(0.62, 0.3, wetness);
	SPECULAR = 0.35;
	BACKLIGHT = c * 0.55;
}
