shader_type spatial;
// Stand-in townsperson: quarter colour with its pattern woven in.
instance uniform vec4 cloth_colour : source_color = vec4(1.0);
instance uniform int pattern = 0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float weave(vec2 p) {
	vec2 c = fract(p) - 0.5;
	if (pattern == 1) return step(abs(c.x) + abs(c.y), 0.3);
	if (pattern == 2) return step(length(c), 0.24);
	if (pattern == 3) return step(abs(c.y + 0.16 * sin(p.x * 6.2832)), 0.12);
	if (pattern == 4) return step(abs(fract(p.y + abs(c.x)) - 0.5), 0.14);
	if (pattern == 5) return step(abs(c.x), 0.18);
	if (pattern == 6) return step(abs(length(c) - 0.28), 0.08);
	return 0.0;
}

void fragment() {
	float turn = atan(local.x, local.z) / 6.2832;
	float w = weave(vec2(turn * 12.0, local.y * 6.0));
	ALBEDO = mix(cloth_colour.rgb, cloth_colour.rgb * 0.62, w * 0.7);
	ROUGHNESS = 0.9;
}
