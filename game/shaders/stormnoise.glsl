#[compute]
#version 450
// Rounded, tiling 3-D noise for the sandstorm, made once at the start. r: large billows on billows, g: small ones, both 0 to 1.
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
layout(rg8, set = 0, binding = 0) uniform restrict writeonly image3D dst;
layout(push_constant, std430) uniform P { int from; int a; int b; int c; } p;
vec3 hash(ivec3 q, int n, int seed){ q = ((q % n) + n) % n; uvec3 v = uvec3(q + seed * 37) * uvec3(1597334673u, 3812015801u, 2798796415u); uint h = v.x ^ v.y ^ v.z; h = (h ^ (h >> 15)) * 2246822519u; h ^= h >> 13; uvec3 r = h * uvec3(1597334673u, 3812015801u, 2798796415u); r ^= r >> 16; return vec3(r & 0xffffu) / 65535.0; }
float cells(vec3 u, int n, int seed){ // 1 in the middle of a ball, 0 between them
	vec3 x = u * float(n); ivec3 i = ivec3(floor(x)); vec3 f = fract(x); float d = 9.0;
	for (int a = -1; a <= 1; a++) for (int b = -1; b <= 1; b++) for (int c = -1; c <= 1; c++){ ivec3 o = ivec3(a, b, c); vec3 q = vec3(o) + hash(i + o, n, seed) - f; d = min(d, dot(q, q)); }
	return 1.0 - clamp(sqrt(d), 0.0, 1.0);
}
void main(){
	ivec3 c = ivec3(gl_GlobalInvocationID) + ivec3(0, 0, p.from); ivec3 n = imageSize(dst); if (any(greaterThanEqual(c, n))) return; vec3 u = (vec3(c) + 0.5) / vec3(n);
	float r = cells(u, 4, 1) * 0.56 + cells(u, 9, 2) * 0.29 + cells(u, 19, 3) * 0.15; float g = cells(u, 6, 4) * 0.6 + cells(u, 13, 5) * 0.4;
	imageStore(dst, c, vec4(clamp((r - 0.18) * 1.55, 0.0, 1.0), clamp((g - 0.15) * 1.5, 0.0, 1.0), 0.0, 0.0));
}
