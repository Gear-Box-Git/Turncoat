// Keeps falling cloth (coat tails, skirts, aprons) outside the legs. The bones
// carry the swing; this lays the cloth over whatever thigh or calf would still
// come through it. All positions are in the space of the skinned mesh.
//
// COLOR.a says which way a point of the cloth faces round the hips, as a turn
// from the front (0.45 is the front, 0..0.9 one turn); 1 is not falling cloth.
// COLOR.b is how free it is, 0 under the belt. COLOR.g is its layer: 0.5 is the
// outside of the skirt, less the lining, more an apron; 4 cm over the range.

instance uniform vec3 leg_hip_l : instance_index(7) = vec3(0.0);
instance uniform vec3 leg_knee_l : instance_index(8) = vec3(0.0);
instance uniform vec3 leg_foot_l : instance_index(9) = vec3(0.0);
instance uniform vec3 leg_hip_r : instance_index(10) = vec3(0.0);
instance uniform vec3 leg_knee_r : instance_index(11) = vec3(0.0);
instance uniform vec3 leg_foot_r : instance_index(12) = vec3(0.0);

// 1: an open-fronted coat. Its front panels part round a leg that swings
// forward, instead of being carried ahead of it as a closed skirt is.
uniform float split_front = 0.0;

// Measured from the trousers of the cast, with a little room for flat triangles.
const vec2 THIGH = vec2(0.116, 0.024);
const vec2 KNEE = vec2(0.100, 0.010);
const vec2 CALF = vec2(0.104, -0.018);
const vec2 HANG = vec2(0.070, 0.0);
const vec2 ANKLE = vec2(0.096, -0.010);

// Push p out of the limb a-b, towards the side of it that the cloth hangs on.
// ra, rb: radius at each end, and how far the flesh sits in front of the bone.
void drape_over(inout vec3 p, inout vec3 n, vec3 a, vec3 b, vec2 ra, vec2 rb, vec3 out_rest, float free, float inner, float slope) {
	vec3 e = b - a;
	float len = length(e);
	if (len < 0.01) {
		return;
	}
	vec3 ax = e / len;
	// The turn that takes a hanging limb (0, -1, 0) to this one takes the outward side along.
	vec3 c = cross(vec3(0.0, -1.0, 0.0), ax);
	vec3 o = out_rest + cross(c, out_rest) + cross(c, cross(c, out_rest)) / max(1.0 - ax.y, 0.05);
	vec3 z = vec3(0.0, 0.0, -1.0);
	vec3 front = z + cross(c, z) + cross(c, cross(c, z)) / max(1.0 - ax.y, 0.05);
	float s = clamp(dot(p - a, ax) / len, 0.0, 1.0);
	float r = mix(ra.x, rb.x, s) - inner;
	vec3 d = p - (a + e * s + front * mix(ra.y, rb.y, s));
	float along = dot(d, o);
	float aside = length(d - along * o);
	// Over the limb it follows the round, beside it it falls away like a tent.
	// The slope of the tent is gentle, so that neighbours part little.
	float k = sqrt(1.0 + slope * slope);
	float want = aside < r * slope / k ? sqrt(r * r - aside * aside) : r * k - aside * slope;
	float push = clamp(want - along, 0.0, 0.45) * free;
	p += o * push;
	vec3 round_n = d + o * push;
	round_n = normalize(round_n - ax * dot(round_n, ax) + o * 0.02);
	n = normalize(mix(n, inner > 0.004 ? -round_n : round_n, clamp(push * 14.0, 0.0, 0.75)));
}

