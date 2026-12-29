#[raygen]
#version 460
#extension GL_EXT_ray_tracing : require
// The light of the Ultra setting, traced on the graphics card (scripts/rays.gd). For each spot in the picture: what the camera sees there, how much of the sun
// reaches it, how much sky, what light the walls and the sand throw back, and which of the lit windows near by shine on it.
#include "rays_frame.glslinc"
layout(set = 0, binding = 1) uniform accelerationStructureEXT world;
layout(set = 0, binding = 2, rgba16f) uniform restrict writeonly image2D o_soft;
layout(set = 0, binding = 3, rgba16f) uniform restrict writeonly image2D o_geo;
layout(set = 0, binding = 4, rg16f) uniform restrict writeonly image2D o_sun;
layout(set = 0, binding = 5) uniform sampler2D near_h;
layout(set = 0, binding = 6) uniform sampler2D land_a; layout(set = 0, binding = 7) uniform sampler2D land_b; layout(set = 0, binding = 8) uniform sampler2D city_a; layout(set = 0, binding = 9) uniform sampler2D city_b;
struct Lamp { vec4 at; vec4 way; }; // where, how bright; which way it shines, how large
layout(set = 0, binding = 10, std430) restrict readonly buffer Lamps { Lamp lamps[]; };
layout(set = 0, binding = 11, std430) restrict readonly buffer Cells { uint cells[]; };
layout(set = 0, binding = 12) uniform sampler2D lamp_map;
struct Hit { vec3 n; float t; float kind; };
layout(location = 0) rayPayloadEXT Hit hit;
uint seed; uint pcg(){ seed = seed * 747796405u + 2891336453u; uint w = ((seed >> ((seed >> 28u) + 4u)) ^ seed) * 277803737u; return (w >> 22u) ^ w; }
float rnd(){ return float(pcg() >> 8) / 16777216.0; }
void frame_of(vec3 n, out vec3 a, out vec3 b){ a = normalize(abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) - n * n.x : vec3(n.z, 0.0, -n.x)); b = cross(n, a); }
vec3 slope(vec2 w){ vec2 u = w / NEAR + 0.5; const float e = 1.5 / 3072.0; float x = textureLod(near_h, u + vec2(e, 0.0), 0.0).r - textureLod(near_h, u - vec2(e, 0.0), 0.0).r; float z = textureLod(near_h, u + vec2(0.0, e), 0.0).r - textureLod(near_h, u - vec2(0.0, e), 0.0).r; return normalize(vec3(-x, 3.0, -z)); }
float lit(vec3 p){ // for light that has already bounced the stored shade is exact enough
	vec2 w = p.xz; float r = max(abs(w.x), abs(w.y)); if (r > NEAR * 0.5 - 4.0) return 1.0; bool c = r < CITY * 0.5 - 4.0; float m = f.sun_col.w; vec2 u = w / (c ? CITY : NEAR) + 0.5;
	float h = c ? mix(textureLod(city_a, u, 0.0).r, textureLod(city_b, u, 0.0).r, m) : mix(textureLod(land_a, u, 0.0).r, textureLod(land_b, u, 0.0).r, m); return clamp(p.y + 0.6 - h, 0.0, 1.0); }
