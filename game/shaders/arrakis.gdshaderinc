// Shared light model: one hard sun (Godot's light), plus fill, sand bounce, city shading and haze from here.
global uniform vec3 sky_fill; global uniform vec3 bounce; global uniform vec3 haze_col; global uniform vec3 haze_far;
global uniform vec4 haze_k; // x density, y height falloff metres, z unused, w lamps lit 0..1
global uniform vec3 sun_dir;
global uniform sampler2D near_h : filter_linear, repeat_disable;
global uniform sampler2D occ_a : filter_linear, repeat_disable;   // building heights, lightly blurred
global uniform sampler2D occ_b : filter_linear, repeat_disable;   // ~12 m blur
global uniform sampler2D occ_c : filter_linear, repeat_disable;   // ~35 m blur
global uniform vec4 eye; // camera position, w: scale on every detail distance
// 0 = full detail, 1 = folded down to what the next, simpler version shows. Matches the distance Godot switches at.
float folding(vec3 centre, float end){ return end > 0.0 ? smoothstep(0.70, 0.97, distance(eye.xyz, centre) / (end * eye.w)) : 0.0; }
// The planet. The city's own ground is flat; as the camera backs away it bends onto the globe (bend 0 to 1), which hangs below the origin.
const float PLANET = 100000.0; global uniform float bend;
vec3 curve(vec3 p){ // where flat ground lies once bent. The middle, where the buildings stand, stays put
	float r = length(p.xz); if (bend <= 0.0 || r < 700.0) return p; float R = PLANET / bend; float a = r / R; float s = sin(a * 0.5);
	return mix(p, vec3(p.x / r * sin(a) * (R + p.y), p.y * cos(a) - 2.0 * R * s * s, p.z / r * sin(a) * (R + p.y)), smoothstep(700.0, 1500.0, r));
}
float rise(vec3 p){ return bend < 1.0 ? p.y + bend * dot(p.xz, p.xz) / (2.0 * PLANET) : length(vec3(p.x, p.y + PLANET, p.z)) - PLANET; } // height above the sand
float ship_outline(vec2 q, vec4 way){ // a freighter from above, for its shadow; way: heading, size
	vec2 p = vec2(q.x * way.x + q.y * way.y, q.y * way.x - q.x * way.y) / way.z; vec2 a = abs(p); vec2 b = a - vec2(17.0, 5.0); vec2 c = abs(vec2(a.x - 11.0, a.y)) - vec2(3.0, 14.0);
	return min(min(length(a - vec2(11.0, 17.4)) - 6.4, max(b.x, b.y) - 2.0), max(c.x, c.y)) * way.z;
}
const float NEAR = 3072.0; const float CITY = 1792.0;
// Stored sunlight (scripts/sunmap.gd): how high the shade reaches at each spot. sun_store: 0 = live shadows only, 1 = the stored map.
global uniform sampler2D sun_city : filter_linear, repeat_disable; global uniform sampler2D sun_land : filter_linear, repeat_disable; global uniform float sun_store;
global uniform sampler2D sun_city_b : filter_linear, repeat_disable; global uniform sampler2D sun_land_b : filter_linear, repeat_disable; global uniform float sun_mix; // the sun moves: the picture fades from the first pair of maps to the second and back
// The heights are blended, not the light: between two maps an edge slides from one place to the next instead of showing twice.
vec4 reach_at(sampler2D m, vec2 t){ return textureGather(m, t, 0); } // four neighbours: (0,1) (1,1) (1,0) (0,0)
float shade_in(vec2 w, float size, float n, float y, float soft, bool city){
	vec2 t = (w / size + 0.5) * n - 0.5; vec2 f = fract(t); t = (floor(t) + 1.0) / n; vec4 h = vec4(0.0);
	if (sun_mix < 1.0) h = city ? reach_at(sun_city, t) : reach_at(sun_land, t);
	if (sun_mix > 0.0){ vec4 g = city ? reach_at(sun_city_b, t) : reach_at(sun_land_b, t); h = sun_mix >= 1.0 ? g : mix(h, g, sun_mix); }
	vec4 l = clamp((vec4(y) - h) / soft + 0.5, 0.0, 1.0); return mix(mix(l.w, l.z, f.x), mix(l.x, l.y, f.x), f.y);
}
float sun_seen(vec3 p, vec3 n){
	vec2 w = p.xz + n.xz * 0.8; float r = max(abs(w.x), abs(w.y)); float s = 1.0;
	if (r > NEAR * 0.5 - 2.0) return 1.0;
	bool city = r < CITY * 0.5 - 2.0; // in the city: the full map from afar; close up only the shade of the mountains, since live shadows do the rest
	if (city && sun_store > 0.0) s = mix(1.0, shade_in(w, CITY, 4096.0, p.y + 0.25, 0.5, true), sun_store);
	if (!city || sun_store < 1.0) s *= mix(1.0, shade_in(w, NEAR, 2048.0, p.y + 1.5, 3.0, false), smoothstep(NEAR * 0.5 - 2.0, NEAR * 0.5 - 120.0, r));
	return s;
}
// How much sky a point sees, and how much sand gathers there. Works for any building with no bake.
vec3 city_shade3(vec3 p, vec3 n){ // z: height above the sand
	vec2 uv = p.xz / CITY + 0.5;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) return vec3(1.0, 0.0, 99.0);
	float g = textureLod(near_h, p.xz / NEAR + 0.5, 0.0).r;
	vec2 o = n.xz / CITY; float y = p.y - g;
	float a = textureLod(occ_a, uv + o * 1.5, 0.0).r - y;
	float b = textureLod(occ_b, uv + o * 7.0, 0.0).r - y;
	float c = textureLod(occ_c, uv + o * 18.0, 0.0).r - y;
	float v = (1.0 - 0.45 * smoothstep(0.0, 3.5, a)) * (1.0 - 0.55 * smoothstep(0.0, 11.0, b)) * (1.0 - 0.4 * smoothstep(0.0, 22.0, c));
	return vec3(v, smoothstep(0.1, 1.6, a) * smoothstep(0.6, 0.95, n.y), y);
}
vec2 city_shade(vec3 p, vec3 n){ return city_shade3(p, n).xy; }
vec3 ambient(vec3 n, float vis){
	float up = n.y * 0.5 + 0.5;
	float facing = 0.75 + 0.25 * dot(n, normalize(vec3(sun_dir.x, 0.0, sun_dir.z)));
	return sky_fill * mix(0.35, 1.0, up) * vis * facing + bounce * (1.15 - 0.75 * up) * mix(0.35, 1.0, vis);
}
// What ambient() guesses of the light that walls and sand throw back. Where rays have found the real thing, most of the guess goes.
vec3 guessed(vec3 n, float vis){ return bounce * (1.15 - 0.75 * (n.y * 0.5 + 0.5)) * mix(0.35, 1.0, vis) * 0.8; }
// Wind and sandstorm. A storm is a real body of dust, a wall that comes in from the open desert: everything between its front and its back, below its top.
const vec2 WIND = vec2(0.4200, -0.9075); // the way it blows: in from the sand sea
global uniform vec4 storm;   // x where its front is, metres along the wind from the middle of the city; y how thick; z how high; w where its back is
global uniform vec3 storm_col; global uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
global uniform vec4 gust;    // x sand streaming over the ground, y how far the wind has blown (metres), z how hard it blows, 0 to 1
global uniform sampler3D storm_tex : filter_linear, repeat_disable; global uniform mat4 storm_map; // the dust before the camera (duststorm.gd): colour and how much it hides, up to 64 distances
vec4 storm_air(vec3 p){
	vec3 q = (storm_map * vec4(p, 1.0)).xyz; if (q.z < 1.0) return vec4(0.0); float t = clamp(log(q.z / 60.0) / log(7500.0 / 60.0), 0.0, 1.0);
	return textureLod(storm_tex, vec3(q.xy / q.z * 0.5 + 0.5, (t * 63.0 + 0.5) / 64.0), 0.0) * min(q.z / 60.0, 1.0);
}
vec4 haze(vec3 p, vec3 cam){
	vec3 d = p - cam; float L = length(d); float k = haze_k.x;
	float hf = haze_k.y; float t;
	if (bend <= 0.0){ float dy = d.y / hf; float e = abs(dy) < 0.001 ? 1.0 : (1.0 - exp(-dy)) / dy; t = k * L * exp(-max(cam.y, 0.0) / hf) * e + k * 0.35 * L; } // over the city the ground is flat
	else {
	float yc = rise(cam); float yp = rise(p); float dy = (yp - yc) / hf;
	if (dy < -20.0) t = -k * L * exp(-yp / hf) / dy; else { float e = abs(dy) < 0.001 ? 1.0 : (1.0 - exp(-dy)) / dy; t = k * L * exp(-max(yc, 0.0) / hf) * e; } // the first is the same sum, without its huge numbers
	float air = L; if (bend >= 1.0 && yc > 2600.0){ float m = dot(normalize(vec3(p.x, p.y + PLANET, p.z)), -d / L); m = max(m, 0.0) * PLANET; air = min(L, sqrt(m * m + 2.0 * PLANET * 2600.0) - m); } // the air is 2.6 km deep; from space the ray crosses little of it, except at the rim
	t += k * 0.35 * air * (bend >= 1.0 ? mix(1.0, 0.42, smoothstep(6000.0, 90000.0, yc)) : 1.0); t *= 1.0 - 0.42 * bend * smoothstep(1500.0, 7000.0, yc);
	}
	float f = 1.0 - exp(-t);
	float s = pow(max(dot(d / L, sun_dir), 0.0), 6.0);
	vec4 air_ = vec4(mix(haze_col, haze_far, smoothstep(0.35, 0.95, f)) * (1.0 + 0.35 * s), f);
	if (storm.y > 0.0){ vec4 g = storm_air(p); float all = 1.0 - (1.0 - f) * (1.0 - g.a); air_ = vec4((air_.rgb * f * (1.0 - g.a) + g.rgb) / max(all, 0.0001), all); }
	return air_;
}

