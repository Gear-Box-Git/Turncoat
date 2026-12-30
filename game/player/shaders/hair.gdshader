shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled, alpha_to_coverage;
// COLOR: r cover near the hairline, g layer height, b 0 strands, 0.25 coiled
// mat, 0.5 lashes, 1 curl clumps.

uniform sampler2D hair_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 hair_color : source_color = vec3(0.05, 0.03, 0.02);
uniform float grey = 0.0;
instance uniform float wetness : hint_range(0.0, 1.0), instance_index(0) = 0.0;
instance uniform vec4 look_skin : instance_index(13) = vec4(1.0, 1.0, 1.0, 255.0); // see CharacterVisual.vary()
instance uniform vec4 look_hair : instance_index(14) = vec4(1.0);

void vertex() {
	// Under a hat or headscarf: alpha 0.9 the crown, 0.8 the rest.
	int option = COLOR.a > 0.95 ? 0 : (COLOR.a > 0.85 ? 6 : 7);
	if (option > 0 && (int(look_skin.a) >> option & 1) == 0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float kind = COLOR.b;
	vec3 base = hair_color * look_hair.rgb;
	float a = 1.0;
	float l = 0.5;
	if (kind > 0.75) {
		vec4 t = texture(hair_tex, UV);
		l = t.r;
		a = t.a * 1.15;
		base *= mix(0.30, 1.5, l) * mix(0.35, 1.15, COLOR.g);
	} else if (kind > 0.375) {
		bool upper = COLOR.r > 0.5;
		float x = UV.x * (upper ? 26.0 : 17.0);
		float tip = clamp(UV.y, 0.0, 1.0);
		float lash = abs(fract(x + 0.18 * sin(floor(x) * 7.0)) - 0.5) * 2.0;
		// Solid at the lid, single hairs towards the tip; from afar just the lid line.
		float fine = smoothstep(0.9, 0.3, fwidth(x));
		a = upper ? mix(step(tip, 0.34), step(lash, mix(1.1, 0.10, tip)), fine) : fine * step(lash, 0.16 * (1.0 - tip)) * step(tip, 0.6);
		base = mix(vec3(0.012), hair_color * 0.35, 0.5);
	} else if (kind > 0.125) {
		// Layers of one mat of coils: each keeps only what is taller than itself.
		vec2 u = fract(UV) * 0.484 + 0.508;
		vec4 t = textureGrad(hair_tex, u, dFdx(UV) * 0.484, dFdy(UV) * 0.484);
		l = t.r;
		float edge = smoothstep(0.0, 0.22, COLOR.r + (t.a - 0.5) * 0.22);
		float need = COLOR.g * 0.94 + (1.0 - edge) * 0.9;
		a = COLOR.g < 0.01 && edge > 0.95 ? 1.0 : clamp((t.a - need) / max(fwidth(t.a), 0.04) + 0.5, 0.0, 1.0);
		base *= mix(0.35, 1.5, l) * mix(0.5, 1.15, COLOR.g);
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
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = UV * 1024.0;
	ROUGHNESS = mix(mix(0.80, 0.55, l), 0.28, wetness);
	SPECULAR = 0.14;
	// Normals follow the head, not the card, so both faces shade alike.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	AO = mix(0.45, 1.0, COLOR.g);
	AO_LIGHT_AFFECT = 0.4;
}
