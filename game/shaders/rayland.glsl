#[compute]
#version 450
// The land as triangles for the rays: 1024 points a side, 3 metres apart. (Which three make a face never changes: rays.gd.)
layout(local_size_x = 64) in;
layout(set = 0, binding = 0) uniform sampler2D near_h;
layout(set = 0, binding = 1, std430) restrict writeonly buffer Points { float points[]; };
layout(push_constant, std430) uniform P { uint side; uint a; uint b; uint c; } p;
void main(){
	uint i = gl_GlobalInvocationID.x; uint j = gl_GlobalInvocationID.y; if (i >= p.side || j >= p.side) return; vec2 w = (vec2(i, j) / float(p.side - 1u) - 0.5) * 3068.0; uint o = (j * p.side + i) * 3u; points[o] = w.x; points[o + 1u] = textureLod(near_h, w / 3072.0 + 0.5, 0.0).r; points[o + 2u] = w.y;
}
