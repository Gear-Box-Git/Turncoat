shader_type spatial;
render_mode specular_schlick_ggx;
// The harbour on low settings: opaque, fewer waves, foam along the quay only.
#include "water_common.gdshaderinc"

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(wpos.xz, TIME) * (1.0 - smoothstep(60.0, 140.0, length(wpos - CAMERA_POSITION_WORLD)));
}

void fragment() {
	vec2 p = wpos.xz;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	vec3 w = waves(p, TIME, px, 5);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-w.x, 1.0, -w.y)), 0.0)).xyz);
	float shoal = exp((wpos.x - quay_x) / 13.0) * 0.8 + 0.2 * texture(t_noise, p / 53.0).r;
	float edge = smoothstep(0.7, 0.0, quay_x - wpos.x) * step(p.y, 0.5);
	float foam = lace(p, edge, TIME);
	ALBEDO = mix(mix(DEEP, SHOAL, clamp(shoal, 0.0, 1.0)), FOAM, foam);
	ROUGHNESS = mix(clamp(sqrt(0.0025 + w.z * 0.9), 0.05, 0.42), 0.8, foam) + 0.06 * rain;
	SPECULAR = 0.5;
}
