shader_type spatial;
// Still dye in a vat: dark, glossy, with slow rings from the drips above.

uniform vec4 dye : source_color = vec4(1.0);
uniform float stir = 0.0;

varying vec2 q;

void vertex() { q = VERTEX.xz; }

void fragment() {
	float r = length(q - vec2(0.12, 0.05));
	float w = fract(TIME * 0.22);
	float ring = sin((r - w) * 60.0) * exp(-abs(r - w) * 14.0) * (1.0 - w) * (0.5 + stir * 2.0);
	vec2 d = normalize(q - vec2(0.12, 0.05) + 0.0001) * ring * 0.22;
	d += vec2(sin(q.y * 9.0 + TIME * 0.7), cos(q.x * 8.0 - TIME * 0.6)) * 0.02;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(d.x, 1.0, d.y)), 0.0)).xyz);
	ALBEDO = dye.rgb * mix(0.62, 0.92, smoothstep(0.2, 0.62, length(q)));
	EMISSION = dye.rgb * 0.16;
	ROUGHNESS = 0.3;
	SPECULAR = 0.15;
}