#ifdef ULTRA
// The Ultra setting (scripts/ultra.gd). Light traced for this very picture, light in the air, and the lamplight of the city.
global uniform sampler2D rt_soft : filter_nearest, repeat_disable; global uniform sampler2D rt_sun : filter_nearest, repeat_disable; global uniform sampler2D rt_geo : filter_nearest, repeat_disable; global uniform vec4 rt_k; // x: 1 while rays are traced; y: strength of the lamps
global uniform sampler3D ray_tex : filter_linear, repeat_disable; global uniform mat4 ray_map; global uniform vec4 ray_k; global uniform sampler2D lamp_tex : filter_linear, repeat_disable;
const vec3 LAMPLIGHT = vec3(1.0, 0.50, 0.17);
// What the rays found for this spot: light that came by way of a wall or from a window, how much sky it sees, how much sun. False if they saw something else there.
bool traced(vec2 suv, vec3 p, vec3 n, inout vec3 more, inout float open_, inout float sun){
	if (haze_k.w > 0.0){ vec2 u = p.xz / CITY + 0.5; if (all(greaterThan(u, vec2(0.0))) && all(lessThan(u, vec2(1.0)))){ vec2 g = textureLod(lamp_tex, u, 0.0).rg; float h = max(p.y - textureLod(near_h, p.xz / NEAR + 0.5, 0.0).r, 0.0); more = LAMPLIGHT * haze_k.w * rt_k.y * mix(g.g * 0.5, g.r, clamp(n.y, 0.0, 1.0)) * exp(-h / 9.0); } }
	if (rt_k.x <= 0.0) return false;
	ivec2 res = textureSize(rt_geo, 0); vec2 t = suv * vec2(res) - 0.5; ivec2 b = ivec2(floor(t)); vec2 f = t - vec2(b); vec3 d = p - eye.xyz; float L = length(d); float tol = (0.0035 * L + 0.12) / max(abs(dot(n, d)) / L, 0.10); vec4 S = vec4(0.0); float U = 0.0; float W = 0.0;
	for (int i = 0; i < 4; i++){ ivec2 k = ivec2(i & 1, i >> 1); ivec2 c = clamp(b + k, ivec2(0), res - 1); vec4 g = texelFetch(rt_geo, c, 0); if (g.w < 0.0) continue; float w = ((k.x == 0 ? 1.0 - f.x : f.x) * (k.y == 0 ? 1.0 - f.y : f.y) + 0.015) * smoothstep(tol, tol * 0.4, abs(g.w - L)) * (0.02 + pow(max(dot(g.xyz, n), 0.0), 6.0)); S += texelFetch(rt_soft, c, 0) * w; U += texelFetch(rt_sun, c, 0).r * w; W += w; }
	if (W < 0.0008) return false;
	more = S.rgb / W; open_ = S.a / W; sun = U / W; return true;
}
vec4 in_air(vec4 a, vec3 p){
	if (ray_k.x <= 0.0) return a; vec3 q = (ray_map * vec4(p, 1.0)).xyz; if (q.z < 0.5) return a; float t = log(max(q.z / ray_k.y, 0.02)) / log(ray_k.z / ray_k.y); vec4 g = textureLod(ray_tex, vec3(q.xy / q.z * 0.5 + 0.5, clamp((t * ray_k.w - 0.5) / ray_k.w, 0.5 / ray_k.w, 1.0)), 0.0) * clamp(q.z / ray_k.y, 0.0, 1.0);
	float f = max(1.0 - (1.0 - a.a) * (1.0 - g.a), 0.004); return vec4(max(a.rgb * a.a * (1.0 - g.a) + g.rgb, vec3(0.0)) / f, f);
}
#else
#define in_air(a, p) (a)
#endif

