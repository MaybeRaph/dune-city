#[compute]
#version 450
// Light in the air (scripts/shafts.gd). The air before the camera is cut into boxes. Mode 0 asks for each whether the sun, the moon or the lamps reach the dust in it,
// and blends that with what earlier frames found; mode 1 adds the boxes up along each line of sight.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0, std140) uniform Frame {
	vec4 eye; vec4 right; vec4 up; vec4 fwd; // eye.w: number of this frame; right.w: how far the wind has blown; up.w: 1 when there is no frame before; fwd.w: how thick the dust is drawn
	vec4 p_x; vec4 p_y; vec4 p_z; // from the world to the picture before
	vec4 sun; vec4 sun_col; vec4 haze; vec4 air; // sun.w: how strong the shafts are; sun_col.w: how far the shade maps have faded; haze: as the shaders have it; air: colour of the haze, w how dark its shade gets
	vec4 lamp; // colour of lamplight in the air, w how high it hangs
} f;
layout(set = 0, binding = 1) uniform sampler2D land_a; layout(set = 0, binding = 2) uniform sampler2D land_b; layout(set = 0, binding = 3) uniform sampler2D city_a; layout(set = 0, binding = 4) uniform sampler2D city_b;
layout(set = 0, binding = 5) uniform sampler2D lamp_map; layout(set = 0, binding = 6) uniform sampler2D near_h; layout(set = 0, binding = 7) uniform sampler3D puffs;
layout(set = 0, binding = 8) uniform sampler3D before; layout(set = 0, binding = 9, rgba16f) uniform restrict writeonly image3D o_box;
layout(push_constant, std430) uniform P { int mode; float near; float far; float pad; } p;
const float CITY = 1792.0; const float NEAR = 3072.0;
float shade(vec3 q){ // the mountains' and the houses' shade, which is known for every spot and every height (scripts/sunmap.gd)
	vec2 w = q.xz; float r = max(abs(w.x), abs(w.y)); if (r > NEAR * 0.5 - 4.0) return 1.0; float m = f.sun_col.w; vec2 u = w / NEAR + 0.5; float s = clamp((q.y - mix(textureLod(land_a, u, 0.0).r, textureLod(land_b, u, 0.0).r, m)) / 9.0 + 0.5, 0.0, 1.0); s = mix(s, 1.0, smoothstep(NEAR * 0.5 - 160.0, NEAR * 0.5 - 4.0, r));
	if (r < CITY * 0.5 - 4.0){ u = w / CITY + 0.5; s = min(s, clamp((q.y - mix(textureLod(city_a, u, 0.0).r, textureLod(city_b, u, 0.0).r, m)) / 3.0 + 0.5, 0.0, 1.0)); } return s; }
float depth_of(float i, float n){ return p.near * pow(p.far / p.near, i / n); }
void main(){
	ivec3 n = imageSize(o_box); ivec2 c = ivec2(gl_GlobalInvocationID.xy); if (any(greaterThanEqual(c, n.xy))) return; float N = float(n.z);
	vec2 v = (vec2(c) + 0.5) / vec2(n.xy) * 2.0 - 1.0; vec3 ray = f.fwd.xyz + f.right.xyz * v.x + f.up.xyz * v.y; float len = length(ray); vec3 dir = ray / len;
	if (p.mode == 1){
		vec3 C = vec3(0.0); float T = 1.0; float Tx = 1.0; float w0 = 0.0;
		for (int i = 0; i < n.z; i++){ float w1 = depth_of(float(i + 1), N); float ds = (w1 - w0) * len; vec4 b = texelFetch(before, ivec3(c, i), 0); float y = f.eye.y + ray.y * (w0 + w1) * 0.5; float base = f.haze.x * (exp(-max(y, 0.0) / f.haze.y) + 0.35); C += b.rgb * ds * T; T *= exp(-(base + b.a) * ds); Tx *= exp(-b.a * ds); imageStore(o_box, ivec3(c, i), vec4(C, 1.0 - Tx)); w0 = w1; }
		return;
	}
	float jit = fract(52.9829189 * fract(dot(vec2(c), vec2(0.06711056, 0.00583715))) + f.eye.w * 0.61803399); float mu = dot(dir, f.sun.xyz); const float G = 0.72; float hg = (1.0 - G * G) / pow(1.0 + G * G - 2.0 * G * mu, 1.5); float ph = 0.44 + 0.56 * hg / (1.0 + hg * 0.20); // towards the sun it glows, but never so much that the picture burns out
	for (int i = 0; i < n.z; i++){
		float w = depth_of(float(i) + jit, N); if (i == 0) w = p.near * (0.15 + 0.85 * jit); vec3 q = f.eye.xyz + ray * w; float g = max(abs(q.x), abs(q.z)) < NEAR * 0.5 ? textureLod(near_h, q.xz / NEAR + 0.5, 0.0).r : 0.0; float h = max(q.y - g, 0.0);
		vec3 drift = vec3(0.42, 0.02, -0.9075) * f.right.w; float puff = textureLod(puffs, (q - drift) / 420.0, 0.0).r * 0.6 + textureLod(puffs, (q - drift * 1.4) / 130.0, 0.0).g * 0.4; float dust = f.haze.x * (exp(-max(q.y, 0.0) / f.haze.y) + 0.35) + f.haze.x * 2.2 * exp(-h / 38.0); dust *= mix(0.55, 1.45, smoothstep(0.30, 0.70, puff)) * f.fwd.w;
		float s = shade(q); vec3 src = f.sun_col.rgb * (ph * f.sun.w * s) - f.air.rgb * (f.air.w * (1.0 - s)); src *= dust; vec4 box = vec4(src, dust * 0.10);
		if (f.lamp.r > 0.0 && max(abs(q.x), abs(q.z)) < CITY * 0.5) box.rgb += f.lamp.rgb * textureLod(lamp_map, q.xz / CITY + 0.5, 0.0).g * exp(-h / f.lamp.w) * mix(0.6, 1.4, puff);
		if (f.up.w < 0.5){ // the same air, one frame ago
			vec3 m = f.eye.xyz + ray * depth_of(float(i) + 0.5, N); vec3 o = vec3(dot(f.p_x, vec4(m, 1.0)), dot(f.p_y, vec4(m, 1.0)), dot(f.p_z, vec4(m, 1.0))); vec3 u = vec3(o.xy / max(o.z, 0.01) * 0.5 + 0.5, log(max(o.z, p.near * 0.5) / p.near) / log(p.far / p.near)); if (o.z > 0.5 && all(greaterThan(u, vec3(0.0))) && all(lessThan(u, vec3(1.0)))) box = mix(textureLod(before, u, 0.0), box, 0.12); }
		imageStore(o_box, ivec3(c, i), box);
	}
}