bool open_(vec3 p, vec3 d, float far){ hit.t = 1.0; traceRayEXT(world, gl_RayFlagsOpaqueEXT | gl_RayFlagsTerminateOnFirstHitEXT | gl_RayFlagsSkipClosestHitShaderEXT, 0xff, 0, 0, 0, p, 0.02, d, far, 0); return hit.t < 0.0; }
void main(){
	ivec2 c = ivec2(gl_LaunchIDEXT.xy); ivec2 n = ivec2(gl_LaunchSizeEXT.xy); seed = uint(c.x) * 1973u + uint(c.y) * 9277u + uint(f.eye.w) * 26699u; pcg();
	vec3 d = normalize(look(c, n)); hit.t = -1.0; traceRayEXT(world, gl_RayFlagsOpaqueEXT, 0xff, 0, 0, 0, f.eye.xyz, 1.0, d, f.fwd.w, 0);
	if (hit.t < 0.0){ imageStore(o_soft, c, vec4(0.0, 0.0, 0.0, 1.0)); imageStore(o_geo, c, vec4(0.0, 1.0, 0.0, -1.0)); imageStore(o_sun, c, vec4(1.0)); return; }
	float t = hit.t; bool ground = hit.kind < 0.5; vec3 P = f.eye.xyz + d * t; vec3 N = ground ? slope(P.xz) : hit.n; if (dot(N, d) > 0.0 && !ground) N = -N;
	imageStore(o_geo, c, vec4(N, t)); vec3 p = P + N * (ground ? 0.12 + 0.0009 * t : 0.04 + 0.0003 * t); vec3 A; vec3 B;
	// the sun: a disc, so an edge is sharp at its foot and soft far from it
	float sun = 0.0; if (f.sun_col.g > 0.0005 && dot(N, f.sun.xyz) > -0.12){ frame_of(f.sun.xyz, A, B); float a = rnd() * 6.2831853; float r = sqrt(rnd()) * f.sun.w; sun = open_(p, normalize(f.sun.xyz + (A * cos(a) + B * sin(a)) * r), 2600.0) ? 1.0 : 0.0; }
	imageStore(o_sun, c, vec4(sun, 1.0, 0.0, 0.0));
	// one ray into the open: sky, or a lit wall
	frame_of(N, A, B); float a = rnd() * 6.2831853; float r2 = rnd(); float r = sqrt(r2); vec3 w = normalize(A * (cos(a) * r) + B * (sin(a) * r) + N * sqrt(1.0 - r2)); vec4 soft = vec4(0.0, 0.0, 0.0, 1.0);
	hit.t = -1.0; traceRayEXT(world, gl_RayFlagsOpaqueEXT, 0xff, 0, 0, 0, p, 0.02, w, 420.0, 0);
	if (hit.t > 0.0){
		vec3 q = p + w * hit.t; bool sand = hit.kind < 0.5; vec3 m = sand ? slope(q.xz) : (dot(hit.n, w) > 0.0 ? -hit.n : hit.n); vec3 own = sand ? vec3(0.62, 0.518, 0.428) : vec3(0.52, 0.43, 0.352); soft.a = clamp(hit.t / 170.0, 0.0, 1.0) * 0.8;
		vec3 L = f.sun_col.rgb * max(dot(m, f.sun.xyz), 0.0) * lit(q + m * 0.4) + f.sky.rgb * (0.35 + 0.3 * m.y); if (f.sky.w > 0.0){ vec2 g = textureLod(lamp_map, q.xz / CITY + 0.5, 0.0).rg; L += LAMP * f.sky.w * f.right.w * (sand ? g.r : g.g * 0.6) * exp(-max(q.y - textureLod(near_h, q.xz / NEAR + 0.5, 0.0).r, 0.0) / 14.0); }
		soft.rgb = own * L * f.up.w;
	}
	// lamps: weigh a handful of the windows around here by what they could give, then look whether the best one is really in sight
	if (f.sky.w * f.sand.w > 0.0){
		ivec2 home = ivec2(floor((P.xz + CITY * 0.5) / CELL)); float all = 0.0; float best = 0.0; int pick = -1; const int TRIES = 12;
		for (int i = 0; i < TRIES; i++){
			ivec2 q = home + ivec2(int(rnd() * 3.0) - 1, int(rnd() * 3.0) - 1); if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, ivec2(CELLS)))) continue; int o = (q.y * CELLS + q.x) * (ROOM + 1); int many = min(int(cells[o]), ROOM); if (many == 0) continue;
			int id = int(cells[o + 1 + min(int(rnd() * float(many)), many - 1)]); vec3 v = lamps[id].at.xyz - p; float d2 = dot(v, v); if (d2 > CELL * CELL) continue; vec3 l = v / sqrt(d2); float e = lamps[id].at.w * lamps[id].way.w * max(dot(N, l), 0.0) * max(-dot(l, lamps[id].way.xyz), 0.0) / (3.14159 * d2 + lamps[id].way.w); float win = 1.0 - d2 / (CELL * CELL); e *= win * win;
			float we = e * 9.0 * float(many); all += we; if (we > 0.0 && rnd() * all <= we){ pick = id; best = e; }
		}
		if (pick >= 0 && best > 0.0){
			Lamp q = lamps[pick]; frame_of(q.way.xyz, A, B); float s = sqrt(q.way.w) * 0.5; vec3 to = q.at.xyz + q.way.xyz * 0.12 + A * (rnd() * 2.0 - 1.0) * s + B * (rnd() * 2.0 - 1.0) * s - p; float L = length(to);
			if (open_(p, to / L, L - 0.05)) soft.rgb += LAMP * f.sky.w * f.right.w * min(all / float(TRIES), 3.0);
		}
	}
	imageStore(o_soft, c, vec4(min(soft.rgb, vec3(3.0)), soft.a));
}
#[miss]
#version 460
#extension GL_EXT_ray_tracing : require
struct Hit { vec3 n; float t; float kind; };
layout(location = 0) rayPayloadInEXT Hit hit;
void main(){ hit.t = -1.0; }
#[closest_hit]
#version 460
#extension GL_EXT_ray_tracing : require
struct Hit { vec3 n; float t; float kind; };
layout(location = 0) rayPayloadInEXT Hit hit;
layout(set = 0, binding = 13, std430) restrict readonly buffer Faces { vec4 faces[]; }; // which way each face of each model looks
void main(){ hit.t = gl_HitTEXT; int at = gl_InstanceCustomIndexEXT; if (at == 0){ hit.n = vec3(0.0, 1.0, 0.0); hit.kind = 0.0; } else { hit.n = normalize(mat3(gl_ObjectToWorldEXT) * faces[at + gl_PrimitiveID].xyz); hit.kind = 1.0; } }