// Film finish, inside the surface shaders so it needs no full-screen pass: darker corners, a trace of flicker, and grain. In both films grain sits in the
// shadows and mid tones and is nearly gone in bright sunlit stone and sky, so it goes on the soft light and the haze, and barely on direct sun.
global uniform sampler2D grain_tex : filter_linear, repeat_enable; const float GRAIN = 0.30; global uniform vec4 film; // x grain amount, y vignette amount, z flicker (about 1)
vec2 finish(vec2 suv, float t, float aspect){ // x: brightness of the lens and frame, y: grain, about -1..1
	float f = floor(t * 24.0); vec2 j = fract(vec2(f * 0.7549, f * 0.5698)); vec2 p = suv * vec2(aspect, 1.0) * 2160.0;
	vec2 k = textureLod(grain_tex, p / 620.0 + j, 0.0).rg; vec2 c = suv - 0.5;
	return vec2(film.z * (1.0 - 0.42 * film.y * smoothstep(0.12, 0.62, dot(c, c) * 1.25)), (k.r + k.g - 1.0) * film.x);
}
vec3 grain_soft(vec3 c, vec2 fin){ return c * fin.x * (1.0 + fin.y * GRAIN / (1.0 + 7.0 * c.g)); }
vec3 grain_sun(vec3 c, vec2 fin){ return c * fin.x * (1.0 + fin.y * GRAIN * 0.12); }
