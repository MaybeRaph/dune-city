#[compute]
#version 450
// Every lit window of the city. Mode 0 empties the squares, mode 1 puts each building's windows in their places (one call for each building), mode 2 paints the map of
// lamplight: how much falls on the ground (red), and how much hangs in the air above it (green).
layout(local_size_x = 8, local_size_y = 8) in;
struct Lamp { vec4 at; vec4 way; }; struct House { mat4 t; ivec4 lamps; }; // lamps: first in the model, how many, first in the city
layout(set = 0, binding = 0, std430) restrict readonly buffer Models { Lamp models[]; }; // at.w: how often it is lit, way.w: size
layout(set = 0, binding = 1, std430) restrict readonly buffer Houses { House houses[]; };
layout(set = 0, binding = 2, std430) restrict buffer Lamps { Lamp lamps[]; };
layout(set = 0, binding = 3, std430) restrict buffer Cells { uint cells[]; };
layout(set = 0, binding = 4, rg16f) uniform restrict writeonly image2D o_map; layout(set = 0, binding = 5) uniform sampler2D near_h;
layout(push_constant, std430) uniform P { int mode; int many; int row; int pad; } p;
const float CITY = 1792.0; const float CELL = 24.0; const int CELLS = 75; const int ROOM = 63;
void main(){
	if (p.mode == 0){ int i = int(gl_GlobalInvocationID.y) * CELLS + int(gl_GlobalInvocationID.x); if (gl_GlobalInvocationID.x < uint(CELLS) && gl_GlobalInvocationID.y < uint(CELLS)) cells[i * (ROOM + 1)] = 0u; return; }
	if (p.mode == 1){
		int h = int(gl_GlobalInvocationID.y) * 512 + int(gl_GlobalInvocationID.x); if (h >= p.many) return; House b = houses[h];
		for (int i = 0; i < b.lamps.y; i++){
			Lamp m = models[b.lamps.x + i]; vec3 at = (b.t * vec4(m.at.xyz, 1.0)).xyz; vec3 n = normalize(mat3(b.t) * m.way.xyz); vec3 t = n.y > 0.8 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x) + vec3(0.0001, 0.0, 0.0));
			float r = fract(sin(dot(floor(vec3(dot(at, t) / 3.1, at.y / 6.0, dot(at, n) / 5.0)), vec3(12.99, 78.23, 37.72))) * 43758.5); float lamp = step(m.at.w, r) * (0.35 + 1.1 * fract(r * 37.0)); int o = b.lamps.z + i; lamps[o].at = vec4(at, lamp); lamps[o].way = vec4(n, m.way.w); if (lamp <= 0.0) continue;
			ivec2 q = ivec2(floor((at.xz + CITY * 0.5) / CELL)); if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, ivec2(CELLS)))) continue; int k = (q.y * CELLS + q.x) * (ROOM + 1); uint slot = atomicAdd(cells[k], 1u); if (slot < uint(ROOM)) cells[k + 1 + int(slot)] = uint(o);
		}
		return;
	}
	ivec2 c = ivec2(gl_GlobalInvocationID.xy) + ivec2(0, p.row); ivec2 n = imageSize(o_map); if (any(greaterThanEqual(c, n))) return; vec2 w = ((vec2(c) + 0.5) / vec2(n) - 0.5) * CITY; float y = textureLod(near_h, w / 3072.0 + 0.5, 0.0).r + 0.1; ivec2 home = ivec2(floor((w + CITY * 0.5) / CELL)); float low = 0.0; float air = 0.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++){
		ivec2 q = home + ivec2(i, j); if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, ivec2(CELLS)))) continue; int o = (q.y * CELLS + q.x) * (ROOM + 1); int many = int(cells[o]); float more = max(float(many) / float(ROOM), 1.0); many = min(many, ROOM);
		for (int k = 0; k < many; k++){ Lamp l = lamps[cells[o + 1 + k]]; vec3 v = l.at.xyz - vec3(w.x, y, w.y); float d2 = dot(v, v); vec3 e = v / sqrt(max(d2, 0.01)); float win = clamp(1.0 - d2 / 2304.0, 0.0, 1.0); win *= win; float give = l.at.w * l.way.w * more * win; low += give * max(e.y, 0.0) * max(-dot(e, l.way.xyz), 0.0) / (3.14159 * d2 + l.way.w); air += give / (3.14159 * (dot(v.xz, v.xz) + 40.0)) * (0.35 + 0.65 * max(-dot(e, l.way.xyz), 0.0)); }
	}
	imageStore(o_map, c, vec4(low, air, 0.0, 0.0));
}
