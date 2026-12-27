#[compute]
#version 450
// Blurred copies of the building heights, for soft shade between the houses. Steps: shrink by four, shrink to any size, enlarge smoothly.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D src;
layout(r16f, set = 0, binding = 1) uniform restrict writeonly image2D dst;
layout(push_constant, std430) uniform P { float mode; float a; float b; float c; } p;
float cub(float x){ x = abs(x); return x <= 1.0 ? (1.5 * x - 2.5) * x * x + 1.0 : x < 2.0 ? ((-0.5 * x + 2.5) * x - 4.0) * x + 2.0 : 0.0; }
void main(){
	ivec2 c = ivec2(gl_GlobalInvocationID.xy); ivec2 n = imageSize(dst); if (any(greaterThanEqual(c, n))) return;
	ivec2 m = textureSize(src, 0); vec2 u = (vec2(c) + 0.5) / vec2(n); float h = 0.0;
	if (p.mode < 0.5) { for (int i = 0; i < 4; i++) h += textureLod(src, u + (vec2(i & 1, i >> 1) * 2.0 - 1.0) / vec2(m), 0.0).r * 0.25; }
	else if (p.mode < 1.5) h = textureLod(src, u, 0.0).r;
	else {
		vec2 t = u * vec2(m) - 0.5; ivec2 o = ivec2(floor(t)); vec2 f = t - vec2(o);
		for (int j = -1; j < 3; j++) for (int i = -1; i < 3; i++) h += texelFetch(src, clamp(o + ivec2(i, j), ivec2(0), m - 1), 0).r * cub(float(i) - f.x) * cub(float(j) - f.y);
	}
	imageStore(dst, c, vec4(h));
}