void drape(inout vec3 p, inout vec3 n, vec4 color) {
	if (color.a > 0.95) {
		return;
	}
	float turn = (color.a / 0.9 - 0.5) * TAU;
	vec3 o = vec3(sin(turn), 0.0, -cos(turn));
	// The lining is a second layer just inside; keep it there.
	float inner = (0.5 - color.g) * 0.04;
	float loose = color.b;
	// The calf runs on into the boot, which kicks up under the tails.
	vec3 boot_l = leg_foot_l + (leg_foot_l - leg_knee_l) * 0.4;
	vec3 boot_r = leg_foot_r + (leg_foot_r - leg_knee_r) * 0.4;
	// Cloth in front of a bent knee falls from the knee, clear of the calf; cloth
	// behind a raised thigh hangs from the hip, clear of the thigh.
	float ahead = clamp(-o.z * 1.6, 0.0, 1.0);
	float behind = clamp(o.z * 1.6, 0.0, 1.0);
	vec3 up_l = normalize(leg_knee_l - leg_hip_l + vec3(0.0, -1e-4, 0.0));
	vec3 up_r = normalize(leg_knee_r - leg_hip_r + vec3(0.0, -1e-4, 0.0));
	float bend_l = 1.0 - dot(up_l, normalize(leg_foot_l - leg_knee_l + vec3(0.0, -1e-4, 0.0)));
	float bend_r = 1.0 - dot(up_r, normalize(leg_foot_r - leg_knee_r + vec3(0.0, -1e-4, 0.0)));
	float thigh_l = loose * (1.0 - behind * smoothstep(0.2, 0.7, -up_l.z));
	float thigh_r = loose * (1.0 - behind * smoothstep(0.2, 0.7, -up_r.z));
	float calf_l = loose * (1.0 - ahead * smoothstep(0.05, 0.35, bend_l));
	float calf_r = loose * (1.0 - ahead * smoothstep(0.05, 0.35, bend_r));
	// A coat's front panel gives way sideways, more the further below the belt.
	float left = sign(leg_hip_l.x - leg_hip_r.x);
	float raised = max(-up_l.z, -up_r.z);
	float mine_l = o.x * left > 0.0 ? 1.0 : 0.0;
	float below = split_front * ahead * smoothstep(-0.08, 0.10, leg_hip_l.y + 0.10 * raised - p.y);
	float part_l = below * mine_l * smoothstep(0.12, 0.40, -up_l.z) * smoothstep(1.0, 0.97, -up_l.z);
	float part_r = below * (1.0 - mine_l) * smoothstep(0.12, 0.40, -up_r.z) * smoothstep(1.0, 0.97, -up_r.z);
	vec3 o_l = normalize(mix(o, vec3(left, 0.0, -0.12), part_l));
	vec3 o_r = normalize(mix(o, vec3(-left, 0.0, -0.12), part_r));
	// Nor does the other leg carry it off.
	thigh_l *= 1.0 - below * (1.0 - mine_l);
	calf_l *= 1.0 - below * (1.0 - mine_l);
	thigh_r *= 1.0 - below * mine_l;
	calf_r *= 1.0 - below * mine_l;
	float hang_l = loose * ahead * (1.0 - part_l) * (1.0 - below * (1.0 - mine_l));
	float hang_r = loose * ahead * (1.0 - part_r) * (1.0 - below * mine_l);
	// ... so in front it hangs as a curtain straight down from the knee.
	vec3 fall_l = leg_knee_l + vec3(0.0, -0.5, -0.02);
	vec3 fall_r = leg_knee_r + vec3(0.0, -0.5, -0.02);
	// The front of a closed skirt spans from knee to knee.
	float slope = mix(0.75, 0.40, ahead * (1.0 - split_front));
	for (int k = 0; k < 2; k++) {
		drape_over(p, n, leg_knee_l, boot_l, CALF, ANKLE, o_l, calf_l, inner, slope);
		drape_over(p, n, leg_knee_r, boot_r, CALF, ANKLE, o_r, calf_r, inner, slope);
		drape_over(p, n, leg_knee_l, fall_l, KNEE, HANG, o_l, hang_l, inner, slope);
		drape_over(p, n, leg_knee_r, fall_r, KNEE, HANG, o_r, hang_r, inner, slope);
		drape_over(p, n, leg_hip_l, leg_knee_l, THIGH, KNEE, o_l, thigh_l, inner, slope);
		drape_over(p, n, leg_hip_r, leg_knee_r, THIGH, KNEE, o_r, thigh_r, inner, slope);
	}
}
