shader_type sky;
uniform vec3 zenith : source_color = vec3(0.22, 0.42, 0.68);
uniform vec3 horizon : source_color = vec3(0.86, 0.84, 0.78);
uniform vec3 ground : source_color = vec3(0.45, 0.42, 0.38);
uniform vec3 sun_col : source_color = vec3(1.0, 0.92, 0.78);
uniform float cloud = 0.3;
uniform float cloud_dark = 0.0;
uniform float night = 0.0;
uniform sampler2D t_noise : repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(horizon, zenith, pow(up, 0.55));
	c = mix(c, ground, smoothstep(0.0, -0.12, d.y));
	vec3 s = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float a = max(dot(d, s), 0.0);
	c += sun_col * (pow(a, 6.0) * 0.16 + pow(a, 60.0) * 0.22) * (1.0 - night * 0.7) * (1.0 - cloud_dark);
	float disc = smoothstep(0.9995, 0.9998, a) * mix(9.0, 2.0, step(0.9, night)) * (1.0 - cloud_dark);
	float veil = 0.0;
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.16) * 0.11;
		float n = texture(t_noise, p + TIME * 0.0006).r * 0.6 + texture(t_noise, p * 2.7 - TIME * 0.0009).g * 0.4;
		float k = smoothstep(1.0 - cloud, 1.25 - cloud * 0.6, n + 0.22) * smoothstep(0.01, 0.16, d.y);
		vec3 cc = mix(horizon * 1.08 + sun_col * 0.08 * a, zenith * 0.9 + 0.12, 0.25 + 0.5 * cloud_dark);
		c = mix(c, cc, k * 0.85);
		veil = k;
		if (night > 0.3) {
			float st = texture(t_noise, d.xz / (d.y + 0.4) * 3.1).b * texture(t_noise, d.zx / (d.y + 0.4) * 2.3).b;
			c += vec3(0.8, 0.85, 1.0) * smoothstep(0.86, 1.0, st) * (1.0 - k) * night * 0.5 * step(0.985, st);
		}
	}
	c += sun_col * disc * (1.0 - 0.6 * veil); // the sun burns through thin cloud
	COLOR = c;
}
