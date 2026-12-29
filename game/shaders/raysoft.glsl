#[compute]
#version 450
// Cleans up the traced light (rays.glsl), which looks in only a few directions each frame. Mode 0 carries what earlier frames found over to where the same spot is
// now; mode 1 smooths across neighbours that lie on the same face.
#include "rays_frame.glslinc"
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 1) uniform sampler2D soft; layout(set = 0, binding = 2) uniform sampler2D geo; layout(set = 0, binding = 3) uniform sampler2D sun;
layout(set = 0, binding = 4) uniform sampler2D old_soft; layout(set = 0, binding = 5) uniform sampler2D old_geo; layout(set = 0, binding = 6) uniform sampler2D old_sun;
layout(set = 0, binding = 7, rgba16f) uniform restrict writeonly image2D o_soft; layout(set = 0, binding = 8, rg16f) uniform restrict writeonly image2D o_sun;
layout(push_constant, std430) uniform P { int mode; int stride; int last; int most; } p;
void main(){
	ivec2 c = ivec2(gl_GlobalInvocationID.xy); ivec2 n = imageSize(o_soft); if (any(greaterThanEqual(c, n))) return;
	vec4 g = texelFetch(geo, c, 0); vec4 s = texelFetch(soft, c, 0); vec2 u = texelFetch(sun, c, 0).rg; if (g.w < 0.0){ imageStore(o_soft, c, s); imageStore(o_sun, c, vec4(u, 0.0, 0.0)); return; }
	vec3 d = normalize(look(c, n)); vec3 at = f.eye.xyz + d * g.w; float flat_ = max(abs(dot(g.xyz, d)), 0.08);
	if (p.mode == 0){
		float many = 0.0; vec4 hs = vec4(0.0); float hu = 0.0; float W = 0.0;
		if (f.p_eye.w < 0.5){
			vec3 q = vec3(dot(f.p_x, vec4(at, 1.0)), dot(f.p_y, vec4(at, 1.0)), dot(f.p_z, vec4(at, 1.0)));
			if (q.z > 0.5){
				vec2 t = (vec2(q.x, -q.y) / q.z * 0.5 + 0.5) * vec2(n) - 0.5; ivec2 b = ivec2(floor(t)); vec2 r = t - vec2(b); float L = distance(at, f.p_eye.xyz); float tol = (0.004 * L + 0.05) / flat_;
				for (int i = 0; i < 4; i++){ ivec2 k = ivec2(i & 1, i >> 1); ivec2 e = b + k; if (any(lessThan(e, ivec2(0))) || any(greaterThanEqual(e, n))) continue; vec4 og = texelFetch(old_geo, e, 0); if (og.w < 0.0 || abs(og.w - L) > tol || dot(og.xyz, g.xyz) < 0.85) continue;
					float w = (k.x == 0 ? 1.0 - r.x : r.x) * (k.y == 0 ? 1.0 - r.y : r.y); hs += texelFetch(old_soft, e, 0) * w; vec2 ou = texelFetch(old_sun, e, 0).rg; hu += ou.r * w; many += ou.g * w; W += w; }
			}
		}
		if (W > 0.01){ hs /= W; hu /= W; many /= W; } else many = 0.0;
		many = min(many + 1.0, float(p.most)); float a = 1.0 / many; imageStore(o_soft, c, mix(hs, s, a)); imageStore(o_sun, c, vec4(mix(hu, u.r, a), many, 0.0, 0.0)); return;
	}
	// young spots are noisy and need all the help; settled ones keep their detail
	const float K[3] = float[3](0.375, 0.25, 0.0625); float young = clamp(1.0 - (u.g - 4.0) / 44.0, 0.06, 1.0); if (p.stride > 2) young *= young; vec4 S = s * K[0] * K[0]; float U = u.r * K[0] * K[0]; float Ws = K[0] * K[0]; float Wu = Ws; float room = (0.0016 * g.w + 0.03) * float(p.stride);
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++){
		if (x == 0 && y == 0) continue; ivec2 e = c + ivec2(x, y) * p.stride; if (any(lessThan(e, ivec2(0))) || any(greaterThanEqual(e, n))) continue; vec4 eg = texelFetch(geo, e, 0); if (eg.w < 0.0) continue;
		vec3 q = f.eye.xyz + normalize(look(e, n)) * eg.w; float w = K[abs(x)] * K[abs(y)] * pow(max(dot(eg.xyz, g.xyz), 0.0), 24.0) * exp(-abs(dot(q - at, g.xyz)) / room); float ws = w * mix(young, 1.0, p.stride == 1 ? 0.6 : 0.12); S += texelFetch(soft, e, 0) * ws; Ws += ws;
		if (p.stride <= 2){ float eu = texelFetch(sun, e, 0).r; float wu = w * mix(0.7 * exp(-abs(eu - u.r) * 9.0), 1.0, young); U += eu * wu; Wu += wu; } // once settled, a hard edge stays hard and only the soft part of a shadow is smoothed
	}
	imageStore(o_soft, c, S / Ws); imageStore(o_sun, c, vec4(U / Wu, u.g, 0.0, 0.0));
}
