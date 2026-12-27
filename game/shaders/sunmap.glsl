#[compute]
#version 450
// How high the shade reaches at every spot: anything lower than this value is in shadow. Three passes look 15, 240 and 3840 steps towards the sun.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D src;   // pass 0: ground heights; later: the pass before
layout(set = 0, binding = 1) uniform sampler2D roofs;  // building heights above the ground
layout(set = 0, binding = 2) uniform sampler2D wide;   // finished map of the wider area, for shade that comes from outside
layout(r16f, set = 0, binding = 3) uniform restrict writeonly image2D dst;
layout(push_constant, std430) uniform P { vec2 sun; float drop; float size; float src_size; float roof_size; float wide_size; float mode; float row; float pad_a; float pad_b; float pad_c; } p; // row: where this strip of the map starts; sun: metres per step
float height(vec2 w){ if (any(greaterThan(abs(w), vec2(p.size * 0.5)))) return -999.0; float h = textureLod(src, w / p.src_size + 0.5, 0.0).r; if (p.roof_size > 0.0){ vec2 u = w / p.roof_size + 0.5; if (all(greaterThan(u, vec2(0.0))) && all(lessThan(u, vec2(1.0)))) h += textureLod(roofs, u, 0.0).r; } return h; }
void main(){
	ivec2 c = ivec2(gl_GlobalInvocationID.xy) + ivec2(0, int(p.row)); ivec2 n = imageSize(dst); if (any(greaterThanEqual(c, n))) return;
	vec2 w = ((vec2(c) + 0.5) / vec2(n) - 0.5) * p.size; float m = -999.0;
	if (p.mode < 0.5) { for (int i = 1; i < 16; i++) m = max(m, height(w + p.sun * float(i)) - p.drop * float(i)); }
	else { for (int i = 0; i < 16; i++){ vec2 q = w + p.sun * float(i); if (any(greaterThan(abs(q), vec2(p.size * 0.5)))) break; m = max(m, textureLod(src, q / p.size + 0.5, 0.0).r - p.drop * float(i)); } }
	if (p.mode > 1.5 && p.wide_size > 0.0) m = max(m, textureLod(wide, w / p.wide_size + 0.5, 0.0).r - 0.5);
	imageStore(dst, c, vec4(m));
}
