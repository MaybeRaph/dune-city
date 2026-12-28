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
float shade_at(sampler2D m, vec2 w, float size, float n, float y, float soft){
	vec2 t = (w / size + 0.5) * n - 0.5; vec2 f = fract(t); vec4 h = textureGather(m, (floor(t) + 1.0) / n, 0); // four neighbours: (0,1) (1,1) (1,0) (0,0)
	vec4 l = clamp((vec4(y) - h) / soft + 0.5, 0.0, 1.0); return mix(mix(l.w, l.z, f.x), mix(l.x, l.y, f.x), f.y);
}
float shade_in(vec2 w, float size, float n, float y, float soft, bool city){
	float a = 1.0; float b = 1.0;
	if (sun_mix < 1.0) a = city ? shade_at(sun_city, w, size, n, y, soft) : shade_at(sun_land, w, size, n, y, soft);
	if (sun_mix > 0.0) b = city ? shade_at(sun_city_b, w, size, n, y, soft) : shade_at(sun_land_b, w, size, n, y, soft);
	return sun_mix <= 0.0 ? a : sun_mix >= 1.0 ? b : mix(a, b, sun_mix);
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
// Wind and sandstorm. A storm is a real body of dust, a wall that comes in from the open desert: everything between its front and its back, below its top.
const vec2 WIND = vec2(0.4200, -0.9075); // the way it blows: in from the sand sea
global uniform vec4 storm;   // x where its front is, metres along the wind from the middle of the city; y how thick; z how high; w where its back is
global uniform vec3 storm_col; global uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
global uniform vec4 gust;    // x sand streaming over the ground, y how far the wind has blown (metres), z how hard it blows, 0 to 1
void cut_to(inout vec2 r, float a, float b){ if (abs(b) < 1e-5) { if (a > 0.0) r = vec2(1.0, 0.0); } else { float s = -a / b; if (b > 0.0) r.y = min(r.y, s); else r.x = max(r.x, s); } } // keep the part of a ray where a + b s < 0
float puffs(vec2 q){ return textureLod(cloud_tex, q / 3100.0, 1.6).r * 0.52 + textureLod(cloud_tex, q / 1250.0 + 0.37, 1.8).g * 0.31 + textureLod(cloud_tex, q / 480.0 + 0.71, 1.4).b * 0.17; } // how far the dust swells out here, about 0.3 to 0.75
vec4 storm_air(vec3 cam, vec3 u, float L){ // rgb its colour here, a how much it hides
	float a = dot(cam.xz, WIND); float b = dot(u.xz, WIND); vec2 r = vec2(0.0, L);
	cut_to(r, a - storm.x - 420.0, b); cut_to(r, storm.w - a, -b); cut_to(r, cam.y - storm.z - 120.0, u.y); if (r.y <= r.x) return vec4(0.0);
	vec2 m = r; cut_to(m, a - storm.x - 60.0, b); vec3 e = cam + u * min(m.x, r.y); float side = e.x * WIND.y - e.z * WIND.x; vec2 q = vec2(side, e.y * 1.3 - dot(e.xz, WIND) + gust.y * 0.45); // billows, laid over its face and its top in one go
	float out_ = smoothstep(20.0, 260.0, r.x); float n = 0.53; float lit = 1.0;
	if (out_ > 0.0){ n = puffs(q); lit = clamp(0.62 + (n - puffs(q + vec2(26.0, 58.0))) * 5.5 + (n - 0.53) * 1.3, 0.0, 1.25); } // lit from above, so every billow has a bright crown and a dark underside
	n = clamp((n - 0.53) * 3.2, -1.0, 1.0); float edge = n * 95.0 + 45.0 * sin(side / 900.0);
	float lean = max(e.y, 0.0) * 0.55; // it leans back: the foot runs ahead of the crown
	r = vec2(0.0, L); cut_to(r, a - storm.x - n * 120.0 + lean - 80.0, b); cut_to(r, storm.w - a, -b); cut_to(r, cam.y - storm.z - edge, u.y); float t = max(r.y - r.x, 0.0) * storm.y;
	r = vec2(0.0, L); cut_to(r, a - storm.x - 420.0, b); cut_to(r, storm.x - 60.0 - a, -b); cut_to(r, cam.y - 45.0 - 30.0 * n, u.y); t += max(r.y - r.x, 0.0) * storm.y * 0.55; // sand torn up along the ground ahead of it
	float up = clamp((e.y + 40.0) / (storm.z + 120.0), 0.0, 1.0); float air = (1.0 - exp(-haze_k.x * 0.30 * mix(2.6, 0.5, up) * max(m.x - 150.0, 0.0))) * out_; return vec4(mix(storm_col * mix(1.0, mix(0.50, 1.14, lit) * mix(0.80, 1.08, up), out_), haze_far, air), 1.0 - exp(-t)); // the air in front of it pales it, its foot most of all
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
	if (storm.y > 0.0){ vec4 g = storm_air(cam, d / max(L, 0.001), L); float all = 1.0 - (1.0 - f) * (1.0 - g.a); air_ = vec4(mix(air_.rgb, g.rgb, clamp(g.a / max(all, 0.001), 0.0, 1.0)), all); }
	return air_;
}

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
