shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A round glazed light in a ceiling: the sky over the Purple Room, or the lamp over the hall.
uniform float night = 0.0;
instance uniform float lamp = 0.0;
varying vec2 at;

void vertex() {
	at = VERTEX.xz / max(length(VERTEX.xz), 0.001) * step(0.01, length(VERTEX.xz));
}

void fragment() {
	float r = length(at);
	float bars = smoothstep(0.02, 0.05, min(abs(at.x), abs(at.y))) * smoothstep(0.02, 0.05, abs(r - 0.55)) * smoothstep(0.97, 0.92, r);
	vec3 sky = mix(vec3(1.5, 1.6, 1.75), vec3(0.05, 0.07, 0.13), night);
	vec3 glow = vec3(2.2, 1.65, 1.0) * mix(1.0, 0.6, r);
	ALBEDO = mix(vec3(0.30, 0.20, 0.07), mix(sky, glow, lamp), bars);
}
