#[compute]
#version 450
// The sandstorm as a body of dust. For every direction in a coarse grid before the camera this walks out through it, and notes at 64 distances how much dust
// lies between there and the eye and how it is lit. All surfaces and the sky then look up their own distance (storm_air in arrakis.gdshaderinc).
layout(local_size_x = 8, local_size_y = 8) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image3D dst;
layout(set = 0, binding = 1) uniform sampler3D puffs;
layout(push_constant, std430) uniform P { vec4 eye; vec4 right; vec4 up; vec4 fwd; vec4 storm; vec4 sun; vec4 col; vec4 air; } p;
// right.w how far the player looks: nearer than that the dust stays thin enough to see the city through it. eye.w how far the wind has blown; right and up already as wide as the picture; fwd.w thickness of the clear air; storm: front, thickness, height, back; sun.w how much stands out in the light; air: colour of the far air
const vec2 WIND = vec2(0.4200, -0.9075); const float NEAR = 60.0; const float FAR = 7500.0;
float low(float side, float z){ return textureLod(puffs, vec3(side / 5200.0, 0.37, z), 0.0).r; }
// Metres inside the dust, below 0 outside. fine: with the small billows too
float inside(vec3 q, float s, float side, bool fine, out float n, out float foot){
	n = 0.5; float w = low(side, 0.12) * 0.6 + low(side * 2.3, 0.61) * 0.4; float top = p.storm.z * (0.62 + 0.75 * low(side + s * 0.35, 0.83)); s += (w - 0.45) * 620.0; // its line and its height wander
	float rise = 1.0 - exp(-max(s + 70.0, 0.0) / 190.0); float d = min(s + 70.0 * smoothstep(0.0, 170.0, q.y) - q.y * 0.20, (top * rise - q.y) * 0.75); // a blunt nose that hangs forward a little
	foot = smoothstep(-620.0, 60.0, s) * exp(-max(q.y, 0.0) / (14.0 + 40.0 * smoothstep(-500.0, 0.0, s))); // sand torn up along the ground, long before the wall
	if (d < -120.0) return d;
	vec3 u = vec3(side, q.y - p.eye.w * 0.10, s - p.eye.w * 0.16); n = textureLod(puffs, u / 1050.0, 0.0).r; float e = (n - 0.52) * 290.0;
	if (fine) { float m = textureLod(puffs, (u.zxy + vec3(0.0, 0.0, -p.eye.w * 0.10)) / 310.0, 0.0).g; e += (m - 0.5) * 105.0; n = n * 0.7 + m * 0.3; }
	return d + e;
}
float thick(vec3 q, out float s, out float n, out float d, bool fine){
	float a = dot(q.xz, WIND); s = p.storm.x - a; float side = q.x * WIND.y - q.z * WIND.x; n = 0.5; d = -999.0; if (s < -900.0 || q.y > p.storm.z * 1.6) return 0.0;
	float foot; d = inside(q, s, side, fine, n, foot); float tail = smoothstep(-100.0, 900.0, a - p.storm.w + (n - 0.5) * 500.0); return max(smoothstep(0.0, 34.0, d), foot * (0.10 + 0.35 * n)) * tail;
}
void main(){
	ivec2 c = ivec2(gl_GlobalInvocationID.xy); ivec3 n3 = imageSize(dst); if (any(greaterThanEqual(c, n3.xy))) return;
	vec2 v = (vec2(c) + 0.5) / vec2(n3.xy) * 2.0 - 1.0; vec3 ray = p.fwd.xyz + p.right.xyz * v.x + p.up.xyz * v.y; float len = length(ray); vec3 dir = ray / len; float N = float(n3.z - 1); float pow_ = pow(FAR / NEAR, 1.0 / N);
	float jit = fract(52.9829189 * fract(dot(vec2(c), vec2(0.06711056, 0.00583715)))); float T = 1.0; vec3 C = vec3(0.0); float w0 = 0.0; vec3 toward = normalize(p.sun.xyz + vec3(0.0, 0.55, 0.0)); float glow = pow(max(dot(dir, p.sun.xyz), 0.0), 5.0);
	for (int i = 0; i < n3.z; i++){
		float w1 = NEAR * pow(pow_, float(i)); float dw = w1 - w0;
		if (T > 0.008){
			vec3 mid = p.eye.xyz + ray * (w0 + w1) * 0.5; float ms = p.storm.x - dot(mid.xz, WIND); float half_ = dw * len * 0.5; bool face = ms < 900.0 + half_;
			if (ms > -920.0 - half_ && mid.y < p.storm.z * 1.6 + half_ * abs(dir.y)){
				int steps = clamp(int(ceil(dw * len / (face ? 26.0 : 90.0))), 1, face ? 9 : 3); float h = dw / float(steps);
				for (int k = 0; k < steps && T > 0.008; k++){
					vec3 q = p.eye.xyz + ray * (w0 + h * (float(k) + 0.5 + (jit - 0.5) * 0.4)); float s; float n; float d; float a = thick(q, s, n, d, true); if (a <= 0.001) continue;
					float deep = smoothstep(150.0, 1000.0, s); float sig = p.storm.y * mix(mix(1.25, 12.5, smoothstep(0.8, 1.9, (w0 + h * float(k)) * len / p.right.w)), 1.0, deep) * mix(1.0, 0.72 + 0.56 * n, deep); float t = exp(-a * sig * h * len);
					float lit = 1.0; if (deep < 0.99){ float s2; float n2; float d1; float d2; thick(q + toward * 45.0, s2, n2, d1, true); thick(q + toward * 130.0, s2, n2, d2, false); lit = exp(-(clamp(d1, 0.0, 130.0) * 0.0125 + clamp(d2, 0.0, 180.0) * 0.0052)); }
					float tall = clamp(q.y / p.storm.z, 0.0, 1.0); float tone = mix(0.27 + 0.20 * tall + 1.02 * lit, 0.92 + 0.16 * n, deep); tone = mix(1.0, tone, p.sun.w) + glow * (1.0 - a) * 0.5 * p.sun.w;
					float far_ = 1.0 - exp(-p.fwd.w * 0.34 * (w0 + h * float(k)) * len); vec3 col = mix(p.col.rgb * tone, p.air.rgb, far_ * (1.0 - deep)); C += col * T * (1.0 - t); T *= t;
				}
			}
		}
		imageStore(dst, ivec3(c, i), vec4(C, 1.0 - T)); w0 = w1;
	}
}
