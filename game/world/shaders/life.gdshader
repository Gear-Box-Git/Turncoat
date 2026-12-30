shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Gulls, bees, butterflies and drips. All movement is here, so a whole flock is one draw.
// COLOR.a: how far out on a wing a point is. INSTANCE_CUSTOM: x seed, y kind, z amount.
// kind 0 gull (z: 0 folded, 1 flying), 1 bee, 2 butterfly, 3 drip (z: metres it falls), 4 moth.
// Bees and butterflies wander within the size of their instance.
uniform float wind = 0.3;
uniform float night = 0.0;
uniform float rain = 0.0;
uniform float wetness = 0.0;
uniform float move = 1.0;

void vertex() {
	float seed = INSTANCE_CUSTOM.x * 61.7;
	int kind = int(INSTANCE_CUSTOM.y + 0.5);
	float amount = INSTANCE_CUSTOM.z;
	float out_ = COLOR.a;
	float side = sign(VERTEX.x);
	float t = TIME * move + seed;
	if (kind == 0) {
		float beat = sin(t * 9.0) * (0.35 + 0.65 * smoothstep(-0.2, 0.5, sin(t * 0.9)));
		vec3 open = VERTEX + vec3(0.0, out_ * out_ * beat * 0.3 + out_ * 0.05, 0.0);
		vec3 shut = vec3(side * (0.075 + 0.02 * out_), VERTEX.y + 0.02 - 0.05 * out_, 0.02 + VERTEX.z * 0.5 + out_ * 0.3);
		VERTEX = mix(VERTEX, mix(shut, open, amount), step(0.001, out_));
		VERTEX.y += (1.0 - amount) * 0.012 * sin(t * 1.3);
	} else if (kind != 3) {
		float rate = kind == 2 ? 0.45 : 1.0;
		vec3 way = vec3(sin(t * 1.9 * rate) + 0.4 * sin(t * 5.3 * rate), 0.5 * sin(t * 2.7 * rate + seed) + 0.12 * sin(t * 11.0 * rate), cos(t * 1.5 * rate + seed) + 0.4 * sin(t * 4.1 * rate));
		float turn = atan(cos(t * 1.9 * rate), -sin(t * 1.5 * rate + seed));
		float flap = sin(t * (kind == 1 ? 90.0 : 17.0)) * 0.8 + 0.35;
		vec3 p = VERTEX;
		p.xy = mix(p.xy, vec2(p.x * cos(flap), abs(p.x) * sin(flap) + p.y), out_);
		p.xz = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p.xz;
		float awake = (kind == 4 ? smoothstep(0.3, 0.7, night) : 1.0 - smoothstep(0.2, 0.6, night)) * (1.0 - smoothstep(0.1, 0.4, rain)) * move;
		// larger than life, or nobody would see them at 1080p
		VERTEX = p * (kind == 1 ? 2.1 : 1.6) * awake / max(length(MODEL_MATRIX[0].xyz), 0.01) + way * 0.6;
	} else {
		float f = fract(t * (0.5 + 0.35 * INSTANCE_CUSTOM.x));
		float hang = min(f * 2.0, 1.0);
		float fall = max(f - 0.5, 0.0) * 2.0;
		VERTEX = VERTEX * hang * vec3(1.0, 1.0 + 1.2 * fall, 1.0) * move;
		VERTEX.y -= fall * fall * amount;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	BACKLIGHT = COLOR.rgb * 0.3 * step(0.01, COLOR.a);
}
