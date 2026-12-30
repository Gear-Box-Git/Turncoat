shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// COLOR: r cover near the hairline, g layer height, b 0 strands 0.5 lashes 1 curls.

uniform sampler2D hair_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 hair_color : source_color = vec3(0.05, 0.03, 0.02);
uniform float grey = 0.0;
instance uniform float wetness : hint_range(0.0, 1.0), instance_index(0) = 0.0;

void fragment() {
	float kind = COLOR.b;
	vec3 base = hair_color;
	float a = 1.0;
	float l = 0.5;
	if (kind > 0.75) {
		vec4 t = texture(hair_tex, UV);
		l = t.r;
		a = t.a * 1.15;
		base *= mix(0.30, 1.5, l) * mix(0.35, 1.15, COLOR.g);
	} else if (kind > 0.25) {
		float x = UV.x * 26.0;
		float tip = clamp(UV.y, 0.0, 1.0);
		float lash = abs(fract(x + 0.18 * sin(floor(x) * 7.0)) - 0.5) * 2.0;
		// Solid at the lid, single hairs towards the tip; from afar just the lid line.
		float fine = smoothstep(0.9, 0.3, fwidth(x));
		a = mix(step(tip, 0.34), step(lash, mix(1.1, 0.10, tip)), fine);
		base = mix(vec3(0.012), hair_color * 0.35, 0.5);
	} else {
		vec2 u = vec2(UV.x, fract(UV.y) * 0.46 + 0.02);
		vec2 dx = dFdx(UV) * vec2(1.0, 0.46);
		vec2 dy = dFdy(UV) * vec2(1.0, 0.46);
		vec4 t = textureGrad(hair_tex, u, dx, dy);
		l = t.r;
		float cover = clamp(COLOR.r * 3.2 + 0.18, 0.0, 1.0);
		float lay = clamp((COLOR.g - 0.45) * 1.05, 0.0, 0.62);
		a = (t.a < cover ? 1.0 : 0.0) * (t.a > lay ? 1.0 : 0.0);
		base *= mix(0.45, 1.6, l) * mix(0.55, 1.1, COLOR.g);
	}
	base = mix(base, vec3(dot(base, vec3(0.6))) + 0.35 * l, grey * step(0.62, fract(UV.x * 37.0 + l)));
	ALBEDO = base * mix(1.0, 0.6, wetness);
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = mix(mix(0.62, 0.42, l), 0.25, wetness);
	SPECULAR = 0.14;
	// Normals follow the head, not the card, so both faces shade alike.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	AO = mix(0.45, 1.0, COLOR.g);
	AO_LIGHT_AFFECT = 0.4;
}
