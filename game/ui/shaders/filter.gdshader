shader_type canvas_item;
// Whole-picture colour help. Simulation matrices: Machado, Oliveira and
// Fernandes 2009, full severity, applied in linear light. "Adjust" moves the
// part of the picture the eye would lose into channels it can see.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform int mode = 0;       // 1-3 adjust, 4-6 simulate
uniform float strength = 1.0;
uniform float brightness = 1.0;

vec3 to_lin(vec3 c) { return pow(c, vec3(2.2)); }
vec3 to_srgb(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2)); }

vec3 simulate(vec3 c, int kind) {
	if (kind == 1) return vec3(
		dot(c, vec3(0.152286, 1.052583, -0.204868)),
		dot(c, vec3(0.114503, 0.786281, 0.099216)),
		dot(c, vec3(-0.003882, -0.048116, 1.051998)));
	if (kind == 2) return vec3(
		dot(c, vec3(0.367322, 0.860646, -0.227968)),
		dot(c, vec3(0.280085, 0.672501, 0.047413)),
		dot(c, vec3(-0.011820, 0.042940, 0.968881)));
	return vec3(
		dot(c, vec3(1.255528, -0.076749, -0.178779)),
		dot(c, vec3(-0.078411, 0.930809, 0.147602)),
		dot(c, vec3(0.004733, 0.691367, 0.303900)));
}

void fragment() {
	vec3 c = to_lin(texture(screen, SCREEN_UV).rgb);
	if (mode >= 4) {
		c = mix(c, simulate(c, mode - 3), strength);
	} else if (mode >= 1) {
		vec3 lost = c - simulate(c, mode);
		vec3 shift = mode == 3
			? vec3(lost.r + 0.7 * lost.b, lost.g + 0.7 * lost.b, 0.0)
			: vec3(0.0, 0.7 * lost.r + lost.g, 0.7 * lost.r + lost.b);
		c = mix(c, clamp(c + shift, 0.0, 1.0), strength);
	}
	COLOR = vec4(pow(to_srgb(c), vec3(1.0 / brightness)), 1.0);
}
