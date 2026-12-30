shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic;
instance uniform float wetness : hint_range(0.0, 1.0), instance_index(0) = 0.0;
instance uniform vec4 look_skin : instance_index(13) = vec4(1.0, 1.0, 1.0, 255.0); // see CharacterVisual.vary()

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb * look_skin.rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	a *= mix(1.0, 0.30, orm.b); // brows: b marks painted hairs
	ALBEDO = a * mix(1.0, 0.88, wetness);
	// Dry skin scatters its highlight widely; only rain makes it gleam.
	ROUGHNESS = mix(min(orm.g * 1.14, 0.95), 0.36, wetness * 0.8);
	SPECULAR = mix(0.32, 0.45, wetness) * (1.0 - 0.9 * orm.b); // brow hairs do not shine like skin
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.25;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	// Dark skin shows its form by what it reflects, not by what it scatters. In
	// shade and rain there is only the sky for that: broad on what faces up,
	// and a soft rim where the cheek and jaw turn away.
	float dark = smoothstep(0.30, 0.06, dot(a, vec3(0.3, 0.59, 0.11)));
	vec3 bump = NORMAL_MAP * 2.0 - 1.0;
	vec3 nrm = normalize(TANGENT * bump.x + BINORMAL * bump.y + NORMAL * sqrt(max(0.05, 1.0 - dot(bump.xy, bump.xy))));
	float up = dot(nrm, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 0.5 + 0.5;
	float rim = pow(1.0 - clamp(dot(nrm, VIEW), 0.0, 1.0), 2.5);
	float open = orm.r * (1.0 - orm.b);
	vec3 warm = mix(vec3(1.0, 0.92, 0.84), a / max(dot(a, vec3(0.3, 0.59, 0.11)), 0.01), 0.75); // skin's own hue, or it looks ashen
	ALBEDO += warm * (0.050 * up * up * up + 0.075 * rim * (0.35 + 0.65 * up)) * open * mix(0.25, 1.0, dark);
	SPECULAR *= mix(1.0, 1.1, dark);
	// The light wraps round and thin parts let it through reddish. SSS_STRENGTH would do it
	// too, but makes Godot build a second set of every shader in the game.
	BACKLIGHT = a * vec3(0.34, 0.12, 0.07);
}
