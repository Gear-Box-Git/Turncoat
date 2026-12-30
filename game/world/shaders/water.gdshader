shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_always;
// Harbour water. What lies under it is seen bent and tinted by how much water is
// in the way; foam laps where anything breaks the surface.
#include "water_common.gdshaderinc"
uniform sampler2D t_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D t_screen : hint_screen_texture, repeat_disable, filter_linear;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(wpos.xz, TIME) * (1.0 - smoothstep(60.0, 140.0, length(wpos - CAMERA_POSITION_WORLD)));
}

vec3 under(vec2 uv, mat4 inv_p) {
	vec4 v = inv_p * vec4(uv * 2.0 - 1.0, textureLod(t_depth, uv, 0.0).r, 1.0);
	return v.xyz / max(v.w, 1e-6);
}

void fragment() {
	vec2 p = wpos.xz;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	vec3 w = waves(p, TIME, px, WAVES);
	vec2 s = w.xy;
	if (rain > 0.01) {
		s += rings(p, TIME) * rain * 0.3 * (1.0 - smoothstep(0.02, 0.12, px));
	}
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	vec3 bed = under(SCREEN_UV, INV_PROJECTION_MATRIX);
	float deep = max(dot(VERTEX - bed, up), 0.0);
	vec2 bent = SCREEN_UV + s * 0.16 * min(deep, 1.0) / max(1.0, -VERTEX.z * 0.25);
	vec3 bed2 = under(bent, INV_PROJECTION_MATRIX);
	if (bed2.z > VERTEX.z) { // something above the water: do not smear it
		bent = SCREEN_UV;
		bed2 = bed;
	}
	float through = length(VERTEX - bed2);
	vec3 clear = exp(-through * vec3(0.95, 0.36, 0.33));
	vec3 seen = textureLod(t_screen, bent, 0.0).rgb;

	float shoal = exp((wpos.x - quay_x) / 13.0) * 0.8 + 0.2 * texture(t_noise, p / 53.0).r;
	float crest = clamp(length(s) * 2.4 - 0.12, 0.0, 1.0);
	vec3 body = mix(DEEP, SHOAL, clamp(shoal + crest * 0.22, 0.0, 1.0));

	float lap = 0.55 + 0.15 * sin(TIME * 1.1 + p.x * 0.7 + p.y * 0.9);
	float edge = 1.0 - smoothstep(0.0, lap, deep);
	float wall = quay_x - wpos.x;
	edge = max(edge, smoothstep(0.75 + 0.2 * sin(TIME * 0.9 + p.y * 0.6), 0.0, wall) * step(0.0, wall));
	float foam = max(lace(p, edge, TIME), smoothstep(0.07, 0.0, deep) * 0.7);
	float cap = texture(t_noise, p / 9.0 + TIME * 0.01).r * 0.6 + texture(t_noise, p / 1.3).g * 0.4;
	foam = max(foam, smoothstep(0.86 - 0.16 * wind, 0.98 - 0.12 * wind, cap) * crest * wind * (1.0 - smoothstep(0.1, 0.5, px)));

	EMISSION = seen * clear * (1.0 - foam);
	ALBEDO = mix(body * (1.0 - clear), FOAM, foam);
	ROUGHNESS = mix(clamp(sqrt(0.0016 + w.z * 0.9), 0.04, 0.42), 0.8, foam) + 0.06 * rain;
	SPECULAR = 0.5 * (1.0 - foam * 0.7);
}
