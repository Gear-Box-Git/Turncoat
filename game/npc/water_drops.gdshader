shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// Flying drops, each a streak along its own path: long when fast, a wobbling
// bead only at the top of its arc. INSTANCE_CUSTOM = velocity, birth.
#include "water.gdshaderinc"
instance uniform float age = 0.0;
instance uniform vec3 pull = vec3(0.0); // gravity, in the space of the node
instance uniform vec3 flow = vec3(0.0); // how the node itself moves, in the world
instance uniform float ground = 0.0; // 1: drops end at y = 0
varying float bead;
varying float kind;

void vertex() {
	float t = age - INSTANCE_CUSTOM.w;
	float size = length(MODEL_MATRIX[0].xyz);
	mat3 turn = mat3(MODEL_MATRIX) / max(size, 1e-5);
	vec3 way = INSTANCE_CUSTOM.xyz * t + 0.5 * pull * t * t;
	vec3 at = MODEL_MATRIX[3].xyz + turn * way;
	vec3 v = flow + turn * (INSTANCE_CUSTOM.xyz + pull * t);
	float speed = length(v);
	vec3 along = speed > 0.01 ? v / speed : vec3(0.0, 1.0, 0.0);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	vec3 side = cross(along, to_eye);
	side = length(side) > 0.01 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	vec3 up = cross(to_eye, side);
	// what the eye keeps of it: a sixtieth of a second or so
	float len = size * 0.8 + speed * 0.013 * length(along - to_eye * dot(along, to_eye));
	float alive = step(0.0, t) * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.75, 1.3, t));
	if (ground > 0.5 && way.y < -0.02) {
		alive = 0.0;
	}
	bead = clamp(size / len, 0.0, 1.0);
	kind = fract(INSTANCE_CUSTOM.w * 91.7 + INSTANCE_CUSTOM.x * 13.1);
	float thin = mix(0.55, 1.0, bead);
	at += (side * VERTEX.x * size * thin + up * VERTEX.y * len) * alive;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(to_eye, 0.0)).xyz);
	TANGENT = normalize((VIEW_MATRIX * vec4(side, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// a heavy head and a drawn-out tail, never quite straight
	float y = p.y * 0.5 + 0.5;
	float bend = (vnoise(vec2(y * 2.5, kind * 40.0)) - 0.5) * 0.5 * (1.0 - bead);
	float w = mix(mix(0.75, 0.12, y), sqrt(max(0.0, 1.0 - p.y * p.y)) * 0.9, bead) * (0.7 + 0.6 * vnoise(vec2(y * 4.0 + 9.0, kind * 70.0)));
	w *= smoothstep(0.0, 0.12, y) * smoothstep(1.0, 0.8, y);
	float x = (p.x - bend) / max(w, 0.001);
	float d = 1.0 - abs(x);
	if (d <= 0.0) {
		discard;
	}
	NORMAL = normalize(NORMAL * sqrt(max(0.05, 1.0 - x * x)) + TANGENT * x * 0.9 + BINORMAL * -p.y * bead * 0.6);
	ALBEDO = mix(WATER_THIN, WATER_TORN, 0.45 + 0.5 * kind);
	ALPHA = smoothstep(0.0, 0.45, d) * mix(0.42, 0.85, bead) * (0.7 + 0.3 * kind);
	ROUGHNESS = 0.06;
	SPECULAR = 0.75;
	BACKLIGHT = vec3(0.5);
}
