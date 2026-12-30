// Lawns, and what the harbour leaves on stone and timber. Include after city_common.
const float SEA = -1.5;

// Grass over soil. worn 0..1 is how much feet have taken away.
Surf turf_surf(vec2 uv, vec3 wpos, vec3 tint, float worn) {
	Surf o = layer_surf(12, uv, vec3(1.0));
	vec2 p = wpos.xz;
	float broad = texture(t_noise, p / 19.0).r;
	float patchy = texture(t_noise, p / 4.3 + 0.37).g;
	vec2 c = vec2(uv.x * 1.9 + 0.35 * patchy, uv.y * 1.3);
	float blade = texture(t_noise, c).a * 0.55 + texture(t_noise, c.yx * 2.7).g * 0.45;
	// lush in the damp, straw where the sun gets it
	vec3 lush = tint * vec3(0.36, 0.42, 0.34), dry = vec3(0.27, 0.24, 0.11);
	vec3 g = mix(lush, dry, smoothstep(0.42, 0.78, broad * 0.6 + patchy * 0.45) * 0.75);
	// clover: darker, bluer, rounder, with white heads
	float cl = smoothstep(0.60, 0.68, texture(t_noise, p / 7.7 + 0.71).g);
	g = mix(g, tint * vec3(0.20, 0.32, 0.30), cl * 0.8);
	g *= 0.25 + 1.25 * blade;
	vec2 q = p * 5.0;
	vec2 cell = floor(q);
	vec2 d = fract(q) - 0.5 - 0.3 * (vec2(hash12(cell), hash12(cell + 9.0)) - 0.5);
	float head = step(0.90, hash12(cell + 31.0)) * smoothstep(0.16, 0.10, length(d));
	g = mix(g, vec3(0.62, 0.60, 0.50), head * cl * (1.0 - smoothstep(0.02, 0.08, fwidth(p.x))));
	float bare = smoothstep(0.42, 0.78, worn + (patchy - 0.45) * 0.4 + (blade - 0.5) * 0.6);
	vec3 soil = mix(vec3(dot(o.col, vec3(0.4))), o.col, 0.45) * vec3(1.75, 1.5, 1.2) * (0.75 + 0.5 * patchy);
	float hem = smoothstep(0.15, 0.55, worn) * (1.0 - bare);
	g = mix(g, dry * (0.5 + 0.9 * blade), hem * 0.55);
	o.col = mix(g, soil, bare);
	o.n = normalize(mix(vec3(o.n.xy * 0.55 + (blade - 0.5) * 0.5, 1.0), o.n, bare));
	o.rough = 0.95;
	o.ao = mix(0.75 + 0.25 * blade, o.ao, bare);
	return o;
}

// The wet band above the water line, and weed at its foot.
void tide(inout Surf o, vec3 wpos) {
	if (wpos.x > -57.0 || wpos.y > 0.0) {
		return;
	}
	float ragged = (texture(t_noise, vec2(wpos.x + wpos.z, wpos.y * 0.5) / 2.3).g - 0.5) * 0.7;
	float wet = 1.0 - smoothstep(SEA + 0.55, SEA + 0.95, wpos.y + ragged);
	float weed = 1.0 - smoothstep(SEA + 0.10, SEA + 0.42, wpos.y + ragged * 1.3);
	o.col *= mix(1.0, 0.45, wet);
	o.col = mix(o.col, vec3(0.040, 0.062, 0.022) * (0.5 + o.ao), weed * 0.8);
	o.rough = mix(o.rough, 0.22, wet);
}
