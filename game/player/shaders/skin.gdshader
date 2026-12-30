shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float scatter = 0.35;
instance uniform float wetness : hint_range(0.0, 1.0), instance_index(0) = 0.0;

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	ALBEDO = a * mix(1.0, 0.88, wetness);
	ROUGHNESS = mix(orm.g, 0.28, wetness * 0.8);
	SPECULAR = 0.42 * (1.0 - 0.9 * orm.b); // brow hairs do not shine like skin
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.25;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	SSS_STRENGTH = scatter;
	// Light bleeding through thin parts keeps the shaded side from going grey.
	BACKLIGHT = a * vec3(0.30, 0.10, 0.06);
}
