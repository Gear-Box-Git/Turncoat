shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// uv is a flat map of the front of the eyeball: distance from the centre is
// the angle from the line of sight.

uniform vec3 iris_color : source_color = vec3(0.10, 0.05, 0.02);
uniform vec3 white_color : source_color = vec3(0.60, 0.555, 0.52);

float h1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float n1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float ang = atan(p.y, p.x);
	float r = length(p) * 1.948; // radians off axis
	// The iris sits behind the cornea, so it shifts a little with the view.
	vec3 v = normalize((transpose(mat3(TANGENT, BINORMAL, NORMAL)) * VIEW));
	vec2 q = p * 1.948 - v.xy * 0.05 * smoothstep(0.6, 0.3, r);
	float ri = length(q);
	float R = 0.55;
	float fib = 0.55 * n1(ang * 22.0 + 60.0) + 0.45 * n1(ang * 55.0 + 200.0 + ri * 9.0);
	vec3 iris = iris_color * (0.55 + 1.5 * fib) * mix(0.75, 1.25, smoothstep(0.18, 0.34, ri));
	iris = mix(iris, iris_color * vec3(1.9, 1.5, 1.1), exp(-pow((ri - 0.22) / 0.045, 2.0)) * 0.5);
	iris *= mix(1.0, 0.18, smoothstep(R - 0.09, R, ri)); // dark limbal ring
	iris = mix(vec3(0.004), iris, smoothstep(0.155, 0.185, ri));
	float vein = smoothstep(0.72, 0.95, n1(ang * 17.0 + 3.0 * sin(r * 9.0))) * smoothstep(0.7, 1.3, r);
	vec3 white = white_color * mix(vec3(1.0), vec3(0.93, 0.70, 0.64), 0.55 * smoothstep(0.65, 1.35, r) + 0.35 * vein);
	vec3 c = mix(iris, white, smoothstep(R - 0.025, R + 0.03, ri));
	// Lids and lashes shade the top of the ball and the corners.
	float shade = smoothstep(0.80, -0.05, p.y * 1.948) * smoothstep(1.35, 0.75, r);
	ALBEDO = c * mix(0.30, 1.0, shade);
	ROUGHNESS = mix(0.06, 0.22, smoothstep(0.5, 0.8, r));
	SPECULAR = 0.6;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.03;
}
